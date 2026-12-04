import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/app_settings.dart';
import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/widgets/verse_row.dart';
import 'package:haqor/src/study_workspace.dart';
import 'package:haqor/src/syntax_tree.dart';

void main() {
  test('standalone paseq does not consume an interlinear gloss', () {
    final words = 'וַיִּקְרָא אֱלֹהִים ׀ לָאוֹר יּוֹם'.split(' ');

    expect(verseGlossPositions(words), [0, 1, null, 2, 3]);
  });

  test('maqaf is its own interlinear item', () {
    final words = 'עַל־ פְּנֵי'.split(' ');

    expect(interlinearVerseWords(words), ['עַל', '־', 'פְּנֵי']);
    expect(verseGlossPositions(interlinearVerseWords(words)), [0, null, 1]);
  });

  test('Syriac words consume interlinear gloss positions', () {
    final words = 'ܟܬܒܐ ܕܝܫܘܥ ܡܫܝܚܐ'.split(' ');

    expect(verseGlossPositions(words), [0, 1, 2]);
  });

  test('Greek words, punctuation and all, consume gloss positions', () {
    final words = 'Βίβλος γενέσεως Ἰησοῦ χριστοῦ, υἱοῦ Δαβίδ·'.split(' ');

    expect(verseGlossPositions(words), [0, 1, 2, 3, 4, 5]);
  });

  test('recognises Yahweh with or without an attached particle', () {
    expect(isYahweh('יְהוָה'), isTrue);
    expect(isYahweh('יַהְוֶה'), isTrue);
    expect(isYahweh('וַיהוָה'), isTrue);
    expect(isYahweh('לַיהוָה'), isTrue);
    expect(isYahweh('אַבְרָהָם'), isFalse);
    expect(isYahweh('חָכְמָה'), isFalse);
  });

  testWidgets('a linked verse is marked and the mark opens its cross refs', (
    tester,
  ) async {
    var selected = 0;
    var opened = 0;
    Widget row(List<double> scores, {double minScore = 0}) => MaterialApp(
      home: Scaffold(
        body: VerseRow(
          entry: VerseEntry(
            verse: 23,
            text: 'הִנֵּה הָעַלְמָה',
            glosses: const [],
            morphologies: const [],
            names: const [],
            roots: const [],
            ketivs: const [],
            crossReferenceScores: scores,
            idioms: const [],
          ),
          isSelected: false,
          hebrewNumerals: false,
          onTap: () => selected++,
          onWordTap: (_, _, _, _) {},
          onCrossReferences: () => opened++,
          crossReferenceMinScore: minScore,
        ),
      ),
    );

    await tester.pumpWidget(row(const []));
    expect(find.byIcon(Icons.link), findsNothing);

    // Only links as strong as the reader's setting count towards the mark.
    await tester.pumpWidget(row(const [8], minScore: 10));
    expect(find.byIcon(Icons.link), findsNothing);
    await tester.pumpWidget(row(const [20, 12, 8], minScore: 10));
    expect(find.byTooltip('2 cross references'), findsOneWidget);

    await tester.pumpWidget(row(const [20, 12, 8]));
    expect(find.byTooltip('3 cross references'), findsOneWidget);
    // The mark opens the verse's first line rather than standing in a margin
    // column, so only that line is indented by it.
    expect(
      find.descendant(
        of: find.byType(SelectableText),
        matching: find.byIcon(Icons.link),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byIcon(Icons.link));
    expect(opened, 1);
    expect(selected, 0, reason: 'the mark must not also select the verse');
  });

  testWidgets('verses are spaced no further apart than lines', (tester) async {
    for (final fontSize in [13.0, 16.0, 20.0, 28.0]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                // A one-line verse carrying every margin mark, which must not
                // push the row beyond the height of its text.
                VerseRow(
                  entry: VerseEntry(
                    verse: 23,
                    text: 'הִנֵּה הָעַלְמָה',
                    glosses: const [],
                    morphologies: const [],
                    names: const [],
                    roots: const [],
                    ketivs: const [],
                    crossReferenceScores: const [20],
                    idioms: const [],
                  ),
                  isSelected: false,
                  hebrewNumerals: false,
                  onTap: () {},
                  onWordTap: (_, _, _, _) {},
                  onCrossReferences: () {},
                  studyNote: true,
                  fontSize: fontSize,
                ),
              ],
            ),
          ),
        ),
      );

      final lineHeight = tester.getSize(find.byType(SelectableText)).height;
      expect(
        tester.getSize(find.byType(VerseRow)).height,
        lineHeight,
        reason: 'at font size $fontSize',
      );
      // The number opens the line at its right edge: inside the row's 12px of
      // horizontal padding, and the 3px selectable text keeps for its caret.
      expect(
        tester.getRect(find.text('23')).right,
        closeTo(tester.getRect(find.byType(VerseRow)).right - 12 - 3, 0.01),
        reason: 'at font size $fontSize',
      );
      expect(
        verseRowScrollExtent(fontSize: fontSize, fontFamily: 'Cardo'),
        lineHeight,
        reason: 'at font size $fontSize',
      );
    }
  });

  testWidgets('interlinear verses are spaced no further apart than lines', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              VerseRow(
                entry: const VerseEntry(
                  verse: 1,
                  text: 'דָבָר יְהוָה',
                  glosses: ['word', 'Yahweh'],
                  morphologies: ['noun singular', 'noun singular'],
                  names: [],
                  roots: [],
                  ketivs: [],
                  crossReferenceScores: [20],
                  idioms: [],
                ),
                isSelected: false,
                hebrewNumerals: false,
                glossInterlinear: true,
                morphologyInterlinear: true,
                onTap: () {},
                onWordTap: (_, _, _, _) {},
                onCrossReferences: () {},
              ),
            ],
          ),
        ),
      ),
    );

    // The word columns carry their own padding, which already separates one
    // wrapped line from the next; the row adds nothing on top.
    expect(
      tester.getSize(find.byType(VerseRow)).height,
      tester.getSize(find.byType(Wrap)).height,
    );

    // The marks open the verse's first line, at its right edge, rather than
    // taking a line of their own.
    final mark = tester.getRect(find.byIcon(Icons.link));
    final firstWord = tester.getRect(find.text('דָבָר'));
    expect(mark.left, greaterThan(firstWord.right));
    expect(mark.center.dy, lessThan(firstWord.bottom));
    expect(
      tester.getRect(find.byType(VerseRow)).right - mark.right,
      lessThan(40),
      reason: 'the marks sit at the right edge, not centred',
    );
  });

  group('translation', () {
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
      const TranslationSpanEntry(text: ' ', supplied: false, words: []),
      TranslationSpanEntry(text: 'all', supplied: true, words: [at(1)]),
      const TranslationSpanEntry(text: '.', supplied: false, words: []),
    ];

    Widget row(
      ReaderText readerText, {
      List<TranslationSpanEntry>? translation,
      bool pending = false,
      void Function(TranslationWordEntry)? onTap,
    }) => MaterialApp(
      home: Scaffold(
        body: VerseRow(
          entry: entry,
          isSelected: false,
          hebrewNumerals: false,
          onTap: () {},
          onWordTap: (_, _, _, _) {},
          readerText: readerText,
          translation: translation,
          translationPending: pending,
          onTranslationWordTap: onTap,
        ),
      ),
    );

    List<TextSpan> spansOf(TextDirection direction) => [
      for (final text
          in find
              .byType(SelectableText)
              .evaluate()
              .map((e) => e.widget as SelectableText)
              .where((t) => t.textDirection == direction))
        ...text.textSpan!.children!.whereType<TextSpan>(),
    ];

    testWidgets('English alone replaces the Hebrew', (tester) async {
      await tester.pumpWidget(row(ReaderText.english, translation: english));
      expect(spansOf(TextDirection.rtl), isEmpty);
      final spans = spansOf(TextDirection.ltr);
      expect(
        spans.map((s) => s.text).join(),
        'In the beginning God created all.',
      );
      // Supplied words are in italics.
      final supplied = spans.firstWhere((s) => s.text == 'all');
      expect(supplied.style?.fontStyle, FontStyle.italic);
      expect(find.byKey(const ValueKey('verse-number-1')), findsOneWidget);
    });

    testWidgets('side by side shows both, the verse number between', (
      tester,
    ) async {
      await tester.pumpWidget(row(ReaderText.parallel, translation: english));
      expect(
        spansOf(TextDirection.rtl).map((s) => s.text),
        contains('אֱלֹהִים'),
      );
      expect(spansOf(TextDirection.ltr).map((s) => s.text), contains('God'));
      final hebrew = tester.getCenter(
        find.textContaining('אֱלֹהִים', findRichText: true).first,
      );
      final number = tester.getCenter(
        find.byKey(const ValueKey('verse-number-1')),
      );
      final englishText = tester.getCenter(
        find.textContaining('God', findRichText: true).first,
      );
      expect(hebrew.dx, lessThan(number.dx));
      expect(number.dx, lessThan(englishText.dx));
    });

    testWidgets('a verse without English shows its source text', (
      tester,
    ) async {
      await tester.pumpWidget(row(ReaderText.english));
      expect(
        spansOf(TextDirection.rtl).map((s) => s.text),
        contains('אֱלֹהִים'),
      );
      // While the English is on its way, the row waits for it instead.
      await tester.pumpWidget(row(ReaderText.english, pending: true));
      expect(spansOf(TextDirection.rtl), isEmpty);
    });

    testWidgets('tapping an English word names the Hebrew it renders', (
      tester,
    ) async {
      final tapped = <int>[];
      await tester.pumpWidget(
        row(
          ReaderText.english,
          translation: english,
          onTap: (w) => tapped.add(w.position),
        ),
      );
      for (final span in spansOf(TextDirection.ltr)) {
        if (span.text == 'God' || span.text == 'created') {
          (span.recognizer! as TapGestureRecognizer).onTap!();
        }
        if (span.text == '.') expect(span.recognizer, isNull);
      }
      expect(tapped, [2, 1]);
    });
  });

  testWidgets('idioms are waved under, Hebrew and English, and marked', (
    tester,
  ) async {
    const entry = VerseEntry(
      verse: 18,
      text: 'כָּרַת יְהוָה אֶת־ אַבְרָם בְּרִית',
      glosses: [],
      morphologies: [],
      names: [],
      roots: [],
      ketivs: [],
      crossReferenceScores: [],
      idioms: [
        VerseIdiomEntry(
          idiomId: 7,
          expression: 'cut a covenant',
          hebrew: 'כָּרַת בְּרִית',
          meaning: 'made a covenant',
          positions: [0, 4],
        ),
      ],
    );
    TranslationWordEntry at(int position) =>
        TranslationWordEntry(chapter: 15, verse: 18, position: position);
    final english = [
      TranslationSpanEntry(text: 'Yahweh', supplied: false, words: [at(1)]),
      const TranslationSpanEntry(text: ' ', supplied: false, words: []),
      TranslationSpanEntry(text: 'cut', supplied: false, words: [at(0)]),
      const TranslationSpanEntry(text: ' a ', supplied: false, words: []),
      TranslationSpanEntry(text: 'covenant', supplied: false, words: [at(4)]),
    ];
    var opened = 0;
    Widget row({required bool mark, ReaderText text = ReaderText.parallel}) =>
        MaterialApp(
          home: Scaffold(
            body: VerseRow(
              entry: entry,
              isSelected: false,
              hebrewNumerals: false,
              onTap: () {},
              onWordTap: (_, _, _, _) {},
              readerText: text,
              translation: english,
              markIdioms: mark,
              onIdioms: () => opened++,
            ),
          ),
        );
    List<TextSpan> spansOf(TextDirection direction) => [
      for (final text
          in find
              .byType(SelectableText)
              .evaluate()
              .map((e) => e.widget as SelectableText)
              .where((t) => t.textDirection == direction))
        ...text.textSpan!.children!.whereType<TextSpan>(),
    ];
    TextDecorationStyle? wave(TextDirection direction, String word) => spansOf(
      direction,
    ).firstWhere((s) => s.text == word).style?.decorationStyle;

    await tester.pumpWidget(row(mark: true));
    expect(wave(TextDirection.rtl, 'כָּרַת'), TextDecorationStyle.wavy);
    expect(wave(TextDirection.rtl, 'בְּרִית'), TextDecorationStyle.wavy);
    expect(wave(TextDirection.rtl, 'יְהוָה'), isNull);
    expect(wave(TextDirection.ltr, 'cut'), TextDecorationStyle.wavy);
    expect(wave(TextDirection.ltr, 'covenant'), TextDecorationStyle.wavy);
    expect(wave(TextDirection.ltr, 'Yahweh'), isNull);

    final marker = find.byKey(const ValueKey('verse-idioms-18'));
    expect(
      tester
          .widget<Tooltip>(
            find.ancestor(of: marker, matching: find.byType(Tooltip)),
          )
          .message,
      'cut a covenant: made a covenant',
    );
    await tester.tap(marker);
    expect(opened, 1);

    // Turned off, nothing is marked.
    await tester.pumpWidget(row(mark: false));
    expect(wave(TextDirection.rtl, 'כָּרַת'), isNull);
    expect(wave(TextDirection.ltr, 'cut'), isNull);
    expect(marker, findsNothing);
  });

  testWidgets('syntax roles underline words and clauses are ruled off', (
    tester,
  ) async {
    Widget row({required bool interlinear}) => MaterialApp(
      home: Scaffold(
        body: VerseRow(
          entry: const VerseEntry(
            verse: 3,
            text: 'וַיֹּאמֶר אֱלֹהִים יְהִי אוֹר',
            glosses: ['and said', 'God', 'let be', 'light'],
            morphologies: [],
            names: [],
            roots: [],
            ketivs: [],
            crossReferenceScores: [],
            idioms: [],
          ),
          isSelected: false,
          hebrewNumerals: false,
          glossInterlinear: interlinear,
          onTap: () {},
          onWordTap: (_, _, _, _) {},
          syntaxMarks: const VerseSyntaxMarks(
            roles: {0: 'v', 1: 's', 2: 'v', 3: 's'},
            clauseStarts: {2},
          ),
        ),
      ),
    );

    await tester.pumpWidget(row(interlinear: false));
    final spans = tester
        .widget<SelectableText>(find.byType(SelectableText))
        .textSpan!
        .children!
        .whereType<TextSpan>()
        .toList();
    TextStyle styleOf(String word) =>
        spans.firstWhere((s) => s.text == word).style!;
    expect(styleOf('אֱלֹהִים').decoration, TextDecoration.underline);
    expect(
      styleOf('אֱלֹהִים').decorationColor,
      syntaxRoleColor('s', Brightness.light),
    );
    expect(
      styleOf('יְהִי').decorationColor,
      syntaxRoleColor('v', Brightness.light),
    );
    // The second clause, יְהִי אוֹר, is ruled off from the first.
    final words = spans.map((s) => s.text).toList();
    expect(words.indexOf(' \u2502 '), words.indexOf('יְהִי') - 1);
    expect(words.where((w) => w == ' \u2502 '), hasLength(1));

    await tester.pumpWidget(row(interlinear: true));
    expect(find.byKey(const ValueKey('clause-rule-2')), findsOneWidget);
    final god = tester.widget<Text>(find.text('אֱלֹהִים'));
    expect(god.style!.decoration, TextDecoration.underline);
  });

  testWidgets('standalone punctuation cannot shift Yahweh highlighting', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VerseRow(
            entry: const VerseEntry(
              verse: 1,
              text: 'דָבָר ׀ יְהוָה חָכְמָה',
              glosses: [],
              morphologies: [],
              names: [],
              roots: [],
              ketivs: [],
              crossReferenceScores: [],
              idioms: [],
            ),
            isSelected: false,
            hebrewNumerals: true,
            highlightProperNames: true,
            onTap: () {},
            onWordTap: (_, _, _, _) {},
          ),
        ),
      ),
    );

    final text = tester
        .widget<SelectableText>(find.byType(SelectableText))
        .textSpan!;
    final wisdom = text.children!.whereType<TextSpan>().firstWhere(
      (span) => span.text == 'חָכְמָה',
    );

    expect(wisdom.style!.color, isNot(const Color(0xFFB8860B)));
  });

  testWidgets('cantillation can be hidden while vowel points remain', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VerseRow(
            entry: const VerseEntry(
              verse: 1,
              text: 'בְּרֵאשִׁ֖ית',
              glosses: [],
              morphologies: [],
              names: [],
              roots: [],
              ketivs: [],
              crossReferenceScores: [],
              idioms: [],
            ),
            isSelected: false,
            hebrewNumerals: true,
            showCantillation: false,
            onTap: () {},
            onWordTap: (_, _, _, _) {},
          ),
        ),
      ),
    );

    expect(find.textContaining('בְּרֵאשִׁית'), findsOneWidget);
    expect(find.textContaining('בְּרֵאשִׁ֖ית'), findsNothing);
  });

  testWidgets('word taps carry the lexical occurrence position', (
    tester,
  ) async {
    (String, String?, int?, String)? tapped;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VerseRow(
            entry: const VerseEntry(
              verse: 1,
              text: 'דָבָר ׀ יְהוָה',
              glosses: ['word', 'Yahweh'],
              morphologies: ['noun singular', 'noun singular'],
              names: [],
              roots: ['דבר', 'יהוה'],
              ketivs: [],
              crossReferenceScores: [],
              idioms: [],
            ),
            isSelected: false,
            hebrewNumerals: true,
            glossInterlinear: true,
            onTap: () {},
            onWordTap: (word, gloss, position, root) {
              tapped = (word, gloss, position, root);
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('יְהוָה'));
    expect(tapped, ('יְהוָה', 'Yahweh', 1, 'יהוה'));
  });

  testWidgets('a long press or secondary click opens a word menu', (
    tester,
  ) async {
    final taps = <(String, String?, int?, String)>[];
    final menus = <(String, String?, int?, String)>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VerseRow(
            entry: const VerseEntry(
              verse: 1,
              text: 'דָבָר',
              glosses: [],
              morphologies: [],
              names: [],
              roots: ['דבר'],
              ketivs: [],
              crossReferenceScores: [],
              idioms: [],
            ),
            isSelected: false,
            hebrewNumerals: true,
            onTap: () {},
            onWordTap: (word, gloss, position, root) {
              taps.add((word, gloss, position, root));
            },
            onWordMenu: (word, gloss, position, root, globalPosition) {
              menus.add((word, gloss, position, root));
            },
          ),
        ),
      ),
    );

    // Right-to-left text sits at the far edge of the row, so press the word
    // where it is laid out rather than the middle of the row.
    final editable = tester.allRenderObjects.whereType<RenderEditable>().single;
    final box = editable
        .getBoxesForSelection(
          const TextSelection(baseOffset: 0, extentOffset: 5),
        )
        .first;
    final word = editable.localToGlobal(box.toRect().center);
    await tester.longPressAt(word);
    await tester.pumpAndSettle();
    expect(menus, [('דָבָר', null, 0, 'דבר')]);
    expect(taps, isEmpty);

    await tester.tapAt(word, buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(menus, hasLength(2));
    expect(taps, isEmpty);

    // A quick tap still opens word info.
    await tester.tapAt(word);
    await tester.pumpAndSettle();
    expect(taps, [('דָבָר', null, 0, 'דבר')]);
    expect(menus, hasLength(2));
  });

  testWidgets('interlinear words open the same menu', (tester) async {
    (String, String?, int?, String)? menu;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VerseRow(
            entry: const VerseEntry(
              verse: 1,
              text: 'דָבָר ׀ יְהוָה',
              glosses: ['word', 'Yahweh'],
              morphologies: ['noun singular', 'noun singular'],
              names: [],
              roots: ['דבר', 'יהוה'],
              ketivs: [],
              crossReferenceScores: [],
              idioms: [],
            ),
            isSelected: false,
            hebrewNumerals: true,
            glossInterlinear: true,
            onTap: () {},
            onWordTap: (_, _, _, _) {},
            onWordMenu: (word, gloss, position, root, globalPosition) {
              menu = (word, gloss, position, root);
            },
          ),
        ),
      ),
    );

    await tester.longPress(find.text('יְהוָה'));
    expect(menu, ('יְהוָה', 'Yahweh', 1, 'יהוה'));
  });

  testWidgets('study highlights every word carrying a bookmarked root', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VerseRow(
            entry: const VerseEntry(
              verse: 4,
              text: 'מִלָּה מִלָּה',
              glosses: [],
              morphologies: [],
              names: [],
              roots: ['מלל', 'מלל'],
              ketivs: [],
              crossReferenceScores: [],
              idioms: [],
            ),
            isSelected: false,
            hebrewNumerals: false,
            studyHighlighted: true,
            studyNote: true,
            studyWordHighlightColors: const {'מלל': Color(0xffffab91)},
            onTap: () {},
            onWordTap: (_, _, _, _) {},
          ),
        ),
      ),
    );

    final text = tester
        .widget<SelectableText>(find.byType(SelectableText))
        .textSpan!;
    final words = text.children!
        .whereType<TextSpan>()
        .where((span) => span.text == 'מִלָּה')
        .toList();

    expect(words, hasLength(2));
    expect(words.first.style!.backgroundColor, const Color(0xffffab91));
    expect(words.last.style!.backgroundColor, const Color(0xffffab91));
    expect(find.byIcon(Icons.sticky_note_2_outlined), findsOneWidget);
    final container = tester.widget<AnimatedContainer>(
      find.byType(AnimatedContainer),
    );
    final decoration = container.decoration! as BoxDecoration;
    expect(decoration.color, isNot(Colors.transparent));
  });

  testWidgets('study highlights stay dark enough for dark-theme text', (
    tester,
  ) async {
    final theme = ThemeData(brightness: Brightness.dark);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: VerseRow(
            entry: const VerseEntry(
              verse: 4,
              text: 'מִלָּה',
              glosses: [],
              morphologies: [],
              names: [],
              roots: ['מלל'],
              ketivs: [],
              crossReferenceScores: [],
              idioms: [],
            ),
            isSelected: false,
            hebrewNumerals: false,
            studyHighlighted: true,
            studyWordHighlightColors: const {'מלל': Color(0xffffd54f)},
            studyPassageHighlightColor: const Color(0xff80cbc4),
            onTap: () {},
            onWordTap: (_, _, _, _) {},
          ),
        ),
      ),
    );

    double contrast(Color a, Color b) {
      final la = a.computeLuminance(), lb = b.computeLuminance();
      return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
    }

    final word = tester
        .widget<SelectableText>(find.byType(SelectableText))
        .textSpan!
        .children!
        .whereType<TextSpan>()
        .firstWhere((span) => span.text == 'מִלָּה');
    expect(
      contrast(word.style!.color!, word.style!.backgroundColor!),
      greaterThanOrEqualTo(4.5),
    );
    final decoration =
        tester
                .widget<AnimatedContainer>(find.byType(AnimatedContainer))
                .decoration!
            as BoxDecoration;
    expect(
      contrast(theme.colorScheme.onSurface, decoration.color!),
      greaterThanOrEqualTo(4.5),
    );
  });

  for (final interlinear in [false, true]) {
    testWidgets(
      'form color overrides root only for matching forms (interlinear=$interlinear)',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: VerseRow(
                entry: const VerseEntry(
                  verse: 1,
                  text: 'בָּרָ֣א וַיִּבְרָא בָּרָא',
                  glosses: ['created', 'created', 'other'],
                  morphologies: [],
                  names: [],
                  roots: ['ברא', 'ברא', 'אחר'],
                  ketivs: [],
                  crossReferenceScores: [],
                  idioms: [],
                ),
                isSelected: false,
                hebrewNumerals: false,
                glossInterlinear: interlinear,
                studyWordHighlightColors: const {'ברא': Colors.amber},
                studyFormHighlightColors: {
                  StudyWord.formKey('ברא', 'בָּרָא'): Colors.blue,
                },
                onTap: () {},
                onWordTap: (_, _, _, _) {},
              ),
            ),
          ),
        );
        Color? color(String word) {
          if (interlinear) {
            return tester.widget<Text>(find.text(word)).style?.backgroundColor;
          }
          final spans = tester
              .widget<SelectableText>(find.byType(SelectableText))
              .textSpan!
              .children!
              .whereType<TextSpan>();
          return spans
              .firstWhere((span) => span.text == word)
              .style
              ?.backgroundColor;
        }

        expect(color('בָּרָ֣א'), Colors.blue);
        expect(color('וַיִּבְרָא'), Colors.amber);
        expect(color('בָּרָא'), isNull);
      },
    );
  }

  for (final interlinear in [false, true]) {
    testWidgets(
      'phrase colors only selected occurrences, ignoring punctuation ($interlinear)',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: VerseRow(
                entry: const VerseEntry(
                  verse: 1,
                  text: 'אב ׀ גד־ הו זח',
                  glosses: ['a', 'b', 'c', 'd'],
                  morphologies: [],
                  roots: [],
                  names: [],
                  ketivs: [],
                  crossReferenceScores: [],
                  idioms: [],
                ),
                isSelected: false,
                hebrewNumerals: false,
                glossInterlinear: interlinear,
                studyPhraseHighlightColors: const {
                  1: Colors.teal,
                  2: Colors.teal,
                },
                onTap: () {},
                onWordTap: (_, _, _, _) {},
              ),
            ),
          ),
        );
        Color? color(String word) {
          if (interlinear) {
            return tester.widget<Text>(find.text(word)).style?.backgroundColor;
          }
          return tester
              .widget<SelectableText>(find.byType(SelectableText))
              .textSpan!
              .children!
              .whereType<TextSpan>()
              .firstWhere((s) => s.text == word)
              .style
              ?.backgroundColor;
        }

        expect(color('אב'), isNull);
        expect(color(interlinear ? 'גד' : 'גד־'), Colors.teal);
        expect(color('הו'), Colors.teal);
        expect(color('זח'), isNull);
        expect(color('׀'), isNull);
        final container = tester.widget<AnimatedContainer>(
          find.byType(AnimatedContainer),
        );
        expect(
          (container.decoration as BoxDecoration).color,
          Colors.transparent,
        );
      },
    );
  }

  testWidgets('morphology sits below the gloss with visible spacing', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VerseRow(
            entry: const VerseEntry(
              verse: 1,
              text: 'דָבָר',
              glosses: ['word'],
              morphologies: ['noun singular'],
              names: [],
              roots: [],
              ketivs: [],
              crossReferenceScores: [],
              idioms: [],
            ),
            isSelected: false,
            hebrewNumerals: true,
            glossInterlinear: true,
            morphologyInterlinear: true,
            onTap: () {},
            onWordTap: (_, _, _, _) {},
          ),
        ),
      ),
    );

    final glossRect = tester.getRect(find.text('word'));
    final morphologyRect = tester.getRect(find.text('N sg'));

    expect(morphologyRect.top, greaterThan(glossRect.bottom));
  });

  testWidgets('interlinear continuation lines start at the visual right edge', (
    tester,
  ) async {
    const words = [
      'אֶחָד',
      'שְׁנַיִם',
      'שָׁלוֹשׁ',
      'אַרְבַּע',
      'חָמֵשׁ',
      'שֵׁשׁ',
      'שֶׁבַע',
      'שְׁמוֹנֶה',
    ];
    const glosses = [
      'one',
      'two',
      'three',
      'four',
      'five',
      'six',
      'seven',
      'eight',
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 310,
            child: VerseRow(
              entry: VerseEntry(
                verse: 1,
                text: words.join(' '),
                glosses: glosses,
                morphologies: const [],
                names: const [],
                roots: const [],
                ketivs: const [],
                crossReferenceScores: const [],
                idioms: const [],
              ),
              isSelected: false,
              hebrewNumerals: true,
              showCantillation: true,
              glossInterlinear: true,
              onTap: () {},
              onWordTap: (_, _, _, _) {},
            ),
          ),
        ),
      ),
    );

    final bounds = [for (final word in words) tester.getRect(find.text(word))];
    final firstLineTop = bounds.map((rect) => rect.top).reduce(min);
    final lastLineTop = bounds.map((rect) => rect.top).reduce(max);
    final firstLineRight = bounds
        .where((rect) => rect.top == firstLineTop)
        .map((rect) => rect.right)
        .reduce(max);
    final lastLineRight = bounds
        .where((rect) => rect.top == lastLineTop)
        .map((rect) => rect.right)
        .reduce(max);

    expect(lastLineTop, greaterThan(firstLineTop));
    // Only the first line is indented, by the verse number opening it; the
    // continuation starts at the edge where the number does.
    final number = tester.getRect(find.text('א׳'));
    expect(number.left, greaterThan(firstLineRight));
    expect(lastLineRight, greaterThan(firstLineRight));
    // Less the word column's own 3px of horizontal padding.
    expect(lastLineRight, closeTo(number.right - 3, 0.01));
  });

  group('ketiv', () {
    // 2 Sam 12:31 in miniature: the qere בַּמַּלְבֵּן is the third word, and
    // במלכן is what stands written in its place.
    const words = 'וְהֶעֱבִיר אוֹתָם בַּמַּלְבֵּן וְכֵן';
    const ketiv = KetivEntry(position: 2, span: 1, text: 'במלכן');

    VerseEntry entryWith(List<KetivEntry> ketivs) => VerseEntry(
      verse: 31,
      text: words,
      glosses: const [],
      morphologies: const [],
      names: const [],
      roots: const [],
      ketivs: ketivs,
      crossReferenceScores: const [],
      idioms: const [],
    );

    Future<void> pump(
      WidgetTester tester,
      KetivDisplay display, {
      VerseEntry? entry,
    }) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VerseRow(
            entry: entry ?? entryWith(const [ketiv]),
            isSelected: false,
            hebrewNumerals: true,
            ketivDisplay: display,
            onTap: () {},
            onWordTap: (_, _, _, _) {},
          ),
        ),
      ),
    );

    test('a reading anchors after the last word it stands behind', () {
      final tokens = words.split(' ');
      expect(ketivAnchors(tokens, const [ketiv]).keys, [
        2,
      ], reason: 'a one-word reading anchors on that word');
      expect(
        ketivAnchors(tokens, const [
          KetivEntry(position: 1, span: 2, text: 'א ב'),
        ]).keys,
        [2],
        reason: 'a two-word reading follows the second of them',
      );
    });

    test('a reading that is never read anchors before its word', () {
      final anchors = ketivAnchors(words.split(' '), const [
        KetivEntry(position: 2, span: 0, text: 'אם'),
      ]);
      expect(anchors[2]!.single.before, isTrue);
    });

    test('a standalone paseq does not shift the anchor', () {
      // The paseq is displayed but takes no lexical position, so the reading
      // still lands on the word the core counted.
      final anchors = ketivAnchors(
        'וְהֶעֱבִיר ׀ אוֹתָם בַּמַּלְבֵּן'.split(' '),
        const [ketiv],
      );
      expect(anchors.keys, [3], reason: 'token 3 is the third lexical word');
    });

    testWidgets('off shows nothing of the written form', (tester) async {
      await pump(tester, KetivDisplay.hidden);

      expect(find.textContaining('במלכן'), findsNothing);
      expect(find.text('בַּמַּלְבֵּן'), findsNothing);
    });

    testWidgets('superscript raises the written form off the baseline', (
      tester,
    ) async {
      await pump(tester, KetivDisplay.superscript);

      final ketivRect = tester.getRect(find.text('במלכן'));
      final verseRect = tester.getRect(find.byType(SelectableText));

      expect(
        ketivRect.height,
        lessThan(verseRect.height),
        reason: 'set smaller than the text it annotates',
      );
      // Raised, so it sits in the upper part of the line rather than on the
      // reading baseline near the bottom of it.
      expect(
        ketivRect.center.dy,
        lessThan(verseRect.center.dy),
        reason: 'a superscript rides above the middle of the line',
      );
      // Raised off the *baseline*, though — not pinned to the top of the line
      // box. `PlaceholderAlignment.top` passes every other assertion here while
      // looking wrong, so this is the one that tells them apart: it would put
      // the letters flush with the top of the line.
      expect(
        ketivRect.top,
        greaterThan(verseRect.top + 3),
        reason: 'a superscript is lifted off the baseline, not top-aligned',
      );
    });

    testWidgets('brackets keep the written form in the line of reading', (
      tester,
    ) async {
      await pump(tester, KetivDisplay.brackets);

      expect(
        find.byWidgetPredicate(
          (w) =>
              w is SelectableText &&
              (w.textSpan?.toPlainText() ?? '').contains('[במלכן]'),
        ),
        findsOne,
      );
    });

    testWidgets('the marker hides the written form until tapped', (
      tester,
    ) async {
      await pump(tester, KetivDisplay.marker);

      expect(find.text('במלכן'), findsNothing);
      await tester.tap(find.text('⊙'));
      await tester.pump();
      expect(find.text('[במלכן]'), findsOne);

      // Tapping again puts it away, so nothing is left stranded open.
      await tester.tap(find.text('[במלכן]'));
      await tester.pump();
      expect(find.text('[במלכן]'), findsNothing);
      expect(find.text('⊙'), findsOne);
    });

    testWidgets('a verse with no reading is left alone', (tester) async {
      await pump(tester, KetivDisplay.brackets, entry: entryWith(const []));

      expect(
        find.byWidgetPredicate(
          (w) =>
              w is SelectableText &&
              (w.textSpan?.toPlainText() ?? '').contains('['),
        ),
        findsNothing,
      );
    });
  });
}
