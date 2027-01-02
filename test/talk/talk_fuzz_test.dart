import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/study_workspace.dart';
import 'package:haqor/src/talk/talk_markdown.dart';
import 'package:haqor/src/talk/talk_sync.dart';

/// A study of headings at their verses, groups, and every kind of bookmark.
StudyWorkspace _study() => const StudyWorkspace(
  id: 's',
  name: 'Appointed times',
  groups: [
    StudyGroup(id: 'g1', name: 'Opening'),
    StudyGroup(id: 'g2', name: 'Words', parentId: 's1'),
  ],
  sections: [
    StudySection(
      id: 's1',
      title: 'Leviticus 23',
      bookIndex: 2,
      chapter: 23,
      verse: 1,
      wholeChapter: true,
      order: 1,
    ),
    StudySection(
      id: 'h1',
      title: 'Sabbath',
      chapter: 23,
      verse: 3,
      note: 'The seventh day.',
      parentId: 's1',
    ),
    StudySection(
      id: 'h2',
      title: 'Passover',
      chapter: 23,
      verse: 5,
      parentId: 's1',
    ),
    StudySection(
      id: 'h3',
      title: 'Sabbath',
      chapter: 23,
      verse: 7,
      parentId: 'h2',
    ),
  ],
  passages: [
    StudyPassage(bookIndex: 2, chapter: 23, verse: 1, wholeChapter: true),
    StudyPassage(
      bookIndex: 0,
      chapter: 1,
      verse: 14,
      groupId: 'g2',
      note: 'For seasons.\n\nAnd for days.',
    ),
  ],
  links: [
    StudyLink(
      earlier: (bookIndex: 0, chapter: 2, verse: 2),
      later: (bookIndex: 2, chapter: 23, verse: 3),
      groupId: 'h1',
      order: 4,
    ),
  ],
  names: [
    StudyName(record: 'no7a@Gen.5.29', id: 9, name: 'Noah', groupId: 'g1'),
  ],
  timelines: [
    StudyTimeline(id: 't1', title: 'The week -- of days', parentId: 'h3'),
  ],
  words: [
    StudyWord(
      root: 'קרא',
      surface: 'מִקְרָאֵי',
      groupId: 'g2',
      note: 'Callings',
    ),
    StudyWord(root: 'שבת', surface: 'שַׁבָּת', groupId: 'h1'),
  ],
  notes: [
    StudyNote(id: 'n1', text: 'Good evening.\n\nWelcome.', groupId: 'g1'),
    StudyNote(
      id: 'n3',
      text: 'A comment\n\nwritten elsewhere --> here',
      commentaryId: 'c1',
      groupId: 'h1',
      order: 5,
    ),
    StudyNote(id: 'n2', text: '- one\n- two', groupId: 'h2'),
  ],
);

String _prose(Random r) {
  final words = [
    for (var i = 0; i < 1 + r.nextInt(30); i++)
      const [
        'the',
        '**feast**',
        'of',
        'Yahweh',
        '1.',
        '-',
        'מוֹעֵד',
        '`a  b`',
        '#',
        '>',
        r'x\',
        '|',
      ][r.nextInt(12)],
  ].join(' ');
  return switch (r.nextInt(8)) {
    0 => 'So:\n- $words\n- more',
    1 => '> **Lev 23:${1 + r.nextInt(9)}** $words',
    2 => '**Lev 23:${1 + r.nextInt(9)}** and $words',
    3 => 'Line\nbroken $words\n\nthen more',
    4 => '# Within $words',
    5 => '```\ncode\n\n# not a heading\n```',
    _ => 'And $words',
  };
}

StudyWorkspace _editApp(StudyWorkspace w, Random r, String id) {
  T? any<T>(List<T> list) => list.isEmpty ? null : list[r.nextInt(list.length)];
  final containers = <String?>[
    null,
    ...w.groups.map((g) => g.id),
    ...w.sections.map((s) => s.id),
  ];
  switch (r.nextInt(9)) {
    case 0 || 1:
      return w.putNote(
        StudyNote(id: id, text: _prose(r), groupId: any<String?>(containers)),
      );
    case 2:
      final note = any(w.notes);
      return note == null ? w : w.putNote(note.copyWith(text: _prose(r)));
    case 3:
      final note = any(w.notes);
      return note == null ? w : w.removeNote(note);
    case 4:
      return w.putGroup(
        StudyGroup(
          id: id,
          name: 'Group ${r.nextInt(4)}',
          parentId: any<String?>(containers),
        ),
      );
    case 5:
      final group = any(w.groups);
      return group == null ? w : w.removeGroup(group);
    case 6:
      final item = any(w.itemsIn(any<String?>(containers)));
      return item == null ? w : w.moveItem(item, any<String?>(containers));
    case 7:
      final section = any(w.sections);
      return section == null
          ? w
          : w.putSection(section.copyWith(title: 'Title ${r.nextInt(4)}'));
    default:
      final id = any<String?>(containers);
      return id == null ? w : setInTalk(w, id, r.nextBool());
  }
}

/// The outline as it reads, whatever its ids: each container's own items in
/// order and then those within it.
String _outline(StudyWorkspace w, [String? id, String indent = '']) {
  final lines = <String>[];
  final later = <String>[];
  for (final item in w.itemsIn(id)) {
    final value = item.value;
    switch (value) {
      case StudyGroup():
        later.add(
          '$indent# ${value.name}\n${_outline(w, value.id, '$indent  ')}',
        );
      case StudySection():
        later.add(
          '$indent# ${value.title} ${value.bookIndex} ${value.chapter} '
          '${value.verse} ${value.wholeChapter} ${value.endVerse} '
          '${value.showInReader} ${noteBlocks(value.note)}\n'
          '${_outline(w, value.id, '$indent  ')}',
        );
      case StudyTimeline():
        lines.add(
          '$indent~ ${value.title}: '
          '${w.timelineEntries.where((e) => e.timelineId == value.id).map(jsonEncode)}'
          '\n${_outline(w, value.id, '$indent  ')}',
        );
      case StudyNote(commentaryId: null):
        lines.add('$indent${noteBlocks(value.text)}');
      default:
        final json = (jsonDecode(jsonEncode(value)) as Map<String, Object?>)
          ..remove('group')
          ..remove('order')
          ..remove('note');
        if (value is StudyPassage && value.isQuoted) json.remove('id');
        if (value is StudyNote || value is StudyName) json.remove('id');
        final note = switch (value) {
          StudyPassage(:final note) ||
          StudyWord(:final note) ||
          StudyLink(:final note) ||
          StudyName(:final note) => noteBlocks(note),
          _ => null,
        };
        lines.add('$indent$json $note');
    }
  }
  return [...lines, ...later].join('\n');
}

/// Edits only words, or with [comments], anything at all.
String _editFile(String text, Random r, {required bool comments}) {
  final doc = TalkDocument.parse(text);
  final blocks = [...doc.blocks];
  int at() => r.nextInt(blocks.length + 1);
  int? one() {
    final may = [
      for (final (i, block) in blocks.indexed)
        if (comments || !block.startsWith('<!-- haqor')) i,
    ];
    return may.isEmpty ? null : may[r.nextInt(may.length)];
  }

  switch (r.nextInt(6)) {
    case 0:
      blocks.insert(at(), _prose(r));
    case 1:
      blocks.insert(at(), '${'#' * (1 + r.nextInt(4))} New ${r.nextInt(4)}');
    case 2:
      if (one() case final i?) blocks.removeAt(i);
    case 3:
      if (one() case final i?) {
        blocks.insert(at().clamp(0, blocks.length - 1), blocks.removeAt(i));
      }
    case 4:
      if (one() case final i?) blocks[i] = '${blocks[i]} changed';
    default:
      if (one() case final i?) blocks[i] = _prose(r);
  }
  return '${doc.front}\n\n${blocks.map(fileForm).join('\n\n')}\n';
}

void main() {
  test('a written outline is read back whole by someone else', () {
    for (var seed = 0; seed < 400; seed++) {
      final r = Random(seed);
      var next = 0;
      String id() => 'new${next++}';
      var w = planTalkSync(_study(), newId: id).finish().workspace;
      for (var i = r.nextInt(9); i > 0; i--) {
        w = _editApp(w, r, id());
      }
      // Headings written in notes become headings first.
      final sent = planTalkSync(w, newId: id).finish();
      final read = importTalk(sent.text, id: 'x', name: 'x', newId: id);
      final stored = decodeStudyWorkspaces(encodeStudyWorkspaces([read]));
      expect(
        _outline(stored.single),
        _outline(
          decodeStudyWorkspaces(encodeStudyWorkspaces([sent.workspace])).single,
        ),
        reason: 'seed $seed\n${sent.text}',
      );
      expect(stored.single.name, 'Appointed times');
      expect(
        planTalkSync(read, newId: id).finish().text,
        sent.text,
        reason: 'seed $seed',
      );
    }
  });

  test('any run of edits on both sides syncs, settles and keeps bookmarks', () {
    for (var seed = 0; seed < 300; seed++) {
      final r = Random(seed);
      var next = 0;
      String id() => 'new${next++}';
      var result = planTalkSync(_study(), newId: id).finish();
      for (var round = 0; round < 8; round++) {
        final base = result.text;
        var app = result.workspace;
        var file = base;
        for (var i = r.nextInt(4); i > 0; i--) {
          app = _editApp(app, r, id());
        }
        for (var i = r.nextInt(4); i > 0; i--) {
          file = _editFile(file, r, comments: seed.isOdd);
        }
        final reason = 'seed $seed round $round';
        final plan = planTalkSync(
          app,
          fileText: file,
          base: r.nextInt(6) == 0 ? null : base,
          newId: id,
        );
        for (final conflict in plan.conflicts) {
          conflict.choice = TalkChoice.values[r.nextInt(3)];
        }
        try {
          result = plan.finish();
        } catch (error, stack) {
          fail('$reason: $error\n$stack');
        }
        if (seed.isEven) {
          expect(result.workspace.words, hasLength(2), reason: reason);
        }
        final stored = decodeStudyWorkspaces(
          encodeStudyWorkspaces([result.workspace]),
        ).single;
        final again = planTalkSync(
          stored,
          fileText: result.text,
          base: result.text,
          newId: id,
        );
        expect(again.conflicts, isEmpty, reason: reason);
        final settled = again.finish();
        expect(settled.text, result.text, reason: reason);
        expect(settled.appChanged, isFalse, reason: reason);
        result = settled;
      }
    }
  });
}
