import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'pronunciation_data.dart';

/// Plays the bundled IPA recordings, telling listeners while one plays.
/// The plugin player is made on the first play, so showing a sound touches
/// no audio plugin.
class SoundPlayer extends ChangeNotifier {
  AudioPlayer? _player;
  StreamSubscription<PlayerState>? _state;
  bool _disposed = false;

  bool get playing => _playing;
  bool _playing = false;

  /// Why the last play failed, or null.
  String? get error => _error;
  String? _error;

  Future<void> play(Articulation sound) async {
    if (sound.audio == null || _disposed) return;
    try {
      final player = _player ??= AudioPlayer();
      _state ??= player.onPlayerStateChanged.listen((s) {
        _set(playing: s == PlayerState.playing);
      });
      await player.stop();
      await player.play(AssetSource(sound.assetPath));
      if (_error != null) _set(error: null);
    } catch (e) {
      _set(error: 'Could not play the recording.');
    }
  }

  void _set({bool? playing, Object? error = _keep}) {
    if (_disposed) return;
    if (playing != null) _playing = playing;
    if (!identical(error, _keep)) _error = error as String?;
    notifyListeners();
  }

  static const _keep = Object();

  @override
  void dispose() {
    _disposed = true;
    _state?.cancel();
    _player?.dispose();
    super.dispose();
  }
}
