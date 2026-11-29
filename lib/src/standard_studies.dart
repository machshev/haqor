import 'package:flutter/foundation.dart';

import 'commentary.dart' show builtinCommentaryPrefix;
import 'standard_heavens_timeline.dart';
import 'study_workspace.dart';

/// A study that comes with the app: an outline of Haqor's own commentary
/// notes, in the order of one argument, with the timeline they turn on. The
/// passages, people, places and finds a note is on are linked in the note,
/// so the study lists one itself only to say something of its own of it. It is read as it comes (see [viewOfStandardStudy]), or copied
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
}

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
    o.note(
      'bounds-of-eden',
      'No verse gives the bounds of Eden. It is larger than the garden, has '
          'an eastern edge at Nod, and a land called Eden traded with Tyre '
          '(Ezekiel 27:23).',
    );

    o.group('pattern', 'The pattern: water from where Yahweh is');
    o.note(
      'river-from-the-house',
      'Eden\'s one river is given again wherever Yahweh dwells: from the '
          'house (Ezekiel 47), from Jerusalem (Zechariah 14:8), from the '
          'throne (Revelation 22:1).',
    );
    o.note(
      'camp-as-gardens-by-a-river',
      'The camp in its four quarters is "as gardens by the river\'s side" '
          '(Numbers 24:5-6).',
    );
    o.note(
      'rock-in-horeb',
      'Sinai repeats Eden: the mountain of Elohim, the rock and its water, '
          'the camp below; and the rock that followed them was Christ '
          '(1 Corinthians 10:4).',
    );

    o.group('nations', 'What the nations kept of the mountain');
    o.note(
      'stairway-and-har-el',
      'Stepped towers are stairways; Scripture\'s own stepped mountain is '
          'the altar, the "mountain of El" (Ezekiel 43:15). The traditions '
          'agree on the shape and not the place.',
    );

    o.group('source', 'Yahweh is the source');
    o.note(
      'yahweh-is-the-source',
      'The place has no value of itself: where Yahweh is there is water, '
          'and when he leaves nothing remains. In the house to come he '
          'dwells for ever (Ezekiel 43:7).',
    );

    o.group('heavens', 'Three heavens and earths');
    o.note(
      'three-heavens-and-earths',
      'Peter counts three (2 Peter 3:5-13). Read as orders of rulers and '
          'people they are Eden, Sinai and Zion, each with its mountain, '
          'its water and its lamb: the first ended by water, the second by '
          'fire, the third never.',
    );

    o.group('wilderness', 'Between the lamb and the land');
    o.note(
      'stones-made-ready',
      'The present is the wilderness: the stones of the house are made '
          'ready away from the site (1 Kings 6:7; 1 Peter 2:5). Night and '
          'winter now; the day and the summer are near, and then end.',
    );

    return StudyWorkspace(
      id: id,
      name: _edenAndTheHeavens.name,
      groups: o.groups,
      notes: o.notes,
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
