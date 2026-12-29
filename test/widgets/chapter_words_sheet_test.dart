import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/outlines.dart';
import 'package:haqor/src/widgets/chapter_context_sheet.dart';
import 'package:haqor/src/widgets/chapter_words_sheet.dart';

ChapterWordEntry _word(
  String kind,
  String label,
  List<(String, String, int)> lemmas,
) => ChapterWordEntry(
  kind: kind,
  label: label,
  root: label,
  count: lemmas.fold(0, (n, l) => n + l.$3),
  lemmas: [
    for (final (lemma, gloss, count) in lemmas)
      ChapterLemmaEntry(lemma: lemma, gloss: gloss, count: count),
  ],
  chapter: 22,
  verse: 2,
  position: 3,
  surface: label,
);

final _words = [
  _word('small', 'אֵת', [('אֵת', 'with', 42)]),
  _word('name', 'אַבְרָהָם', [('אַבְרָהָם', 'Abraham; father', 20)]),
  _word('root', 'בנה', [('בֵּן', 'son; child', 11), ('בָּנָה', 'build', 1)]),
  _word('root', 'ראה', [('רָאָה', 'see, look', 5)]),
];

void main() {
  test('a cloud never lays one word over another', () {
    final sizes = [
      for (var i = 0; i < 80; i++) Size(140 - i * 1.4, 60 - i * 0.5),
    ];
    for (final aspect in [0.5, 1.0, 3.0]) {
      final rects = layoutWordCloud(sizes, aspect: aspect);
      expect(rects.first.center, Offset.zero);
      for (var i = 0; i < rects.length; i++) {
        expect(rects[i].width, moreOrLessEquals(sizes[i].width));
        for (var j = 0; j < i; j++) {
          expect(rects[i].overlaps(rects[j]), isFalse, reason: '$i on $j');
        }
      }
    }
  });

  test('a gloss is cut to its first meaning', () {
    expect(shortGloss('son; child, descendant'), 'son');
    expect(shortGloss('(passive) be written; write'), 'be written');
    expect(shortGloss('to come/go'), 'to come');
    expect(shortGloss(''), '');
  });

  testWidgets('the words tab shows a cloud and a list, and opens a word', (
    tester,
  ) async {
    OutlinesStore.instance.set(const []);
    final requests = <GetChapterWords>[];
    final opened = <String>[];
    ChapterWordsView? kept;
    // As the reader docks it, moved and resized under a global key.
    final key = GlobalKey();
    Widget host({double width = 400, int bookIndex = 0, bool greek = false}) =>
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: KeyedSubtree(
                  key: key,
                  child: Overlay.wrap(
                    child: Material(
                      child: ChapterContextSheet(
                        bookIndex: bookIndex,
                        chapter: 22,
                        ntGreek: greek,
                        initialTab: ChapterContextTab.words,
                        sendPlacesRequest: (_) {},
                        sendPeopleRequest: (_) {},
                        sendArtifactsRequest: (_) {},
                        sendWordsRequest: requests.add,
                        onWordsViewChanged: (view) => kept = view,
                        onOpenWord: (word) => opened.add(word.label),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
    Future<void> reply() async {
      assignRustSignal['ChapterWords']!(
        ChapterWords(
          requestId: requests.last.requestId,
          words: _words,
        ).bincodeSerialize(),
        Uint8List(0),
      );
      await tester.pump();
      await tester.pump();
    }

    await tester.pumpWidget(host());
    expect((requests.single.book, requests.single.lastChapter), (1, 22));
    await reply();

    // Small words wait to be asked for; the commoner a word the larger.
    expect(find.text('אֵת'), findsNothing);
    double height(String word) => tester.getSize(find.text(word)).height;
    expect(height('בנה'), greaterThan(height('ראה')));
    expect(height('אַבְרָהָם'), greaterThan(height('בנה')));
    await tester.tap(find.text('בנה'));
    expect(opened, ['בנה']);

    await tester.tap(find.text('English'));
    await tester.pump();
    expect(find.text('son'), findsOneWidget);
    await tester.tap(find.text('Names'));
    await tester.pump();
    expect(find.text('Abraham'), findsNothing);
    await tester.tap(find.text('Small words'));
    await tester.pump();
    expect(find.text('with'), findsOneWidget);

    for (final width in [0.0, 1.0, 360.0, 150.0, 700.0]) {
      await tester.pumpWidget(host(width: width));
      expect(tester.takeException(), isNull, reason: 'at $width');
    }

    await tester.tap(find.text('List'));
    await tester.pump();
    expect(find.text('12×'), findsOneWidget);
    expect(find.textContaining('build 1'), findsOneWidget);
    expect(kept?.list, isTrue);
    expect(kept?.names, isFalse);

    // A wider scope is counted afresh, still as a list.
    await tester.tap(find.text('Nearby'));
    await tester.pump();
    expect((requests.last.chapter, requests.last.lastChapter), (20, 24));
    await reply();
    expect(find.byKey(const ValueKey('chapter-words-list')), findsOneWidget);

    // The New Testament's two texts are counted apart.
    await tester.pumpWidget(host(bookIndex: 39));
    expect(requests.last.greek, isFalse);
    await tester.pumpWidget(host(bookIndex: 39, greek: true));
    expect((requests.last.book, requests.last.greek), (40, true));
  });
}
