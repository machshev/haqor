import 'package:flutter/material.dart';

import '../element_ref.dart';
import '../external_link.dart';
import '../widgets/element_actions.dart';
import 'mouth_diagram.dart';
import 'pronunciation_data.dart';
import 'sound_player.dart';

const String _hebrewFont = 'Cardo';
const List<String> _hebrewFallback = ['Noto Serif Hebrew'];

/// How each Hebrew sound is made: a side view of the mouth that moves into
/// place for the chosen letter or vowel, with a recording of the sound.
class PronunciationPage extends StatefulWidget {
  const PronunciationPage({super.key, this.initialGlyph, this.initialReading});

  /// The letter, vowel point or older sound to show first; Alef when null or
  /// unknown.
  final String? initialGlyph;

  /// Which of its readings to show first.
  final int? initialReading;

  static Future<void> open(
    BuildContext context, {
    String? glyph,
    int? reading,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          PronunciationPage(initialGlyph: glyph, initialReading: reading),
    ),
  );

  @override
  State<PronunciationPage> createState() => _PronunciationPageState();
}

class _PronunciationPageState extends State<PronunciationPage> {
  final _player = SoundPlayer();
  late SoundSign _sign =
      (widget.initialGlyph == null
          ? null
          : soundSignFor(widget.initialGlyph!)) ??
      kConsonantSounds.first;
  late int _reading = (widget.initialReading ?? 0).clamp(
    0,
    _sign.readings.length - 1,
  );

  Articulation get _sound => _sign.readings[_reading].sound;

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  void _choose(SoundSign sign, [int reading = 0]) {
    setState(() {
      _sign = sign;
      _reading = reading;
    });
    _player.play(_sound);
    // On a phone the letters sit below the diagram: bring it back into view
    // so the mouth can be seen moving.
    final diagram = _diagramKey.currentContext;
    if (diagram != null) {
      Scrollable.ensureVisible(
        diagram,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
    }
  }

  final _diagramKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    Widget para(String s, {TextStyle? style}) => ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 660),
      child: Text(s, style: style ?? text.bodyLarge),
    );
    final small = text.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final diagram = ConstrainedBox(
      key: _diagramKey,
      constraints: const BoxConstraints(maxWidth: 460),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ListenableBuilder(
          listenable: _player,
          builder: (context, _) =>
              MouthDiagram(sound: _sound, playing: _player.playing),
        ),
      ),
    );
    final detail = ListenableBuilder(
      listenable: _player,
      builder: (context, _) => SoundDetail(
        sign: _sign,
        reading: _reading,
        playing: _player.playing,
        error: _player.error,
        onReading: (i) => _choose(_sign, i),
        onPlay: () => _player.play(_sound),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Pronunciation')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'HAQOR · REFERENCE',
              style: text.labelSmall?.copyWith(
                letterSpacing: 1.2,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'How the sounds are made',
              style: text.headlineMedium?.copyWith(fontFamily: 'Cardo'),
            ),
            ElementActions(
              element: ElementRef.reference(
                page: 'pronunciation',
                card: _sign.glyph.replaceAll('◌', ''),
                label: 'How to say ${_sign.name}',
                detail: 'Pronunciation',
              ),
              padding: const EdgeInsets.only(top: 4),
            ),
            const SizedBox(height: 12),
            para(
              'Choose a letter or vowel to see where in the mouth it is made '
              'and to hear it. The ring marks the place, and the dashed line '
              'follows the air. Where the ancient pronunciation differs from '
              'the modern one, both are shown.',
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, box) => box.maxWidth >= 760
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 5, child: diagram),
                        const SizedBox(width: 24),
                        Expanded(flex: 4, child: detail),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(child: diagram),
                        const SizedBox(height: 12),
                        detail,
                      ],
                    ),
            ),
            const SizedBox(height: 24),
            Text('Consonants', style: text.titleMedium),
            const SizedBox(height: 8),
            _SignGrid(
              signs: kConsonantSounds,
              selected: _sign,
              onSelect: _choose,
            ),
            const SizedBox(height: 20),
            Text('Vowels', style: text.titleMedium),
            const SizedBox(height: 8),
            _SignGrid(signs: kVowelSounds, selected: _sign, onSelect: _choose),
            const SizedBox(height: 20),
            Text('Older Semitic consonants', style: text.titleMedium),
            const SizedBox(height: 4),
            para(
              'The 22 letters write about 29 older consonants, which '
              'languages such as Arabic and Ugaritic keep apart. So one '
              'Hebrew spelling can hide two roots: חול is ḥ in “strength” '
              'and ḫ in “writhe in labour”. Each sound is shown with the '
              'letter that writes it, and with how modern Hebrew says that '
              'letter where it differs.',
              style: text.bodyMedium,
            ),
            const SizedBox(height: 8),
            _SignGrid(
              signs: kSemiticSounds,
              selected: _sign,
              onSelect: _choose,
            ),
            const SizedBox(height: 28),
            para(
              'Each consonant is recorded between two a sounds, as in “aba”, '
              'so you can hear how it starts and ends. Modern Israeli speech '
              'merges some letters: ח and כ both sound like “Bach”, ט like ת, '
              'and ע is usually a catch in the throat or silent. The classical '
              'and older sounds are those reconstructed for biblical Hebrew '
              'and its relatives. No recording is given for the emphatic '
              'consonants (ṭ, ṣ, ṯ̣, ṣ́) because how they sounded is debated.',
              style: small,
            ),
            const SizedBox(height: 8),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Recordings: Peter Isotalo (consonants), tFighterPilot (ś) and '
                  'Denelson83 (vowels), from Wikimedia Commons, under ',
                  style: small,
                ),
                InkWell(
                  onTap: () => openExternalLink(
                    Uri.parse(
                      'https://creativecommons.org/licenses/by-sa/3.0/',
                    ),
                  ),
                  child: Text(
                    'CC BY-SA 3.0',
                    style: text.bodySmall?.copyWith(
                      color: theme.colorScheme.primary,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
                Text('.', style: text.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The glyph of a sign: a Hebrew letter or point, or an older sound's
/// transliteration in italic.
class SignGlyph extends StatelessWidget {
  const SignGlyph(this.sign, {super.key, required this.size, this.color});

  final SoundSign sign;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    sign.glyph,
    textDirection: sign.isOlder ? TextDirection.ltr : TextDirection.rtl,
    style: TextStyle(
      fontFamily: _hebrewFont,
      fontFamilyFallback: _hebrewFallback,
      fontStyle: sign.isOlder ? FontStyle.italic : null,
      fontSize: size,
      height: 1.2,
      color: color,
    ),
  );
}

/// The chosen sign's name, readings, play button and how it is made.
class SoundDetail extends StatelessWidget {
  const SoundDetail({
    super.key,
    required this.sign,
    required this.reading,
    required this.playing,
    required this.error,
    required this.onReading,
    required this.onPlay,
  });

  final SoundSign sign;
  final int reading;
  final bool playing;
  final String? error;
  final ValueChanged<int> onReading;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final muted = theme.colorScheme.onSurfaceVariant;
    final sound = sign.readings[reading].sound;
    final voicing = sound.manner == Manner.vowel
        ? null
        : sound.voiced
        ? 'Voiced: the vocal folds hum while it is said.'
        : sound.place == Place.glottal
        ? 'Made by the vocal folds themselves.'
        : 'Voiceless: the vocal folds stay apart; only breath.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SignGlyph(sign, size: 48),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(sign.name, style: text.titleLarge),
                  if (sign.writtenAs != null)
                    Text(
                      'Written ${sign.writtenAs} in Hebrew',
                      style: text.bodyMedium?.copyWith(
                        fontFamilyFallback: _hebrewFallback,
                      ),
                    ),
                  Text(
                    '[${sound.ipa}]  ${sound.summary}',
                    style: text.bodyMedium?.copyWith(color: muted),
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              tooltip: sound.audio == null ? 'No recording' : 'Play',
              iconSize: 32,
              onPressed: sound.audio == null ? null : onPlay,
              icon: Icon(playing ? Icons.graphic_eq : Icons.volume_up_outlined),
            ),
          ],
        ),
        if (sign.readings.length > 1) ...[
          const SizedBox(height: 12),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              for (final (i, r) in sign.readings.indexed)
                ButtonSegment(value: i, label: Text(r.label)),
            ],
            selected: {reading},
            onSelectionChanged: (s) => onReading(s.first),
          ),
        ] else ...[
          const SizedBox(height: 4),
          Text(
            sign.readings.first.label,
            style: text.labelMedium?.copyWith(color: muted),
          ),
        ],
        const SizedBox(height: 12),
        Text(sound.hint, style: text.bodyLarge),
        const SizedBox(height: 8),
        if (sound.place != Place.vowel)
          Text('Made with ${sound.place.parts}.', style: text.bodyMedium),
        Text(sound.manner.explanation, style: text.bodyMedium),
        if (voicing != null) Text(voicing, style: text.bodyMedium),
        if (sound.rounded && sound.place != Place.vowel)
          Text('The lips are rounded.', style: text.bodyMedium),
        if (sound.place == Place.vowel)
          Text(
            [
              'Tongue ${sound.high > .8
                  ? 'high'
                  : sound.high > .3
                  ? 'half-way up'
                  : 'low'}',
              sound.front > .7
                  ? 'pushed forward'
                  : sound.front < .3
                  ? 'pulled back'
                  : 'in the middle',
              sound.rounded ? 'lips rounded' : 'lips relaxed',
            ].join(', '),
            style: text.bodyMedium,
          ),
        if (sound.emphatic) ...[
          const SizedBox(height: 8),
          Text(
            'The second ring marks the throat, where the tongue root pulls '
            'back. No recording is given: the exact ancient sound is '
            'debated.',
            style: text.bodySmall?.copyWith(color: muted),
          ),
        ],
        if (error != null) ...[
          const SizedBox(height: 8),
          Text(
            error!,
            style: text.bodySmall?.copyWith(color: theme.colorScheme.error),
          ),
        ],
      ],
    );
  }
}

class _SignGrid extends StatelessWidget {
  const _SignGrid({
    required this.signs,
    required this.selected,
    required this.onSelect,
  });

  final List<SoundSign> signs;
  final SoundSign selected;
  final void Function(SoundSign) onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final s in signs)
          _SignTile(
            sign: s,
            selected: identical(s, selected),
            onTap: () => onSelect(s),
            theme: theme,
          ),
      ],
    );
  }
}

class _SignTile extends StatelessWidget {
  const _SignTile({
    required this.sign,
    required this.selected,
    required this.onTap,
    required this.theme,
  });

  final SoundSign sign;
  final bool selected;
  final VoidCallback onTap;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final cs = theme.colorScheme;
    return Tooltip(
      message: sign.name,
      child: Material(
        color: selected ? cs.primaryContainer : cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: SizedBox(
            width: 64,
            height: 68,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SignGlyph(
                  sign,
                  size: 26,
                  color: selected ? cs.onPrimaryContainer : cs.onSurface,
                ),
                Text(
                  sign.writtenAs ?? sign.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontFamilyFallback: _hebrewFallback,
                    fontSize: sign.isOlder ? 14 : null,
                    color: selected
                        ? cs.onPrimaryContainer
                        : cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
