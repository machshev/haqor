import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/commentary.dart';
import 'package:haqor/src/study_workspace.dart';

final _time = DateTime.fromMillisecondsSinceEpoch(1);

void main() {
  builtinCommentaryTests();
  group('ElementRef', () {
    test('every kind survives JSON, keyed the same however it was made', () {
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
          record: 'k42@Gen.1.1',
          name: 'Noah',
          description: 'son of Lamech',
        ),
        ElementRef.prophecy(
          title: 'The seed of the woman will bruise the serpent’s head',
          passage: const StudyPassage(bookIndex: 0, chapter: 3, verse: 15),
        ),
        ElementRef.find(findKey: 'tel-dan-stele', name: 'Tel Dan Stele'),
        ElementRef.doctrine(
          entry: 'kpr',
          root: 'כפר',
          topic: 'Covering of sin',
        ),
        ElementRef.cognate(
          entry: 'hyh',
          root: 'היה',
          language: 'Syriac',
          word: 'הַוְתָא',
        ),
        ElementRef.link(
          (bookIndex: 39, chapter: 1, verse: 23),
          (bookIndex: 11, chapter: 7, verse: 14),
        ),
        ElementRef.reference(page: 'concept', card: 'dagesh', label: 'Dagesh'),
        ElementRef.idiom(expression: 'one’s nose burns', detail: 'was angry'),
      ];
      for (final ref in refs) {
        final again = ElementRef.fromJson(jsonDecode(jsonEncode(ref.toJson())));
        expect(again, ref, reason: ref.key);
        expect(again!.label, ref.label);
      }
      // A link is the same whichever end it was made from.
      expect(
        ElementRef.link(
          (bookIndex: 11, chapter: 7, verse: 14),
          (bookIndex: 39, chapter: 1, verse: 23),
        ).key,
        refs[8].key,
      );
      expect(refs[8].label, 'Isaiah 7:14 ↔ Matthew 1:23');
      expect(refs[4].id, 'the-seed-of-the-woman-will-bruise-the-serpents-head');
      // An idiom is known by its expression as the core keys it (idiom_key).
      expect(refs.last.id, 'ones-nose-burns');
      expect(
        ElementRef.idiom(expression: 'Who will give?').id,
        ElementRef.idiom(expression: 'who will give').id,
      );
      // A root and one of its forms are different elements.
      expect(refs[1].key, isNot(refs[2].key));
    });

    test('fromKey rebuilds what an element needs from its kind and id', () {
      final made = [
        ElementRef.passage(
          const StudyPassage(bookIndex: 0, chapter: 2, verse: 15),
        ),
        ElementRef.passage(
          const StudyPassage(
            bookIndex: 0,
            chapter: 1,
            verse: 1,
            wholeChapter: true,
          ),
        ),
        ElementRef.passage(
          const StudyPassage(
            bookIndex: 0,
            chapter: 2,
            verse: 4,
            endChapter: 3,
            endVerse: 24,
          ),
        ),
        ElementRef.passage(
          const StudyPassage(
            bookIndex: 0,
            chapter: 2,
            verse: 15,
            startWord: 1,
            endWord: 3,
          ),
        ),
        ElementRef.word(root: 'נוח', surface: 'וַיַּנִּחֵהוּ'),
        ElementRef.name(record: 'k42@Gen.1.1', name: 'Noah'),
        ElementRef.link(
          (bookIndex: 0, chapter: 2, verse: 15),
          (bookIndex: 0, chapter: 5, verse: 29),
        ),
        ElementRef.find(findKey: 'tel-dan-stele', name: 'Tel Dan Stele'),
        ElementRef.doctrine(entry: 'kpr', root: 'כפר', topic: 'Covering'),
      ];
      for (final ref in made) {
        final back = ElementRef.fromKey(
          ref.kind,
          ref.id,
          label: ref.label,
          detail: ref.detail,
        );
        expect(back, ref, reason: ref.key);
        expect(back!.passage?.locationKey, ref.passage?.locationKey);
        expect(back.linkVerses, ref.linkVerses);
        expect(back.word?.key, ref.word?.key);
        expect(back.nameRecord, ref.nameRecord);
        expect(back.lexiconRoot, ref.lexiconRoot);
      }
      expect(ElementRef.fromKey('passage', 'nonsense'), isNull);
      expect(ElementRef.fromKey('passage', '99:1:1'), isNull);
    });

    test('a kind this version does not know is kept as it was', () {
      final raw = {
        'kind': 'hymn',
        'id': 'psalm-23',
        'label': 'The Lord is my shepherd',
        'data': {'tune': 'Crimond'},
      };
      final ref = ElementRef.fromJson(raw)!;
      expect(ref.knownKind, isNull);
      expect(ref.toJson(), raw);
    });

    test('a word matches its root, or only its own form', () {
      final root = ElementRef.word(root: 'עבד', surface: 'לְעָבְדָהּ');
      final form = ElementRef.word(
        root: 'עבד',
        surface: 'לְעָבְדָהּ',
        wordKind: StudyWordKind.form,
      );
      bool on(ElementRef r, String surface) => r.isWord(
        root: 'עבד',
        surface: surface,
        language: StudyWordLanguage.hebrew,
      );
      expect(on(root, 'עֶבֶד'), isTrue);
      expect(on(form, 'עֶבֶד'), isFalse);
      expect(on(form, 'לְעָבְדָהּ'), isTrue);
    });
  });

  group('commentary on elements', () {
    final noah = ElementRef.name(record: 'k7@Gen.1.1', name: 'Noah');
    final nuach = ElementRef.word(root: 'נוח', surface: 'וַיַּנִּחֵהוּ');

    test('a note may be on no passage, and older versions skip it', () {
      final note = CommentaryNote(
        id: 'c',
        anchors: const [],
        refs: [noah],
        text: 'Rest',
        created: _time,
        updated: _time,
      );
      final json = jsonDecode(jsonEncode(note.toJson())) as Map;
      // Written so that a version reading only passages finds none.
      expect(json['anchors'], isEmpty);
      final again = CommentaryNote.fromJson('c', json)!;
      expect(again.refs, [noah]);
      expect(again.anchor, isNull);
      expect(again.onElement(noah), isTrue);
    });

    test('linking files a passage among the passages, the rest as refs', () {
      final note = CommentaryNote(
        id: 'c',
        anchors: const [StudyPassage(bookIndex: 0, chapter: 2, verse: 15)],
        text: 'Rest',
        created: _time,
        updated: _time,
      );
      final linked = note
          .linkedToElement(nuach)
          .linkedToElement(
            ElementRef.passage(
              const StudyPassage(bookIndex: 0, chapter: 8, verse: 4),
            ),
          );
      expect(linked.anchors.map((a) => a.locationKey), ['0:2:15', '0:8:4']);
      expect(linked.refs, [nuach]);
      expect(identical(linked.linkedToElement(nuach), linked), isTrue);
      expect(linked.elements.length, 3);
      // A passage given as a ref is not kept twice.
      final stored = linked.toJson()
        ..['refs'] = [
          ...(linked.toJson()['refs'] as List),
          ElementRef.passage(
            const StudyPassage(bookIndex: 0, chapter: 9, verse: 20),
          ).toJson(),
        ];
      expect(CommentaryNote.fromJson('c', stored)!.refs, [nuach]);
    });

    test('the store finds the notes on an element or a word', () {
      final store = CommentaryStore(
        sendRequest: (_) {},
        save: (_) {},
        delete: (_) {},
      );
      store.put(
        CommentaryNote(
          id: 'a',
          anchors: const [StudyPassage(bookIndex: 0, chapter: 2, verse: 15)],
          refs: [nuach, noah],
          text: 'Rest',
          created: _time,
          updated: _time,
        ),
      );
      store.put(
        CommentaryNote(
          id: 'b',
          anchors: const [],
          refs: [noah],
          text: 'Comfort',
          created: _time,
          updated: _time,
        ),
      );
      expect(store.notesOnElement(noah).map((n) => n.id), ['a', 'b']);
      expect(
        store
            .notesOnWord(
              root: 'נוח',
              surface: 'וַתָּנַח',
              language: StudyWordLanguage.hebrew,
            )
            .map((n) => n.id),
        ['a'],
      );
      // The note on a passage first, then the one on no passage.
      expect(store.notes.map((n) => n.id), ['a', 'b']);
    });
  });

  group('studies hold any element', () {
    test('each kind is filed as its own item, others as elements', () {
      var study = const StudyWorkspace(id: 's', name: 'Eden');
      final refs = [
        ElementRef.passage(
          const StudyPassage(bookIndex: 0, chapter: 2, verse: 15),
        ),
        ElementRef.word(root: 'נוח', surface: 'וַיַּנִּחֵהוּ'),
        ElementRef.name(record: 'k7@Gen.1.1', name: 'Noah', nameKind: 'person'),
        ElementRef.link(
          (bookIndex: 0, chapter: 2, verse: 15),
          (bookIndex: 0, chapter: 5, verse: 29),
        ),
        ElementRef.find(findKey: 'tel-dan-stele', name: 'Tel Dan Stele'),
        ElementRef.doctrine(entry: 'kpr', root: 'כפר', topic: 'Covering'),
      ];
      for (final ref in refs) {
        study = study.putElement(ref);
        expect(study.hasElement(ref), isTrue, reason: ref.key);
        // Again changes nothing.
        expect(identical(study.putElement(ref), study), isTrue);
      }
      expect(study.passages, hasLength(1));
      expect(study.words, hasLength(1));
      expect(study.names.single.name, 'Noah');
      expect(study.links, hasLength(1));
      expect(study.elements.map((e) => e.ref.kind), ['find', 'doctrine']);
      expect(study.itemsIn(null), hasLength(6));

      final again = StudyWorkspace.fromJson(
        jsonDecode(jsonEncode(study.toJson())),
      )!;
      expect(
        again.elements.map((e) => e.ref),
        study.elements.map((e) => e.ref),
      );
      for (final ref in refs) {
        expect(again.hasElement(ref), isTrue, reason: ref.key);
      }

      for (final ref in refs) {
        study = study.removeElement(ref);
        expect(study.hasElement(ref), isFalse, reason: ref.key);
      }
      expect(study.itemsIn(null), isEmpty);
    });

    test('an element moves between groups and goes with a deleted one', () {
      final find = ElementRef.find(findKey: 'k', name: 'Find');
      var study = const StudyWorkspace(
        id: 's',
        name: 'S',
        groups: [StudyGroup(id: 'g', name: 'Group')],
      ).putElement(find);
      final item = study.itemFor(find)!;
      study = study.moveItem(item, 'g');
      expect(study.elements.single.groupId, 'g');
      study = study.removeGroup(study.groups.single);
      expect(study.elements.single.groupId, isNull);
    });
  });

  group('events, journeys, sequences, notes and studies', () {
    test('a Bible timeline event is the same element as its parallel', () {
      const timeline = StudyTimeline(id: bibleTimelineId, title: 'Bible');
      final entry = StudyTimelineEntry(
        id: '412',
        title: 'Feeding of the five thousand',
        timelineId: bibleTimelineId,
        start: const TimelineTime(30),
        verses: const [StudyPassage(bookIndex: 39, chapter: 14, verse: 13)],
      );
      final fromTimeline = ElementRef.timelineEntry(timeline, entry);
      final fromParallels = ElementRef.event(
        title: 'Feeding of the five thousand',
      );
      expect(fromTimeline.key, fromParallels.key);
      expect(fromTimeline.passage?.locationKey, '39:14:13');
    });

    test('a study timeline entry is its own timeline\'s', () {
      const timeline = StudyTimeline(id: 't1', title: 'Feasts');
      final entry = StudyTimelineEntry(
        id: 'e1',
        title: 'Passover',
        timelineId: 't1',
        start: const TimelineTime(1),
      );
      final ref = ElementRef.timelineEntry(timeline, entry);
      expect(ref.id, 't1:e1');
      expect(ref.detail, 'Feasts');
    });

    test('journeys and sequences keep their ids through fromKey', () {
      final journey = ElementRef.journey(name: 'Paul’s first journey');
      expect(journey.id, elementSlug('Paul’s first journey'));
      final sequence = ElementRef.sequence(key: 'gospels', title: 'Gospels');
      for (final ref in [journey, sequence]) {
        expect(ElementRef.fromKey(ref.kind, ref.id, label: ref.label), ref);
      }
    });

    test('notes link to each other, and studies to studies', () {
      CommentaryNote note(String id) => CommentaryNote(
        id: id,
        anchors: const [StudyPassage(bookIndex: 0, chapter: 2, verse: 15)],
        text: id,
        created: _time,
        updated: _time,
      );
      final a = note(
        'a',
      ).linkedToElement(ElementRef.commentary('b', label: 'b'));
      expect(
        a.onElement(ElementRef.commentary('b', label: 'other label')),
        isTrue,
      );
      final again = CommentaryNote.fromJson(
        'a',
        jsonDecode(jsonEncode(a.toJson())),
      )!;
      expect(again.refs.single.knownKind, ElementKind.commentary);

      var study = const StudyWorkspace(id: 's1', name: 'Eden');
      study = study.putElement(ElementRef.study('s2', name: 'Flood'));
      expect(study.hasElement(ElementRef.study('s2', name: 'Flood')), isTrue);
      expect(study.elements.single.ref.label, 'Flood');
    });
  });
}

void builtinCommentaryTests() {
  test('Haqor\'s notes come with the reader\'s, and cannot be changed', () {
    final saved = <String>[];
    final store = CommentaryStore(
      sendRequest: (_) {},
      save: (request) => saved.add(request.id),
      delete: (request) => saved.add('-${request.id}'),
    );
    final json = jsonEncode({
      'anchors': [
        {'book': 0, 'chapter': 2, 'verse': 15},
      ],
      'text': 'Set down',
      'created': 1,
      'updated': 1,
    });
    store.receive(
      [CommentaryNoteEntry(id: 'c1', noteJson: json)],
      builtin: [CommentaryNoteEntry(id: 'gen-2-15', noteJson: json)],
    );
    final haqor = store.byId('haqor:gen-2-15')!;
    expect(haqor.builtin, isTrue);
    expect(store.byId('c1')!.builtin, isFalse);
    expect(store.notesOn(0, 2, 15).length, 2);
    // Neither saved nor deleted.
    store.put(haqor.copyWith(text: 'changed'));
    store.remove(haqor.id);
    expect(store.byId(haqor.id)!.text, 'Set down');
    expect(saved, isEmpty);
    // The reader's own note may link to it.
    store.put(
      store
          .byId('c1')!
          .linkedToElement(ElementRef.commentary(haqor.id, label: 'Set down')),
    );
    expect(saved, ['c1']);
  });
}
