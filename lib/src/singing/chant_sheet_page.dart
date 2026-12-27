import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_settings.dart' show kFontFamilies;
import '../bindings/bindings.dart';
import '../prefs_read.dart';
import 'chant_instrument.dart';
import 'chant_notation.dart';
import 'chant_panel.dart';
import 'chant_player.dart';
import 'chant_settings.dart';
import 'chant_sheet.dart';

const _wordsKey = 'chant_sheet_words';
const _sizeKey = 'chant_sheet_size';
const _partKey = 'chant_sheet_part';

/// Whose music is shown: the four voices' together, one voice's, or an
/// instrument's.
enum _Part {
  pairs('Four voices, two staves', null),
  all('Four voices, four staves', null),
  voice('Voice', null),
  lyre('Lyre', ChantInstrument.lyre),
  flute('Flute', ChantInstrument.flute);

  const _Part(this.label, this.instrument);
  final String label;
  final ChantInstrument? instrument;

  bool get four => this == all || this == pairs;
}

/// The sheet music of the verses [player] sings, with their words under the
/// notes. It lights each syllable as it is sung, and sings from one tapped.
class ChantSheetPage extends StatefulWidget {
  const ChantSheetPage({
    super.key,
    required this.player,
    required this.bookName,
  });

  final ChantPlayer player;
  final String bookName;

  @override
  State<ChantSheetPage> createState() => _ChantSheetPageState();
}

class _ChantSheetPageState extends State<ChantSheetPage> {
  static const _minSize = 5.0, _maxSize = 12.0;

  final _scroll = ScrollController();
  SheetWords _words = SheetWords.both;
  _Part _chosen = _Part.pairs;

  /// The part shown: without harmony there is but one voice.
  _Part get _part =>
      _chosen.four && !_player.settings.harmony ? _Part.voice : _chosen;

  /// The distance between two staff lines.
  double _size = 7;
  String _hebrewFont = kFontFamilies.first;

  SheetInk? _ink;
  List<SheetVerse> _sheet = const [];

  /// What [_sheet] was made from.
  Object? _made;

  /// The verse and line last brought into view.
  (int, int)? _shown;

  ChantPlayer get _player => widget.player;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    _player.addListener(_follow);
    _player.syllable.addListener(_follow);
  }

  @override
  void dispose() {
    _player.removeListener(_follow);
    _player.syllable.removeListener(_follow);
    _scroll.dispose();
    _ink?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      final words = prefs.readString(_wordsKey);
      _words =
          SheetWords.values.where((w) => w.name == words).firstOrNull ?? _words;
      final size = double.tryParse(prefs.readString(_sizeKey) ?? '');
      if (size != null && size >= _minSize && size <= _maxSize) _size = size;
      final part = prefs.readString(_partKey);
      _chosen =
          _Part.values.where((p) => p.name == part).firstOrNull ?? _chosen;
      final font = prefs.readString('font_family');
      if (kFontFamilies.contains(font)) _hebrewFont = font!;
    });
  }

  void _save(String key, String value) => unawaited(
    SharedPreferences.getInstance().then((p) => p.setString(key, value)),
  );

  void _resize(double by) {
    setState(() => _size = (_size + by).clamp(_minSize, _maxSize));
    _save(_sizeKey, '$_size');
  }

  /// In harmony, the voice's part is that of the singer's own voice.
  String _partName(_Part part) =>
      part == _Part.voice && _player.settings.harmony
      ? _player.settings.voice.label
      : part.label;

  /// Shows a part, and has its instrument play or the four voices sing.
  void _choose(_Part part) {
    setState(() => _chosen = part);
    _save(_partKey, part.name);
    final settings = _player.settings;
    if (part.four && !settings.harmony) {
      _player.update(settings.inHarmony(true));
    }
    final instrument = part.instrument;
    if (instrument == null) return;
    _player.update(
      settings.copyWith(
        instrument: instrument,
        sound: settings.sound == ChantSound.voice ? ChantSound.both : null,
      ),
    );
  }

  /// Writes the music out again if anything it shows has changed.
  void _write(
    double width,
    Color color,
    Color missing,
    Color own,
    String? font,
  ) {
    final instrument = _part.instrument;
    final placed = _player.settings.placed;
    final s = instrument == null ? placed : settingsFor(instrument, placed);
    // The voice's part in harmony; an instrument has the melody.
    final mine = instrument == null && s.harmony ? s.voice : ChantVoice.soprano;
    final voices = _part.four ? ChantVoice.values.reversed.toList() : [mine];
    final marks = _player.marks;
    final made = (
      (_player.verses, _player.first, _player.last),
      (_part, width, color, missing, own, font, _size, _words, _hebrewFont),
      (s.tempo, s.stress, s.pauses, s.flourish, s.ornaments),
      (s.instrument, s.tonic, s.key, s.shuffle, s.scale, s.selah, s.manyVoices),
      (s.harmony, mine),
      marks.map((m) => '${m.toJson()}').join(),
    );
    if (made == _made) return;
    _made = made;
    _shown = null;
    var ink = _ink;
    if (ink == null ||
        ink.space != _size ||
        ink.color != color ||
        ink.missing != missing ||
        ink.own != own ||
        ink.font != font ||
        ink.words != _words ||
        ink.hebrewFont != _hebrewFont) {
      ink?.dispose();
      ink = _ink = SheetInk(
        space: _size,
        color: color,
        missing: missing,
        own: own,
        font: font,
        hebrewFont: _hebrewFont,
        words: _words,
      );
    }
    final spellings = {
      for (final poetic in [true, false])
        poetic: [
          for (final voice in voices)
            Spelling(
              s,
              poetic: poetic,
              clef: instrument == null && s.harmony
                  ? _part == _Part.pairs && voice == ChantVoice.tenor
                        // On one staff with the bass.
                        ? StaffClef.bass
                        : StaffClef.of(voice)
                  : null,
            ),
        ],
    };
    final tunings = {
      for (final poetic in [true, false])
        poetic: LyreTuning(placed, poetic: poetic),
    };
    final range = instrument == null ? null : rangeOf(instrument);
    bool has(StaffNote note, bool poetic) => _part == _Part.lyre
        ? tunings[poetic]!.plays(note)
        : range == null || (note.midi >= range.$1 && note.midi <= range.$2);
    double tempoAt(int verse, int word) =>
        s.tempo *
        (marks.where((m) => m.startsBy(verse, word)).lastOrNull?.factor ?? 1);
    double? tempo;
    var answering = false;
    _sheet = [
      for (final ChantVerseEntry verse in _player.verses)
        if (verse.verse >= _player.first && verse.verse <= _player.last)
          () {
            final parts = [
              for (final (i, voice) in voices.indexed)
                SheetPart(
                  writeVerse(
                    verse,
                    s,
                    spellings[verse.poetic]![i],
                    tempoOf: (word) => tempoAt(verse.verse, word),
                    tempoBefore: tempo,
                    answeringBefore: answering,
                    part: voice,
                  ),
                  spellings[verse.poetic]![i],
                  label: voice.label[0],
                  own: voices.length > 1 && voice == mine,
                  joined:
                      _part == _Part.pairs &&
                      (voice == ChantVoice.alto || voice == ChantVoice.bass),
                ),
            ];
            tempo = tempoAt(verse.verse, verse.syllables.last.word);
            answering = s.manyVoices && verse.syllables.last.refrain;
            return SheetVerse(
              number: verse.verse,
              parts: parts,
              ink: ink!,
              width: width,
              has: (note) => has(note, verse.poetic),
            );
          }(),
    ];
  }

  /// Brings the line being sung into view when the singing reaches it.
  void _follow() {
    if (!mounted || !_scroll.hasClients || !_player.settings.follow) return;
    final at = _player.syllable.value;
    final number = _player.current?.verse;
    final index = _sheet.indexWhere((v) => v.number == number);
    if (at == null || index < 0 || _sheet[index].lines.isEmpty) return;
    final verse = _sheet[index];
    final line = verse.lineOf(at);
    final now = (number!, verse.lines.indexOf(line));
    if (now == _shown) return;
    _shown = now;
    final above = _sheet
        .take(index)
        .fold(
          _listPadding + (_aboutKey.currentContext?.size?.height ?? 0),
          (sum, v) => sum + v.height,
        );
    final position = _scroll.position;
    final (top, bottom) = (above + line.top, above + line.bottom);
    // The next line shows too, to read ahead.
    final ahead = bottom + (line.bottom - line.top);
    if (top >= position.pixels &&
        ahead <= position.pixels + position.viewportDimension) {
      return;
    }
    unawaited(
      _scroll.animateTo(
        (top - 8).clamp(0, position.maxScrollExtent),
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      ),
    );
  }

  static const _listPadding = 12.0;
  final _aboutKey = GlobalKey();

  /// How the instrument is tuned for the passage, and what it cannot play.
  Widget _about(ThemeData theme) {
    final settings = _player.settings;
    final kinds = {
      for (final v in _player.verses)
        if (v.verse >= _player.first && v.verse <= _player.last) v.poetic,
    };
    final amiss = _sheet.fold(0, (sum, v) => sum + v.amiss);
    final octaves = octavesUp(_part.instrument!, settings.placed);
    final easier = _part == _Part.lyre && kinds.length == 1
        ? easierHomeNote(settings, poetic: kinds.single)
        : null;
    String tuning(bool poetic) {
      final directions = LyreTuning(settings, poetic: poetic).directions;
      return directions.isEmpty ? 'as it is' : directions;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_part == _Part.lyre) ...[
            Text(
              'Lyre of sixteen strings, G3 to A5, tuned in C',
              style: theme.textTheme.titleSmall,
            ),
            if (kinds.length == 1)
              Text('Retune: ${tuning(kinds.single)}')
            else ...[
              Text('Retune for the prose verses: ${tuning(false)}'),
              Text('Retune for the poetic verses: ${tuning(true)}'),
            ],
          ] else
            Text(
              'Flute, written as it sounds, from C4',
              style: theme.textTheme.titleSmall,
            ),
          if (octaves > 0)
            Text(
              octaves == 1
                  ? 'It plays an octave above the voice.'
                  : 'It plays $octaves octaves above the voice.',
            ),
          if (amiss > 0)
            Text(
              '$amiss ${amiss == 1 ? 'note it does not have is' : 'notes it does not have are'} '
              'marked in this colour.',
              style: TextStyle(color: theme.colorScheme.error),
            ),
          if (easier != null)
            TextButton(
              key: const ValueKey('sheet-easier'),
              onPressed: () => _player.update(settings.copyWith(tonic: easier)),
              child: Text(
                'Fewer strings to retune: home note ${noteName(easier)}',
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: ListenableBuilder(
        listenable: _player,
        builder: (_, _) => Text('${widget.bookName} ${_player.chapter}'),
      ),
      actions: [
        IconButton(
          key: const ValueKey('sheet-smaller'),
          icon: const Icon(Icons.zoom_out),
          tooltip: 'Smaller',
          onPressed: _size <= _minSize ? null : () => _resize(-1),
        ),
        IconButton(
          key: const ValueKey('sheet-larger'),
          icon: const Icon(Icons.zoom_in),
          tooltip: 'Larger',
          onPressed: _size >= _maxSize ? null : () => _resize(1),
        ),
        PopupMenuButton<_Part>(
          key: const ValueKey('sheet-part'),
          icon: const Icon(Icons.piano),
          tooltip: 'Whose part: ${_partName(_part)}',
          initialValue: _part,
          onSelected: _choose,
          itemBuilder: (_) => [
            for (final part in _Part.values)
              PopupMenuItem(value: part, child: Text(_partName(part))),
          ],
        ),
        PopupMenuButton<SheetWords>(
          key: const ValueKey('sheet-words'),
          icon: const Icon(Icons.lyrics_outlined),
          tooltip: 'Words under the notes',
          initialValue: _words,
          onSelected: (words) {
            setState(() => _words = words);
            _save(_wordsKey, words.name);
          },
          itemBuilder: (_) => [
            for (final words in SheetWords.values)
              PopupMenuItem(value: words, child: Text(words.label)),
          ],
        ),
      ],
    ),
    bottomNavigationBar: ChantPanel(player: _player, bookName: widget.bookName),
    body: SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) => ListenableBuilder(
          listenable: _player,
          builder: (context, _) => _music(context, constraints.maxWidth),
        ),
      ),
    ),
  );

  Widget _music(BuildContext context, double available) {
    if (_player.verses.isEmpty) {
      return Center(
        child: _player.loading
            ? const CircularProgressIndicator()
            : Text(_player.error ?? ''),
      );
    }
    final colors = Theme.of(context).colorScheme;
    final width = available.clamp(200.0, 1000.0) - 32;
    final fresh = _made;
    _write(
      width,
      colors.onSurface,
      colors.error,
      colors.primary,
      Theme.of(context).textTheme.bodyMedium?.fontFamily,
    );
    if (_made != fresh) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _follow());
    }
    final now = _player.score.isEmpty ? null : _player.current?.verse;
    return CustomScrollView(
      controller: _scroll,
      slivers: [
        const SliverPadding(padding: EdgeInsets.only(top: _listPadding)),
        if (_part.instrument != null)
          SliverToBoxAdapter(
            child: Center(
              child: SizedBox(
                key: _aboutKey,
                width: width,
                child: _about(Theme.of(context)),
              ),
            ),
          ),
        SliverVariedExtentList.builder(
          itemCount: _sheet.length,
          itemExtentBuilder: (i, _) =>
              i < _sheet.length ? _sheet[i].height : null,
          itemBuilder: (context, i) {
            final verse = _sheet[i];
            return Center(
              child: Semantics(
                label:
                    'Verse ${verse.number}, '
                    '${verse.lines.expand((l) => l.syllables).map((s) => s.written.sounds + (s.written.endsWord ? ' ' : '')).join()}',
                child: GestureDetector(
                  key: ValueKey('sheet-verse-${verse.number}'),
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (tap) {
                    final at = verse.syllableAt(tap.localPosition);
                    if (at != null) _player.goTo(verse.number, at);
                  },
                  child: CustomPaint(
                    size: Size(width, verse.height),
                    painter: SheetLightPainter(
                      verse,
                      now == verse.number ? _player.syllable : null,
                      colors.primaryContainer,
                    ),
                    child: RepaintBoundary(
                      child: CustomPaint(
                        size: Size(width, verse.height),
                        painter: SheetPainter(verse),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        SliverToBoxAdapter(
          child: Center(
            child: Container(
              width: width,
              padding: const EdgeInsets.only(top: 8, bottom: 24),
              child: Text(
                _note(_player.settings),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _note(ChantSettings settings) =>
      'An experiment, not a recovered melody. '
      '${settings.key == ChantKey.haikVantoura ? 'The notes follow Suzanne '
                'Haïk-Vantoura\'s reading of the accents. ' : ''}'
      'The accents give no lengths: a quarter note is a plain syllable, and '
      'the rest come from the stress and pause controls, to the nearest note. '
      'Slowing at breaks${settings.steadyBeat ? ' and the steady beat are' : ' is'} '
      'heard but not written. A single bar line is the verse\'s main break. '
      'The Hebrew syllables run left to right with the notes, each read right '
      'to left.'
      '${settings.harmony ? ' The parts under the melody are our own.' : ''}';
}
