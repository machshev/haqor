import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/app_settings.dart';
import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/widgets/verse_row.dart';

void main() {
  const entry = VerseEntry(
    verse: 1,
    text: 'בְּרֵאשִׁית בָּרָא אֱלֹהִים',
    glosses: ['in beginning', 'created', 'God'],
    morphologies: [],
    names: [],
    roots: [],
    ketivs: [],
    crossReferenceScores: [],
    idioms: [],
  );
  TranslationWordEntry at(int position) =>
      TranslationWordEntry(chapter: 1, verse: 1, position: position);
  final english = [
    TranslationSpanEntry(
      text: 'In the beginning',
      supplied: false,
      words: [at(0)],
    ),
    const TranslationSpanEntry(text: ' ', supplied: false, words: []),
    TranslationSpanEntry(text: 'God', supplied: false, words: [at(2)]),
    const TranslationSpanEntry(text: ' ', supplied: false, words: []),
    TranslationSpanEntry(text: 'created', supplied: false, words: [at(1)]),
  ];

  Future<
    ({List<(int, int)> source, List<List<TranslationWordEntry>> translation})
  >
  pump(WidgetTester tester, ReaderText readerText) async {
    final source = <(int, int)>[];
    final translation = <List<TranslationWordEntry>>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VerseRow(
            entry: entry,
            isSelected: false,
            hebrewNumerals: false,
            onTap: () {},
            onWordTap: (_, _, _, _) {},
            readerText: readerText,
            translation: english,
            onTranslationWordTap: (_) {},
            onSourceWordsSelected: (first, last) => source.add((first, last)),
            onTranslationWordsSelected: translation.add,
          ),
        ),
      ),
    );
    return (source: source, translation: translation);
  }

  /// Drags the mouse over [direction]'s text, between the characters at
  /// [from] and [to] of its plain text.
  Future<void> drag(
    WidgetTester tester,
    TextDirection direction,
    int Function(String text) from,
    int Function(String text) to,
  ) async {
    final selectable = find.byWidgetPredicate(
      (w) => w is SelectableText && w.textDirection == direction,
    );
    final text = tester
        .widget<SelectableText>(selectable)
        .textSpan!
        .toPlainText(includeSemanticsLabels: false);
    final render = tester
        .state<EditableTextState>(
          find.descendant(of: selectable, matching: find.byType(EditableText)),
        )
        .renderEditable;
    Offset point(int offset) => render.localToGlobal(
      render.getLocalRectForCaret(TextPosition(offset: offset)).center,
    );
    final gesture = await tester.startGesture(
      point(from(text)),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump();
    await gesture.moveTo(point(to(text)));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
  }

  testWidgets('a highlight in the original snaps to the words it touches', (
    tester,
  ) async {
    final selected = await pump(tester, ReaderText.source);
    // From within בָּרָא to within אֱלֹהִים, cutting both short.
    await drag(
      tester,
      TextDirection.rtl,
      (text) => text.indexOf('בָּרָא') + 3,
      (text) => text.indexOf('אֱלֹהִים') + 2,
    );
    expect(selected.source, [(1, 2)]);

    // A click selects nothing.
    await tester.tap(find.byType(SelectableText));
    await tester.pumpAndSettle();
    expect(selected.source, [(1, 2)]);
  });

  testWidgets('a highlight in the English selects the words it renders', (
    tester,
  ) async {
    final selected = await pump(tester, ReaderText.english);
    // From within "beginning" to within "God".
    await drag(
      tester,
      TextDirection.ltr,
      (text) => text.indexOf('beginning') + 3,
      (text) => text.indexOf('God') + 1,
    );
    expect(selected.translation, [
      [at(0), at(2)],
    ]);
  });

  testWidgets('linked Peshitta English selects the exact Aramaic words', (
    tester,
  ) async {
    final selected = <List<TranslationWordEntry>>[];
    var verseChosen = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VerseRow(
            entry: const VerseEntry(
              verse: 1,
              text: 'כתבא דילידותה דישוע משיחא ברה דדויד ברה דאברהמ',
              glosses: [],
              morphologies: [],
              names: [],
              roots: [],
              ketivs: [],
              crossReferenceScores: [],
              idioms: [],
            ),
            isSelected: false,
            hebrewNumerals: false,
            onTap: () {},
            onWordTap: (_, _, _, _) {},
            readerText: ReaderText.english,
            translation: [
              for (final (position, text) in [
                'The book',
                'of the genealogy',
                'of Jesus',
                'the Messiah',
                'son',
                'of David',
                'son',
                'of Abraham',
              ].indexed) ...[
                if (position > 0)
                  const TranslationSpanEntry(
                    text: ' ',
                    supplied: false,
                    words: [],
                  ),
                TranslationSpanEntry(
                  text: text,
                  supplied: false,
                  words: [at(position)],
                ),
              ],
            ],
            onTranslationWordsSelected: selected.add,
            onTranslationVerseSelected: () => verseChosen++,
          ),
        ),
      ),
    );
    await drag(
      tester,
      TextDirection.ltr,
      (text) => text.indexOf('Jesus') + 1,
      (text) => text.indexOf('Messiah') + 3,
    );
    expect(selected, [
      [at(2), at(3)],
    ]);
    expect(verseChosen, 0);
  });

  testWidgets('separated English spans keep their individual Aramaic owners', (
    tester,
  ) async {
    TranslationWordEntry routeAt(int position) =>
        TranslationWordEntry(chapter: 2, verse: 12, position: position);
    final selected = <List<TranslationWordEntry>>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VerseRow(
            entry: const VerseEntry(
              verse: 12,
              text: 'ובאורחא אחרתא',
              glosses: [],
              morphologies: [],
              names: [],
              roots: [],
              ketivs: [],
              crossReferenceScores: [],
              idioms: [],
            ),
            isSelected: false,
            hebrewNumerals: false,
            onTap: () {},
            onWordTap: (_, _, _, _) {},
            readerText: ReaderText.english,
            translation: [
              TranslationSpanEntry(
                text: 'and by',
                supplied: false,
                words: [routeAt(0)],
              ),
              const TranslationSpanEntry(text: ' ', supplied: false, words: []),
              TranslationSpanEntry(
                text: 'another',
                supplied: false,
                words: [routeAt(1)],
              ),
              const TranslationSpanEntry(text: ' ', supplied: false, words: []),
              TranslationSpanEntry(
                text: 'way',
                supplied: false,
                words: [routeAt(0)],
              ),
            ],
            translationWordSelected: (word) => word.position == 0,
            onTranslationWordsSelected: selected.add,
          ),
        ),
      ),
    );
    final children = tester
        .widget<SelectableText>(find.byType(SelectableText))
        .textSpan!
        .children!
        .whereType<TextSpan>()
        .toList();
    expect(
      children.firstWhere((s) => s.text == 'and by').style?.backgroundColor,
      isNotNull,
    );
    expect(
      children.firstWhere((s) => s.text == 'way').style?.backgroundColor,
      isNotNull,
    );
    expect(
      children.firstWhere((s) => s.text == 'another').style?.backgroundColor,
      isNull,
    );
    await drag(
      tester,
      TextDirection.ltr,
      (text) => text.indexOf('another') + 1,
      (text) => text.indexOf('another') + 5,
    );
    expect(selected, [
      [routeAt(1)],
    ]);
  });

  testWidgets('a highlight in English naming no words chooses its verse', (
    tester,
  ) async {
    var verseChosen = 0;
    Widget row({required bool selected}) => MaterialApp(
      home: Scaffold(
        body: VerseRow(
          entry: entry,
          isSelected: false,
          hebrewNumerals: false,
          onTap: () {},
          onWordTap: (_, _, _, _) {},
          readerText: ReaderText.english,
          // The Peshitta's English, a verse at a time.
          translation: const [
            TranslationSpanEntry(
              text: 'In the beginning, was the Word.',
              supplied: false,
              words: [],
            ),
          ],
          onTranslationVerseSelected: () => verseChosen++,
          translationVerseSelected: selected,
        ),
      ),
    );
    await tester.pumpWidget(row(selected: false));
    await drag(
      tester,
      TextDirection.ltr,
      (text) => text.indexOf('beginning') + 2,
      (text) => text.indexOf('Word') + 2,
    );
    expect(verseChosen, 1);

    TextStyle? style() => tester
        .widget<SelectableText>(find.byType(SelectableText))
        .textSpan!
        .children!
        .whereType<TextSpan>()
        .single
        .style;
    expect(style()?.backgroundColor, isNull);
    await tester.pumpWidget(row(selected: true));
    expect(style()?.backgroundColor, isNotNull);
  });
}
