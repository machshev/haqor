import 'package:flutter/foundation.dart';

/// Where one of a talk's headings stood when it was last synced.
///
/// The Markdown may set headings out as the outline cannot (a section heading
/// before its summary, or out of verse order), so the talk's own order and
/// levels are kept, and with them the heading's place in the outline then:
/// one since moved in the outline moves in the talk as well.
@immutable
class StudyTalkHeading {
  const StudyTalkHeading({
    required this.id,
    required this.level,
    required this.index,
    this.parentId,
  });

  /// The group or section the heading stands for.
  final String id;

  /// 1 for `#`, to 6.
  final int level;

  /// Its container in the outline, and its place among the containers there.
  final String? parentId;
  final int index;

  Map<String, Object?> toJson() => {
    'id': id,
    'level': level,
    if (parentId != null) 'parent': parentId,
    'index': index,
  };

  static StudyTalkHeading? fromJson(Object? value) {
    if (value is! Map) return null;
    final id = value['id'];
    final level = value['level'];
    final index = value['index'];
    if (id is! String || level is! int || level < 1 || level > 6) return null;
    return StudyTalkHeading(
      id: id,
      level: level,
      index: index is int ? index : 0,
      parentId: value['parent'] is String ? value['parent'] as String : null,
    );
  }
}

/// What a study keeps of the Markdown talk written from it: all that the
/// outline itself has no place for. It goes with the study to every device;
/// where the file is, and what it held when last synced, is each device's
/// own (see `talk_file.dart`).
@immutable
class StudyTalk {
  const StudyTalk({
    this.text = '',
    this.headings = const [],
    this.omitted = const {},
  });

  /// The talk as last synced: its front matter, and how each paragraph was
  /// laid out, so that one not since changed is written back as it was.
  final String text;
  final List<StudyTalkHeading> headings;

  /// What is left out of the talk: ids of groups and sections, and keys of
  /// other items.
  final Set<String> omitted;

  Map<String, Object?> toJson() => {
    'text': text,
    'headings': [for (final heading in headings) heading.toJson()],
    if (omitted.isNotEmpty) 'omitted': omitted.toList(),
  };

  static StudyTalk? fromJson(Object? value) {
    if (value is! Map || value['text'] is! String) return null;
    final seen = <String>{};
    return StudyTalk(
      text: value['text'] as String,
      headings: [
        if (value['headings'] case final List headings)
          for (final heading in headings.map(StudyTalkHeading.fromJson))
            if (heading != null && seen.add(heading.id)) heading,
      ],
      omitted: {
        if (value['omitted'] case final List omitted)
          ...omitted.whereType<String>(),
      },
    );
  }
}
