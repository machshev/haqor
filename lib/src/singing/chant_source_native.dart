import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// What the player reads [wav] from. Linux and the Apple platforms play only
/// files, so the sound goes to one of two temporary files in turn: the one
/// playing is never the one written.
Future<Source> chantSource(Uint8List wav, int turn) async {
  if (!Platform.isLinux && !Platform.isMacOS && !Platform.isIOS) {
    return BytesSource(wav, mimeType: 'audio/wav');
  }
  final folder = await getTemporaryDirectory();
  final file = File(
    '${folder.path}/haqor-chant-$pid-${turn.isEven ? 0 : 1}.wav',
  );
  await file.writeAsBytes(wav);
  return DeviceFileSource(file.path, mimeType: 'audio/wav');
}

/// Removes the temporary files.
Future<void> clearChantSources() async {
  if (!Platform.isLinux && !Platform.isMacOS && !Platform.isIOS) return;
  final folder = await getTemporaryDirectory();
  for (final n in [0, 1]) {
    final file = File('${folder.path}/haqor-chant-$pid-$n.wav');
    if (await file.exists()) await file.delete();
  }
}
