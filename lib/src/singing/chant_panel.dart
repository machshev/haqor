import 'package:flutter/material.dart';

import 'chant_player.dart';
import 'chant_settings.dart';

/// The singing player's controls, along the foot of the reader: transport and
/// tempo always, the rest behind the tune button.
class ChantPanel extends StatefulWidget {
  const ChantPanel({
    super.key,
    required this.player,
    required this.bookName,
    this.onClose,
    this.onSheet,
  });

  final ChantPlayer player;
  final String bookName;

  /// Closes the player, and opens its sheet music; no button without them.
  final VoidCallback? onClose, onSheet;

  @override
  State<ChantPanel> createState() => _ChantPanelState();
}

class _ChantPanelState extends State<ChantPanel> {
  bool _open = false;

  ChantPlayer get _player => widget.player;
  ChantSettings get _settings => _player.settings;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _player,
    builder: (context, _) {
      final theme = Theme.of(context);
      return Material(
        elevation: 8,
        color: theme.colorScheme.surfaceContainer,
        child: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _heading(theme),
                    _transport(),
                    _slider(
                      'Tempo',
                      const ValueKey('chant-tempo'),
                      _settings.tempo,
                      ChantSettings.minTempo,
                      ChantSettings.maxTempo,
                      '${_settings.tempo.round()}',
                      (v) => _settings.copyWith(tempo: v),
                    ),
                    if (_open)
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: MediaQuery.sizeOf(context).height * 0.36,
                        ),
                        child: SingleChildScrollView(child: _controls(theme)),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _heading(ThemeData theme) {
    final verse = _player.current?.verse;
    return Row(
      children: [
        Text(
          '${widget.bookName} ${_player.chapter}${verse == null ? '' : ':$verse'}',
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _player.error != null
              ? Text(
                  _player.error!,
                  style: TextStyle(color: theme.colorScheme.error),
                )
              : ValueListenableBuilder(
                  valueListenable: _player.syllable,
                  builder: (context, at, _) {
                    final score = _player.score;
                    if (at == null || at >= score.length) {
                      return const SizedBox.shrink();
                    }
                    final sung = score[at];
                    return Text(
                      '${sung.text}  ${sung.notesOf(_settings.voice).map(noteName).join(' ')}',
                      key: const ValueKey('chant-syllable'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: sung.stressed ? FontWeight.bold : null,
                      ),
                    );
                  },
                ),
        ),
        if (widget.onSheet != null)
          IconButton(
            key: const ValueKey('chant-sheet'),
            icon: const Icon(Icons.library_music_outlined),
            tooltip: 'Sheet music',
            visualDensity: VisualDensity.compact,
            onPressed: widget.onSheet,
          ),
        if (widget.onClose != null)
          IconButton(
            key: const ValueKey('chant-close'),
            icon: const Icon(Icons.close),
            tooltip: 'Close the player',
            visualDensity: VisualDensity.compact,
            onPressed: widget.onClose,
          ),
      ],
    );
  }

  Widget _transport() => Row(
    children: [
      IconButton(
        key: const ValueKey('chant-previous'),
        icon: const Icon(Icons.skip_previous),
        tooltip: 'Previous verse',
        onPressed: () => _player.step(-1),
      ),
      IconButton.filled(
        key: const ValueKey('chant-play'),
        icon: Icon(_player.playing ? Icons.pause : Icons.play_arrow),
        tooltip: _player.playing ? 'Pause' : 'Sing',
        onPressed: _player.playing ? _player.pause : _player.play,
      ),
      IconButton(
        key: const ValueKey('chant-next'),
        icon: const Icon(Icons.skip_next),
        tooltip: 'Next verse',
        onPressed: () => _player.step(1),
      ),
      Expanded(
        child: ValueListenableBuilder(
          valueListenable: _player.syllable,
          builder: (context, at, _) {
            final last = _player.score.length - 1;
            return Slider(
              key: const ValueKey('chant-place'),
              max: last < 1 ? 1 : last.toDouble(),
              value: (at ?? 0).clamp(0, last < 1 ? 1 : last).toDouble(),
              onChanged: last < 1 ? null : (v) => _player.seek(v.round()),
              semanticFormatterCallback: (v) => 'Syllable ${v.round() + 1}',
            );
          },
        ),
      ),
      IconButton(
        key: const ValueKey('chant-loop'),
        icon: const Icon(Icons.repeat),
        isSelected: _player.loop,
        tooltip: _player.loop ? 'Stop repeating' : 'Repeat',
        onPressed: () => _player.setLoop(!_player.loop),
      ),
      IconButton(
        key: const ValueKey('chant-tune'),
        icon: const Icon(Icons.tune),
        isSelected: _open,
        tooltip: _open ? 'Fewer controls' : 'More controls',
        onPressed: () => setState(() => _open = !_open),
      ),
    ],
  );

  Widget _controls(ThemeData theme) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _kinds(theme),
      _range(),
      ..._tempoMarks(theme),
      const Divider(),
      _slider(
        'Stress length',
        const ValueKey('chant-stress'),
        _settings.stress,
        1,
        3,
        '×${_settings.stress.toStringAsFixed(1)}',
        (v) => _settings.copyWith(stress: v),
      ),
      _slider(
        'Pauses',
        const ValueKey('chant-pauses'),
        _settings.pauses,
        0,
        3,
        '×${_settings.pauses.toStringAsFixed(1)}',
        (v) => _settings.copyWith(pauses: v),
      ),
      _slider(
        'Slowing at breaks',
        const ValueKey('chant-easing'),
        _settings.easing,
        0,
        1,
        '${(_settings.easing * 100).round()}%',
        (v) => _settings.copyWith(easing: v),
      ),
      _slider(
        'Loud and soft',
        const ValueKey('chant-swell'),
        _settings.swell,
        0,
        2,
        '×${_settings.swell.toStringAsFixed(1)}',
        (v) => _settings.copyWith(swell: v),
      ),
      _switch(
        'Steady beat',
        'Stresses fall at even times',
        _settings.steadyBeat,
        (on) => _settings.copyWith(steadyBeat: on),
      ),
      _switch(
        'Drum on the stresses',
        null,
        _settings.drum,
        (on) => _settings.copyWith(drum: on),
      ),
      const Divider(),
      if (_settings.sound != ChantSound.harp) ..._voices(theme),
      ..._speech(theme),
      _homeNote(),
      _choices(
        'Sound',
        ChantSound.values,
        _settings.sound,
        (s) => s.label,
        (s) => _settings.copyWith(sound: s),
      ),
      _choices(
        'Instrument',
        ChantInstrument.values,
        _settings.instrument,
        (i) => i.label,
        (i) => _settings.copyWith(instrument: i),
      ),
      if (_settings.sound == ChantSound.both)
        _slider(
          'Instrument volume',
          const ValueKey('chant-harp'),
          _settings.harp,
          0,
          1,
          '${(_settings.harp * 100).round()}%',
          (v) => _settings.copyWith(harp: v),
        ),
      _choices(
        'Scale',
        ChantScale.values,
        _settings.scale,
        (s) => s.label,
        (s) => _settings.copyWith(scale: s),
      ),
      _choices(
        'Notes of the accents',
        ChantKey.values,
        _settings.key,
        (k) => k.label,
        // Choosing the shuffled key again shuffles it anew.
        (k) => _settings.copyWith(
          key: k,
          shuffle: k == ChantKey.shuffled && _settings.key == k
              ? _settings.shuffle + 1
              : null,
        ),
      ),
      _switch(
        'Sing the signs above the words',
        'Ornaments on the notes below',
        _settings.ornaments,
        (on) => _settings.copyWith(ornaments: on),
      ),
      if (_settings.ornaments)
        _slider(
          'Extra time for ornaments',
          const ValueKey('chant-flourish'),
          _settings.flourish,
          0,
          1,
          '+${_settings.flourish.toStringAsFixed(1)}',
          (v) => _settings.copyWith(flourish: v),
        ),
      _choices(
        'At selah',
        ChantSelah.values,
        _settings.selah,
        (s) => s.label,
        (s) => _settings.copyWith(selah: s),
      ),
      _switch(
        'Many voices answer',
        'At “for his kindness is for ever”, as in Psalm 136',
        _settings.manyVoices,
        (on) => _settings.copyWith(manyVoices: on),
      ),
      _switch(
        'Sing every silluq-shaped mark',
        'Off, only the one that ends the verse',
        _settings.everySilluq,
        (on) => _settings.copyWith(everySilluq: on),
      ),
      _switch(
        'Keep the verse in view',
        null,
        _settings.follow,
        (on) => _settings.copyWith(follow: on),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'An experiment. The notes follow Suzanne Haïk-Vantoura\'s reading '
          'of the accents: those under the words give the notes, those above '
          'adorn them. Our own tests of the notes found nothing that singles '
          'her key out from others, and the ornaments are untested. No accent '
          'is known to mark tempo, and Scripture never says how fast anything '
          'was sung: that is yours to try. '
          'Nor is loudness marked: the voice grows into each phrase and falls '
          'away at its break, lifting the stresses and the higher notes, as a '
          'singer might. The voice is built from recordings of a German '
          'speaker, Thorsten Müller, and the old sounds from a reader of '
          'Classical Arabic (the ClArTTS corpus).',
          style: theme.textTheme.bodySmall,
        ),
      ),
      Align(
        alignment: Alignment.centerRight,
        child: TextButton(
          key: const ValueKey('chant-reset'),
          onPressed: () => _player.update(const ChantSettings()),
          child: const Text('Reset these controls'),
        ),
      ),
    ],
  );

  /// How the words are said, which the sheet music follows too.
  List<Widget> _speech(ThemeData theme) => [
    _choices(
      'Pronunciation',
      ChantSpeech.values,
      _settings.speech,
      (s) => s.label,
      (s) => _settings.copyWith(speech: s),
    ),
    if (_settings.speech == ChantSpeech.old)
      Text(
        'Vav is w; ḥet, tet, ayin, tsadi and qof have their own sounds again '
        '(ḥ ṭ ʿ ṣ q), as in Arabic; and gimel, dalet and tav without a dot '
        'are soft (ḡ ḏ ṯ). The vowels are the same.',
        style: theme.textTheme.bodySmall,
      ),
  ];

  /// Who sings: one voice, or four in parts with the singer's own among them.
  List<Widget> _voices(ThemeData theme) {
    final harmony = _settings.harmony;
    return [
      _choices(
        harmony ? 'My voice' : 'Voice',
        ChantVoice.values,
        _settings.voice,
        (v) => v.label,
        (v) => harmony ? _settings.copyWith(voice: v) : _settings.sungBy(v),
      ),
      _switch(
        'Sing in harmony',
        'Four voices, the soprano with the melody',
        harmony,
        _settings.inHarmony,
      ),
      if (harmony) ...[
        _choices(
          'Hear',
          ChantBalance.values,
          _settings.balance,
          (b) => b.label,
          (b) => _settings.copyWith(balance: b),
        ),
        Text(
          'The harmony is our own, made to fit the melody. Scripture tells of '
          'many singing as one (2 Chronicles 5:13), and does not say whether '
          'they sang in parts.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    ];
  }

  /// In harmony the melody is always the soprano's, so an octave of home notes
  /// is all there is to choose from.
  Widget _homeNote() {
    final harmony = _settings.harmony;
    final low = harmony ? ChantSettings.minPlaced : ChantSettings.minTonic;
    final high = harmony ? low + 11 : ChantSettings.maxTonic;
    final home = _settings.placed.tonic;
    return _slider(
      'Home note',
      const ValueKey('chant-tonic'),
      home.toDouble(),
      low.toDouble(),
      high.toDouble(),
      noteName(home),
      (v) => _settings.copyWith(tonic: v.round() - (harmony ? 12 : 0)),
      divisions: high - low,
    );
  }

  /// Kinds of song to start from, and where Scripture describes the one chosen.
  Widget _kinds(ThemeData theme) {
    final chosen = ChantKind.values
        .where((k) => k.matches(_settings))
        .firstOrNull;
    final passages = chosen?.passages;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _choices(
          'Start from',
          ChantKind.values,
          chosen,
          (k) => k!.label,
          (k) => k!.of(_settings),
        ),
        if (passages != null)
          Text(
            '$passages. Its speed is our guess.',
            style: theme.textTheme.bodySmall,
          ),
      ],
    );
  }

  Widget _range() {
    final verses = _player.verses;
    if (verses.length < 2) return const SizedBox.shrink();
    final low = verses.first.verse, high = verses.last.verse;
    final first = _player.first.clamp(low, high);
    final last = _player.last.clamp(first, high);
    return _labelled(
      'Verses',
      RangeSlider(
        key: const ValueKey('chant-range'),
        min: low.toDouble(),
        max: high.toDouble(),
        divisions: high - low,
        values: RangeValues(first.toDouble(), last.toDouble()),
        onChanged: (r) => _player.setRange(r.start.round(), r.end.round()),
      ),
      first == last ? '$first' : '$first–$last',
    );
  }

  List<Widget> _tempoMarks(ThemeData theme) {
    final marks = _player.marks;
    return [
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          'Changes of tempo, each from its word until the next',
          style: theme.textTheme.labelLarge,
        ),
      ),
      for (final mark in marks)
        Row(
          children: [
            Expanded(
              child: _labelled(
                _markName(mark),
                Slider(
                  key: ValueKey('chant-mark-${mark.verse}-${mark.word}'),
                  min: TempoMark.minFactor,
                  max: TempoMark.maxFactor,
                  value: mark.factor,
                  onChanged: (v) => _player.setMark(mark.withFactor(v)),
                ),
                '×${mark.factor.toStringAsFixed(2)}',
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: 'Remove this change',
              visualDensity: VisualDensity.compact,
              onPressed: () => _player.removeMark(mark),
            ),
          ],
        ),
      Wrap(
        spacing: 8,
        children: [
          TextButton.icon(
            key: const ValueKey('chant-mark-verse'),
            icon: const Icon(Icons.add),
            label: const Text('From this verse'),
            onPressed: _player.current == null ? null : () => _mark(0),
          ),
          TextButton.icon(
            key: const ValueKey('chant-mark-word'),
            icon: const Icon(Icons.add),
            label: const Text('From this word'),
            onPressed: _player.current == null
                ? null
                : () => _mark(_player.word.value ?? 0),
          ),
          if (marks.isNotEmpty)
            TextButton(
              onPressed: _player.clearMarks,
              child: const Text('Remove all'),
            ),
        ],
      ),
    ];
  }

  /// Marks a change from [word] of the verse being sung, at the tempo it has
  /// already, for the slider to move.
  void _mark(int word) {
    final verse = _player.current!.verse;
    _player.setMark(
      TempoMark(
        book: _player.book,
        chapter: _player.chapter,
        verse: verse,
        word: word,
        factor: _player.tempoAt(verse, word),
      ),
    );
  }

  String _markName(TempoMark mark) {
    final verse = _player.verses
        .where((v) => v.verse == mark.verse)
        .firstOrNull;
    final sounds = verse?.syllables
        .where((s) => s.word == mark.word)
        .map((s) => '${s.onset}${s.vowel}${s.coda}')
        .join();
    return 'v${mark.verse} ${sounds ?? ''}';
  }

  Widget _labelled(String label, Widget control, String value) => Row(
    children: [
      SizedBox(
        width: 112,
        child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
      ),
      Expanded(child: control),
      SizedBox(width: 52, child: Text(value, textAlign: TextAlign.end)),
    ],
  );

  Widget _slider(
    String label,
    Key key,
    double value,
    double min,
    double max,
    String shown,
    ChantSettings Function(double) change, {
    int? divisions,
  }) => _labelled(
    label,
    Slider(
      key: key,
      min: min,
      max: max,
      divisions: divisions,
      value: value.clamp(min, max),
      onChanged: (v) => _player.update(change(v)),
    ),
    shown,
  );

  Widget _switch(
    String title,
    String? subtitle,
    bool value,
    ChantSettings Function(bool) change,
  ) => SwitchListTile(
    dense: true,
    contentPadding: EdgeInsets.zero,
    title: Text(title),
    subtitle: subtitle == null ? null : Text(subtitle),
    value: value,
    onChanged: (on) => _player.update(change(on)),
  );

  Widget _choices<T>(
    String label,
    List<T> values,
    T chosen,
    String Function(T) name,
    ChantSettings Function(T) change,
  ) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Wrap(
      spacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(label),
        for (final value in values)
          ChoiceChip(
            label: Text(name(value)),
            selected: value == chosen,
            onSelected: (_) => _player.update(change(value)),
          ),
      ],
    ),
  );
}
