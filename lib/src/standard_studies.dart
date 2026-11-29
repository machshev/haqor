import 'package:flutter/foundation.dart';

import 'commentary.dart' show builtinCommentaryPrefix;
import 'standard_heavens_timeline.dart';
import 'study_workspace.dart';

/// A study that comes with the app: an outline of Haqor's own commentary
/// notes with the passages, people, places, finds, prophecies and timeline
/// they turn on. It is read as it comes (see [viewOfStandardStudy]), or copied
/// to be a study of the reader's own, changed as any other; its notes stay
/// linked to Haqor's commentary, which a release corrects. Its timelines are
/// standard ones, which is how one read as it comes opens them.
@immutable
class StandardStudy {
  const StandardStudy({
    required this.id,
    required this.name,
    required this.description,
    required this.build,
  });

  final String id;
  final String name;

  /// What it is, as offered to add.
  final String description;

  /// The study as a reader's own, under the workspace id given.
  final StudyWorkspace Function(String id) build;
}

/// The studies a reader may add.
final standardStudies = [_edenAndTheHeavens];

/// Collects a study's items in order, each in the group it is added under.
class _Outline {
  final groups = <StudyGroup>[];
  final notes = <StudyNote>[];
  final passages = <StudyPassage>[];
  final names = <StudyName>[];
  final elements = <StudyElement>[];
  var _order = 0;
  String? _group;

  void group(String id, String name) {
    groups.add(StudyGroup(id: id, name: name, order: _order++));
    _group = id;
  }

  /// One of Haqor's commentary notes, linked: [summary] shows only where
  /// the note cannot be found.
  void note(String commentary, String summary) => notes.add(
    StudyNote(
      id: commentary,
      text: summary,
      groupId: _group,
      order: _order++,
      commentaryId: '$builtinCommentaryPrefix$commentary',
    ),
  );

  void passage(int book, int chapter, int verse, [int? endVerse]) =>
      passages.add(
        StudyPassage(
          bookIndex: book,
          chapter: chapter,
          verse: verse,
          endVerse: endVerse,
          groupId: _group,
          order: _order++,
        ),
      );

  void person(int id, String name) => names.add(
    StudyName(id: id, name: name, groupId: _group, order: _order++),
  );

  void place(int id, String name) => names.add(
    StudyName(
      id: id,
      name: name,
      kind: 'place',
      groupId: _group,
      order: _order++,
    ),
  );

  void element(ElementRef ref) =>
      elements.add(StudyElement(ref: ref, groupId: _group, order: _order++));

  void find(String key, String name) =>
      element(ElementRef.find(findKey: key, name: name));

  void event(String title) =>
      element(ElementRef.event(title: title, detail: 'Bible timeline'));
}

const _genesis = 0;
const _exodus = 1;
const _numbers = 3;
const _kings1 = 9;
const _isaiah = 11;
const _jeremiah = 12;
const _ezekiel = 13;
const _zechariah = 24;
const _corinthians1 = 45;
const _peter2 = 60;

final StandardStudy _edenAndTheHeavens = StandardStudy(
  id: 'eden-and-the-heavens',
  name: 'Eden, its river, and the three heavens and earths',
  description:
      'What Scripture says of Eden and its one river; the same pattern at '
      'Sinai and from the house in Zion; what the nations kept of it; and '
      'the three heavens and earths of 2 Peter 3, each with its mountain, '
      'its water and its lamb.',
  build: (id) {
    final o = _Outline();

    o.group('eden', 'Eden: one river in, four out');
    o.note(
      'eden-one-river-four-heads',
      'The garden is eastward in Eden; one river goes out of Eden to water '
          'it and parts only from there into four heads (Genesis 2:8, 10).',
    );
    o.passage(_genesis, 2, 8, 14);
    o.passage(_ezekiel, 28, 13, 14);
    o.place(3429, 'Eden');
    o.place(11030, 'Garden of Eden');
    o.place(3903, 'Pishon');
    o.place(3531, 'Gihon');
    o.place(4069, 'Tigris');
    o.place(3486, 'Euphrates');
    o.note(
      'bounds-of-eden',
      'No verse gives the bounds of Eden. It is larger than the garden, has '
          'an eastern edge at Nod, and a land called Eden traded with Tyre '
          '(Ezekiel 27:23).',
    );
    o.place(3859, 'Nod');
    o.place(3294, 'Beth-eden');
    o.place(4091, 'Tyre');
    o.person(1186, 'Hiram');
    o.find('kurkh-monolith', 'Kurkh Monolith of Shalmaneser III');

    o.group('pattern', 'The pattern: water from where Yahweh is');
    o.note(
      'river-from-the-house',
      'Eden\'s one river is given again wherever Yahweh dwells: from the '
          'house (Ezekiel 47), from Jerusalem (Zechariah 14:8), from the '
          'throne (Revelation 22:1).',
    );
    o.passage(_ezekiel, 47, 1, 12);
    o.passage(_zechariah, 14, 8);
    o.note(
      'camp-as-gardens-by-a-river',
      'The camp in its four quarters is "as gardens by the river\'s side" '
          '(Numbers 24:5-6).',
    );
    o.passage(_numbers, 24, 5, 6);
    o.note(
      'rock-in-horeb',
      'Sinai repeats Eden: the mountain of Elohim, the rock and its water, '
          'the camp below; and the rock that followed them was Christ '
          '(1 Corinthians 10:4).',
    );
    o.passage(_exodus, 17, 6);
    o.passage(_corinthians1, 10, 1, 4);
    o.place(4014, 'Sinai');
    o.place(3930, 'Rephidim');
    o.event('Water from the rock; Amalek at Rephidim');

    o.group('nations', 'What the nations kept of the mountain');
    o.note(
      'stairway-and-har-el',
      'Stepped towers are stairways; Scripture\'s own stepped mountain is '
          'the altar, the "mountain of El" (Ezekiel 43:15). The traditions '
          'agree on the shape and not the place.',
    );
    o.passage(_genesis, 11, 4, 5);
    o.passage(_genesis, 28, 12, 17);
    o.passage(_ezekiel, 43, 13, 15);
    o.find('etemenanki', 'Etemenanki');
    o.find('ziggurat-of-ur', 'Ziggurat of Ur');
    o.find('ekur-nippur', 'Ekur, the Mountain House of Nippur');
    o.find('pyramidion-amenemhat-iii', 'Pyramidion of Amenemhat III');
    o.find('zimri-lim-investiture', 'Investiture of Zimri-Lim');
    o.find('ugarit-baal-cycle', 'Baal Cycle tablets of Ugarit');
    o.find('meru-four-rivers', 'Mount Meru and its four rivers');
    o.find('kunlun-huainanzi', 'Huainanzi on Kunlun');

    o.group('source', 'Yahweh is the source');
    o.note(
      'yahweh-is-the-source',
      'The place has no value of itself: where Yahweh is there is water, '
          'and when he leaves nothing remains. In the house to come he '
          'dwells for ever (Ezekiel 43:7).',
    );
    o.passage(_jeremiah, 2, 13);
    o.passage(_ezekiel, 43, 1, 7);
    o.passage(_ezekiel, 48, 35);
    o.place(3998, 'Shiloh');
    o.place(3676, 'Jerusalem');
    o.place(3861, 'Olives Mount');
    o.event('The glory of Yahweh fills the tabernacle');
    o.event('The ark brought in; the glory of Yahweh fills the house');
    o.event('The glory of Yahweh departs from the house');

    o.group('heavens', 'Three heavens and earths');
    o.note(
      'three-heavens-and-earths',
      'Peter counts three (2 Peter 3:5-13). Read as orders of rulers and '
          'people they are Eden, Sinai and Zion, each with its mountain, '
          'its water and its lamb: the first ended by water, the second by '
          'fire, the third never.',
    );
    o.passage(_peter2, 3, 5, 13);
    o.passage(_isaiah, 1, 2);
    o.passage(_isaiah, 51, 16);
    o.person(2324, 'Peter');
    o.person(12, 'Abel');
    o.person(2199, 'Noah');
    o.person(1975, 'Melchizedek');
    o.person(2096, 'Moses');
    o.place(3206, 'Ararat');
    o.event('Cain and Abel bring offerings before Yahweh');
    o.event('Noah builds an altar; summer and winter shall not cease');
    o.event('The Passover and the exodus from Egypt');
    o.event('Jerusalem and the house burned by the Romans');
    o.element(
      ElementRef.prophecy(
        title: 'The end of all flesh: the world destroyed by water',
        passage: const StudyPassage(
          bookIndex: _genesis,
          chapter: 6,
          verse: 13,
          endVerse: 17,
        ),
      ),
    );
    o.element(
      ElementRef.prophecy(
        title:
            'New heavens and a new earth; the wolf and the lamb feed together',
        passage: const StudyPassage(
          bookIndex: _isaiah,
          chapter: 65,
          verse: 17,
          endVerse: 25,
        ),
      ),
    );
    o.find('josephus-war-temple', 'Josephus on the burning of the temple');
    o.find('arch-of-titus', 'Arch of Titus');
    o.find(
      'temple-mount-fallen-stones',
      'Stones thrown down from the Temple Mount',
    );

    o.group('wilderness', 'Between the lamb and the land');
    o.note(
      'stones-made-ready',
      'The present is the wilderness: the stones of the house are made '
          'ready away from the site (1 Kings 6:7; 1 Peter 2:5). Night and '
          'winter now; the day and the summer are near, and then end.',
    );
    o.passage(_kings1, 6, 7);
    o.passage(_corinthians1, 10, 11);
    o.passage(_genesis, 8, 22);
    o.passage(_zechariah, 14, 7);
    o.person(2765, 'Solomon');

    return StudyWorkspace(
      id: id,
      name: _edenAndTheHeavens.name,
      groups: o.groups,
      notes: o.notes,
      passages: o.passages,
      names: o.names,
      elements: o.elements,
    ).addStandardTimeline(
      heavensAndEarthsTimeline,
      id: '$id-heavens',
      parentId: 'heavens',
    );
  },
);

/// The id a standard study is shown under while it is read as it comes,
/// which no study of a reader's own has.
String standardStudyViewId(String id) => 'standard:$id';

/// [study] as it comes, to be read and not changed.
StudyWorkspace viewOfStandardStudy(StandardStudy study) =>
    study.build(standardStudyViewId(study.id));

/// The standard study [workspace] is a view of (see [viewOfStandardStudy]).
StandardStudy? standardStudyViewed(StudyWorkspace workspace) => standardStudies
    .where((s) => standardStudyViewId(s.id) == workspace.id)
    .firstOrNull;
