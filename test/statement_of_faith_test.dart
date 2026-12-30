import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/basis_references.dart';
import 'package:haqor/src/commentary_links.dart';
import 'package:haqor/src/element_link.dart';
import 'package:haqor/src/element_ref.dart';
import 'package:haqor/src/reference_page.dart';
import 'package:haqor/src/statement_of_faith.dart';
import 'package:haqor/src/statement_of_faith_page.dart';
import 'package:haqor/src/verse_counts.dart';

void main() {
  test('the statement is whole', () {
    // The foundation and thirty clauses.
    expect(faithClauses, hasLength(31));
    expect(faithClauses.last.number, 'XXX');
    expect(rejectedDoctrines, hasLength(35));
    expect(commandmentsOfChrist, hasLength(53));
  });

  test('every reference is a link to a passage that exists', () {
    for (final refs in [
      for (final c in faithClauses) c.references,
      for (final c in commandmentsOfChrist) c.references,
    ]) {
      // Nothing but the joins between references is left unlinked.
      var rest = refs;
      for (final ref in faithReferences(refs).reversed) {
        rest = rest.replaceRange(ref.start, ref.end, '');
        final p = ref.passage;
        final last = verseCount(p.bookIndex, p.chapter);
        expect(last, isNotNull, reason: refs);
        expect(p.verse, lessThanOrEqualTo(last!), reason: refs);
        final end = p.endVerse;
        if (end != null) {
          final endLast = verseCount(p.bookIndex, p.endChapter ?? p.chapter);
          expect(end, lessThanOrEqualTo(endLast!), reason: refs);
        }
      }
      expect(rest.replaceAll(RegExp('[;, ]'), ''), '', reason: refs);
      final hrefs = [
        for (final m in RegExp(
          r'\]\((haqor:[^)]*)\)',
        ).allMatches(linkedFaithReferences(refs)))
          m[1],
      ];
      expect(hrefs, hasLength(faithReferences(refs).length));
      for (final href in hrefs) {
        expect(elementFromHref(href)?.passage, isNotNull, reason: href);
      }
    }
  });

  test('links follow the Hebrew numbering, and read as printed', () {
    String linked(String refs) => linkedFaithReferences(refs);
    expect(linked('Psalm 51:5'), '[Psalm 51:5](haqor:/Ps.51.7)');
    expect(linked('Malachi 4:1'), '[Malachi 4:1](haqor:/Mal.3.19)');
    expect(linked('Joel 3:17'), '[Joel 3:17](haqor:/Joel.4.17)');
    final psalm = faithReferences('Psalm 89:34–37').single.passage;
    expect((psalm.verse, psalm.endVerse), (35, 38));
    // Each entry is of a verse the statement cites.
    final cited = {
      for (final c in faithClauses)
        for (final r in basisReferences(c.references))
          (r.passage.bookIndex, r.passage.chapter, r.passage.verse),
    };
    expect(cited, containsAll(hebrewNumbering.keys));
  });

  testWidgets('opens from the shelf and reads to its end on a phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: ReferencePage()));
    final entry = find.text(StatementOfFaithPage.label);
    await tester.scrollUntilVisible(
      entry,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.byType(StatementOfFaithPage), findsOneWidget);
    for (final heading in [
      'Doctrines to be rejected',
      'The commandments of Christ',
      'Sources',
    ]) {
      await tester.scrollUntilVisible(
        find.text(heading),
        400,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 200,
      );
    }
    expect(tester.takeException(), isNull);
  });

  test('a shared link names the page', () {
    final element = ElementRef.reference(
      page: StatementOfFaithPage.page,
      label: StatementOfFaithPage.label,
    );
    expect(
      elementFromLink(elementLink(element))?.data['page'],
      StatementOfFaithPage.page,
    );
  });
}
