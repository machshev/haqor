import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../bindings/bindings.dart';
import '../prefs_read.dart';
import 'chant_instrument.dart';
import 'chant_output.dart';
import 'chant_score.dart';
import 'chant_settings.dart';
import 'chant_voice.dart';
import 'singer.dart';

const _settingsKey = 'chant_settings';
const _marksKey = 'chant_tempo_marks';

const _voiceAsset = 'assets/audio/voice/singer.bin';

/// Sings [job] away from the interface, in the voice the app carries.
@visibleForTesting
Future<Uint8List> renderAside(ChantRender job) async {
  final voice = await rootBundle.load(_voiceAsset);
  return compute(_renderIn, (job, Uint8List.sublistView(voice)));
}

Uint8List _renderIn((ChantRender, Uint8List) work) =>
    renderChant(work.$1, SingerVoice.read(work.$2));

/// Sings verses of a chapter by their accents, one sound a verse.
///
/// A change to the settings or the tempo marks is heard at once: the verse is
/// made again from the syllable reached. Listeners hear of everything but the
/// place within the verse, which [syllable] and [word] tell.
class ChantPlayer extends ChangeNotifier {
  ChantPlayer({
    void Function(GetChant request)? sendRequest,
    ChantOutput Function()? output,
    Future<Uint8List> Function(ChantRender job)? render,
    Stopwatch? clock,
  }) : _send = sendRequest ?? ((r) => r.sendSignalToRust()),
       _makeOutput = output ?? AudioChantOutput.new,
       _render = render ?? renderAside,
       _clock = clock ?? Stopwatch() {
    _replies = Chant.rustSignalStream.listen((pack) => _received(pack.message));
  }

  final void Function(GetChant request) _send;
  final ChantOutput Function() _makeOutput;
  final Future<Uint8List> Function(ChantRender job) _render;
  late final StreamSubscription<Object?> _replies;

  /// The player last set going: only one sings at a time.
  static ChantPlayer? _singing;
  static int _nextRequest = 1;

  ChantOutput? _output;
  final List<StreamSubscription<Object?>> _outputEvents = [];
  Timer? _ticker, _pending, _timeout;
  int _request = 0;
  bool _disposed = false;

  /// 1-based book, as the database counts, and chapter; zero before the first
  /// [open].
  int get book => _book;
  int get chapter => _chapter;
  int _book = 0, _chapter = 0;

  List<ChantVerseEntry> get verses => _verses;
  List<ChantVerseEntry> _verses = const [];

  /// The verses sung, as verse numbers, and whether they begin again at the
  /// end.
  int get first => _first;
  int get last => _last;
  int _first = 1, _last = 1;
  bool get loop => _loop;
  bool _loop = false;

  bool get playing => _playing;
  bool _playing = false;
  bool get loading => _loading;
  bool _loading = false;
  String? get error => _error;
  String? _error;

  ChantSettings get settings => _settings;
  ChantSettings _settings = const ChantSettings();
  List<TempoMark> _marks = [];
  Future<void>? _loaded;

  int _index = 0;
  ChantVerseEntry? get current =>
      _index < _verses.length ? _verses[_index] : null;

  /// The syllable being sung, as an index into the verse's, and the lexical
  /// position of its word.
  final ValueNotifier<int?> syllable = ValueNotifier(null);
  final ValueNotifier<int?> word = ValueNotifier(null);

  /// The verse as it is being sung now.
  List<SungSyllable> get score => _score;
  List<SungSyllable> _score = const [];

  /// Whether the sound made no longer matches the settings or the place.
  bool _stale = true;

  /// Counts the sounds asked for, so that a late one is dropped.
  int _run = 0;
  ({int index, Object made, Future<Uint8List> sound})? _ahead;

  /// Seconds into the verse at which the clock was last set.
  double _from = 0;

  /// Where the sound playing starts in the verse.
  double _origin = 0;
  final Stopwatch _clock;
  double get _time => _from + _clock.elapsedMicroseconds / 1e6;

  /// Opens verses [first] to [last] of a chapter (all of it, without them)
  /// and sings.
  Future<void> open(int book, int chapter, {int? first, int? last}) async {
    await (_loaded ??= _load());
    if (_disposed) return;
    _halt();
    _book = book;
    _chapter = chapter;
    _verses = const [];
    _score = const [];
    _index = 0;
    _first = first ?? 1;
    _last = last ?? 999;
    _playing = true;
    _ask();
  }

  void _ask() {
    _request = _nextRequest++;
    _loading = true;
    _error = null;
    _timeout?.cancel();
    _timeout = Timer(const Duration(seconds: 10), () {
      if (_loading) _fail('The chapter did not load.');
    });
    _send(
      GetChant(
        requestId: _request,
        book: _book,
        chapter: _chapter,
        finalSilluqOnly: !_settings.everySilluq,
        oldSounds: _settings.speech == ChantSpeech.old,
      ),
    );
    notifyListeners();
  }

  void _received(Chant chant) {
    if (_disposed || chant.requestId != _request) return;
    _timeout?.cancel();
    _loading = false;
    final again = _verses.isNotEmpty;
    _verses = [
      for (final v in chant.verses)
        if (v.syllables.isNotEmpty) v,
    ];
    if (_verses.isEmpty) return _fail('There are no accents to sing here.');
    _ahead = null;
    _stale = true;
    if (!again) {
      _first = _first.clamp(_verses.first.verse, _verses.last.verse);
      _last = _last.clamp(_first, _verses.last.verse);
      _index = _indexOf(_first);
    }
    notifyListeners();
    if (_playing) unawaited(_sing(_index, again ? syllable.value ?? 0 : 0));
  }

  /// The index of [verse], or of the next there is.
  int _indexOf(int verse) {
    final at = _verses.indexWhere((v) => v.verse >= verse);
    return at < 0 ? _verses.length - 1 : at;
  }

  /// What the sound of a verse depends on, to know one made ahead is wanted.
  Object _made() => (_settings, _marks);

  List<SungSyllable> _scoreOf(int index) {
    final verse = _verses[index];
    return scoreVerse(
      verse,
      _settings,
      tempoOf: (word) => tempoAt(verse.verse, word),
    );
  }

  Future<Uint8List> _sound(List<SungSyllable> score) => _render((
    score: score,
    singers: _settings.singers,
    sound: _settings.sound,
    drum: _settings.drum,
    instrument: _settings.instrument,
    octaves: octavesUp(_settings.instrument, _settings.placed),
    harp: _settings.harp,
  ));

  /// Sings the verse at [index] from [syllable] on. What is already sounding
  /// goes on until the new sound is ready, if it is the same verse.
  Future<void> _sing(int index, int from) async {
    final run = ++_run;
    _pending?.cancel();
    if (_singing != this) _singing?.pause();
    _singing = this;
    if (index != _index || _score.isEmpty) {
      _stopClock();
      _index = index;
      _score = _scoreOf(index);
      _show(from);
      notifyListeners();
    }
    final score = _scoreOf(index);
    final start = from.clamp(0, score.length - 1);
    final made = _made();
    final ahead = _ahead;
    try {
      final sound =
          ahead != null &&
              ahead.index == index &&
              ahead.made == made &&
              start == 0
          ? await ahead.sound
          : await _sound(score.sublist(start));
      if (_disposed || run != _run || !_playing) return;
      final output = _output ??= _open();
      await output.play(sound);
      if (_disposed || run != _run) return;
      if (!_playing) {
        await output.pause();
        return;
      }
    } catch (e) {
      debugPrint('singing failed: $e');
      if (run == _run) _fail('Could not play the singing.');
      return;
    }
    _stale = false;
    _error = null;
    _score = score;
    _origin = _from = score[start].start;
    _clock
      ..reset()
      ..start();
    _show(start);
    _ticker ??= Timer.periodic(
      const Duration(milliseconds: 33),
      (_) => _tick(),
    );
    notifyListeners();
    // Make the next verse while this one is sung.
    final next = _next(index);
    if (next != null && _ahead?.index != next || _ahead?.made != made) {
      _ahead = next == null
          ? null
          : (index: next, made: made, sound: _sound(_scoreOf(next))..ignore());
    }
  }

  ChantOutput _open() {
    final output = _makeOutput();
    _outputEvents
      ..add(
        output.position.listen((p) {
          if (!_playing || _stale || !_clock.isRunning) return;
          final at = _origin + p.inMicroseconds / 1e6;
          // The player reports only now and then, so its own clock runs on
          // between, set right when the two part.
          if ((at - _time).abs() > 0.06) {
            _from = at;
            _clock.reset();
          }
          _tick();
        }),
      )
      ..add(output.complete.listen((_) => _finished()));
    return output;
  }

  int? _next(int index) {
    if (index + 1 < _verses.length && _verses[index + 1].verse <= _last) {
      return index + 1;
    }
    return _loop ? _indexOf(_first) : null;
  }

  void _finished() {
    if (!_playing || !_clock.isRunning) return;
    final next = _next(_index);
    _stopClock();
    if (next != null) {
      // One verse over and over is the same verse from its start.
      _show(0);
      unawaited(_sing(next, 0));
      return;
    }
    _playing = false;
    _stale = true;
    _index = _indexOf(_first);
    _score = const [];
    _show(null);
    notifyListeners();
  }

  void _tick() {
    if (!_clock.isRunning) return;
    final at = syllableAt(_score, _time);
    if (at != null) _show(at);
  }

  void _show(int? at) {
    syllable.value = at;
    word.value = at == null || at >= _score.length ? null : _score[at].word;
  }

  void _stopClock() {
    _ticker?.cancel();
    _ticker = null;
    _clock.stop();
  }

  void pause() {
    if (!_playing) return;
    _tick();
    _playing = false;
    _pending?.cancel();
    if (_clock.isRunning) {
      _from = _time;
      _stopClock();
      _clock.reset();
      _output?.pause().ignore();
    }
    // Drops a sound still being made.
    _run++;
    notifyListeners();
  }

  void play() {
    if (_playing || _book == 0) return;
    _playing = true;
    _error = null;
    if (_verses.isEmpty) return _ask();
    if (_stale) {
      unawaited(_sing(_index, syllable.value ?? 0));
    } else {
      if (_singing != this) _singing?.pause();
      _singing = this;
      _output?.resume().ignore();
      _clock.start();
      _ticker ??= Timer.periodic(
        const Duration(milliseconds: 33),
        (_) => _tick(),
      );
    }
    notifyListeners();
  }

  /// Stops and forgets the passage.
  void close() {
    _halt();
    _book = _chapter = 0;
    _verses = const [];
    _score = const [];
    notifyListeners();
  }

  void _halt() {
    _run++;
    _request = 0;
    _pending?.cancel();
    _timeout?.cancel();
    _stopClock();
    _playing = _loading = false;
    _stale = true;
    _ahead = null;
    _error = null;
    _show(null);
    _output?.stop().ignore();
  }

  void _fail(String message) {
    _halt();
    _error = message;
    notifyListeners();
  }

  /// Moves [by] verses, within the passage sung.
  void step(int by) {
    if (_verses.isEmpty) return;
    final to = (_index + by).clamp(_indexOf(_first), _indexOf(_last));
    _goTo(to, 0);
  }

  /// Moves to a syllable of the verse being sung.
  void seek(int syllable) => _goTo(_index, syllable);

  /// Moves to a syllable of [verse], one of those being sung.
  void goTo(int verse, int syllable) {
    if (_verses.isNotEmpty) _goTo(_indexOf(verse), syllable);
  }

  void _goTo(int index, int from) {
    if (_verses.isEmpty) return;
    _stale = true;
    if (_playing) {
      unawaited(_sing(index, from));
      return;
    }
    _index = index;
    _score = _scoreOf(index);
    _show(from);
    notifyListeners();
  }

  void setRange(int first, int last) {
    if (_verses.isEmpty) return;
    _first = first;
    _last = last;
    _ahead = null;
    final verse = current?.verse ?? first;
    if (verse < first || verse > last) return _goTo(_indexOf(first), 0);
    notifyListeners();
  }

  void setLoop(bool loop) {
    _loop = loop;
    notifyListeners();
  }

  void update(ChantSettings settings) {
    final old = _settings;
    _settings = settings;
    _save(_settingsKey, jsonEncode(settings.toJson()));
    final other =
        old.everySilluq != settings.everySilluq ||
        old.speech != settings.speech;
    if (other && _verses.isNotEmpty) {
      _ask();
    } else if (old.follow == settings.follow) {
      _changed();
    }
    notifyListeners();
  }

  /// Makes the sound again, once a slider has come to rest for a moment.
  void _changed() {
    _stale = true;
    _ahead = null;
    _pending?.cancel();
    if (!_playing || _verses.isEmpty) return;
    _pending = Timer(const Duration(milliseconds: 120), () {
      if (_playing) unawaited(_sing(_index, syllable.value ?? 0));
    });
  }

  /// The chapter's tempo marks, in order.
  List<TempoMark> get marks =>
      _marks.where((m) => m.book == _book && m.chapter == _chapter).toList()
        ..sort(
          (a, b) => a.verse != b.verse
              ? a.verse.compareTo(b.verse)
              : a.word.compareTo(b.word),
        );

  /// How many times the settings' tempo a word is sung at.
  double tempoAt(int verse, int word) =>
      marks.where((m) => m.startsBy(verse, word)).lastOrNull?.factor ?? 1;

  /// Marks a change of tempo, in place of any at the same word.
  void setMark(TempoMark mark) =>
      _setMarks([..._marks.where((m) => !m.samePlace(mark)), mark]);

  void removeMark(TempoMark mark) =>
      _setMarks(_marks.where((m) => !m.samePlace(mark)).toList());

  void clearMarks() => _setMarks(
    _marks.where((m) => m.book != _book || m.chapter != _chapter).toList(),
  );

  void _setMarks(List<TempoMark> marks) {
    _marks = marks;
    _save(_marksKey, jsonEncode([for (final m in marks) m.toJson()]));
    _changed();
    notifyListeners();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final settings = prefs.readString(_settingsKey);
      if (settings != null) {
        _settings = ChantSettings.fromJson(
          (jsonDecode(settings) as Map).cast<String, Object?>(),
        );
      }
      final marks = prefs.readString(_marksKey);
      if (marks != null) {
        _marks = (jsonDecode(marks) as List)
            .map(TempoMark.fromJson)
            .nonNulls
            .toList();
      }
    } catch (e) {
      debugPrint('singing settings not read: $e');
    }
  }

  void _save(String key, String value) => unawaited(
    SharedPreferences.getInstance().then((p) => p.setString(key, value)),
  );

  @override
  void dispose() {
    _halt();
    _disposed = true;
    if (_singing == this) _singing = null;
    unawaited(_replies.cancel());
    for (final events in _outputEvents) {
      unawaited(events.cancel());
    }
    _output?.dispose().ignore();
    syllable.dispose();
    word.dispose();
    super.dispose();
  }
}
