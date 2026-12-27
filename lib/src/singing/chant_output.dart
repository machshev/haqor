import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'chant_source.dart';

/// What sounds the singing; tests put their own in its place.
abstract class ChantOutput {
  Future<void> play(Uint8List wav);
  Future<void> pause();
  Future<void> resume();
  Future<void> stop();

  /// How far into the sound playing it has reached.
  Stream<Duration> get position;
  Stream<void> get complete;
  Future<void> dispose();
}

/// Plays through the audio plugin.
class AudioChantOutput implements ChantOutput {
  final AudioPlayer _player = AudioPlayer();
  int _turn = 0;

  @override
  Future<void> play(Uint8List wav) async {
    final source = await chantSource(wav, _turn++);
    await _player.stop();
    await _player.play(source);
  }

  @override
  Future<void> pause() => _player.pause();
  @override
  Future<void> resume() => _player.resume();
  @override
  Future<void> stop() => _player.stop();
  @override
  Stream<Duration> get position => _player.onPositionChanged;
  @override
  Stream<void> get complete => _player.onPlayerComplete;

  @override
  Future<void> dispose() async {
    await _player.dispose();
    await clearChantSources();
  }
}
