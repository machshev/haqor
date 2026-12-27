import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

/// What the player reads [wav] from.
Future<Source> chantSource(Uint8List wav, int turn) async =>
    BytesSource(wav, mimeType: 'audio/wav');

Future<void> clearChantSources() async {}
