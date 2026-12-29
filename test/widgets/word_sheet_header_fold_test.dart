import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/widgets/name_details.dart' show NameCard;
import 'package:haqor/src/widgets/word_info_sheet.dart';

/// The header's detail rows (the parse chips, the sense line, the commentary
/// actions) fold away once the Lexicon tab is scrolled into, so the entries get
/// the room on a phone, and come back at the top of the list.

BdbSummary _entry(int i) => BdbSummary(
  headword: 'שָׁלוֹם',
  gloss: 'gloss $i',
  contentJson: '{"senses":[{"definition":[{"t":"sense $i."}]}]}',
  posCategory: 'noun',
  source: 'bdb',
);

Future<void> _pumpSheet(
  WidgetTester tester, {
  int lexemes = 2,
  double? width,
  HaqorLexiconEntryText? haqor,
  WordToolbarActions? toolbar,
  NameSummaryEntry? name,
  bool openOccurrences = false,
  void Function(GetWordOccurrences)? onOccurrences,
}) async {
  SharedPreferences.setMockInitialValues({
    'occurrence_verse_english_only': false,
  });
  final requests = <GetWordInfo>[];
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            if (toolbar != null)
              Row(
                key: const ValueKey('toolbar'),
                children: [
                  ListenableBuilder(
                    listenable: toolbar,
                    builder: (context, _) =>
                        toolbar.builder?.call(context) ??
                        const SizedBox.shrink(),
                  ),
                ],
              ),
            Expanded(
              child: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  height: 900,
                  width: width,
                  child: WordInfoSheet(
                    docked: toolbar != null,
                    toolbarActions: toolbar,
                    onToggleStudyBookmark: (_) async => true,
                    word: 'שָׁלוֹם',
                    syriac: false,
                    useEnglishBookNames: true,
                    sendInfoRequest: requests.add,
                    openOccurrences: openOccurrences,
                    sendOccurrencesRequest: onOccurrences ?? (_) {},
                    sendVerseTextsRequest: (_) {},
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pump();
  assignRustSignal['WordInfo']!(
    WordInfo(
      requestId: requests.last.requestId,
      found: true,
      word: 'שָׁלוֹם',
      root: 'שלם',
      gloss: 'peace',
      partOfSpeech: 'noun',
      gender: 'masculine',
      number: null,
      prefix: null,
      suffix: null,
      vavCon: false,
      lexemes: [
        for (var i = 0; i < lexemes; i++)
          LexemeSummary(
            headword: 'שָׁלוֹם$i',
            posCategory: 'noun',
            isCurrent: false,
            entries: [_entry(i)],
          ),
      ],
      person: null,
      state: null,
      tense: null,
      form: null,
      roots: const [],
      greekEquivalents: const [],
      haqorLexicon: haqor,
      name: name,
      haqorName: null,
    ).bincodeSerialize(),
    Uint8List(0),
  );
  if (openOccurrences) {
    // The tab waits on its occurrences, so it never settles.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  } else {
    await tester.pumpAndSettle();
  }
}

Finder get _chip => find.text('masculine').hitTestable();

void main() {
  testWidgets('scrolling the lexicon folds the header, its top unfolds it', (
    tester,
  ) async {
    await _pumpSheet(tester, lexemes: 60);
    expect(_chip, findsOneWidget);

    // Expand the sheet to its full height first, then scroll the list.
    await tester.drag(find.text('gloss 1').first, const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.drag(find.text('gloss 5').first, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(_chip, findsNothing);

    await tester.fling(find.byType(TabBarView), const Offset(0, 3000), 3000);
    await tester.pumpAndSettle();
    expect(_chip, findsOneWidget);
  });

  testWidgets('a lexicon too short to scroll keeps the header', (tester) async {
    await _pumpSheet(tester, lexemes: 2);
    await tester.drag(find.byType(TabBarView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(_chip, findsOneWidget);
  });

  testWidgets('a narrow pane puts the gloss under the word', (tester) async {
    await _pumpSheet(tester, width: 320);
    final word = tester.getRect(find.text('שָׁלוֹם').first);
    final gloss = tester.getRect(find.text('peace'));
    expect(gloss.top, greaterThanOrEqualTo(word.bottom));

    await tester.pumpWidget(const SizedBox());
    await _pumpSheet(tester, width: 800);
    final wideWord = tester.getRect(find.text('שָׁלוֹם').first);
    final wideGloss = tester.getRect(find.text('peace'));
    expect(wideGloss.top, lessThan(wideWord.bottom));
  });

  testWidgets('scrolling a Haqor entry folds the header', (tester) async {
    await _pumpSheet(tester, haqor: _haqorEntry(40));
    expect(_chip, findsOneWidget);
    await tester.tap(find.text('Words (40)'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(TabBarView).last, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(_chip, findsNothing);
    // The pinned tabs sit right under the word, with no empty bar above.
    final header = find.byWidgetPredicate(
      (w) =>
          w is Padding && w.padding == const EdgeInsets.fromLTRB(20, 0, 20, 4),
    );
    expect(
      tester.getRect(find.byType(TabBar).last).top,
      moreOrLessEquals(tester.getRect(header.first).bottom, epsilon: 1),
    );
  });

  for (final opened in [false, true]) {
    testWidgets('the Occurrences tab takes the room of the name card '
        '(${opened ? 'opened on it' : 'switched to'})', (tester) async {
      tester.view.physicalSize = const Size(350, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final requests = <GetWordOccurrences>[];
      await _pumpSheet(
        tester,
        haqor: _haqorEntry(3),
        openOccurrences: opened,
        onOccurrences: requests.add,
        name: NameSummaryEntry(
          id: 7,
          key: 'balaam',
          kind: 'person',
          name: 'Balaam',
          description: 'Son of Beor',
          origin: 'Pethor',
          occurrences: 60,
          newTestamentVerses: 3,
        ),
      );
      final card = find.byType(NameCard).hitTestable();
      if (!opened) {
        expect(card, findsOneWidget);
        await tester.tap(find.byIcon(Icons.manage_search));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }
      assignRustSignal['WordOccurrences']!(
        WordOccurrences(
          requestId: requests.last.requestId,
          found: true,
          occurrences: [
            for (var v = 1; v <= 40; v++)
              WordOccurrence(book: 4, chapter: 22, verse: v),
          ],
          tokens: const [],
        ).bincodeSerialize(),
        Uint8List(0),
      );
      await tester.pumpAndSettle();
      expect(card, findsNothing);
      final list = find.byWidgetPredicate(
        (w) => w is CustomScrollView && w.center != null,
      );
      // The list starts right under the pinned tabs, not behind them.
      expect(
        tester.getRect(list).top,
        moreOrLessEquals(
          tester.getRect(find.byType(TabBar).last).bottom,
          epsilon: 1,
        ),
      );
      expect(tester.getSize(list).height, greaterThan(300));

      // Pulled past its top, the list brings the card back; scrolled down,
      // it sends it away again.
      await tester.drag(list, const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(card, findsOneWidget);
      await tester.dragFrom(
        tester.getRect(list).topCenter + const Offset(0, 20),
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();
      expect(card, findsNothing);
    });
  }

  testWidgets('a docked sheet hands its icons to the panel toolbar', (
    tester,
  ) async {
    final toolbar = WordToolbarActions();
    addTearDown(toolbar.dispose);
    await _pumpSheet(tester, toolbar: toolbar);
    final bookmark = find.byTooltip('Study bookmarks');
    expect(bookmark, findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('toolbar')),
        matching: bookmark,
      ),
      findsOneWidget,
    );

    // A closed sheet takes its icons with it.
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(toolbar.builder, isNull);

    // Without a toolbar the sheet keeps them in its title row.
    await _pumpSheet(tester);
    expect(bookmark, findsOneWidget);
  });
}

/// A Haqor entry with [words] words, long enough to scroll its Words tab.
HaqorLexiconEntryText _haqorEntry(int words) => HaqorLexiconEntryText(
  id: 'shalam',
  json: jsonEncode({
    'id': 'shalam',
    'root': 'שלם',
    'status': 'draft',
    'updated': '2026-11-30',
    'gloss': 'completeness, peace',
    'summary': 'Whole, sound, at peace.',
    'words': [
      for (var i = 0; i < words; i++)
        {
          'lemma': 'שָׁלוֹם',
          'pos': 'noun',
          'gloss': 'word $i',
          'senses': [
            {'gloss': 'sense $i', 'definition': 'Definition $i.'},
          ],
        },
    ],
  }),
  verses: const [],
  support: '',
  uses: 0,
  proseRoots: const [],
  names: const [],
);
