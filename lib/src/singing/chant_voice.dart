import 'dart:math' as math;
import 'dart:typed_data';

import 'chant_score.dart';
import 'chant_settings.dart';
import 'singer.dart';

const kChantSampleRate = 22050;

/// [singers] are the voices heard and how loud each is; [harp] is how loud the instrument goes with a voice, from 0 to 1, and
/// [octaves] how far above the voice it plays.
typedef ChantRender = ({
  List<SungSyllable> score,
  List<(ChantVoice, double)> singers,
  ChantSound sound,
  bool drum,
  ChantInstrument instrument,
  int octaves,
  double harp,
});

double _frequency(num midi) => 440 * math.pow(2, (midi - 69) / 12).toDouble();

/// The instrument at its loudest beside a voice, and alone at selah.
const _harpBeside = 0.5, _harpAtSelah = 0.4;

/// The people answering: men about the note and women an octave above, none
/// quite together or quite in tune. Under a high voice the men are an octave
/// below instead.
const _crowd = <Singer>[
  (shift: 0.14, late: 0.022, level: 0.5, size: 1),
  (shift: -0.12, late: 0.037, level: 0.5, size: 0.96),
  (shift: 12.08, late: 0.015, level: 0.4, size: 1.16),
  (shift: 11.9, late: 0.045, level: 0.4, size: 1.2),
];

/// How loud each of four voices is, for all together to be about as loud as one
/// alone, and how far each is from exactly in time and in tune.
const _blend = 0.55;
const _human = {
  ChantVoice.soprano: (0.0, 0.0),
  ChantVoice.alto: (0.03, 0.012),
  ChantVoice.tenor: (-0.03, 0.008),
  ChantVoice.bass: (0.02, 0.004),
};

/// Sings [job] in [voice] as a WAV file: mono, 16 bits, [kChantSampleRate].
Uint8List renderChant(ChantRender job, SingerVoice voice) {
  const rate = kChantSampleRate;
  final score = job.score;
  final origin = score.isEmpty ? 0.0 : score.first.start;
  final length = score.isEmpty ? 0.0 : score.last.end - origin;
  final out = Float32List((length * rate).ceil() + 1);
  int sample(double seconds) =>
      ((seconds - origin) * rate).round().clamp(0, out.length);
  final parts = score.any((s) => s.parts.isNotEmpty);
  final blend = job.singers.length > 1 ? _blend : 1.0;
  if (job.sound != ChantSound.harp) {
    for (final (who, level) in job.singers) {
      singScore(
        voice,
        parts ? [for (final s in score) s.sungBy(who)] : score,
        out,
        origin: origin,
        rate: rate,
        singer: parts
            ? (
                shift: _human[who]!.$1,
                late: _human[who]!.$2,
                level: level * blend,
                size: who.size,
              )
            : (shift: 0, late: 0, level: level, size: who.size),
        // Each wavers in their own time.
        seed: parts ? 7 + 4 * who.index : 7,
      );
    }
  }
  final answer = score.where((s) => s.many).toList();
  if (answer.isNotEmpty) {
    if (parts) {
      // Another singer beside each.
      for (final (who, level) in job.singers) {
        singScore(
          voice,
          [for (final s in answer) s.sungBy(who)],
          out,
          origin: origin,
          rate: rate,
          singer: (
            shift: who.index.isEven ? 0.12 : -0.12,
            late: 0.02 + 0.006 * who.index,
            level: 0.8 * level * blend,
            size: who.size * 0.97,
          ),
          seed: 20 + who.index,
        );
      }
    } else {
      final down = job.singers.any((s) => s.$1.high) ? 12 : 0;
      for (final (i, s) in _crowd.indexed) {
        singScore(
          voice,
          answer,
          out,
          origin: origin,
          rate: rate,
          singer: (
            shift: s.shift - down,
            late: s.late,
            level: s.level,
            size: s.size,
          ),
          seed: 20 + i,
        );
      }
    }
  }
  // Without an instrument to the singing, it still plays at selah.
  final strings = _Strings(
    job.instrument == ChantInstrument.harp ? _harpString : _lyreString,
  );
  final play = switch (job.instrument) {
    ChantInstrument.harp || ChantInstrument.lyre => strings.pluck,
    ChantInstrument.flute => _fluteNote(out),
  };
  _accompany(score, job, play, sample, switch (job.sound) {
    ChantSound.voice => 0,
    ChantSound.both => _harpBeside * job.harp,
    ChantSound.harp => 0.9,
  });
  strings.ring(
    out,
    sample(score.isEmpty ? 0 : score.last.end - score.last.rest),
  );
  if (job.drum) _drum(score, out, sample);
  return _wav(out);
}

/// Sounds a MIDI note from one sample to another; [ringOut] leaves a string
/// ringing at the end.
typedef _Play =
    void Function(int note, int from, int to, double loud, {bool ringOut});

/// The instrument's notes: each new one of the melody, and those it plays
/// alone; [level] is how loud it goes with the singing.
void _accompany(
  List<SungSyllable> score,
  ChantRender job,
  _Play play,
  int Function(double) sample,
  double level,
) {
  final up = 12 * job.octaves;
  // A string rings on through a rest; a flute falls silent.
  final rings = job.instrument != ChantInstrument.flute;
  for (final (index, s) in score.indexed) {
    final sung = s.start + s.length;
    if (level > 0) {
      final each = s.length / s.notes.length;
      for (final (i, note) in s.notes.indexed) {
        final last = i + 1 == s.notes.length;
        play(
          note + up,
          sample(s.start + each * i),
          last
              ? sample(rings && s.interlude.isEmpty ? s.end : sung)
              : sample(s.start + each * (i + 1)),
          level * (s.stressed ? 1 : 0.7) * math.pow(10, s.level / 40),
          ringOut: last && index + 1 == score.length,
        );
      }
    }
    final step = s.rest / math.max(1, s.interlude.length);
    for (final (i, note) in s.interlude.indexed) {
      play(
        note + up,
        sample(sung + step * i),
        sample(sung + step * (i + 1)),
        _harpAtSelah,
        ringOut: i + 1 == s.interlude.length && index + 1 == score.length,
      );
    }
  }
}

/// Adds a string plucked at [from] and stopped by [to]; [again] if by plucking
/// it again, and not by fading.
typedef _String =
    void Function(
      Float32List out,
      int note,
      int from,
      int to,
      double loud, {
      required bool again,
    });

void _harpString(
  Float32List out,
  int note,
  int from,
  int to,
  double loud, {
  required bool again,
}) {
  const rate = kChantSampleRate;
  final random = math.Random(from);
  // Averaging two samples below holds the string back by half of one.
  final period = (rate / _frequency(note) - 0.5).round();
  final string = Float32List(period);
  var smooth = 0.0;
  for (var n = 0; n < period; n++) {
    smooth += ((random.nextDouble() * 2 - 1) - smooth) * 0.5;
    string[n] = smooth;
  }
  final fade = again ? rate ~/ 100 : rate ~/ 2;
  for (var n = from, at = 0; n < to; n++) {
    final next = at + 1 == period ? 0 : at + 1;
    final x = string[at];
    string[at] = 0.498 * (x + string[next]);
    at = next;
    out[n] += 0.7 * loud * math.min(1.0, (to - n) / fade) * x;
  }
}

/// Adds sines at whole multiples of a note, [partial] giving the strength of
/// the k-th [seconds] in. In tune at any height, so that a real
/// instrument can play along.
void _partials(
  Float32List out,
  int note,
  int from,
  int to,
  int count,
  double Function(int k, double seconds) partial, {
  double Function(double seconds)? bend,
}) {
  const rate = kChantSampleRate;
  final step = 2 * math.pi * _frequency(note) / rate;
  final last = math.min(count, (0.45 * rate / _frequency(note)).floor());
  final level = List.filled(last + 1, 0.0);
  var phase = 0.0;
  for (var n = from; n < to; n++) {
    final seconds = (n - from) / rate;
    // The strengths change slowly.
    if ((n - from) % 32 == 0) {
      for (var k = 1; k <= last; k++) {
        level[k] = partial(k, seconds);
      }
    }
    phase += step * (bend == null ? 1 : bend(seconds));
    var x = 0.0;
    for (var k = 1; k <= last; k++) {
      if (level[k] != 0) x += level[k] * math.sin(k * phase);
    }
    out[n] += x;
  }
}

/// Fades in over [rise] seconds and out over [fall], within a note.
double _edges(double seconds, double length, double rise, double fall) =>
    math.min(1.0, seconds / rise) *
    math.min(1.0, math.max(0.0, length - seconds) / fall);

void _lyreString(
  Float32List out,
  int note,
  int from,
  int to,
  double loud, {
  required bool again,
}) {
  final length = (to - from) / kChantSampleRate;
  // Long strings ring longer than short ones.
  final decay = math.pow(2, (note - 69) / 24);
  _partials(out, note, from, to, 7, (k, t) {
    final ring = math.exp(-t * decay * (0.7 + 0.9 * k)) / math.pow(k, 1.4);
    return ring < 0.002
        ? 0
        : loud * 0.3 * _edges(t, length, 0.003, 0.02) * ring;
  });
}

/// The strings of a harp or lyre, which all ring on after they are plucked:
/// nothing damps one but plucking it again.
class _Strings {
  _Strings(this._string);
  final _String _string;
  final _plucks = <({int note, int from, double loud})>[];

  void pluck(int note, int from, int to, double loud, {bool ringOut = false}) =>
      _plucks.add((note: note, from: from, loud: loud));

  /// Adds the strings to [out] with the room about them, dying away from
  /// [sung], where the last syllable ends, to the end of the sound.
  void ring(Float32List out, int sung) {
    if (_plucks.isEmpty) return;
    const rate = kChantSampleRate;
    final strings = Float32List(out.length);
    final again = <int, int>{};
    for (final p in _plucks.reversed) {
      final next = again[p.note] ?? out.length;
      again[p.note] = p.from;
      final faded = p.from + 3 * rate;
      _string(
        strings,
        p.note,
        p.from,
        math.min(next, faded),
        p.loud,
        again: next < faded,
      );
    }
    final room = _room(strings);
    final fade = math.max(
      1,
      math.min(rate ~/ 2, math.max(rate ~/ 20, out.length - sung)),
    );
    for (var n = 0; n < out.length; n++) {
      out[n] +=
          (strings[n] + 0.3 * room[n]) *
          math.min(1.0, (out.length - 1 - n) / fade);
    }
  }
}

/// What a small room gives back of [dry]: echoes too close to tell apart,
/// duller each time round (Schroeder's combs and all-passes), gone in about a
/// second.
Float32List _room(Float32List dry) {
  const rate = kChantSampleRate;
  final wet = Float32List(dry.length);
  for (final delay in const [653, 727, 809, 877]) {
    final line = Float32List(delay);
    final back = math.pow(10, -3 * delay / rate / 1.1).toDouble();
    var dull = 0.0;
    for (var n = 0, at = 0; n < dry.length; n++) {
      final x = line[at];
      dull += 0.7 * (x - dull);
      line[at] = dry[n] + back * dull;
      at = at + 1 == delay ? 0 : at + 1;
      wet[n] += 0.4 * x;
    }
  }
  for (final delay in const [113, 37]) {
    final line = Float32List(delay);
    for (var n = 0, at = 0; n < wet.length; n++) {
      final held = line[at];
      final x = wet[n] + 0.6 * held;
      line[at] = x;
      wet[n] = held - 0.6 * x;
      at = at + 1 == delay ? 0 : at + 1;
    }
  }
  return wet;
}

_Play _fluteNote(Float32List out) => (note, from, to, loud, {ringOut = false}) {
  final length = (to - from) / kChantSampleRate;
  const strengths = [0.0, 1.0, 0.28, 0.12, 0.04];
  double waver(double t) =>
      math.min(1.0, t / 0.6) * math.sin(2 * math.pi * 4.8 * t);
  _partials(
    out,
    note,
    from,
    to,
    4,
    (k, t) =>
        loud *
        0.28 *
        strengths[k] *
        (1 + 0.12 * waver(t)) *
        _edges(t, length, 0.045, 0.05),
    bend: (t) => 1 + 0.003 * waver(t),
  );
};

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
      out[n] += 0.35 * math.exp(-t * 18) * math.sin(phase);
    }
  }
}

/// Climbs with [x] at first, but never reaches one.
double _bend(double x) => x / (1 + x);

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
    final x = samples[i].abs();
    final soft = x < 0.7 ? x : 0.7 + 0.3 * _bend((x - 0.7) / 0.3);
    data.setInt16(
      44 + i * 2,
      (samples[i].sign * soft * 32000).round().clamp(-32768, 32767),
      Endian.little,
    );
  }
  return data.buffer.asUint8List();
}
