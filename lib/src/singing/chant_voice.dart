import 'dart:math' as math;
import 'dart:typed_data';

import 'chant_score.dart';
import 'chant_settings.dart';
import 'singer.dart';

const kChantSampleRate = 22050;

/// [harp] is how loud the harp goes with a voice, from 0 to 1.
typedef ChantRender = ({
  List<SungSyllable> score,
  ChantSound sound,
  bool drum,
  double harp,
});

double _frequency(num midi) => 440 * math.pow(2, (midi - 69) / 12).toDouble();

/// The harp at its loudest beside a voice, and alone at selah.
const _harpBeside = 0.5, _harpAtSelah = 0.4;

/// The people answering: men about the note and women an octave above, none
/// quite together or quite in tune. One melody, for Scripture says nothing of
/// harmony.
const _crowd = <Singer>[
  (shift: 0.14, late: 0.022, level: 0.5, size: 1),
  (shift: -0.12, late: 0.037, level: 0.5, size: 0.96),
  (shift: 12.08, late: 0.015, level: 0.4, size: 1.16),
  (shift: 11.9, late: 0.045, level: 0.4, size: 1.2),
];

/// Sings [job] in [voice] as a WAV file: mono, 16 bits, [kChantSampleRate].
Uint8List renderChant(ChantRender job, SingerVoice voice) {
  const rate = kChantSampleRate;
  final score = job.score;
  final origin = score.isEmpty ? 0.0 : score.first.start;
  final length = score.isEmpty ? 0.0 : score.last.end - origin;
  final out = Float32List((length * rate).ceil() + 1);
  int sample(double seconds) =>
      ((seconds - origin) * rate).round().clamp(0, out.length);
  if (job.sound != ChantSound.harp) {
    singScore(voice, score, out, origin: origin, rate: rate);
  }
  final answer = score.where((s) => s.many).toList();
  if (answer.isNotEmpty) {
    for (final (i, singer) in _crowd.indexed) {
      singScore(
        voice,
        answer,
        out,
        origin: origin,
        rate: rate,
        singer: singer,
        seed: 20 + i,
      );
    }
  }
  // Without a harp to the singing, it still plays at selah.
  _pluck(score, out, sample, switch (job.sound) {
    ChantSound.voice => 0,
    ChantSound.both => _harpBeside * job.harp,
    ChantSound.harp => 0.9,
  });
  if (job.drum) _drum(score, out, sample);
  return _wav(out);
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
          level * (s.stressed ? 1 : 0.7) * math.pow(10, s.level / 40),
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
        _harpAtSelah,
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
