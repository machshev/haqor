import 'dart:io';

/// Whether a talk can be kept in a file here: where an app may go back to a
/// file chosen once. Phones and the macOS sandbox do not let it.
bool get talkFilesSupported => Platform.isLinux || Platform.isWindows;

String talkDirectory(String path) => File(path).parent.path;

/// The text of the file at [path], or null if there is none.
Future<String?> readTalkFile(String path) async {
  final file = File(path);
  return await file.exists() ? file.readAsString() : null;
}

/// Writes the whole of [text] to [path], or leaves what is there as it was.
Future<void> writeTalkFile(String path, String text) async {
  // A link is followed, not replaced.
  final target = await FileSystemEntity.isLink(path)
      ? await File(path).resolveSymbolicLinks()
      : path;
  final partial = File('$target.haqor-part');
  try {
    await partial.writeAsString(text, flush: true);
    await partial.rename(target);
  } catch (_) {
    if (await partial.exists()) await partial.delete();
    rethrow;
  }
}
