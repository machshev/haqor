import 'dart:math' as math;
import 'dart:typed_data';

import 'chant_score.dart';
import 'chant_settings.dart';

const kChantSampleRate = 22050;

typedef ChantRender = ({List<SungSyllable> score, ChantSound sound, bool drum});

/// The formants (Hz) that make each vowel, and the hum of a voiced consonant.
const _formants = {
  'a': [730.0, 1090.0, 2440.0],
  'e': [500.0, 1800.0, 2500.0],
  'i': [290.0, 2250.0, 2950.0],
  'o': [500.0, 880.0, 2400.0],
  'u': [320.0, 800.0, 2250.0],
  'hum': [250.0, 1200.0, 2100.0],
};
const _formantGain = [1.0, 0.55, 0.3];
const _tableSize = 1024;

double _frequency(num midi) => 440 * math.pow(2, (midi - 69) / 12).toDouble();

/// One cycle of [vowel] sung at [frequency].
Float32List _cycle(String vowel, double frequency) {
  final table = Float32List(_tableSize);
  final formants = _formants[vowel] ?? _formants['a']!;
  final harmonics = math.min(40, 5000 ~/ frequency);
  for (var h = 1; h <= harmonics; h++) {
    final f = h * frequency;
    var gain = 0.03;
    for (final (i, formant) in formants.indexed) {
      final off = (f - formant) / (90 + 40 * i);
      gain += _formantGain[i] / (1 + off * off);
    }
    gain /= math.sqrt(h);
    for (var n = 0; n < _tableSize; n++) {
      table[n] +=
          gain * math.sin(2 * math.pi * h * n / _tableSize + h * h * 0.7);
    }
  }
  var power = 0.0;
  for (final x in table) {
    power += x * x;
  }
  final scale = 0.2 / math.sqrt(power / _tableSize + 1e-12);
  for (var n = 0; n < _tableSize; n++) {
    table[n] *= scale;
  }
  return table;
}

/// How a consonant is made: a hum, a hiss coloured around a frequency, or a
/// stop that closes and then bursts.
({bool hum, double hiss, double colour, bool stop}) _consonant(String c) =>
    switch (c) {
      's' || 'z' => (hum: c == 'z', hiss: 0.10, colour: 6500, stop: false),
      'sh' => (hum: false, hiss: 0.13, colour: 2900, stop: false),
      'ts' => (hum: false, hiss: 0.12, colour: 6000, stop: true),
      'f' => (hum: false, hiss: 0.05, colour: 4500, stop: false),
      'h' => (hum: false, hiss: 0.05, colour: 1100, stop: false),
      'ch' || 'kh' => (hum: false, hiss: 0.10, colour: 1500, stop: false),
      'p' => (hum: false, hiss: 0.12, colour: 900, stop: true),
      't' => (hum: false, hiss: 0.12, colour: 4000, stop: true),
      'k' => (hum: false, hiss: 0.13, colour: 1900, stop: true),
      'b' => (hum: true, hiss: 0.06, colour: 700, stop: true),
      'd' => (hum: true, hiss: 0.06, colour: 3000, stop: true),
      'g' => (hum: true, hiss: 0.07, colour: 1600, stop: true),
      "'" => (hum: false, hiss: 0, colour: 1000, stop: true),
      _ => (hum: true, hiss: 0, colour: 1000, stop: false),
    };

/// Splits romanized consonants into sounds: `sh`, `ch`, `kh` and `ts` are one.
List<String> consonantSounds(String text) => [
  for (final m in RegExp("sh|ch|kh|ts|.").allMatches(text)) m[0]!,
];

/// A voice beside the first: semitones from it, seconds behind it, how loud.
typedef _Voice = ({double shift, double late, double level});

/// The people answering: men about the note and women an octave above, none
/// quite together or quite in tune. One melody, for Scripture says nothing of
/// harmony.
const _crowd = <_Voice>[
  (shift: 0.14, late: 0.022, level: 0.5),
  (shift: -0.12, late: 0.037, level: 0.5),
  (shift: 12.08, late: 0.015, level: 0.4),
  (shift: 11.9, late: 0.045, level: 0.4),
];

/// Sings [job] as a WAV file: mono, 16 bits, [kChantSampleRate].
Uint8List renderChant(ChantRender job) {
  const rate = kChantSampleRate;
  final score = job.score;
  final origin = score.isEmpty ? 0.0 : score.first.start;
  final length = score.isEmpty ? 0.0 : score.last.end - origin;
  final out = Float32List((length * rate).ceil() + 1);
  int sample(double seconds) =>
      ((seconds - origin) * rate).round().clamp(0, out.length);
  if (job.sound != ChantSound.harp) _sing(score, out, sample);
  final answer = score.where((s) => s.many).toList();
  if (answer.isNotEmpty) {
    for (final (i, voice) in _crowd.indexed) {
      _sing(answer, out, sample, voice: voice, seed: 20 + i);
    }
  }
  // Without a harp to the singing, it still plays at selah.
  _pluck(score, out, sample, switch (job.sound) {
    ChantSound.voice => 0,
    ChantSound.both => 0.5,
    ChantSound.harp => 0.9,
  });
  if (job.drum) _drum(score, out, sample);
  return _wav(out);
}

void _sing(
  List<SungSyllable> score,
  Float32List out,
  int Function(double) sample, {
  _Voice voice = (shift: 0, late: 0, level: 1),
  int seed = 7,
}) {
  const rate = kChantSampleRate;
  double pitch(int note) => _frequency(note + voice.shift);
  final random = math.Random(seed);
  final cycles = <(String, int), Float32List>{};
  Float32List cycle(String vowel, int note) =>
      cycles[(vowel, note)] ??= _cycle(vowel, pitch(note));
  var phase = 0.0;
  var frequency = score.isEmpty ? 0.0 : pitch(score.first.notes.first);
  // The pitch slides to a new note over about 25 ms.
  final slide = 1 - math.exp(-1 / (0.025 * rate));

  void tone(int from, int to, Float32List table, int note, double level) {
    final target = pitch(note);
    final edge = math.min(rate ~/ 80, (to - from) ~/ 2);
    for (var n = from; n < to; n++) {
      frequency += (target - frequency) * slide;
      // A gentle vibrato once a note has settled.
      final held = (n - from) / rate - 0.25;
      final vibrato = held <= 0
          ? 1.0
          : 1 +
                0.006 *
                    math.min(1, held * 3) *
                    math.sin(2 * math.pi * 5.2 * n / rate + seed);
      phase += frequency * vibrato * _tableSize / rate;
      if (phase >= _tableSize) phase -= _tableSize;
      final i = phase.toInt();
      final a = table[i], b = table[(i + 1) & (_tableSize - 1)];
      final fade = edge == 0
          ? 1.0
          : math.min(1.0, math.min(n - from + 1, to - n) / edge);
      out[n] += voice.level * level * fade * (a + (b - a) * (phase - i));
    }
  }

  void consonants(List<String> sounds, int from, int to, int note) {
    if (sounds.isEmpty || to <= from) return;
    final each = (to - from) / sounds.length;
    for (final (i, c) in sounds.indexed) {
      final a = from + (each * i).round(), b = from + (each * (i + 1)).round();
      final kind = _consonant(c);
      if (kind.hum) tone(a, b, cycle('hum', note), note, 0.55);
      if (kind.hiss == 0) continue;
      // Noise through a resonance; a stop is silent, then bursts.
      final start = kind.stop ? a + (b - a) ~/ 2 : a;
      final r = math.exp(-math.pi * 900 / rate);
      final k = 2 * r * math.cos(2 * math.pi * kind.colour / rate);
      var y1 = 0.0, y2 = 0.0;
      for (var n = start; n < b; n++) {
        final y = (random.nextDouble() * 2 - 1) + k * y1 - r * r * y2;
        y2 = y1;
        y1 = y;
        final t = (n - start) / math.max(1, b - start);
        final shape = kind.stop ? math.exp(-4 * t) : math.sin(math.pi * t);
        out[n] += voice.level * kind.hiss * 0.5 * shape * y;
      }
    }
  }

  for (final s in score) {
    final from = sample(s.start + voice.late);
    final to = sample(s.start + s.length + voice.late);
    final opening = consonantSounds(s.onset), closing = consonantSounds(s.coda);
    int room(int count) =>
        math.min((count * 0.075 * rate).round(), ((to - from) * 0.3).round());
    final vowelFrom = from + room(opening.length);
    final vowelTo = to - room(closing.length);
    consonants(opening, from, vowelFrom, s.notes.first);
    final each = (vowelTo - vowelFrom) / s.notes.length;
    for (final (i, note) in s.notes.indexed) {
      tone(
        vowelFrom + (each * i).round(),
        vowelFrom + (each * (i + 1)).round(),
        cycle(s.vowel, note),
        note,
        s.stressed ? 1 : 0.8,
      );
    }
    consonants(closing, vowelTo, to, s.notes.last);
  }
}

/// A plucked string for each new note, ringing on until the next, and those the
/// harp plays alone; [level] is how loud it goes with the singing.
void _pluck(
  List<SungSyllable> score,
  Float32List out,
  int Function(double) sample,
  double level,
) {
  const rate = kChantSampleRate;
  final random = math.Random(11);

  // One string, plucked at [from] and stopped by [to].
  void string(int note, int from, int to, double loud, {bool ringOut = false}) {
    final period = (rate / _frequency(note)).round();
    final string = Float32List(period);
    var smooth = 0.0;
    for (var n = 0; n < period; n++) {
      smooth += ((random.nextDouble() * 2 - 1) - smooth) * 0.5;
      string[n] = smooth;
    }
    final fade = math.min(rate ~/ 100, math.max(1, (to - from) ~/ 2));
    for (var n = from, at = 0; n < to; n++) {
      final next = at + 1 == period ? 0 : at + 1;
      final x = string[at];
      string[at] = 0.498 * (x + string[next]);
      at = next;
      out[n] += loud * (ringOut ? 1.0 : math.min(1.0, (to - n) / fade)) * x;
    }
  }

  for (final (index, s) in score.indexed) {
    final sung = s.start + s.length;
    if (level > 0) {
      final each = s.length / s.notes.length;
      for (final (i, note) in s.notes.indexed) {
        final last = i + 1 == s.notes.length;
        string(
          note,
          sample(s.start + each * i),
          last
              ? sample(s.interlude.isEmpty ? s.end : sung)
              : sample(s.start + each * (i + 1)),
          level * (s.stressed ? 1 : 0.7),
          ringOut: last && index + 1 == score.length,
        );
      }
    }
    final step = s.rest / math.max(1, s.interlude.length);
    for (final (i, note) in s.interlude.indexed) {
      string(
        note,
        sample(sung + step * i),
        sample(sung + step * (i + 1)),
        0.8,
        ringOut: i + 1 == s.interlude.length && index + 1 == score.length,
      );
    }
  }
}

void _drum(
  List<SungSyllable> score,
  Float32List out,
  int Function(double) sample,
) {
  const rate = kChantSampleRate;
  for (final s in score.where((s) => s.stressed)) {
    final from = sample(s.start);
    final to = math.min(out.length, from + rate ~/ 5);
    var phase = 0.0;
    for (var n = from; n < to; n++) {
      final t = (n - from) / rate;
      phase += 2 * math.pi * (70 + 90 * math.exp(-t * 40)) / rate;
      out[n] += 0.6 * math.exp(-t * 18) * math.sin(phase);
    }
  }
}

Uint8List _wav(Float32List samples) {
  final data = ByteData(44 + samples.length * 2);
  void ascii(int at, String text) {
    for (final (i, c) in text.codeUnits.indexed) {
      data.setUint8(at + i, c);
    }
  }

  ascii(0, 'RIFF');
  data.setUint32(4, 36 + samples.length * 2, Endian.little);
  ascii(8, 'WAVEfmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little);
  data.setUint16(22, 1, Endian.little);
  data.setUint32(24, kChantSampleRate, Endian.little);
  data.setUint32(28, kChantSampleRate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  ascii(36, 'data');
  data.setUint32(40, samples.length * 2, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    // Bends a peak over rather than clipping it.
    final x = samples[i] * 1.4;
    final soft = x / (1 + x.abs() * 0.6);
    data.setInt16(
      44 + i * 2,
      (soft * 32000).round().clamp(-32768, 32767),
      Endian.little,
    );
  }
  return data.buffer.asUint8List();
}
