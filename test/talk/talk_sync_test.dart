import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/study_workspace.dart';
import 'package:haqor/src/talk/talk_markdown.dart';
import 'package:haqor/src/talk/talk_sync.dart';

const _front = '---\ntitle: The feasts\nreading: Lev 23\ncolumns: 2\n---';

/// An outline of a chapter, as one is made in the reader.
const _outline = StudyWorkspace(
  id: 's',
  name: 'Feasts: an outline',
  sections: [
    StudySection(
      id: 'chapter',
      title: 'Leviticus 23',
      bookIndex: 2,
      chapter: 23,
      verse: 1,
      wholeChapter: true,
      order: 1,
    ),
    StudySection(
      id: 'sabbath',
      title: 'Sabbath',
      chapter: 23,
      verse: 3,
      note: 'The seventh day.',
      parentId: 'chapter',
    ),
    StudySection(
      id: 'passover',
      title: 'Passover',
      chapter: 23,
      verse: 5,
      parentId: 'chapter',
    ),
  ],
  passages: [
    StudyPassage(bookIndex: 2, chapter: 23, verse: 1, wholeChapter: true),
    StudyPassage(
      bookIndex: 0,
      chapter: 2,
      verse: 2,
      endVerse: 3,
      groupId: 'sabbath',
      note: 'He rested',
    ),
  ],
  words: [
    StudyWord(root: 'שבת', surface: 'שַׁבָּת', groupId: 'sabbath', order: 1),
    StudyWord(
      root: 'פסח',
      surface: 'פֶּסַח',
      groupId: 'passover',
      note: 'To pass over',
    ),
  ],
);

TalkResult _sync(TalkResult last, {StudyWorkspace? app, String? file}) {
  final plan = planTalkSync(
    app ?? last.workspace,
    fileText: file ?? last.text,
    base: last.text,
  );
  expect(plan.conflicts, isEmpty);
  return plan.finish();
}

void main() {
  final exported = planTalkSync(_outline).finish();

  test('an outline is written out as a talk', () {
    expect(exported.text, '''
---
title: "Feasts: an outline"
lang: en-GB
reading: Lev 23
toc: true
toc-depth: 2
toc-title: Contents
---

<!-- haqor passage {"book":2,"chapter":23,"verse":1,"wholeChapter":true} -->

# Leviticus 23 {passage="Lev 23"}

## Sabbath {verse="Lev 23:3"}

The seventh day.

**Gen 2:2-3** He rested

<!-- haqor word {"root":"שבת","surface":"שַׁבָּת"} -->

## Passover {verse="Lev 23:5"}

<!-- haqor word {"root":"פסח","surface":"פֶּסַח"} -->

[פֶּסַח]{lang=he dir=rtl} To pass over
''');
    expect(exported.appChanged, isFalse);
    expect(exported.fileChanged, isTrue);
  });

  test('what the talk keeps in a study is stored with it', () {
    final stored = decodeStudyWorkspaces(
      encodeStudyWorkspaces([exported.workspace]),
    ).single;
    final again = planTalkSync(
      stored,
      fileText: exported.text,
      base: exported.text,
    ).finish();
    expect(again.fileChanged, isFalse);
    expect(again.appChanged, isFalse);
  });

  test('joining a file keeps its words as they are, and adds the outline', () {
    const file =
        '$_front\n\n# Introduction\n\nGood evening   \nall, wrapped by '
        'hand.\n\n## Sabbath\n\n> **Lev 23:3** Six days work shall be done\n';
    final plan = planTalkSync(_outline, fileText: file);
    expect(plan.joining, isTrue);
    final joined = plan.finish();
    expect(joined.text, startsWith('$_front\n\n'));
    expect(joined.text, contains('Good evening   \nall, wrapped by hand.'));
    expect('## Sabbath'.allMatches(joined.text), hasLength(1));
    expect(joined.text, contains('The seventh day.'));
    expect(
      joined.text,
      contains('# Leviticus 23 {passage="Lev 23"}\n\n## Passover'),
    );
    final workspace = joined.workspace;
    // The heading stays at its verse, with its bookmarks and the new words.
    expect(workspace.sectionById('sabbath')!.parentId, 'chapter');
    expect(workspace.words, hasLength(2));
    final quoted = workspace.passages.singleWhere((p) => p.isQuoted);
    expect(quoted.groupId, 'sabbath');
    expect(quoted.englishReference, 'Lev 23:3');
    expect(quoted.quotedText, 'Six days work shall be done');
  });

  test('edits to each side reach the other', () {
    final app = exported.workspace.putNote(
      const StudyNote(
        id: 'n',
        text: 'Between the evenings',
        groupId: 'passover',
      ),
    );
    final file = exported.text.replaceFirst(
      'The seventh day.',
      'The seventh day,\na day of rest.\n\n> A quotation',
    );
    final both = _sync(exported, app: app, file: file);
    expect(both.text, contains('The seventh day,\na day of rest.'));
    expect(both.text, endsWith('To pass over\n\nBetween the evenings\n'));
    // In the app a newline breaks the line, so the wrapping is taken out.
    expect(
      both.workspace.sectionById('sabbath')!.note,
      'The seventh day, a day of rest.',
    );
    expect(both.workspace.notes.map((n) => n.text), contains('> A quotation'));
  });

  test('a passage quoted in a note becomes a passage, beside its bookmark', () {
    const quote = '> **Gen 2:2-3 (KJV)** And on the seventh day';
    final synced = exported.workspace.putNote(
      const StudyNote(
        id: 'n',
        text: 'As it says:\n\n$quote\n\nSo he rested.\n\n$quote',
        groupId: 'passover',
      ),
    );
    final made = _sync(exported, app: synced);
    final items = made.workspace.itemsIn('passover').map((i) => i.value);
    expect(items.whereType<StudyNote>().map((n) => n.text), [
      'As it says:',
      'So he rested.',
    ]);
    final quoted = items.whereType<StudyPassage>().toList();
    expect(quoted, hasLength(2));
    expect(quoted.first.quotedText, 'And on the seventh day');
    expect(items.toList().indexOf(quoted.first), 2);
    // The bookmark of the same verses is another item.
    expect(made.workspace.passages, hasLength(4));
    expect(
      made.workspace.passages.where((p) => p.placeKey == quoted.first.placeKey),
      hasLength(3),
    );
    // Each side's edits to it reach the other, and it keeps its identity.
    final stored = decodeStudyWorkspaces(
      encodeStudyWorkspaces([made.workspace]),
    ).single;
    final edited = _sync(
      made,
      app: stored.putPassage(quoted.first.withQuotedText('In the app')),
    );
    expect(edited.text, contains('> **Gen 2:2-3 (KJV)** In the app\n'));
    final back = _sync(
      edited,
      file: edited.text.replaceFirst('In the app', 'In the file'),
    );
    expect(
      back.workspace.passages
          .singleWhere((p) => p.id == quoted.first.id)
          .quotedText,
      'In the file',
    );
    final moved = back.workspace.replacePassage(
      quoted.last,
      const StudyPassage(bookIndex: 0, chapter: 1, verse: 1),
    );
    expect(
      _sync(back, app: moved).text,
      endsWith('> **Gen 1:1** And on the seventh day\n'),
    );
  });

  test('a note is parted at a quotation when it is saved', () {
    var next = 0;
    final workspace = embedQuotations(
      exported.workspace.putNote(
        const StudyNote(
          id: 'n',
          text: 'Before [“day”]{.verse}{Gen 1:5}\n\n> **Gen 1:5** Day\n\nAfter',
          groupId: 'passover',
        ),
      ),
      'n',
      newId: () => 'q${next++}',
    );
    final values = workspace.itemsIn('passover').map((i) => i.value).toList();
    expect((values[1] as StudyNote).id, 'n');
    expect((values[1] as StudyNote).text, 'Before [“day”]{.verse}{Gen 1:5}');
    expect((values[2] as StudyPassage).quotedText, 'Day');
    expect((values[3] as StudyNote).text, 'After');
    expect(
      _sync(exported, app: workspace).text,
      contains('\n\n> **Gen 1:5** Day\n\n'),
    );
  });

  test('only a changed paragraph is wrapped again', () {
    const file = '$_front\n\n# One\n\nshort\nlines\n\nmore\nshort lines\n';
    final joined = planTalkSync(
      const StudyWorkspace(id: 's', name: 'S'),
      fileText: file,
    ).finish();
    expect(joined.text, file);
    final note = joined.workspace.notes.single;
    final edited = _sync(
      joined,
      app: joined.workspace.putNote(
        note.copyWith(
          text: note.text.replaceFirst('more', 'And many more\nof'),
        ),
      ),
    );
    expect(
      edited.text,
      '$_front\n\n# One\n\nshort\nlines\n\nAnd many more\\\nof short lines\n',
    );
  });

  test('headings renamed, moved and removed in the file follow in the app', () {
    const file = '$_front\n\n# One\n\nfirst\n\n## Two\n\nsecond\n\n# Three\n';
    final joined = planTalkSync(
      const StudyWorkspace(id: 's', name: 'S'),
      fileText: file,
    ).finish();
    String id(StudyWorkspace w, String name) =>
        w.groups.singleWhere((group) => group.name == name).id;
    final changed = _sync(
      joined,
      file: '$_front\n\n# Three\n\n## Two\n\nsecond\n\n# One again\n\nfirst\n',
    ).workspace;
    expect(id(changed, 'Two'), id(joined.workspace, 'Two'));
    expect(
      changed.groupById(id(changed, 'Two'))!.parentId,
      id(joined.workspace, 'Three'),
    );
    expect(changed.childGroups(null).map((g) => g.name), [
      'Three',
      'One again',
    ]);
    final removed = _sync(joined, file: '$_front\n\n# One\n\nfirst\n');
    expect(removed.workspace.groups.map((g) => g.name), ['One']);
    expect(removed.workspace.notes, hasLength(1));
  });

  test('a section heading taken out of the file stays in the reader', () {
    final without = _sync(
      exported,
      file: exported.text.replaceFirst(RegExp(r'## Passover[^]*'), ''),
    );
    expect(without.workspace.sectionById('passover'), isNotNull);
    expect(without.workspace.words, hasLength(2));
    expect(without.text, isNot(contains('## Passover')));
    final back = _sync(
      without,
      app: setInTalk(without.workspace, 'passover', true),
    );
    expect(back.text, contains('## Passover'));
  });

  test('a group moved in the outline moves in the file', () {
    const file = '$_front\n\n# One\n\n## Two\n\nsecond\n\n# Three\n';
    final joined = planTalkSync(
      const StudyWorkspace(id: 's', name: 'S'),
      fileText: file,
    ).finish();
    final w = joined.workspace;
    final item = w
        .itemsIn(null)
        .singleWhere((i) => (i.value as StudyGroup).name == 'Three');
    expect(
      _sync(joined, app: w.moveItem(item, null, index: 0)).text,
      '$_front\n\n# Three\n\n# One\n\n## Two\n\nsecond\n',
    );
  });

  test('the same paragraph changed on both sides is asked about', () {
    final app = exported.workspace.putSection(
      exported.workspace.sectionById('sabbath')!.copyWith(note: 'In the app'),
    );
    TalkPlan plan() => planTalkSync(
      app,
      fileText: exported.text.replaceFirst('The seventh day.', 'In the file'),
      base: exported.text,
    );
    final conflict = plan().conflicts.single;
    expect(conflict.heading, 'Sabbath');
    expect(conflict.app, ['In the app']);
    expect(conflict.file, ['In the file']);
    for (final (choice, text) in [
      (TalkChoice.app, 'In the app'),
      (TalkChoice.file, 'In the file'),
      (TalkChoice.both, 'In the app\n\nIn the file'),
    ]) {
      final chosen = plan();
      chosen.conflicts.single.choice = choice;
      expect(
        chosen.finish().text.replaceAll('<!-- haqor note -->\n\n', ''),
        contains('\n\n$text\n\n**Gen'),
      );
    }
  });

  test('a file older than the study, never synced here, deletes nothing', () {
    final app = exported.workspace.putNote(
      const StudyNote(id: 'n', text: 'Written since', groupId: 'passover'),
    );
    final plan = planTalkSync(app, fileText: exported.text);
    expect(plan.conflicts, isEmpty);
    expect(plan.finish().text, contains('Written since'));
  });

  test('blocks read back from the file as they were written', () {
    for (final note in [
      'A line\nbroken, and long enough to be wrapped ${'again and ' * 12}',
      '> **Gen 1:1** In the beginning ${'of all things ' * 9}\n>\n> second',
      '- an item ${'that goes on ' * 9}\n  - within\n- last',
      '```\n# code\n\n  kept\n```',
      '[שַׁבָּת]{lang=he dir=rtl} rest 1. and - dashes ${'- 2. > # ' * 12}',
    ]) {
      final blocks = noteBlocks(note);
      final text = blocks.map(fileForm).join('\n\n');
      expect(TalkDocument.parse(text).blocks, blocks);
    }
  });

  group('the file is the whole of the study', () {
    StudyWorkspace read(String text) => decodeStudyWorkspaces(
      encodeStudyWorkspaces([importTalk(text, id: 'theirs', name: 'talk')]),
    ).single;

    test('someone else reads the same outline from it', () {
      final theirs = read(exported.text);
      expect(theirs.name, 'Feasts: an outline');
      final chapter = theirs.sections.singleWhere((s) => s.isSummary);
      expect(chapter.range!.englishReference, 'Lev 23');
      final sabbath = theirs.sections.singleWhere((s) => s.title == 'Sabbath');
      expect((sabbath.chapter, sabbath.verse), (23, 3));
      expect(sabbath.parentId, chapter.id);
      expect(sabbath.note, 'The seventh day.');
      expect(theirs.words.map((w) => w.root), unorderedEquals(['שבת', 'פסח']));
      expect(theirs.passages, hasLength(2));
      expect(planTalkSync(theirs).finish().text, exported.text);
    });

    test(
      'with colours, phrases and timelines, and what is not in the talk',
      () {
        var app = exported.workspace
            .putPassage(
              const StudyPassage(
                bookIndex: 0,
                chapter: 1,
                verse: 14,
                groupId: 'passover',
                note: 'For seasons',
                colorValue: 0xff112233,
                highlightEnabled: false,
              ),
            )
            .putTimeline(
              const StudyTimeline(
                id: 't',
                title: 'Weeks',
                parentId: 'passover',
              ),
            )
            .putTimelineEntry(
              const StudyTimelineEntry(
                id: 'e',
                title: 'Shavuot',
                timelineId: 't',
                start: TimelineTime(7),
                note: 'Seven -- and one',
              ),
            );
        app = setInTalk(app, 'sabbath', false);
        final sent = _sync(exported, app: app);
        expect(sent.text, isNot(contains('## Sabbath')));
        final theirs = read(sent.text);
        final coloured = theirs.passages.singleWhere((p) => p.chapter == 1);
        expect(coloured.colorValue, 0xff112233);
        expect(coloured.highlightEnabled, isFalse);
        expect(coloured.note, 'For seasons');
        expect(theirs.timelineEntries.single.note, 'Seven -- and one');
        expect(theirs.timelines.single.parentId, isNotNull);
        // Theirs to take into the talk, as it was here.
        final sabbath = theirs.sections.singleWhere(
          (s) => s.title == 'Sabbath',
        );
        expect(sabbath.note, 'The seventh day.');
        expect(theirs.talk!.omitted, contains(sabbath.id));
      },
    );

    test('items become words, and what is not used stays by', () {
      // The bookmark worked into a sentence is no longer an item.
      final written = exported.text.replaceFirst(
        '**Gen 2:2-3** He rested',
        'He rested, [“and blessed the seventh day”]{.verse}{Gen 2:3}, as '
            'Gen 2:2 says.',
      );
      final prose = _sync(exported, file: written);
      expect(prose.workspace.passages, hasLength(1));
      expect(prose.workspace.words, hasLength(2));
      expect(prose.text, contains('haqor word {"root":"שבת"'));
      final again = _sync(prose);
      expect(again.fileChanged, isFalse);
      expect(again.workspace.passages, hasLength(1));
      // A word's words taken out leave its bookmark.
      final bare = _sync(
        prose,
        file: prose.text.replaceFirst(
          '\n[פֶּסַח]{lang=he dir=rtl} To pass over\n',
          '',
        ),
      );
      expect(bare.workspace.words, hasLength(2));
      expect(bare.workspace.wordForRoot('פסח')!.note, isEmpty);
    });

    test('its comments may be edited by hand', () {
      const word = '<!-- haqor word {"root":"שבת","surface":"שַׁבָּת"} -->\n';
      expect(exported.text, contains(word));
      final without = _sync(
        exported,
        file: exported.text.replaceFirst(word, ''),
      );
      expect(without.workspace.wordForRoot('שבת'), isNull);
      // Every one gone is some other program's doing.
      final stripped = _sync(
        exported,
        file: exported.text.replaceAll(RegExp(r'<!-- haqor.*-->\n\n'), ''),
      );
      expect(stripped.workspace.words, hasLength(2));
      // One that cannot be read is kept.
      const broken = '<!-- haqor word {"root": -->';
      final kept = _sync(exported, file: '${exported.text}\n$broken\n');
      expect(kept.text, contains(broken));
      // A heading may be given another verse.
      final moved = _sync(
        exported,
        file: exported.text.replaceFirst('"Lev 23:5"', '"Lev 23:6"'),
      );
      expect(moved.workspace.sectionById('passover')!.verse, 6);
    });

    test('a heading written with a verse is a section heading', () {
      final added = _sync(
        exported,
        file:
            '${exported.text}\n## Firstfruits {verse="Lev 23:10"}\n\nA sheaf\n',
      );
      final section = added.workspace.sections.singleWhere(
        (s) => s.title == 'Firstfruits',
      );
      expect(section.parentId, 'chapter');
      expect(section.note, 'A sheaf');
    });

    test('a talk with nothing of the app in it is read as it is', () {
      const plain = '$_front\n\n# Introduction\n\nGood evening.\n\n**All**.\n';
      final theirs = importTalk(plain, id: 'x', name: 'x');
      expect(theirs.name, 'The feasts');
      expect(
        planTalkSync(theirs, fileText: plain, base: plain).finish().text,
        plain,
      );
    });
  });
}
