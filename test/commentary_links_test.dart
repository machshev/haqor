import 'package:flutter_test/flutter_test.dart';

import 'package:haqor/src/commentary_links.dart';
import 'package:haqor/src/study_workspace.dart';

/// What [markdown] links, as (text, element key) in order.
List<(String, String)> _links(String markdown) => [
  for (final m in RegExp(r'\[([^\]]*)\]\(([^)]*)\)').allMatches(markdown))
    (m[1]!, elementFromHref(m[2])?.key ?? 'not an element: ${m[2]}'),
];

void main() {
  test('prose references are linked, a bare one in the book last named', () {
    final linked = linkProseReferences(
      '3:16 has no book before it. Clothed (Ezk 16:8–13); she trusted (16:15–18). Priests (Exo 28:39; '
      '39:27–28), and [Rev 19:8](haqor:/Rev.19.8) stays. '
      'Jhn 3:16, Sng 5:15, 1Sa 2:1.',
    );
    expect(_links(linked), [
      ('Ezk 16:8–13', 'passage:13:16:8-16:13'),
      ('16:15–18', 'passage:13:16:15-16:18'),
      ('Exo 28:39', 'passage:1:28:39'),
      ('39:27–28', 'passage:1:39:27-39:28'),
      ('Rev 19:8', 'passage:65:19:8'),
      ('Jhn 3:16', 'passage:42:3:16'),
      ('Sng 5:15', 'passage:29:5:15'),
      ('1Sa 2:1', 'passage:7:2:1'),
    ]);
  });

  test('references are read with a book or, alone, in the note\'s book', () {
    final found = textReferences(
      'Compare Song 4:12, Exo 16:33, Num 3:7–8 and Matthew 4:5, 8; in 2:15 '
      'and 3:23. Not 10:30pm, nor Gen 51:1, nor 2:99.',
      contextBook: 0,
    );
    String at(TextReference r) =>
        '${r.passage.bookIndex} ${r.passage.chapter}:${r.passage.verse}'
        '${r.passage.lastVerse == r.passage.verse ? '' : '-${r.passage.lastVerse}'}';
    expect(found.map(at), [
      '29 4:12',
      '1 16:33',
      '3 3:7-8',
      '39 4:5',
      '39 4:8',
      '0 2:15',
      '0 3:23',
    ]);
    // Without a book of its own a chapter and verse alone are not read.
    expect(textReferences('in 2:15'), isEmpty);
  });

  test('only what the writer linked counts as linked', () {
    final adam = ElementRef.name(record: 'k77@Gen.1.1', name: 'Adam');
    final river = ElementRef.passage(
      const StudyPassage(bookIndex: 0, chapter: 2, verse: 10),
    );
    final links = noteLinks(
      'The [first man](${elementHref(adam)}), Adam, by the river '
      '(${elementLinkMarkdown(river, reference: '2:10')}); not 3:23, nor '
      '[a site](https://example.com).',
    );
    expect(links.linked, {adam.key, river.key});
    expect(links.passages.single.verse, 10);
  });

  test('a link is the reference alone, or after its text in brackets', () {
    final river = ElementRef.passage(
      const StudyPassage(bookIndex: 0, chapter: 2, verse: 10),
    );
    expect(
      elementLinkMarkdown(river, reference: 'Gen 2:10'),
      '[Gen 2:10](haqor:/Gen.2.10)',
    );
    expect(
      elementLinkMarkdown(river, reference: 'Gen 2:10', text: ' the river '),
      'the river ([Gen 2:10](haqor:/Gen.2.10))',
    );
    expect(_links(elementLinkMarkdown(river, reference: '2:10')), [
      ('2:10', river.key),
    ]);
  });

  test('a passage anchor counts as linked when a linked passage covers it', () {
    const anchor = StudyPassage(bookIndex: 3, chapter: 3, verse: 8);
    final linked = noteLinks(
      elementLinkMarkdown(
        ElementRef.passage(
          const StudyPassage(bookIndex: 3, chapter: 3, verse: 7, endVerse: 8),
        ),
        reference: 'Num 3:7–8',
      ),
    ).passages;
    expect(anchorLinked(anchor, linked), isTrue);
    expect(
      anchorLinked(
        const StudyPassage(bookIndex: 3, chapter: 3, verse: 9),
        linked,
      ),
      isFalse,
    );
  });

  test('an element href survives labels with parentheses', () {
    final element = ElementRef.name(
      record: 'k5@Gen.1.1',
      name: 'Bethlehem (Judah)',
    );
    final href = elementHref(element);
    expect(href, isNot(contains('(')));
    expect(elementFromHref(href)?.label, 'Bethlehem (Judah)');
  });
}
