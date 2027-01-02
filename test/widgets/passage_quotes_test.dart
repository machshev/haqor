import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/passage_quotes.dart';
import 'package:haqor/src/study_workspace.dart';
import 'package:haqor/src/widgets/markdown_note.dart';

const _inline = 'He came as [“a **worm**”]{.verse}{Psa 22:6}, he says.';

void main() {
  test('an inline quotation reads plainly in a label', () {
    expect(
      markdownPlainText('$_inline [קדש]{lang=he dir=rtl} [a](http://b)'),
      'He came as “a worm” (Psa 22:6), he says. קדש a',
    );
    expect(
      markdownPlainText('[“x”]{.v} and [“y”]{.verse ref="Gen 1:1"}'),
      '“x” and “y” (Gen 1:1)',
    );
  });

  test('a passage is quoted either way', () {
    const passage = StudyPassage(
      bookIndex: 0,
      chapter: 1,
      verse: 4,
      endVerse: 5,
    );
    const words = 'The light\n\n**5** and the dark';
    expect(
      quotationMarkdown(passage, words, QuotationForm.paragraph),
      '> **Gen 1:4-5** The light\n>\n> **5** and the dark',
    );
    expect(
      quotationMarkdown(passage, words, QuotationForm.inline),
      '[“The light and the dark”]{.verse}{Gen 1:4-5}',
    );
  });

  test('a passage only named is a link, except where it is already marked', () {
    expect(
      linkReferences('As Lev 23:2 says, and Gen 1:14-15.'),
      'As [Lev 23:2](haqor:/Lev.23.2) says, '
      'and [Gen 1:14-15](haqor:/Gen.1.14-15).',
    );
    for (final left in [
      '`Lev 23:2`',
      '[Lev 23:2](haqor:/Lev.23.2)',
      '[âdayâ]{.verse}{Gen 1:5}',
      '```\nLev 23:2\n```',
      'at 7:30',
    ]) {
      expect(linkReferences(left), left);
    }
  });

  testWidgets('an inline quotation shows in red with its reference a link', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: MarkdownNote(_inline))),
    );
    final text = find.textContaining('He came as', findRichText: true);
    expect(text, findsOneWidget);
    final colours = <String, Color?>{};
    tester
        .widget<RichText>(
          find
              .descendant(
                of: text,
                matching: find.byType(RichText),
                matchRoot: true,
              )
              .first,
        )
        .text
        .visitChildren((span) {
          if (span is TextSpan && span.text != null) {
            colours[span.text!] = span.style?.color;
          }
          return true;
        });
    expect(colours['“a '], const Color(0xff9d1c1c));
    expect(colours['worm'], const Color(0xff9d1c1c));
    expect(colours['He came as '], isNot(const Color(0xff9d1c1c)));
    expect(colours.keys, contains('Psa 22:6'));
  });

  testWidgets('the editor quotes a passage in the sentence or on its own', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MarkdownNoteField(
            controller: controller,
            label: 'Note',
            fetchQuotation: (passage) async => 'Words of ${passage.reference}',
          ),
        ),
      ),
    );
    Future<void> quote(String reference, String form) async {
      await tester.ensureVisible(find.byTooltip('Quote a passage'));
      await tester.tap(find.byTooltip('Quote a passage'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('quote-reference')),
        reference,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(form));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Quote'));
      await tester.pumpAndSettle();
    }

    controller.value = const TextEditingValue(
      text: 'As  says.',
      selection: TextSelection.collapsed(offset: 3),
    );
    await quote('Gen 1:3', 'In the sentence');
    expect(controller.text, 'As [“Words of 1:3”]{.verse}{Gen 1:3} says.');
    controller.selection = TextSelection.collapsed(
      offset: controller.text.length,
    );
    await quote('Lev 23:2', 'Paragraph');
    expect(
      controller.text,
      'As [“Words of 1:3”]{.verse}{Gen 1:3} says.\n\n'
      '> **Lev 23:2** Words of 23:2\n\n',
    );
    await quote('Exod 12:2', 'Reference only');
    expect(controller.text, endsWith('\n\nExod 12:2'));
  });

  testWidgets('a bookmarked word is written into the sentence', (tester) async {
    final controller = TextEditingController(text: 'A  day');
    addTearDown(controller.dispose);
    Future<void> show(List<StudyWord>? words) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MarkdownNoteField(
            controller: controller,
            label: 'Note',
            words: words,
          ),
        ),
      ),
    );
    final button = find.byTooltip('Insert a bookmarked word');
    await show(null);
    expect(button, findsNothing);

    const word = StudyWord(
      root: 'קדש',
      surface: 'קֹ֖דֶשׁ',
      note: 'Set *apart*',
    );
    await show(const [
      word,
      StudyWord(
        root: 'λόγος',
        surface: 'λόγον',
        language: StudyWordLanguage.greek,
      ),
    ]);
    Future<void> insert(Finder choice) async {
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(choice);
      await tester.pumpAndSettle();
    }

    controller.selection = const TextSelection.collapsed(offset: 2);
    await insert(find.text('Set apart'));
    expect(controller.text, 'A [קֹדֶשׁ]{lang=he dir=rtl} day');
    controller.selection = TextSelection.collapsed(
      offset: controller.text.length,
    );
    await insert(find.byKey(ValueKey('insert-root-${word.key}')));
    expect(controller.text, endsWith(' day[קדש]{lang=he dir=rtl}'));
    await insert(find.text('λόγον'));
    expect(controller.text, endsWith('[λόγον]{lang=el}'));
    expect(markdownPlainText(controller.text), 'A קֹדֶשׁ dayקדשλόγον');

    await show(const []);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.textContaining('No words are bookmarked'), findsOneWidget);
  });
}
