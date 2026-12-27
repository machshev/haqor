import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_settings.dart' show kFontFamilies;
import '../bindings/bindings.dart';
import '../prefs_read.dart';
import 'chant_notation.dart';
import 'chant_panel.dart';
import 'chant_player.dart';
import 'chant_settings.dart';
import 'chant_sheet.dart';

const _wordsKey = 'chant_sheet_words';
const _sizeKey = 'chant_sheet_size';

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

  /// Writes the music out again if anything it shows has changed.
  void _write(double width, Color color, String? font) {
    final s = _player.settings;
    final marks = _player.marks;
    final made = (
      (_player.verses, _player.first, _player.last),
      (width, color, font, _size, _words, _hebrewFont),
      (s.tempo, s.stress, s.pauses, s.flourish, s.ornaments),
      (s.tonic, s.key, s.shuffle, s.scale, s.selah, s.manyVoices),
      marks.map((m) => '${m.toJson()}').join(),
    );
    if (made == _made) return;
    _made = made;
    _shown = null;
    var ink = _ink;
    if (ink == null ||
        ink.space != _size ||
        ink.color != color ||
        ink.font != font ||
        ink.words != _words ||
        ink.hebrewFont != _hebrewFont) {
      ink?.dispose();
      ink = _ink = SheetInk(
        space: _size,
        color: color,
        font: font,
        hebrewFont: _hebrewFont,
        words: _words,
      );
    }
    final spellings = {
      for (final poetic in [true, false]) poetic: Spelling(s, poetic: poetic),
    };
    double tempoAt(int verse, int word) =>
        s.tempo *
        (marks.where((m) => m.startsBy(verse, word)).lastOrNull?.factor ?? 1);
    double? tempo;
    var answering = false;
    _sheet = [
      for (final ChantVerseEntry verse in _player.verses)
        if (verse.verse >= _player.first && verse.verse <= _player.last)
          () {
            final written = writeVerse(
              verse,
              s,
              spellings[verse.poetic]!,
              tempoOf: (word) => tempoAt(verse.verse, word),
              tempoBefore: tempo,
              answeringBefore: answering,
            );
            tempo = tempoAt(verse.verse, verse.syllables.last.word);
            answering = s.manyVoices && verse.syllables.last.refrain;
            return SheetVerse(
              number: verse.verse,
              syllables: written,
              spelling: spellings[verse.poetic]!,
              ink: ink!,
              width: width,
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
        .fold(_listPadding, (sum, v) => sum + v.height);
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
      'to left.';
}
