import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/study_workspace.dart';
import 'package:haqor/src/study_workspace_store.dart';
import 'package:haqor/src/talk/talk_file.dart';
import 'package:haqor/src/talk/talk_sync.dart';
import 'package:haqor/src/talk/talk_sync_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _path = '/studies/bibleclass/feasts.md';

void main() {
  late Map<String, String> disk;
  late StudyWorkspaceStore store;
  late TalkFiles files;
  String? offered;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    disk = {};
    offered = null;
    store = StudyWorkspaceStore(sendRequest: (_) {}, save: (_) {});
    await store.add(
      const StudyWorkspace(
        id: 's',
        name: "Yahweh's feasts",
        groups: [StudyGroup(id: 'g', name: 'Passover')],
        notes: [StudyNote(id: 'n', text: 'A lamb', groupId: 'g')],
      ),
    );
    files = TalkFiles(
      read: (path) async => disk[path],
      write: (path, text) async => disk[path] = text,
      pickExisting: (_) async => _path,
      pickNew: (_, name) async {
        offered = name;
        return _path;
      },
    );
  });

  Future<void> sync(WidgetTester tester, {bool choose = false}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => syncTalk(
                context,
                store: store,
                onReplace: store.replace,
                choose: choose,
                files: files,
              ),
              child: const Text('go'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
  }

  testWidgets('a new talk is written, and then synced without asking', (
    tester,
  ) async {
    await sync(tester);
    await tester.tap(find.text('Write a new file'));
    await tester.pumpAndSettle();
    expect(offered, 'yahwehs-feasts.md');
    expect(disk[_path], contains('# Passover\n\nA lamb\n'));

    disk[_path] = disk[_path]!.replaceFirst('A lamb', 'A lamb of a year');
    await sync(tester);
    expect(find.text('Talk file'), findsNothing);
    expect(store.active!.notes.single.text, 'A lamb of a year');
  });

  testWidgets('joining a file is shown first, and can be turned down', (
    tester,
  ) async {
    const written = '# Introduction\n\nGood evening\n';
    disk[_path] = written;
    final before = store.active;
    for (final button in ['Cancel', 'Join']) {
      await sync(tester);
      await tester.tap(find.text('Use a file already written'));
      await tester.pumpAndSettle();
      expect(find.textContaining('# Passover'), findsOneWidget);
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
      if (button == 'Cancel') {
        expect(disk[_path], written);
        expect(store.active, same(before));
      }
    }
    expect(disk[_path], '$written\n# Passover\n\nA lamb\n');
    expect(store.active!.groups.map((g) => g.name), contains('Introduction'));
  });

  testWidgets('a talk of someone else is opened as a study of its own', (
    tester,
  ) async {
    const text =
        '---\ntitle: Their talk\n---\n\n# Lev 23 {passage="Lev 23"}\n\n'
        '## Passover {verse="Lev 23:5"}\n\nA lamb\n';
    disk[_path] = text;
    final theirs = TalkFiles(
      read: files.read,
      write: files.write,
      pickExisting: files.pickExisting,
      pickNew: files.pickNew,
      pickImport: () async => (name: 'theirs.md', text: text, path: _path),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  importTalkFile(context, store: store, files: theirs),
              child: const Text('import'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('import'));
    await tester.pumpAndSettle();
    expect(store.workspaces, hasLength(2));
    expect(store.active!.name, 'Their talk');
    expect(store.active!.sections, hasLength(2));
    expect(disk[_path], text);
    // The sync button goes on with the same file.
    await sync(tester);
    expect(find.text('Talk file'), findsNothing);
    expect(disk[_path], text);
  });

  testWidgets('a conflict waits for a choice, and cancelling changes nothing', (
    tester,
  ) async {
    await sync(tester);
    await tester.tap(find.text('Write a new file'));
    await tester.pumpAndSettle();
    final edited = disk[_path] = disk[_path]!.replaceFirst('A lamb', 'File');
    await store.replace(
      store.active!.putNote(
        const StudyNote(id: 'n', text: 'App', groupId: 'g'),
      ),
    );
    await sync(tester);
    expect(find.text('Changed in both places'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Sync'))
          .onPressed,
      isNull,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(disk[_path], edited);

    await sync(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(SegmentedButton<TalkChoice>),
        matching: find.text('App'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sync'));
    await tester.pumpAndSettle();
    expect(disk[_path], contains('# Passover\n\nApp\n'));
  });

  test('a file is written whole, through a link to it', () async {
    final dir = await Directory.systemTemp.createTemp('haqor-talk');
    addTearDown(() => dir.delete(recursive: true));
    final real = File('${dir.path}/real.md')..writeAsStringSync('old');
    final link = Link('${dir.path}/link.md')..createSync(real.path);
    await writeTalkFile(link.path, 'new');
    expect(real.readAsStringSync(), 'new');
    expect(link.existsSync(), isTrue);
    expect(dir.listSync(), hasLength(2));
    expect(await readTalkFile('${dir.path}/none.md'), isNull);
  });
}
