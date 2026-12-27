import 'dart:math' as math;
import 'dart:typed_data';

import 'chant_score.dart';

/// A real voice measured sound by sound: each consonant between and after each
/// vowel, as a spectrum every [_step] seconds. Written by
/// `tool/singing_voice/build_voice.py`, and the consonants of the older
/// pronunciation by `add_older_sounds.py` there.
///
/// A frame is [bins] levels in dB, evenly spaced by ear from nothing to half
/// the sample rate, then how breathy the sound is in each of [bands] bands.
class SingerVoice {
  SingerVoice._(this.bins, this.bands, this._held, this._between, this._after);

  factory SingerVoice.read(Uint8List bytes) {
    if (bytes.length < 8 || String.fromCharCodes(bytes, 0, 4) != 'HQV2') {
      throw const FormatException('not a singing voice');
    }
    final bins = bytes[4], bands = bytes[5];
    assert(bytes[6] == _vowels.length && bytes[7] == _consonants.length);
    var at = 8;
    List<Float32List> frames(int count) => [
      for (var n = 0; n < count; n++)
        () {
          final frame = Float32List(bins + bands);
          for (var i = 0; i < bins; i++) {
            frame[i] = bytes[at++] / 2 - 100;
          }
          for (var i = 0; i < bands; i++) {
            frame[bins + i] = bytes[at++] / 255;
          }
          return frame;
        }(),
    ];
    final held = {for (final v in _vowels) v: frames(1).single};
    Map<(String, String), _Unit> units(List<String> consonants) => {
      for (final c in consonants)
        for (final v in _vowels)
          (c, v): () {
            final count = bytes[at], from = bytes[at + 1], to = bytes[at + 2];
            at += 3;
            final read = frames(count);
            return (
              frames: [
                for (final (n, f) in _steady(read, _evening[c] ?? 0).indexed)
                  c == 'r'
                      ? _mix(f, held[v]!, _softR * _within(n, from, to))
                      : f,
              ],
              from: from,
              to: to,
            );
          }(),
    };
    final between = units(_consonants), after = units(_consonants);
    assert(bytes[at] == _older.length);
    at++;
    between.addAll(units(_older));
    after.addAll(units(_older));
    return SingerVoice._(bins, bands, held, between, after);
  }

  static const _vowels = ['a', 'e', 'i', 'o', 'u'];
  static const _consonants = [
    "'", 'b', 'v', 'g', 'd', 'h', 'z', 'kh', 't', 'y', //
    'k', 'l', 'm', 'n', 's', 'p', 'f', 'ts', 'r', 'sh',
  ];

  static const _older = ['w', 'ḥ', 'ʿ', 'ṭ', 'ṣ', 'q', 'ḡ', 'ḏ', 'ṯ'];

  /// How many times over each voiced consonant is evened.
  static const _evening = {
    'v': 2, 'h': 2, 'z': 2, 'y': 2, 'l': 2, 'm': 2, 'n': 2, 'r': 4, //
    'w': 2, 'ʿ': 2, 'ḡ': 2, 'ḏ': 2,
  };

  final int bins, bands;
  final Map<String, Float32List> _held;
  final Map<(String, String), _Unit> _between, _after;

  Float32List _vowel(String v) => _held[v] ?? _held['a']!;
  _Unit _unit(Map<(String, String), _Unit> units, String c, String v) =>
      units[(c == 'ch' ? 'kh' : c, v)] ?? units[("'", v)] ?? units[("'", 'a')]!;
}

/// The frames of a consonant and the vowel about it; the consonant itself is
/// from [from] to [to].
typedef _Unit = ({List<Float32List> frames, int from, int to});

/// One singer among others: semitones from the note, seconds behind it, how
/// loud, and how small their mouth is beside the measured voice's.
typedef Singer = ({double shift, double late, double level, double size});

const _step = 0.005;

/// Splits romanized consonants into sounds: `sh`, `ch`, `kh` and `ts` are one.
List<String> consonantSounds(String text) => [
  for (final m in RegExp('sh|ch|kh|ts|.').allMatches(text)) m[0]!,
];

/// The consonants between two vowels, either of which may be missing at the
/// edge of a rest: the vowel before running into them, themselves, and the
/// vowel after coming out of them.
typedef _Join = ({
  List<Float32List> into,
  List<Float32List> sounds,
  List<Float32List> out,
});

_Join _join(SingerVoice voice, List<String> sounds, String? v1, String? v2) {
  if (sounds.isEmpty) return (into: const [], sounds: const [], out: const []);
  _Unit between(String c, String v) => voice._unit(voice._between, c, v);
  _Unit after(String c, String v) => voice._unit(voice._after, c, v);
  List<Float32List> itself(_Unit u) => u.frames.sublist(u.from, u.to);
  final near = v2 ?? v1!;
  final first = v1 == null
      ? null
      : (sounds.length == 1 && v2 != null
            ? between(sounds.first, v1)
            : after(sounds.first, v1));
  final last = v2 == null ? null : between(sounds.last, v2);
  final middle = <Float32List>[];
  if (sounds.length == 1 && first != null && last != null) {
    // Half the consonant as it follows one vowel, half as it leads to the
    // other, the one passing into the other.
    final a = itself(first), b = itself(last);
    final count = (a.length + b.length) ~/ 2;
    for (var n = 0; n < count; n++) {
      final t = count == 1 ? 0.5 : n / (count - 1);
      middle.add(
        _mix(
          _at(a, t * (a.length - 1)),
          _at(b, t * (b.length - 1)),
          _smooth((t - 0.3) / 0.4),
        ),
      );
    }
  } else {
    for (final (i, c) in sounds.indexed) {
      final unit = i == 0 && first != null
          ? first
          : i + 1 == sounds.length && last == null
          ? after(c, near)
          : between(c, near);
      _blend(
        middle,
        i + 1 == sounds.length && last == null
            ? unit.frames.sublist(unit.from)
            : itself(unit),
      );
    }
  }
  return (
    into: first == null ? const [] : first.frames.sublist(0, first.from),
    sounds: middle,
    out: last == null ? const [] : last.frames.sublist(last.to),
  );
}

/// Adds [next] to [frames], the end of the one passing into the other: a cut
/// from consonant to consonant is heard as a rasp.
void _blend(List<Float32List> frames, List<Float32List> next) {
  final over = math.min(6, math.min(frames.length, next.length) ~/ 2);
  final from = frames.length - over;
  for (var n = 0; n < over; n++) {
    frames[from + n] = _mix(
      frames[from + n],
      next[n],
      _smooth((n + 1) / (over + 1)),
    );
  }
  frames.addAll(next.skip(over));
}

/// How far the r is drawn towards its vowel: the speaker's trill shuts the voice
/// off too sharply to sing.
const _softR = 0.3;

/// One inside a consonant from [from] to [to], falling to nothing just outside.
double _within(int n, int from, int to) =>
    _smooth((n - from + 4) / 4) * _smooth((to + 3 - n) / 4);

/// [frames] without the speaker's own unevenness, each made more like those
/// beside it [times] over.
List<Float32List> _steady(List<Float32List> frames, int times) {
  var out = frames;
  for (var time = 0; time < times; time++) {
    final last = out;
    out = [
      for (var n = 0; n < last.length; n++)
        _mix(
          _mix(
            last[math.max(0, n - 1)],
            last[math.min(last.length - 1, n + 1)],
            0.5,
          ),
          last[n],
          0.5,
        ),
    ];
  }
  return out;
}

double _smooth(double t) {
  final x = t.clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}

Float32List _mix(Float32List a, Float32List b, double t) {
  if (t <= 0) return a;
  if (t >= 1) return b;
  final out = Float32List(a.length);
  for (var i = 0; i < a.length; i++) {
    out[i] = a[i] + (b[i] - a[i]) * t;
  }
  return out;
}

/// The frame at a place between two.
Float32List _at(List<Float32List> frames, double place) {
  final i = place.floor().clamp(0, frames.length - 1);
  if (i + 1 >= frames.length) return frames.last;
  return _mix(frames[i], frames[i + 1], place - i);
}

/// Adds [score] sung by [singer] to [out], which starts at [origin] seconds.
/// Syllables apart in time are sung with a rest between them.
void singScore(
  SingerVoice voice,
  List<SungSyllable> score,
  Float32List out, {
  required double origin,
  required int rate,
  Singer singer = (shift: 0, late: 0, level: 1, size: 1),
  int seed = 7,
}) {
  final vocoder = _Vocoder(voice, rate, singer.size, math.Random(seed));
  var from = 0;
  for (var i = 1; i <= score.length; i++) {
    if (i < score.length) {
      final before = score[i - 1];
      if (score[i].start - (before.start + before.length) < 0.03) continue;
    }
    final free = from == 0
        ? 0.0
        : score[from].start - score[from - 1].start - score[from - 1].length;
    _singBreath(
      voice,
      vocoder,
      score.sublist(from, i),
      out,
      free: free,
      origin: origin,
      rate: rate,
      singer: singer,
      seed: seed,
    );
    from = i;
  }
}

/// Sings syllables that follow without a rest. The vowels fall at the
/// syllables' times and the consonants come before them, out of the time of
/// the vowel before or of the [free] seconds of rest.
void _singBreath(
  SingerVoice voice,
  _Vocoder vocoder,
  List<SungSyllable> score,
  Float32List out, {
  required double free,
  required double origin,
  required int rate,
  required Singer singer,
  required int seed,
}) {
  int frame(double seconds) => (seconds / _step).round();
  final count = score.length;
  final joins = <_Join>[
    for (var i = 0; i <= count; i++)
      _join(
        voice,
        [
          if (i > 0) ...consonantSounds(score[i - 1].coda),
          // Alef and ayin creak in speech; they are sung as a dip in the
          // voice, below.
          if (i < count)
            for (final c in consonantSounds(score[i].onset))
              if (c != "'") c,
        ],
        i == 0 ? null : score[i - 1].vowel,
        i == count ? null : score[i].vowel,
      ),
  ];
  // The frames of each join's consonants, and where each vowel begins.
  final widths = List.filled(count + 1, 0), starts = List.filled(count + 1, 0);
  for (var i = 0; i <= count; i++) {
    final room = i == 0
        ? (free > 0.1 ? free * 0.8 : score.first.length * 0.45)
        : score[i - 1].length * 0.5;
    widths[i] = math.min(joins[i].sounds.length, frame(room));
  }
  final zero = score.first.start;
  final early = free > 0.1 ? widths[0] : 0;
  for (var i = 0; i < count; i++) {
    starts[i] = frame(score[i].start - zero) + early;
  }
  if (early == 0) starts[0] += widths[0];
  starts[count] = frame(score.last.start + score.last.length - zero) + early;
  final total = starts[count];
  if (total < 2) return;
  final frames = List<Float32List?>.filled(total, null);
  final notes = Float32List(total), levels = Float32List(total);

  for (var i = 0; i <= count; i++) {
    final sounds = joins[i].sounds;
    final from = i == count ? total - widths[i] : starts[i] - widths[i];
    for (var n = 0; n < widths[i]; n++) {
      frames[from + n] = _at(
        sounds,
        widths[i] == 1 ? 0 : n * (sounds.length - 1) / (widths[i] - 1),
      );
    }
  }
  for (final (i, s) in score.indexed) {
    final from = starts[i];
    final to = math.max(from + 1, starts[i + 1] - widths[i + 1]);
    final length = to - from;
    final held = voice._vowel(s.vowel);
    final before = i == 0 || joins[i].sounds.isNotEmpty
        ? null
        : voice._vowel(score[i - 1].vowel);
    final opening = joins[i].out, closing = joins[i + 1].into;
    final opens = math.min(opening.length, length ~/ 2);
    final closes = math.min(closing.length, length ~/ 2);
    for (var n = 0; n < length && from + n < total; n++) {
      var frame = held;
      if (n < opens) {
        final t = n / opens;
        frame = _mix(
          _at(opening, t * (opening.length - 1)),
          held,
          _smooth(t * 1.6 - 0.6),
        );
      } else if (n >= length - closes) {
        final t = (length - 1 - n) / closes;
        frame = _mix(
          _at(closing, (1 - t) * (closing.length - 1)),
          held,
          _smooth(t * 1.6 - 0.6),
        );
      } else if (before != null && n < 8) {
        // Two vowels with nothing between them pass one into the other.
        frame = _mix(before, held, _smooth((n + 1) / 9));
      }
      frames[from + n] = frame;
    }
    // Each note's share of the vowel; the first begins in the consonants.
    for (final (k, note) in s.notes.indexed) {
      final a = k == 0
          ? from - widths[i] ~/ 2
          : from + length * k ~/ s.notes.length;
      for (var n = math.max(0, a); n < total; n++) {
        notes[n] = note + singer.shift;
      }
    }
    // Loudness moves from the middle of one syllable to the middle of the
    // next, and a long note swells and falls a little.
    final middle = from + length ~/ 2;
    final last = i == 0 ? 0 : (starts[i - 1] + starts[i]) ~/ 2;
    final was = i == 0 ? s.level : score[i - 1].level;
    for (var n = last; n < total; n++) {
      levels[n] =
          was +
          (s.level - was) *
              _smooth(middle <= last ? 1 : (n - last) / (middle - last));
    }
    if (i > 0 && s.onset == "'" && joins[i].sounds.isEmpty) {
      for (var n = math.max(0, from - 8); n < math.min(total, from + 8); n++) {
        final t = math.cos(math.pi * (n - from) / 16);
        levels[n] -= 9 * t * t;
      }
    }
    if (length > 80) {
      for (var n = from; n < to && n < total; n++) {
        levels[n] += 1.5 * math.sin(math.pi * (n - from) / length);
      }
    }
  }
  if (joins.first.sounds.isEmpty) {
    for (var n = 0; n < math.min(8, total); n++) {
      levels[n] -= 30 * (1 - (n + 1) / 9);
    }
  }
  if (joins.last.sounds.isEmpty) {
    final fade = math.min(24, total ~/ 3);
    for (var n = 0; n < fade; n++) {
      levels[total - 1 - n] -= 30 * math.pow(1 - n / fade, 2);
    }
  }

  vocoder.sing(
    [for (final f in frames) f ?? voice._vowel(score.first.vowel)],
    _pitch(notes, seed),
    levels,
    out,
    ((zero + singer.late - early * _step - origin) * rate).round(),
    singer.level,
  );
}

/// The pitch of each frame in Hz: gliding from note to note, never quite
/// still, with a vibrato that grows as a note is held.
Float64List _pitch(Float32List notes, int seed) {
  final random = math.Random(seed * 31);
  final out = Float64List(notes.length);
  const glide = _step / 0.02;
  var a = notes.first.toDouble(), b = a, drift = 0.0, turn = seed * 1.7;
  var held = 0.0;
  final speed = 5.0 + random.nextDouble() * 0.6;
  for (var n = 0; n < notes.length; n++) {
    held = n > 0 && (notes[n] - notes[n - 1]).abs() > 0.01 ? 0 : held + _step;
    a += (notes[n] - a) * glide;
    b += (a - b) * glide;
    drift = drift * 0.97 + (random.nextDouble() - 0.5) * 0.02;
    turn += 2 * math.pi * speed * _step;
    final depth = 0.28 * _smooth((held - 0.25) / 0.5);
    final midi = b + drift + depth * math.sin(turn);
    out[n] = 440 * math.pow(2, (midi - 69) / 12).toDouble();
  }
  return out;
}

/// Turns frames back into sound at any pitch: at each opening of the vocal
/// folds, a pulse and a breath of noise shaped by the spectrum there.
class _Vocoder {
  _Vocoder(this.voice, this.rate, double size, this.random) {
    final top = _ear(rate / 2);
    for (var k = 0; k <= _half; k++) {
      final hz = k * rate / _size;
      final place = math.min(_ear(hz / size) / top, 1) * (voice.bins - 1);
      _bin[k] = math.min(place.floor(), voice.bins - 2);
      _part[k] = (place - _bin[k]).toDouble();
      // The breathiness bands, by their middles.
      var band = 0;
      while (band + 2 < voice.bands && hz > _middles[band + 1]) {
        band++;
      }
      _band[k] = band;
      _bandPart[k] =
          ((hz - _middles[band]) / (_middles[band + 1] - _middles[band])).clamp(
            0.0,
            1.0,
          );
      // Nothing is sung below the lowest note: falling away there in the
      // shape itself leaves no step where a pulse is cut off.
      _under[k] = 40 * math.pow(1 - math.min(hz / 110, 1), 2).toDouble();
      // Breath has no rumble in it.
      _hiss[k] = _smooth((hz - 150) / 350);
      // Louder singing is brighter, not only louder.
      _bright[k] = hz <= 500 ? 0 : math.min(math.log(hz / 500) / math.ln2, 3);
    }
  }

  /// The first level above the speaker's own note, about 210 Hz, and the
  /// loudest level, in dB, of a mouth beginning to shut.
  static const _low = 3, _quiet = -22.0;
  static const _size = 1024, _half = _size ~/ 2;
  static const _middles = [500.0, 2000.0, 4500.0, 8500.0];
  static double _ear(double hz) => math.log(1 + hz / 700);

  final SingerVoice voice;
  final int rate;
  final math.Random random;
  final _fft = _Fft(_size);
  final _bin = Int32List(_half + 1), _band = Int32List(_half + 1);
  final _part = Float64List(_half + 1), _bandPart = Float64List(_half + 1);
  final _under = Float64List(_half + 1);
  final _bright = Float64List(_half + 1), _hiss = Float64List(_half + 1);
  final _re = Float64List(_size), _im = Float64List(_size);
  final _noiseRe = Float64List(_size), _noiseIm = Float64List(_size);

  void sing(
    List<Float32List> frames,
    Float64List pitch,
    Float32List levels,
    Float32List out,
    int offset,
    double gain,
  ) {
    final end = frames.length * _step * rate;
    var at = 0.0;
    while (at < end) {
      final place = at / (_step * rate);
      final n = math.min(place.floor(), frames.length - 1);
      final frame = _at(frames, place);
      // No two openings are quite alike in time or strength.
      final period = math.min(
        rate / pitch[n] * (1 + (random.nextDouble() - 0.5) * 0.008),
        _size - 1.0,
      );
      final level = levels[n] + (random.nextDouble() - 0.5) * 0.4;
      _pulse(frame, level, period, at - at.floor());
      final start = offset + at.floor();
      for (var i = math.max(0, -start); i < _size; i++) {
        if (start + i >= out.length) break;
        out[start + i] += gain * _re[i];
      }
      at += period;
    }
  }

  /// Leaves in [_re] the sound of one opening, [late] samples after its start.
  void _pulse(Float32List frame, double level, double period, double late) {
    // The least-delayed sound with this spectrum, by way of its cepstrum.
    const toLog = math.ln10 / 20;
    // The measured spectra swell below the speaker's own note, which under a
    // consonant is heard as a low buzz: hold them there to the level above.
    var above = -200.0, loudest = -200.0;
    for (var i = 0; i < voice.bins; i++) {
      loudest = math.max(loudest, frame[i]);
      if (i >= _low && i < _low + 3) above = math.max(above, frame[i]);
    }
    // The folds stop while the mouth is shut; the measuring did not notice.
    final shut = _smooth((_quiet - loudest) / 12);
    for (var k = 0; k <= _half; k++) {
      final i = _bin[k];
      var shape = frame[i] + (frame[i + 1] - frame[i]) * _part[k];
      if (i < _low) shape = math.min(shape, above + 3);
      final db = shape - _under[k] + level * (1 + 0.3 * _bright[k]);
      _re[k] = db * toLog;
      if (k > 0 && k < _half) _re[_size - k] = _re[k];
    }
    _im.fillRange(0, _size, 0);
    _fft.run(_re, _im);
    for (var i = 0; i < _size; i++) {
      _im[i] = 0;
      _re[i] = i > _half ? 0 : _re[i] / _size * (i == 0 || i == _half ? 1 : 2);
    }
    _fft.run(_re, _im);

    final breath = period.round();
    var mean = 0.0;
    for (var i = 0; i < _size; i++) {
      _noiseIm[i] = 0;
      _noiseRe[i] = i < breath
          ? math.sqrt(3) * (random.nextDouble() * 2 - 1)
          : 0;
      mean += _noiseRe[i];
    }
    for (var i = 0; i < breath; i++) {
      _noiseRe[i] -= mean / breath;
    }
    _fft.run(_noiseRe, _noiseIm);

    // A note whose overtones fall on the vowel's own resonances would leap
    // out; a singer evens that, and half of it is evened here.
    var whole = 0.0, heard = 0.0;
    for (var k = 1; k < _half; k++) {
      whole += math.exp(2 * _re[k]);
    }
    for (var x = _size / period; x < _half - 1; x += _size / period) {
      final k = x.floor();
      heard += math.exp(2 * (_re[k] + (_re[k + 1] - _re[k]) * (x - k)));
    }
    heard *= _size / period;
    final even = heard > 0 ? math.pow(whole / heard, 0.25).toDouble() : 1.0;

    final strength = even * math.sqrt(period) * (1 - shut);
    for (var k = 0; k <= _half; k++) {
      final size = math.exp(_re[k]);
      final hRe = size * math.cos(_im[k]), hIm = size * math.sin(_im[k]);
      final b = voice.bins + _band[k];
      final noisy = (frame[b] + (frame[b + 1] - frame[b]) * _bandPart[k]).clamp(
        0.0,
        1.0,
      );
      final tone = strength * math.sqrt(1 - noisy * noisy);
      final turn = -2 * math.pi * k * late / _size;
      final hiss = noisy * _hiss[k];
      final eRe = tone * math.cos(turn) + hiss * _noiseRe[k];
      final eIm = tone * math.sin(turn) + hiss * _noiseIm[k];
      // Conjugated, so that the forward transform goes back.
      _re[k] = (hRe * eRe - hIm * eIm) / _size;
      _im[k] = -(hRe * eIm + hIm * eRe) / _size;
    }
    _im[0] = _im[_half] = 0;
    for (var k = 1; k < _half; k++) {
      _re[_size - k] = _re[k];
      _im[_size - k] = -_im[k];
    }
    _fft.run(_re, _im);
  }
}

/// The Fourier transform of [size] points, a power of two, in place.
class _Fft {
  _Fft(this.size)
    : _cos = Float64List(size ~/ 2),
      _sin = Float64List(size ~/ 2),
      _reversed = Int32List(size) {
    for (var i = 0; i < size ~/ 2; i++) {
      _cos[i] = math.cos(2 * math.pi * i / size);
      _sin[i] = -math.sin(2 * math.pi * i / size);
    }
    for (var i = 1; i < size; i++) {
      _reversed[i] = (_reversed[i >> 1] >> 1) | (i.isOdd ? size >> 1 : 0);
    }
  }

  final int size;
  final Float64List _cos, _sin;
  final Int32List _reversed;

  void run(Float64List re, Float64List im) {
    for (var i = 0; i < size; i++) {
      final j = _reversed[i];
      if (j <= i) continue;
      final r = re[i], m = im[i];
      re[i] = re[j];
      im[i] = im[j];
      re[j] = r;
      im[j] = m;
    }
    for (var half = 1; half < size; half <<= 1) {
      final stride = size ~/ (2 * half);
      for (var start = 0; start < size; start += 2 * half) {
        for (var k = 0, w = 0; k < half; k++, w += stride) {
          final a = start + k, b = a + half;
          final r = re[b] * _cos[w] - im[b] * _sin[w];
          final m = re[b] * _sin[w] + im[b] * _cos[w];
          re[b] = re[a] - r;
          im[b] = im[a] - m;
          re[a] += r;
          im[a] += m;
        }
      }
    }
  }
}
