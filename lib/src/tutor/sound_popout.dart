import 'package:flutter/material.dart';

import 'mouth_diagram.dart';
import 'pronunciation_data.dart';
import 'pronunciation_page.dart';
import 'sound_player.dart';

/// Shows how the older Semitic consonant [translit] (`ḫ`) is made, in a
/// dialog that plays it. Does nothing when [translit] names no known sound.
Future<void> showSemiticSound(BuildContext context, String translit) {
  final sign = semiticSoundFor(translit);
  if (sign == null) return Future.value();
  return showSoundPopout(context, sign);
}

/// A dialog with the mouth diagram for [sign] and its recording, which plays
/// as it opens. A button opens the full pronunciation page at the same sign.
Future<void> showSoundPopout(
  BuildContext context,
  SoundSign sign, {
  int reading = 0,
}) => showDialog<void>(
  context: context,
  builder: (_) => _SoundPopout(sign: sign, initialReading: reading),
);

/// Makes [child] open the popout for the older sound [translit] on tap, with
/// a tooltip saying so. Shows [child] alone when the sound is unknown.
class SemiticSoundTap extends StatelessWidget {
  const SemiticSoundTap({
    super.key,
    required this.translit,
    required this.child,
    this.tooltip,
    this.borderRadius,
  });

  final String translit;
  final Widget child;
  final String? tooltip;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    if (semiticSoundFor(translit) == null) return child;
    return Tooltip(
      message: tooltip ?? 'Hear $translit and see how it is made',
      child: InkWell(
        borderRadius: borderRadius ?? BorderRadius.circular(6),
        onTap: () => showSemiticSound(context, translit),
        child: child,
      ),
    );
  }
}

class _SoundPopout extends StatefulWidget {
  const _SoundPopout({required this.sign, required this.initialReading});

  final SoundSign sign;
  final int initialReading;

  @override
  State<_SoundPopout> createState() => _SoundPopoutState();
}

class _SoundPopoutState extends State<_SoundPopout> {
  final _player = SoundPlayer();
  late int _reading = widget.initialReading.clamp(
    0,
    widget.sign.readings.length - 1,
  );

  Articulation get _sound => widget.sign.readings[_reading].sound;

  @override
  void initState() {
    super.initState();
    _player.play(_sound);
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  void _choose(int reading) {
    setState(() => _reading = reading);
    _player.play(_sound);
  }

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);
    final actions = Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: () {
              navigator.pop();
              PronunciationPage.open(
                navigator.context,
                glyph: widget.sign.glyph,
                reading: _reading,
              );
            },
            child: const Text('All sounds'),
          ),
          TextButton(onPressed: navigator.pop, child: const Text('Close')),
        ],
      ),
    );
    return Dialog(
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: ListenableBuilder(
                listenable: _player,
                builder: (context, _) => SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 360),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: MouthDiagram(
                              sound: _sound,
                              playing: _player.playing,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SoundDetail(
                        sign: widget.sign,
                        reading: _reading,
                        playing: _player.playing,
                        error: _player.error,
                        onReading: _choose,
                        onPlay: () => _player.play(_sound),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions,
          ],
        ),
      ),
    );
  }
}
