import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../study_workspace.dart';
import '../study_workspace_store.dart';
import 'talk_file.dart';
import 'talk_sync.dart';

/// Each study's file on this device, and its text as last synced here. Not
/// sent to other devices, which have files of their own.
const talkFilesKey = 'talk_files_v1';
const _lastDirectoryKey = 'talk_last_directory';

/// How the sync reaches files, for tests to replace.
class TalkFiles {
  const TalkFiles({
    this.read = readTalkFile,
    this.write = writeTalkFile,
    this.pickExisting = _pickExisting,
    this.pickNew = _pickNew,
    this.pickImport = _pickImport,
  });

  final Future<String?> Function(String path) read;
  final Future<void> Function(String path, String text) write;
  final Future<String?> Function(String? directory) pickExisting;
  final Future<String?> Function(String? directory, String name) pickNew;

  /// A talk to be read once, which any device can do: its name and text, and
  /// its path where a file can be kept in step.
  final Future<({String name, String text, String? path})?> Function()
  pickImport;

  static const _types = [
    XTypeGroup(label: 'Markdown', extensions: ['md', 'markdown']),
  ];

  static Future<({String name, String text, String? path})?>
  _pickImport() async {
    final file = await openFile(
      acceptedTypeGroups: [
        // Android knows few Markdown files by their type, so offers all.
        if (kIsWeb || defaultTargetPlatform != TargetPlatform.android)
          const XTypeGroup(
            label: 'Markdown',
            extensions: ['md', 'markdown'],
            uniformTypeIdentifiers: [
              'net.daringfireball.markdown',
              'public.text',
            ],
          ),
      ],
    );
    if (file == null) return null;
    return (
      name: file.name,
      text: await file.readAsString(),
      path: talkFilesSupported ? file.path : null,
    );
  }

  static Future<String?> _pickExisting(String? directory) async =>
      (await openFile(
        acceptedTypeGroups: _types,
        initialDirectory: directory,
      ))?.path;

  static Future<String?> _pickNew(String? directory, String name) async {
    final chosen = await getSaveLocation(
      acceptedTypeGroups: _types,
      initialDirectory: directory,
      suggestedName: name,
      confirmButtonText: 'Save talk',
    );
    if (chosen == null) return null;
    final path = chosen.path;
    return path.toLowerCase().endsWith('.md') ? path : '$path.md';
  }
}

/// A file name for a talk, as `the-feasts-of-yahweh.md`.
String talkFileName(String name) {
  final slug = name
      .toLowerCase()
      .replaceAll(RegExp("['’]"), '')
      .replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return '${slug.isEmpty ? 'talk' : slug}.md';
}

Map<String, Object?> _links(SharedPreferences prefs) {
  try {
    final value = jsonDecode(prefs.getString(talkFilesKey) ?? '{}');
    return value is Map ? value.cast<String, Object?>() : {};
  } on FormatException {
    return {};
  }
}

bool _syncing = false;

/// Brings the active study of [store] and its Markdown file together, asking
/// for the file the first time, or when [choose] is true. [onReplace] keeps
/// the study changed by it.
Future<void> syncTalk(
  BuildContext context, {
  required StudyWorkspaceStore store,
  required ValueChanged<StudyWorkspace> onReplace,
  bool choose = false,
  TalkFiles files = const TalkFiles(),
}) async {
  final id = store.active?.id;
  if (id == null || _syncing) return;
  final messenger = ScaffoldMessenger.maybeOf(context);
  void say(String message) => messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
  _syncing = true;
  try {
    final message = await _sync(
      context,
      id: id,
      store: store,
      onReplace: onReplace,
      choose: choose,
      files: files,
    );
    if (message != null) say(message);
  } on TalkSyncException catch (error) {
    say(error.message);
  } catch (error) {
    say('The talk could not be synced: $error');
  } finally {
    _syncing = false;
  }
}

Future<String?> _sync(
  BuildContext context, {
  required String id,
  required StudyWorkspaceStore store,
  required ValueChanged<StudyWorkspace> onReplace,
  required bool choose,
  required TalkFiles files,
}) async {
  StudyWorkspace? current() =>
      store.workspaces.where((workspace) => workspace.id == id).firstOrNull;

  final prefs = await SharedPreferences.getInstance();
  final link = _links(prefs)[id];
  var path = link is Map && link['path'] is String
      ? link['path'] as String
      : null;
  var base = link is Map && link['base'] is String
      ? link['base'] as String
      : null;
  var missing = false;
  if (path != null && !choose && await files.read(path) == null) missing = true;
  if (path == null || choose || missing) {
    if (!context.mounted) return null;
    final workspace = current();
    if (workspace == null) return null;
    final chosen = await _chooseFile(
      context,
      workspace,
      files: files,
      directory: path != null
          ? talkDirectory(path)
          : prefs.getString(_lastDirectoryKey),
      missing: missing ? path : null,
    );
    if (chosen == null) return null;
    // What was last synced with another file says nothing of this one.
    if (chosen != path) base = null;
    path = chosen;
  }

  while (true) {
    final workspace = current();
    if (workspace == null) return null;
    final text = await files.read(path);
    final plan = planTalkSync(workspace, fileText: text, base: base);
    if (plan.conflicts.isNotEmpty) {
      if (!context.mounted) return null;
      if (!await _settle(context, plan.conflicts)) return null;
    }
    final result = plan.finish();
    if (plan.joining) {
      if (!context.mounted) return null;
      if (!await _confirmJoin(context, path, result.text)) return null;
    }
    // Written to meanwhile, in the editor or from another tab: work it out
    // again from what is there now.
    if (!identical(current(), workspace) || await files.read(path) != text) {
      continue;
    }
    if (result.fileChanged) await files.write(path, result.text);
    if (jsonEncode(result.workspace) != jsonEncode(workspace)) {
      onReplace(result.workspace);
    }
    await prefs.setString(
      talkFilesKey,
      jsonEncode({
        ..._links(prefs),
        id: {'path': path, 'base': result.text},
      }),
    );
    await prefs.setString(_lastDirectoryKey, talkDirectory(path));
    return switch ((result.appChanged, result.fileChanged)) {
      (_, true) when text == null => 'Talk written to $path',
      (true, true) => 'Talk synced: the outline and the file were both updated',
      (true, false) => 'Talk synced: the outline was updated from the file',
      (false, true) => 'Talk synced: the file was updated',
      (false, false) => 'The talk is already in sync',
    };
  }
}

/// Makes a study of a talk file, and opens it: of someone else's, or of one's
/// own written elsewhere. The file itself is not changed.
Future<StudyWorkspace?> importTalkFile(
  BuildContext context, {
  required StudyWorkspaceStore store,
  TalkFiles files = const TalkFiles(),
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  try {
    final file = await files.pickImport();
    if (file == null) return null;
    final workspace = importTalk(
      file.text,
      id: '${DateTime.now().microsecondsSinceEpoch}',
      name: file.name.replaceFirst(
        RegExp(r'\.(md|markdown)$', caseSensitive: false),
        '',
      ),
    );
    await store.add(workspace);
    if (file.path case final path?) {
      // The sync button then goes on with the same file.
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        talkFilesKey,
        jsonEncode({
          ..._links(prefs),
          workspace.id: {'path': path, 'base': file.text},
        }),
      );
    }
    return workspace;
  } catch (error) {
    final said = error is TalkSyncException ? error.message : '$error';
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('The talk could not be imported: $said')),
      );
    return null;
  }
}

enum _FileChoice { create, existing }

Future<String?> _chooseFile(
  BuildContext context,
  StudyWorkspace workspace, {
  required TalkFiles files,
  required String? directory,
  required String? missing,
}) async {
  final choice = await showDialog<_FileChoice>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text('Talk file'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Text(
            missing == null
                ? 'Keep “${workspace.name}” as a Markdown file too, and edit '
                      'it in either place.'
                : 'There is no file now at $missing.',
          ),
        ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, _FileChoice.create),
          child: const ListTile(
            leading: Icon(Icons.note_add_outlined),
            title: Text('Write a new file'),
            subtitle: Text('From this outline'),
          ),
        ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, _FileChoice.existing),
          child: const ListTile(
            leading: Icon(Icons.file_open_outlined),
            title: Text('Use a file already written'),
            subtitle: Text('Joined with this outline'),
          ),
        ),
      ],
    ),
  );
  return switch (choice) {
    null => null,
    _FileChoice.create => files.pickNew(
      directory,
      talkFileName(workspace.name),
    ),
    _FileChoice.existing => files.pickExisting(directory),
  };
}

/// Shows the talk a study and a file make together before either is changed.
Future<bool> _confirmJoin(
  BuildContext context,
  String path,
  String text,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Join the outline and the file?'),
        content: SizedBox(
          width: 640,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Headings of the same name become one, and nothing of either '
                'is left out. This is what $path will hold:',
              ),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  child: SelectableText(
                    text,
                    style: const TextStyle(fontFamily: 'monospace'),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Join'),
          ),
        ],
      ),
    ) ??
    false;

/// Asks which to keep wherever both sides have changed the same words.
Future<bool> _settle(BuildContext context, List<TalkConflict> conflicts) async {
  for (final conflict in conflicts) {
    if (conflict.added) conflict.choice = TalkChoice.both;
  }
  return await showDialog<bool>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: const Text('Changed in both places'),
            content: SizedBox(
              width: 640,
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final conflict in conflicts)
                    _ConflictCard(
                      conflict: conflict,
                      onChoose: (choice) =>
                          setState(() => conflict.choice = choice),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: conflicts.every((c) => c.choice != null)
                    ? () => Navigator.pop(context, true)
                    : null,
                child: const Text('Sync'),
              ),
            ],
          ),
        ),
      ) ??
      false;
}

class _ConflictCard extends StatelessWidget {
  const _ConflictCard({required this.conflict, required this.onChoose});

  final TalkConflict conflict;
  final ValueChanged<TalkChoice> onChoose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget side(String label, List<String> blocks) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelMedium),
          Text(blocks.isEmpty ? '(taken out)' : blocks.join('\n\n')),
        ],
      ),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              conflict.isFront
                  ? 'Title and details'
                  : conflict.heading.isEmpty
                  ? 'Before the first heading'
                  : conflict.heading,
              style: theme.textTheme.titleSmall,
            ),
            side('In the app', conflict.app),
            side('In the file', conflict.file),
            const SizedBox(height: 12),
            SegmentedButton<TalkChoice>(
              emptySelectionAllowed: true,
              segments: [
                const ButtonSegment(value: TalkChoice.app, label: Text('App')),
                const ButtonSegment(
                  value: TalkChoice.file,
                  label: Text('File'),
                ),
                if (!conflict.isFront)
                  const ButtonSegment(
                    value: TalkChoice.both,
                    label: Text('Both'),
                  ),
              ],
              selected: {?conflict.choice},
              onSelectionChanged: (choice) {
                if (choice.isNotEmpty) onChoose(choice.single);
              },
            ),
          ],
        ),
      ),
    );
  }
}
