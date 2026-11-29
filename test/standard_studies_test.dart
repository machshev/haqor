import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/commentary.dart';
import 'package:haqor/src/standard_studies.dart';
import 'package:haqor/src/study_workspace.dart';
import 'package:haqor/src/widgets/commentary_view.dart'
    show commentaryNoteTitle;

void main() {
  test('every study that comes with the app builds whole and survives being '
      'saved', () {
    expect(standardStudies, isNotEmpty);
    for (final standard in standardStudies) {
      final study = standard.build('w');
      expect(study.id, 'w');
      expect(study.name, standard.name);
      expect(study.notes, isNotEmpty, reason: standard.id);

      // Every item sits in a group of the study.
      final groups = {for (final g in study.groups) g.id};
      expect(groups.length, study.groups.length, reason: 'group ids repeat');
      for (final id in [
        ...study.notes.map((n) => n.groupId),
        ...study.passages.map((p) => p.groupId),
        ...study.names.map((n) => n.groupId),
        ...study.elements.map((e) => e.groupId),
        ...study.timelines.map((t) => t.parentId),
      ]) {
        expect(groups, contains(id), reason: standard.id);
      }

      // Its notes are Haqor's commentary, each once, with a summary to
      // show where the note cannot be found.
      final notes = {for (final n in study.notes) n.id};
      expect(notes.length, study.notes.length, reason: 'note ids repeat');
      for (final note in study.notes) {
        expect(note.commentaryId, '$builtinCommentaryPrefix${note.id}');
        expect(note.text, isNotEmpty);
      }
      for (final passage in study.passages) {
        expect(passage.isValid, isTrue, reason: passage.locationKey);
      }
      expect(
        {for (final e in study.elements) e.key}.length,
        study.elements.length,
        reason: 'elements repeat',
      );
      expect(
        {for (final n in study.names) n.key}.length,
        study.names.length,
        reason: 'names repeat',
      );

      // Its timelines are the app's, linked, with their entries.
      for (final timeline in study.timelines) {
        expect(standardTimelineById(timeline.standardId), isNotNull);
        expect(study.viewOf(timeline.id), isNotEmpty);
      }

      final saved = StudyWorkspace.fromJson(
        jsonDecode(jsonEncode(study.toJson())),
      )!;
      expect(jsonEncode(saved.toJson()), jsonEncode(study.toJson()));
    }
  });

  test('a standard study\'s notes are notes Haqor\'s commentary has', () {
    final commentary = Directory('../haqor-core/data/commentary');
    if (!commentary.existsSync()) {
      markTestSkipped('haqor-core is not checked out beside the app');
      return;
    }
    for (final standard in standardStudies) {
      for (final note in standard.build('w').notes) {
        expect(
          File('${commentary.path}/${note.id}.json').existsSync(),
          isTrue,
          reason: '${standard.id}: ${note.id}',
        );
      }
    }
  });

  test('a standard study lists what its commentary is on only to say '
      'something of its own of it', () {
    final commentary = Directory('../haqor-core/data/commentary');
    if (!commentary.existsSync()) {
      markTestSkipped('haqor-core is not checked out beside the app');
      return;
    }
    for (final standard in standardStudies) {
      final study = standard.build('w');
      final notes = [
        for (final note in study.notes)
          CommentaryNote.fromJson(
            note.id,
            jsonDecode(
              File('${commentary.path}/${note.id}.json').readAsStringSync(),
            ),
          )!,
      ];
      final refs = {
        for (final n in notes)
          for (final r in n.refs) r.key,
      };
      // Each of its notes has a heading for the outline to show.
      for (final note in notes) {
        expect(note.text, startsWith('**'), reason: note.id);
        expect(commentaryNoteTitle(note), isNotEmpty, reason: note.id);
      }
      for (final passage in study.passages.where((p) => p.note.isEmpty)) {
        final linked = notes.any(
          (n) => n.anchors.any(
            (a) =>
                passage.containsVerse(a.bookIndex, a.chapter, a.verse) ||
                a.containsVerse(
                  passage.bookIndex,
                  passage.chapter,
                  passage.verse,
                ),
          ),
        );
        expect(linked, isFalse, reason: passage.locationKey);
      }
      for (final name in study.names.where((n) => n.note.isEmpty)) {
        expect(
          refs,
          isNot(contains(ElementRef.studyName(name).key)),
          reason: name.name,
        );
      }
      for (final element in study.elements.where((e) => e.note.isEmpty)) {
        expect(refs, isNot(contains(element.ref.key)), reason: element.key);
      }
    }
  });

  test('the heavens and the earths timeline runs in order, each entry with '
      'its verses', () {
    final view = StudyWorkspace.viewOfStandard(
      standardTimelineById('heavens-and-earths')!,
    );
    expect(view.timeline.isCalendar, isTrue);
    expect({for (final e in view.entries) e.id}.length, view.entries.length);
    for (final entry in view.entries) {
      expect(entry.isValid, isTrue, reason: entry.id);
      expect(entry.verses, isNotEmpty, reason: entry.id);
      expect(entry.note, isNotEmpty, reason: entry.id);
      expect(view.timeline.colorOf(entry), isNotNull, reason: entry.id);
    }
    ({double from, double to}) span(String id) {
      final e = view.entries.firstWhere((e) => e.id.endsWith(id));
      return (from: e.start.value, to: e.end!.value);
    }

    // The flood and AD 70 bound the worlds; the wilderness begins at the
    // lamb, forty years before the fire.
    expect(span('world-that-was').to, span('heavens-now').from);
    expect(span('heavens-now').to, 70);
    expect(span('sinai-order').to, 70);
    expect(span('wilderness-now').from, 30);
  });
}
