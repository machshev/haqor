import 'package:flutter_test/flutter_test.dart';

import 'package:haqor/src/commentary_links.dart';
import 'package:haqor/src/element_link.dart';
import 'package:haqor/src/element_share.dart';
import 'package:haqor/src/study_workspace.dart';

void main() {
  test('a word linked by its id alone is looked up as the link shows it', () {
    final root = elementFromHref(
      'haqor:/word/hebrew%3Aroot%3A%D7%A9%D7%9E%D7%A8?l=%D7%A9%D7%9E%D7%A8',
    )!;
    // The bare root, which is no word of the text.
    expect(root.word!.surface, 'שמר');
    final shown = root.withLinkedSurface('וּלְשָׁמְרָהּ');
    expect(shown.key, root.key);
    expect(shown.word!.surface, 'וּלְשָׁמְרָהּ');
    expect(shown.word!.root, 'שמר');
    expect(shown.word!.kind, StudyWordKind.root);
    // English words, the root itself, or a word known already stay as is.
    expect(identical(root.withLinkedSurface('keep'), root), isTrue);
    expect(identical(root.withLinkedSurface('שמר'), root), isTrue);
    final full = ElementRef.word(root: 'נוח', surface: 'וַיַּנִּחֵהוּ');
    expect(identical(full.withLinkedSurface('נֹחַ'), full), isTrue);
    // A form's id keeps its pointing, and is looked up by it.
    final form = elementFromHref(
      'haqor:/word/${Uri.encodeComponent('hebrew:form:${studyFormKey('גַּן')}')}',
    )!;
    expect(form.word!.kind, StudyWordKind.form);
    expect(identical(form.withLinkedSurface('גַּנּוֹ'), form), isTrue);
  });

  group('element links', () {
    test('every shareable kind comes back from its link with the same key', () {
      const passage = StudyPassage(bookIndex: 0, chapter: 2, verse: 15);
      final refs = [
        ElementRef.passage(passage),
        ElementRef.word(root: 'נוח', surface: 'וַיַּנִּחֵהוּ'),
        ElementRef.word(
          root: 'נוח',
          surface: 'וַיַּנִּחֵהוּ',
          wordKind: StudyWordKind.form,
        ),
        ElementRef.name(
          record: 'k1234@Gen.1.1',
          name: 'Shiphrah',
          description: 'a midwife',
        ),
        ElementRef.prophecy(title: 'The seed of the woman', passage: passage),
        ElementRef.prophecy(title: '', passage: passage),
        ElementRef.find(findKey: 'tel-dan-stele', name: 'Tel Dan stele'),
        ElementRef.doctrine(entry: 'alah', root: 'עלה', topic: 'Going up'),
        ElementRef.cognate(
          entry: 'alah',
          root: 'עלה',
          language: 'Arabic',
          word: 'علا',
          gloss: 'be high',
        ),
        ElementRef.link(
          (bookIndex: 22, chapter: 7, verse: 14),
          (bookIndex: 39, chapter: 1, verse: 23),
        ),
        ElementRef.reference(page: 'concept', card: 'dagesh', label: 'Dagesh'),
        ElementRef.idiom(expression: 'one’s nose burns', detail: 'was angry'),
      ];
      for (final ref in refs) {
        final link = elementLink(ref);
        expect(link.host, 'machshev.github.io', reason: ref.key);
        expect(link.path, '/haqor/', reason: ref.key);
        // Through the text a message carries, and back.
        final back = elementFromLink(Uri.parse(link.toString()));
        expect(back?.key, ref.key, reason: '$link');
        expect(back?.label, ref.label, reason: '$link');
      }
    });

    test('passages read as references', () {
      String path(StudyPassage p) => elementFragment(ElementRef.passage(p));
      expect(
        path(const StudyPassage(bookIndex: 0, chapter: 1, verse: 1)),
        '/Gen.1.1',
      );
      expect(
        path(
          const StudyPassage(bookIndex: 0, chapter: 1, verse: 1, endVerse: 3),
        ),
        '/Gen.1.1-3',
      );
      expect(
        path(
          const StudyPassage(
            bookIndex: 0,
            chapter: 1,
            verse: 31,
            endChapter: 2,
            endVerse: 3,
          ),
        ),
        '/Gen.1.31-2.3',
      );
      expect(
        path(
          const StudyPassage(
            bookIndex: 26,
            chapter: 23,
            verse: 1,
            wholeChapter: true,
          ),
        ),
        '/Ps.23',
      );
      expect(
        path(
          const StudyPassage(
            bookIndex: 0,
            chapter: 1,
            verse: 3,
            startWord: 1,
            endWord: 3,
          ),
        ),
        '/Gen.1.3@1-3',
      );
      expect(
        path(const StudyPassage(bookIndex: 61, chapter: 1, verse: 1)),
        '/1John.1.1',
      );
    });

    test('every book has a link name of its own that reads back', () {
      final names = <String>{};
      for (var b = 0; b < 66; b++) {
        final p = StudyPassage(bookIndex: b, chapter: 1, verse: 1);
        final fragment = elementFragment(ElementRef.passage(p));
        expect(names.add(fragment), isTrue, reason: fragment);
        expect(fragment, isNot(contains('%')), reason: fragment);
        expect(elementFromFragment(fragment)?.passage?.bookIndex, b);
      }
    });

    test('a typed reference opens, whatever its case', () {
      final ref = elementFromLink(
        Uri.parse('https://machshev.github.io/haqor/#/isa.53.4-6'),
      );
      expect(ref?.passage?.bookIndex, 11);
      expect(ref?.passage?.verse, 4);
      expect(ref?.passage?.lastVerse, 6);
    });

    test('other links, and bad references, open nothing', () {
      for (final link in [
        'https://machshev.github.io/haqor/',
        'https://machshev.github.io/haqor/#/',
        'https://machshev.github.io/other/#/Gen.1.1',
        'https://example.org/haqor/#/Gen.1.1',
        'haqor://join?user=a',
        'https://machshev.github.io/haqor/#/Xyz.1.1',
        'https://machshev.github.io/haqor/#/Gen.51.1',
        'https://machshev.github.io/haqor/#/Gen.1.5-3',
        'https://machshev.github.io/haqor/#/name/not-a-number',
        'https://machshev.github.io/haqor/#/a/b/c',
      ]) {
        expect(elementFromLink(Uri.parse(link)), isNull, reason: link);
      }
    });

    test('the web app path without its slash still matches', () {
      expect(
        elementFromLink(Uri.parse('https://machshev.github.io/haqor#/Gen.1.1')),
        isNotNull,
      );
    });

    test('notes and studies of this device are not shared', () {
      expect(
        isShareable(ElementRef.commentary('n1', label: 'A note')),
        isFalse,
      );
      expect(isShareable(ElementRef.find(findKey: 'x', name: 'X')), isTrue);
    });
  });

  group('share text', () {
    test('a passage lists its verses, source then English, then its link', () {
      final ref = ElementRef.passage(
        const StudyPassage(bookIndex: 0, chapter: 1, verse: 1, endVerse: 2),
      );
      final text = shareText(
        ref,
        verses: const [
          (
            chapter: 1,
            verse: 1,
            source: 'בְּרֵאשִׁית',
            english: 'In the beginning',
          ),
          (chapter: 1, verse: 2, source: 'וְהָאָרֶץ', english: 'And the earth'),
        ],
        link: elementLink(ref),
      );
      expect(
        text,
        'Genesis 1:1–2\n'
        '\n'
        '1 בְּרֵאשִׁית\n'
        '2 וְהָאָרֶץ\n'
        '\n'
        '1 In the beginning\n'
        '2 And the earth\n'
        '\n'
        'https://machshev.github.io/haqor/#/Gen.1.1-2',
      );
    });

    test('one verse carries no number; verses across chapters carry both', () {
      final one = shareText(
        ElementRef.passage(
          const StudyPassage(bookIndex: 0, chapter: 1, verse: 1),
        ),
        verses: const [(chapter: 1, verse: 1, source: 'א', english: 'A')],
      );
      expect(one, 'Genesis 1:1\n\nא\n\nA');
      final across = shareText(
        ElementRef.passage(
          const StudyPassage(
            bookIndex: 0,
            chapter: 1,
            verse: 31,
            endChapter: 2,
            endVerse: 1,
          ),
        ),
        verses: const [
          (chapter: 1, verse: 31, source: '', english: 'X'),
          (chapter: 2, verse: 1, source: '', english: 'Y'),
        ],
      );
      expect(across, endsWith('1:31 X\n2:1 Y'));
    });

    test('the verses of a passage, capped', () {
      expect(
        passageVerses(
          const StudyPassage(
            bookIndex: 0,
            chapter: 1,
            verse: 30,
            endChapter: 2,
            endVerse: 2,
          ),
        ),
        [(1, 30), (1, 31), (2, 1), (2, 2)],
      );
      expect(
        passageVerses(
          const StudyPassage(
            bookIndex: 26,
            chapter: 119,
            verse: 1,
            wholeChapter: true,
          ),
        ),
        hasLength(kShareMaxVerses),
      );
    });
  });
}
