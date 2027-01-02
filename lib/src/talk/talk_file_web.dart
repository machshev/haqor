/// The web has no files to keep a talk in.
const talkFilesSupported = false;

String talkDirectory(String path) => '';

Future<String?> readTalkFile(String path) =>
    throw UnsupportedError('No talk files on the web');

Future<void> writeTalkFile(String path, String text) =>
    throw UnsupportedError('No talk files on the web');
