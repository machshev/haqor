import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/reader_page.dart';
import 'package:haqor/src/singing/chant_panel.dart';
import 'package:haqor/src/singing/chant_player.dart';
import 'package:haqor/src/singing/chant_sheet_page.dart';
import 'package:haqor/src/widgets/verse_row.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'chant_test.dart' show FakeOutput, StillClock, verse;

const _verses = 30;

/// The words of [number] drawn as the word being sung.
List<String> _lit(WidgetTester tester, int number) {
  final row = find.byWidgetPredicate(
    (w) => w is VerseRow && w.key != null && w.entry.verse == number,
  );
  if (row.evaluate().isEmpty) return const [];
  final context = tester.element(row.first);
  final colour = Theme.of(context).colorScheme.primary;
  final lit = <String>[];
  for (final text in tester.widgetList<SelectableText>(
    find.descendant(of: row, matching: find.byType(SelectableText)),
  )) {
    text.textSpan?.visitChildren((span) {
      if (span is TextSpan && span.style?.backgroundColor == colour) {
        lit.add(span.text ?? '');
      }
      return true;
    });
  }
  return lit;
}

void main() {
  late FakeOutput output;
  late List<GetChant> requests;

  Future<void> pump(
    WidgetTester tester, {
    int book = 0,
    bool paged = false,
  }) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'book': book,
      'chapter': 1,
      'english_book_names': true,
      'reader_paged_columns': paged,
    });
    output = FakeOutput();
    requests = [];
    final chapters = <GetChapter>[];
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: BibleReaderPage(
          sendChapterRequest: chapters.add,
          sendStudyStateRequest: (_) {},
          sendCommentaryRequest: (_) {},
          sendReadingPlanSignal: (_) {},
          sendApologeticsRequest: (_) {},
          sendOutlinesRequest: (_) {},
          saveCommentaryNote: (_) {},
          deleteCommentaryNote: (_) {},
          saveStudyState: (_) {},
          sendBibleEventsRequest: (_) {},
          sendTranslationRequest: (_) {},
          sendSyntaxTreesRequest: (_) {},
          makeChantPlayer: () => ChantPlayer(
            sendRequest: requests.add,
            output: () => output,
            clock: StillClock(),
            render: (_) async => Uint8List(0),
          ),
        ),
      ),
    );
    await tester.pump();
    for (final r in chapters) {
      assignRustSignal['ChapterText']!(
        ChapterText(
          book: r.book,
          chapter: r.chapter,
          syriac: r.syriac,
          greek: r.greek,
          includeGlosses: r.includeGlosses,
          includeMorphology: r.includeMorphology,
          includeNames: r.includeNames,
          includeRoots: r.includeRoots,
          verses: [
            for (var v = 1; v <= _verses; v++)
              VerseEntry(
                verse: v,
                // A paseq is no word: it must not shift the light.
                text: 'בְּרֵאשִׁ֖ית ׀ בָּרָ֣א אֱלֹהִֽים׃',
                glosses: const [],
                morphologies: const [],
                names: const [],
                roots: const [],
                ketivs: const [],
                crossReferenceScores: const [],
                idioms: const [],
              ),
          ],
        ).bincodeSerialize(),
        Uint8List(0),
      );
    }
    await tester.pump();
  }

  Future<void> answer(WidgetTester tester) async {
    await tester.pump();
    assignRustSignal['Chant']!(
      Chant(
        requestId: requests.last.requestId,
        verses: [for (var v = 1; v <= _verses; v++) verse(v)],
      ).bincodeSerialize(),
      Uint8List(0),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
  }

  testWidgets('sings the chapter, lighting each word and following it', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('reader-sing-toggle')));
    await answer(tester);
    expect((requests.single.book, requests.single.chapter), (1, 1));
    expect(find.byType(ChantPanel), findsOneWidget);
    expect(_lit(tester, 1), ['בְּרֵאשִׁ֖ית']);

    final player = tester.widget<ChantPanel>(find.byType(ChantPanel)).player;
    output.reach(player.score[4].start + 0.02);
    await tester.pump();
    expect(_lit(tester, 1), ['בָּרָ֣א']);
    output.reach(player.score[6].start + 0.02);
    await tester.pump();
    expect(_lit(tester, 1), ['אֱלֹהִֽים׃']);

    if (Platform.environment['CHANT_SHOT'] case final path?) {
      await tester.tap(find.byKey(const ValueKey('chant-tune')));
      await tester.pump(const Duration(milliseconds: 300));
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byType(RepaintBoundary).first,
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File(path).writeAsBytesSync(png!.buffer.asUint8List());
      });
      await tester.tap(find.byKey(const ValueKey('chant-tune')));
      await tester.pump(const Duration(milliseconds: 300));
    }

    // The next verses light in turn, and each stays in sight.
    for (var v = 2; v <= 25; v++) {
      output.finish();
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      expect(_lit(tester, v), ['בְּרֵאשִׁ֖ית'], reason: 'verse $v');
      expect(_lit(tester, v - 1), isEmpty);
      final row = tester.getRect(
        find.byWidgetPredicate(
          (w) => w is VerseRow && w.key != null && w.entry.verse == v,
        ),
      );
      final panel = tester.getRect(find.byType(ChantPanel));
      expect(row.top, greaterThanOrEqualTo(0), reason: 'verse $v');
      expect(row.bottom, lessThanOrEqualTo(panel.top), reason: 'verse $v');
    }

    await tester.tap(find.byKey(const ValueKey('chant-close')));
    await tester.pump();
    expect(find.byType(ChantPanel), findsNothing);
    expect(_lit(tester, 25), isEmpty);
    await tester.pumpWidget(const SizedBox());
    expect(output.calls.last, 'dispose');
  });

  testWidgets('in paged columns, turns on only when a verse is not showing', (
    tester,
  ) async {
    await pump(tester, paged: true);
    await tester.tap(find.byKey(const ValueKey('reader-sing-toggle')));
    await answer(tester);
    int firstShown() => tester
        .widgetList<VerseRow>(find.byType(VerseRow))
        .map((r) => r.entry.verse)
        .reduce((a, b) => a < b ? a : b);
    var turns = 0, was = firstShown();
    for (var v = 2; v <= _verses; v++) {
      output.finish();
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      expect(_lit(tester, v), hasLength(1), reason: 'verse $v');
      if (firstShown() != was) turns++;
      was = firstShown();
    }
    expect(turns, lessThan(5));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('opens its sheet music, and comes back to the verse reached', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('reader-sing-toggle')));
    await answer(tester);
    await tester.tap(find.byKey(const ValueKey('chant-sheet')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ChantSheetPage), findsOneWidget);
    expect(find.byKey(const ValueKey('sheet-verse-1')), findsOneWidget);
    for (var v = 2; v <= 25; v++) {
      output.finish();
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
    }
    await tester.pageBack();
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
    expect(find.byType(ChantSheetPage), findsNothing);
    expect(_lit(tester, 25), hasLength(1));
    final row = tester.getRect(
      find.byWidgetPredicate(
        (w) => w is VerseRow && w.key != null && w.entry.verse == 25,
      ),
    );
    expect(row.top, greaterThanOrEqualTo(0));
    expect(
      row.bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(ChantPanel)).top),
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a verse menu sings that verse alone', (tester) async {
    await pump(tester);
    await tester.longPress(find.byKey(const ValueKey('verse-number-3')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sing this verse'));
    await tester.pumpAndSettle();
    await answer(tester);
    expect(_lit(tester, 3), hasLength(1));
    final player = tester.widget<ChantPanel>(find.byType(ChantPanel)).player;
    expect((player.first, player.last), (3, 3));
    output.finish();
    await tester.pump();
    expect(player.playing, isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the New Testament has no accents to sing', (tester) async {
    await pump(tester, book: 39);
    expect(find.byKey(const ValueKey('reader-sing-toggle')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
