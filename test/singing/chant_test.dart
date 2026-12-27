import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/singing/chant_output.dart';
import 'package:haqor/src/singing/chant_panel.dart';
import 'package:haqor/src/singing/chant_player.dart';
import 'package:haqor/src/singing/chant_score.dart';
import 'package:haqor/src/singing/chant_settings.dart';
import 'package:haqor/src/singing/chant_voice.dart';
import 'package:haqor/src/singing/singer.dart';
import 'package:shared_preferences/shared_preferences.dart';

ChantSyllableEntry syl(
  int word,
  String onset,
  String vowel,
  List<int> signs, {
  String coda = '',
  bool stressed = false,
  bool light = false,
  int pause = 0,
  List<ChantNoteEntry>? ornate,
  bool selah = false,
  bool refrain = false,
  String text = '',
}) => ChantSyllableEntry(
  word: word,
  text: text,
  onset: onset,
  vowel: vowel,
  coda: coda,
  signs: signs,
  ornate: ornate ?? [for (final s in signs) ChantNoteEntry(sign: s, offset: 0)],
  stressed: stressed,
  light: light,
  pause: pause,
  selah: selah,
  refrain: refrain,
);

ChantVerseEntry verse(int number, {bool poetic = false}) => ChantVerseEntry(
  verse: number,
  poetic: poetic,
  syllables: [
    syl(0, 'b', 'e', [2], light: true),
    syl(0, 'r', 'e', [2]),
    syl(0, 'sh', 'i', [4], coda: 't', stressed: true, pause: 1),
    syl(1, 'b', 'a', [6]),
    syl(1, 'r', 'a', [6], stressed: true, pause: 3),
    syl(2, "'", 'e', [5], light: true),
    syl(2, 'l', 'o', [5]),
    syl(2, 'h', 'i', [2], coda: 'm', stressed: true, pause: 4),
  ],
);

/// A clock that stands still, so that only [FakeOutput.reach] moves the singing
/// on, however slow the machine.
class StillClock implements Stopwatch {
  @override
  bool isRunning = false;
  @override
  void start() => isRunning = true;
  @override
  void stop() => isRunning = false;
  @override
  void reset() {}
  @override
  int get elapsedMicroseconds => 0;
  @override
  int get elapsedMilliseconds => 0;
  @override
  int get elapsedTicks => 0;
  @override
  Duration get elapsed => Duration.zero;
  @override
  int get frequency => 1000000;
}

class FakeOutput implements ChantOutput {
  final played = <Uint8List>[];
  final calls = <String>[];
  final _position = StreamController<Duration>.broadcast(sync: true);
  final _complete = StreamController<void>.broadcast(sync: true);

  void reach(double seconds) =>
      _position.add(Duration(microseconds: (seconds * 1e6).round()));
  void finish() => _complete.add(null);

  @override
  Future<void> play(Uint8List wav) async {
    played.add(wav);
    calls.add('play');
  }

  @override
  Future<void> pause() async => calls.add('pause');
  @override
  Future<void> resume() async => calls.add('resume');
  @override
  Future<void> stop() async => calls.add('stop');
  @override
  Stream<Duration> get position => _position.stream;
  @override
  Stream<void> get complete => _complete.stream;
  @override
  Future<void> dispose() async => calls.add('dispose');
}

/// How strongly [frequency] sounds in the samples from [from] to [to] seconds.
double strength(Uint8List wav, double frequency, double from, double to) {
  final data = ByteData.sublistView(wav);
  var re = 0.0, im = 0.0;
  final a = (from * kChantSampleRate).round();
  final b = (to * kChantSampleRate).round();
  for (var n = a; n < b; n++) {
    final x = data.getInt16(44 + 2 * n, Endian.little) / 32768;
    final w = 2 * math.pi * frequency * n / kChantSampleRate;
    re += x * math.cos(w);
    im += x * math.sin(w);
  }
  return math.sqrt(re * re + im * im) / (b - a);
}

final voice = SingerVoice.read(
  File('assets/audio/voice/singer.bin').readAsBytesSync(),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('score', () {
    test('her key in the prose scale, and its mirror', () {
      const s = ChantSettings();
      expect(
        [for (var i = 0; i < 8; i++) noteName(s.note(i, poetic: false))],
        ['C3', 'D3', 'E3', 'F3', 'G♯3', 'A3', 'B3', 'C4'],
      );
      expect(noteName(s.note(1, poetic: true)), 'D♯3');
      final mirror = s.copyWith(key: ChantKey.upsideDown);
      expect(mirror.steps, [for (final step in s.steps) -step]);
      final shuffled = s.copyWith(key: ChantKey.shuffled);
      expect([...shuffled.steps]..sort(), s.steps);
    });

    test('twice the tempo takes half the time, from the word it is set', () {
      const settings = ChantSettings();
      final plain = scoreVerse(verse(1), settings);
      final fast = scoreVerse(verse(1), settings.copyWith(tempo: 300));
      expect(fast.last.end, closeTo(plain.last.end / 2, 1e-9));
      final late = scoreVerse(
        verse(1),
        settings,
        tempoOf: (word) => word >= 2 ? 2 : 1,
      );
      expect(late[5].start, closeTo(plain[5].start, 1e-9));
      expect(
        late.last.end - late[5].start,
        closeTo((plain.last.end - plain[5].start) / 2, 1e-9),
      );
    });

    test('ornaments step along the scale, within their syllable', () {
      const s = ChantSettings();
      String at(ChantSettings s, int sign, int offset, {bool poetic = false}) =>
          noteName(s.note(sign, offset: offset, poetic: poetic));
      // Gen 22:11: geresh on silluq, zaqef on mahpakh.
      expect(at(s, 2, 4), 'G♯3');
      expect(at(s, 7, -2), 'B3');
      // Shalshelet on mahpakh, as in her example (p. 344).
      expect(
        [
          for (final o in [-4, -3, -2]) at(s, 7, o, poetic: true),
        ],
        ['A3', 'A♯3', 'B3'],
      );
      // Past the top of the octave, and turned over.
      expect(at(s, 7, 6), 'F4');
      expect(at(s.copyWith(key: ChantKey.upsideDown), 2, 2), 'D3');

      final adorned = ChantVerseEntry(
        verse: 1,
        poetic: false,
        syllables: [
          syl(0, 'b', 'a', [6]),
          syl(
            0,
            'r',
            'a',
            [6],
            ornate: const [
              ChantNoteEntry(sign: 6, offset: 4),
              ChantNoteEntry(sign: 6, offset: 0),
              ChantNoteEntry(sign: 6, offset: 4),
            ],
          ),
        ],
      );
      final sung = scoreVerse(adorned, s);
      expect(sung[1].notes, [62, 59, 62]);
      expect(sung[1].length, closeTo(sung[0].length, 1e-9));
      final slower = scoreVerse(adorned, s.copyWith(flourish: 0.5));
      expect(slower[1].length, closeTo(2 * sung[0].length, 1e-9));
      final plain = scoreVerse(adorned, s.copyWith(ornaments: false));
      expect(plain[1].notes, [59]);
    });

    test('a kind of song sets the manner and leaves the notes', () {
      const mine = ChantSettings(
        tonic: 57,
        scale: ChantScale.minor,
        ornaments: false,
        selah: ChantSelah.harp,
      );
      expect(ChantKind.plain.matches(const ChantSettings()), isTrue);
      for (final kind in ChantKind.values) {
        final sung = kind.of(mine);
        expect(ChantKind.values.where((k) => k.matches(sung)), [kind]);
        expect((sung.tonic, sung.scale), (57, ChantScale.minor));
        expect((sung.ornaments, sung.selah), (false, ChantSelah.harp));
        expect(ChantSettings.fromJson(sung.toJson()).toJson(), sung.toJson());
      }
    });

    test('loudness grows into a phrase and falls away at its break', () {
      ChantVerseEntry line({bool ornate = false}) => ChantVerseEntry(
        verse: 1,
        poetic: false,
        syllables: [
          for (var i = 0; i < 10; i++)
            syl(
              i,
              'l',
              'a',
              [2],
              pause: i == 4 ? 3 : (i == 9 ? 4 : 0),
              ornate: ornate && i == 2
                  ? const [
                      ChantNoteEntry(sign: 2, offset: 0),
                      ChantNoteEntry(sign: 2, offset: 2),
                    ]
                  : null,
            ),
        ],
      );
      List<double> levels(ChantVerseEntry v, double swell) => [
        for (final s in scoreVerse(v, ChantSettings(swell: swell))) s.level,
      ];
      final one = levels(line(), 1);
      expect(one[2], greaterThan(one[0]));
      expect(one[2], greaterThan(one[4]));
      expect(one[7], greaterThan(one[5]));
      expect(one[9], lessThan(one[4]));
      expect(levels(line(ornate: true), 1)[2], greaterThan(one[2]));
      expect(levels(line(), 0), everyElement(0));
      expect(levels(line(), 2)[2], closeTo(2 * one[2], 1e-9));
    });

    test('at selah the singing waits, or the harp gives back the phrase', () {
      final entry = ChantVerseEntry(
        verse: 1,
        poetic: true,
        syllables: [
          syl(0, 'b', 'a', [6], stressed: true, pause: 3),
          syl(1, 'l', 'o', [4], stressed: true),
          syl(2, 's', 'e', [3], selah: true),
          syl(2, 'l', 'a', [2], selah: true, stressed: true, pause: 4),
        ],
      );
      const s = ChantSettings();
      final on = scoreVerse(entry, s);
      final wait = scoreVerse(entry, s.copyWith(selah: ChantSelah.pause));
      final harp = scoreVerse(entry, s.copyWith(selah: ChantSelah.harp));
      expect(wait.last.rest, closeTo(on.last.rest + 6 * 60 / 150, 1e-9));
      expect(wait.last.interlude, isEmpty);
      expect(harp.last.interlude, [
        for (final sung in on.skip(1)) ...sung.notes,
      ]);
      expect([
        for (final h in harp.take(3)) h.interlude,
      ], everyElement(isEmpty));
      expect([for (final h in harp) h.start], [for (final o in on) o.start]);
    });

    test('a steady beat sets the stresses at even times', () {
      final score = scoreVerse(
        verse(1),
        const ChantSettings(steadyBeat: true, pauses: 0),
      );
      final at = [
        for (final s in score)
          if (s.stressed) s.start,
      ];
      expect(at[1] - at[0], closeTo(at[2] - at[1], 1e-9));
    });

    test('finds the syllable at a time', () {
      final score = scoreVerse(verse(1), const ChantSettings());
      expect(syllableAt(score, 0), 0);
      for (final (i, s) in score.indexed) {
        expect(syllableAt(score, s.start + 0.001), i);
      }
      expect(syllableAt(score, score.last.end), isNull);
    });

    test('settings survive saving, and bad ones fall back', () {
      const s = ChantSettings(
        tempo: 220,
        swell: 1.7,
        steadyBeat: true,
        key: ChantKey.shuffled,
        shuffle: 5,
        scale: ChantScale.major,
        sound: ChantSound.harp,
        harp: 0.7,
        ornaments: false,
        flourish: 0.5,
        selah: ChantSelah.harp,
        speech: ChantSpeech.old,
        manyVoices: false,
        everySilluq: false,
        follow: false,
      );
      expect(ChantSettings.fromJson(s.toJson()).toJson(), s.toJson());
      expect(
        ChantSettings.fromJson(const {'tempo': 1e9, 'key': 'x'}).toJson(),
        const ChantSettings().toJson(),
      );
    });
  });

  group('harmony', () {
    final random = math.Random(3);
    // Every sign, in no order, with breaks as a verse has them.
    ChantVerseEntry any(bool poetic) => ChantVerseEntry(
      verse: 1,
      poetic: poetic,
      syllables: [
        for (var i = 0; i < 24; i++)
          syl(i ~/ 2, 'b', 'a', [
            i == 23 ? 2 : random.nextInt(8),
          ], pause: i == 23 ? 4 : (i == 11 ? 3 : (i % 5 == 4 ? 1 : 0))),
      ],
    );
    const lower = [ChantVoice.alto, ChantVoice.tenor, ChantVoice.bass];
    const compass = {
      ChantVoice.alto: (53, 74),
      ChantVoice.tenor: (48, 67),
      ChantVoice.bass: (40, 60),
    };

    test('the parts stay in the scale, in order and in their compass', () {
      for (final scale in ChantScale.values) {
        for (final poetic in [true, false]) {
          for (var tonic = 46; tonic < 58; tonic++) {
            final s = ChantSettings(scale: scale, tonic: tonic, harmony: true);
            final scaleNotes = {
              for (final d in scale.degrees(poetic: poetic)) (tonic + d) % 12,
            };
            for (final x in scoreVerse(any(poetic), s)) {
              var above = x.notes.single;
              for (final part in lower) {
                final note = x.notesOf(part).single;
                expect(scaleNotes, contains(note % 12));
                expect(note, lessThanOrEqualTo(above));
                final (low, high) = compass[part]!;
                expect(
                  note,
                  inInclusiveRange(low - 1, high + 1),
                  reason: '$scale $tonic ${part.label}',
                );
                above = note;
              }
            }
          }
        }
      }
    });

    test('a verse comes home, with the home note in the bass', () {
      for (final poetic in [true, false]) {
        final s = const ChantSettings().inHarmony(true);
        final end = scoreVerse(any(poetic), s).last;
        expect(end.notes.single, 64);
        expect(end.notesOf(ChantVoice.bass).single % 12, 64 % 12);
        expect({
          for (final v in ChantVoice.values) (end.notesOf(v).single - 64) % 12,
        }, contains(poetic ? 3 : 4));
      }
    });

    test('a chord holds while the melody does, and under ornaments', () {
      final score = scoreVerse(
        ChantVerseEntry(
          verse: 1,
          poetic: false,
          syllables: [
            syl(0, 'b', 'a', [4]),
            syl(
              0,
              'b',
              'a',
              [4],
              ornate: const [
                ChantNoteEntry(sign: 4, offset: 0),
                ChantNoteEntry(sign: 4, offset: 2),
              ],
            ),
            syl(1, 'b', 'a', [2], pause: 4),
          ],
        ),
        const ChantSettings().inHarmony(true),
      );
      for (final part in lower) {
        final held = score[0].notesOf(part).single;
        expect(score[1].notesOf(part), [held, held]);
      }
      expect(score[1].notes.toSet(), hasLength(2));
    });

    test('each voice alone has the melody within its compass', () {
      for (final v in ChantVoice.values) {
        final s = const ChantSettings().inHarmony(true).sungBy(v);
        expect(s.harmony, isFalse);
        expect(s.singers, [(v, 1.0)]);
        for (final x in scoreVerse(any(false), s)) {
          expect(x.parts, isEmpty);
          expect(x.notes.single - v.home, inInclusiveRange(-4, 9));
        }
      }
      // The default is what the player sang before it had voices.
      expect(const ChantSettings().tonic, ChantVoice.tenor.home);
    });

    test('a part is heard as the balance has it', () {
      final entry = ChantVerseEntry(
        verse: 1,
        poetic: false,
        syllables: [
          syl(0, '', 'u', [2], pause: 4),
        ],
      );
      double f(num midi) => 440 * math.pow(2, (midi - 69) / 12).toDouble();
      Map<ChantVoice, double> heard(ChantBalance balance) {
        final s = const ChantSettings(
          tempo: 50,
        ).inHarmony(true).copyWith(voice: ChantVoice.alto, balance: balance);
        final score = scoreVerse(entry, s);
        final wav = renderChant((
          score: score,
          singers: s.singers,
          sound: ChantSound.voice,
          drum: false,
          instrument: ChantInstrument.harp,
          octaves: 0,
          harp: 0.4,
        ), voice);
        return {
          for (final v in [ChantVoice.alto, ChantVoice.bass])
            v: strength(wav, f(score.single.notesOf(v).single), 0.4, 1),
        };
      }

      final all = heard(ChantBalance.all);
      final alone = heard(ChantBalance.alone);
      final others = heard(ChantBalance.others);
      expect(all[ChantVoice.alto], greaterThan(0.002));
      expect(others[ChantVoice.alto], lessThan(0.3 * all[ChantVoice.alto]!));
      expect(alone[ChantVoice.bass], lessThan(0.1 * all[ChantVoice.bass]!));
      expect(
        heard(ChantBalance.forward)[ChantVoice.bass],
        closeTo(0.3 * all[ChantVoice.bass]!, 0.1 * all[ChantVoice.bass]!),
      );
    });

    test('voices survive saving', () {
      final s = const ChantSettings()
          .inHarmony(true)
          .copyWith(voice: ChantVoice.bass, balance: ChantBalance.others);
      final back = ChantSettings.fromJson(s.toJson());
      expect(
        (back.voice, back.harmony, back.balance),
        (ChantVoice.bass, true, ChantBalance.others),
      );
    });
  });

  group('voice', () {
    for (final sound in ChantSound.values) {
      test('${sound.name} sounds the notes of the score', () {
        final score = scoreVerse(
          verse(1),
          const ChantSettings(tempo: 60, scale: ChantScale.minor),
        );
        final wav = renderChant((
          score: score,
          singers: const [(ChantVoice.tenor, 1.0)],
          sound: sound,
          drum: false,
          instrument: ChantInstrument.harp,
          octaves: 0,
          harp: 0.4,
        ), voice);
        expect(
          wav.length,
          closeTo(44 + 2 * score.last.end * kChantSampleRate, 6),
        );
        var peak = 0;
        final data = ByteData.sublistView(wav);
        for (var i = 44; i < wav.length; i += 2) {
          peak = math.max(peak, data.getInt16(i, Endian.little).abs());
        }
        expect(peak, inInclusiveRange(3000, 32700));
        double f(num midi) => 440 * math.pow(2, (midi - 69) / 12).toDouble();
        for (final s in score.where((s) => s.stressed)) {
          final from = s.start + s.length * 0.35;
          final to = s.start + s.length * 0.65;
          // The note, by its first three harmonics, over its neighbours.
          double heard(num midi) => [
            for (final h in [1, 2, 3]) strength(wav, f(midi) * h, from, to),
          ].reduce((a, b) => a + b);
          final note = s.notes.single;
          expect(heard(note), greaterThan(2 * heard(note + 1)), reason: s.text);
          expect(heard(note), greaterThan(2 * heard(note - 1)), reason: s.text);
        }
      });
    }

    double f(num midi) => 440 * math.pow(2, (midi - 69) / 12).toDouble();

    test('many voices sing the refrain, women an octave above', () {
      final entry = ChantVerseEntry(
        verse: 1,
        poetic: true,
        syllables: [
          syl(0, '', 'u', [2]),
          syl(1, '', 'u', [2], refrain: true),
        ],
      );
      double over(ChantSettings s, int i) {
        final score = scoreVerse(entry, s);
        final wav = renderChant((
          score: score,
          singers: const [(ChantVoice.tenor, 1.0)],
          sound: ChantSound.voice,
          drum: false,
          instrument: ChantInstrument.harp,
          octaves: 0,
          harp: 0.4,
        ), voice);
        final from = score[i].start + 0.3, to = from + 0.5;
        final note = score[i].notes.single;
        // The women alone are off the men's second harmonic.
        return strength(wav, f(note + 11.9), from, to) /
            strength(wav, f(note), from, to);
      }

      const s = ChantSettings(tempo: 50);
      final alone = over(s.copyWith(manyVoices: false), 1);
      expect(over(s, 1), greaterThan(1.5 * alone));
      expect(over(s, 0), closeTo(over(s.copyWith(manyVoices: false), 0), 0.01));
    });

    for (final instrument in [ChantInstrument.harp, ChantInstrument.lyre]) {
      test(
        '${instrument.name} strings ring on under the next, and die away by the end',
        () {
          SungSyllable at(double start, int note, double rest) => SungSyllable(
            word: 0,
            onset: 'l',
            vowel: 'a',
            coda: '',
            notes: [note],
            stressed: true,
            start: start,
            length: 0.4,
            rest: rest,
          );
          Int16List played(List<SungSyllable> score) => Int16List.sublistView(
            renderChant((
              score: score,
              singers: const [(ChantVoice.tenor, 1.0)],
              sound: ChantSound.harp,
              drum: false,
              instrument: instrument,
              octaves: 1,
              harp: 1,
            ), voice),
            44,
          );
          double heard(Int16List wav, int note, double from, double to) {
            final hertz = 440 * math.pow(2, (note + 12 - 69) / 12);
            var re = 0.0, im = 0.0;
            final a = (from * kChantSampleRate).round();
            final b = (to * kChantSampleRate).round();
            for (var i = a; i < b; i++) {
              final x = 2 * math.pi * hertz * i / kChantSampleRate;
              re += wav[i] * math.cos(x);
              im += wav[i] * math.sin(x);
            }
            return 2 * math.sqrt(re * re + im * im) / (b - a) / 32768;
          }

          final wav = played([at(0, 52, 0), at(0.4, 57, 0.6)]);
          final first = heard(wav, 52, 0.1, 0.3);
          expect(heard(wav, 52, 0.5, 0.7), greaterThan(first / 6));
          // No step where one note joins the other but its own pluck, nor at the
          // end.
          final join = (0.4 * kChantSampleRate).round();
          var step = 0, usual = 0;
          for (var i = 0; i < join + 20; i++) {
            final d = (wav[i + 1] - wav[i]).abs();
            i < join - 20
                ? usual = math.max(usual, d)
                : step = math.max(step, d);
          }
          expect(step, lessThan(usual * 1.5));
          expect(
            wav.sublist(wav.length - 20).every((x) => x.abs() < 100),
            isTrue,
          );
          // Many notes at once stay short of the loudest a file can hold.
          final watch = Stopwatch()..start();
          final many = played([
            for (var i = 0; i < 40; i++) at(0.4 * i, 48 + i * 5 % 13, 0),
          ]);
          printOnFailure('${watch.elapsedMilliseconds} ms');
          if (Platform.environment['LYRE_TIME'] != null) {
            debugPrint(
              '16 s of ${instrument.name} in ${watch.elapsedMilliseconds} ms',
            );
          }
          final peak = many.fold(0, (m, x) => math.max(m, x.abs()));
          if (Platform.environment['LYRE_TIME'] != null) {
            debugPrint('peak $peak');
          }
          expect(peak, inInclusiveRange(8000, 31000));
        },
      );

      test('lyre and flute play in tune, above the voice', () {
        const note = 57;
        for (final instrument in [
          ChantInstrument.lyre,
          ChantInstrument.flute,
        ]) {
          final wav = renderChant((
            score: const [
              SungSyllable(
                word: 0,
                onset: 'l',
                vowel: 'a',
                coda: '',
                notes: [note],
                stressed: true,
                start: 0,
                length: 1,
                rest: 0.5,
              ),
            ],
            singers: const [(ChantVoice.tenor, 1.0)],
            sound: ChantSound.harp,
            drum: false,
            instrument: instrument,
            octaves: 1,
            harp: 1,
          ), voice);
          final data = ByteData.sublistView(wav, 44);
          double heard(double hertz, double from, double to) {
            var re = 0.0, im = 0.0, n = 0;
            for (
              var i = (from * kChantSampleRate).round();
              i < to * kChantSampleRate;
              i++, n++
            ) {
              final x = data.getInt16(2 * i, Endian.little) / 32768;
              final at = 2 * math.pi * hertz * i / kChantSampleRate;
              re += x * math.cos(at);
              im += x * math.sin(at);
            }
            return 2 * math.sqrt(re * re + im * im) / n;
          }

          // A4 is louder than notes a fifth of a semitone to either side.
          final right = heard(440, 0.1, 0.9);
          expect(right, greaterThan(0.05), reason: '$instrument');
          for (final cents in [-20, 20]) {
            expect(
              heard(440 * math.pow(2, cents / 1200).toDouble(), 0.1, 0.9),
              lessThan(right),
            );
          }
          expect(heard(220, 0.1, 0.9), lessThan(right / 20));
          final after = heard(440, 1.1, 1.4);
          if (instrument == ChantInstrument.flute) {
            expect(after, lessThan(1e-3));
          } else {
            expect(after, greaterThan(1e-3));
          }
        }
      });
    }

    test('the harp plays at selah though a voice sings', () {
      final entry = ChantVerseEntry(
        verse: 1,
        poetic: true,
        syllables: [
          syl(0, 's', 'e', [5], selah: true),
          syl(0, 'l', 'a', [2], selah: true, stressed: true),
        ],
      );
      double heard(ChantSelah selah, int note) {
        final score = scoreVerse(
          entry,
          const ChantSettings().copyWith(selah: selah),
        );
        final wav = renderChant((
          score: score,
          singers: const [(ChantVoice.tenor, 1.0)],
          sound: ChantSound.voice,
          drum: false,
          instrument: ChantInstrument.harp,
          octaves: 0,
          harp: 0.4,
        ), voice);
        final from = score.last.start + score.last.length + 0.05;
        return strength(wav, f(note), from, from + 0.8);
      }

      final note = const ChantSettings().note(5, poetic: true);
      expect(heard(ChantSelah.pause, note), lessThan(1e-4));
      expect(heard(ChantSelah.harp, note), greaterThan(1e-3));
      expect(
        heard(ChantSelah.harp, note),
        greaterThan(2 * heard(ChantSelah.harp, note + 1)),
      );
    });

    test('starting at a later syllable drops what comes before', () {
      final score = scoreVerse(verse(1), const ChantSettings());
      final wav = renderChant((
        score: score.sublist(4),
        singers: const [(ChantVoice.tenor, 1.0)],
        sound: ChantSound.voice,
        drum: true,
        instrument: ChantInstrument.harp,
        octaves: 0,
        harp: 0.4,
      ), voice);
      expect(
        wav.length,
        closeTo(
          44 + 2 * (score.last.end - score[4].start) * kChantSampleRate,
          6,
        ),
      );
    });

    test('a verse is sung louder where the score is louder', () {
      final entry = ChantVerseEntry(
        verse: 1,
        poetic: false,
        syllables: [
          for (var i = 0; i < 9; i++)
            syl(i, 'l', 'a', [2], stressed: true, pause: i == 8 ? 4 : 0),
        ],
      );
      List<double> powers(double swell) {
        final score = scoreVerse(entry, ChantSettings(swell: swell, easing: 0));
        final wav = ByteData.sublistView(
          renderChant((
            score: score,
            singers: const [(ChantVoice.tenor, 1.0)],
            sound: ChantSound.voice,
            drum: false,
            instrument: ChantInstrument.harp,
            octaves: 0,
            harp: 0.4,
          ), voice),
        );
        return [
          for (final s in score)
            () {
              var sum = 0.0;
              final from = ((s.start + 0.15) * kChantSampleRate).round();
              for (var n = from; n < from + 5000; n++) {
                final x = wav.getInt16(44 + 2 * n, Endian.little) / 32768;
                sum += x * x;
              }
              return sum / 5000;
            }(),
        ];
      }

      final alike = powers(0), swelling = powers(2);
      expect(alike[5] / alike[0], inInclusiveRange(0.5, 2));
      expect(swelling[5], greaterThan(3 * swelling[0]));
      expect(swelling[5], greaterThan(3 * swelling[8]));
    });

    test('every sound in the text has a place in the voice', () {
      for (final c in [
        for (final c in "' b v g d h z ch kh t y k l m n s p f ts r sh".split(
          ' ',
        ))
          c,
      ]) {
        for (final v in ['a', 'e', 'i', 'o', 'u']) {
          final entry = ChantVerseEntry(
            verse: 1,
            poetic: false,
            syllables: [
              syl(0, c, v, [2]),
              syl(0, c, v, [6], coda: '$c$c', stressed: true, pause: 4),
            ],
          );
          final wav = renderChant((
            score: scoreVerse(entry, const ChantSettings(tempo: 400)),
            singers: const [(ChantVoice.tenor, 1.0)],
            sound: ChantSound.voice,
            drum: false,
            instrument: ChantInstrument.harp,
            octaves: 0,
            harp: 0.4,
          ), voice);
          expect(wav.length, greaterThan(1000), reason: '$c$v');
        }
      }
    });

    testWidgets('the app sings in the voice it carries', (tester) async {
      final job = (
        score: scoreVerse(verse(1), const ChantSettings()),
        singers: const [(ChantVoice.tenor, 1.0)],
        sound: ChantSound.voice,
        drum: false,
        instrument: ChantInstrument.harp,
        octaves: 0,
        harp: 0.4,
      );
      final wav = await tester.runAsync(() => renderAside(job));
      expect(wav, renderChant(job, voice));
    });

    test('the instruments stay under the voice, and joins do not rumble', () {
      final entry = ChantVerseEntry(
        verse: 1,
        poetic: false,
        syllables: [
          syl(0, 'm', 'a', [2], coda: 'l', stressed: true),
          syl(1, 'y', 'o', [3], coda: 'r', stressed: true),
          syl(2, "'", 'e', [4], stressed: true),
          syl(3, 'd', 'a', [2], coda: 'n', stressed: true, pause: 4),
        ],
      );
      final score = scoreVerse(entry, const ChantSettings());
      List<double> sung(double harp, [ChantInstrument? instrument]) {
        final wav = ByteData.sublistView(
          renderChant((
            score: score,
            singers: const [(ChantVoice.tenor, 1.0)],
            sound: ChantSound.both,
            drum: false,
            instrument: instrument ?? ChantInstrument.harp,
            octaves: instrument == null ? 0 : 1,
            harp: harp,
          ), voice),
        );
        return [
          for (var i = 44; i < wav.lengthInBytes; i += 2)
            wav.getInt16(i, Endian.little) / 32768,
        ];
      }

      double power(Iterable<double> x) =>
          x.fold(0.0, (a, b) => a + b * b) / x.length;
      final alone = sung(0);
      for (final instrument in [null, ...ChantInstrument.values.skip(1)]) {
        final both = sung(const ChantSettings().harp, instrument);
        final harp = [for (final (i, x) in both.indexed) x - alone[i]];
        final ratio = power(alone) / power(harp);
        if (Platform.environment['LYRE_TIME'] != null) {
          debugPrint('$instrument: voice ${ratio.round()} times the power');
        }
        expect(ratio, inInclusiveRange(15, 400), reason: '$instrument');
      }

      // What is left once everything above about 60 Hz is averaged away.
      const span = kChantSampleRate ~/ 100;
      for (final s in score.skip(1)) {
        final from = ((s.start - 0.1) * kChantSampleRate).round();
        final low = [
          for (var n = from; n < from + 2000; n += 40)
            alone.sublist(n - span, n + span).reduce((a, b) => a + b) /
                (2 * span),
        ];
        expect(power(low), lessThan(power(alone) / 150), reason: s.text);
      }
    });

    test('the older sounds are each their own, and no louder than a vowel', () {
      Uint8List sing(String onset, String coda) => renderChant((
        score: scoreVerse(
          ChantVerseEntry(
            verse: 1,
            poetic: false,
            syllables: [
              syl(0, 'l', 'a', [2]),
              syl(0, onset, 'a', [2], coda: coda, stressed: true, pause: 4),
            ],
          ),
          const ChantSettings(),
        ),
        singers: const [(ChantVoice.tenor, 1.0)],
        sound: ChantSound.voice,
        drum: false,
        instrument: ChantInstrument.harp,
        octaves: 0,
        harp: 0.4,
      ), voice);
      double power(Uint8List wav) {
        final x = Int16List.sublistView(wav, 44);
        return x.fold(0.0, (sum, v) => sum + v * v) / x.length;
      }

      final unknown = sing("'", "'");
      final plain = power(sing('b', 'l'));
      for (final (older, modern) in const [
        ('w', 'v'),
        ('ḥ', 'ch'),
        ('ʿ', "'"),
        ('ṭ', 't'),
        ('ṣ', 'ts'),
        ('q', 'k'),
        ('ḡ', 'g'),
        ('ḏ', 'd'),
        ('ṯ', 't'),
      ]) {
        final wav = sing(older, older);
        expect(wav, isNot(sing(modern, modern)), reason: older);
        expect(wav, isNot(unknown), reason: older);
        expect(power(wav), inInclusiveRange(plain / 3, plain * 2));
      }
      expect(consonantSounds('ṣḥkh'), ['ṣ', 'ḥ', 'kh']);
    });

    test('splits romanized consonants into sounds', () {
      expect(consonantSounds("shkhts'"), ['sh', 'kh', 'ts', "'"]);
    });
  });

  group('player', () {
    late FakeOutput output;
    late List<GetChant> requests;
    late List<ChantRender> renders;
    late ChantPlayer player;

    ChantPlayer make() => ChantPlayer(
      sendRequest: requests.add,
      output: () => output,
      clock: StillClock(),
      render: (job) async {
        renders.add(job);
        return Uint8List(0);
      },
    );

    setUp(() {
      output = FakeOutput();
      requests = [];
      renders = [];
      player = make();
    });

    void answer([List<int> verses = const [1, 2, 3]]) =>
        assignRustSignal['Chant']!(
          Chant(
            requestId: requests.last.requestId,
            verses: [for (final v in verses) verse(v)],
          ).bincodeSerialize(),
          Uint8List(0),
        );

    Future<void> settle([int ms = 10]) =>
        Future<void>.delayed(Duration(milliseconds: ms));

    Future<void> open({int? first, int? last}) async {
      await player.open(1, 1, first: first, last: last);
      answer();
      await settle();
    }

    test('asks for the words again in the other pronunciation', () async {
      await open();
      expect(requests.single.oldSounds, isFalse);
      player.update(player.settings.copyWith(speech: ChantSpeech.old));
      expect(requests, hasLength(2));
      expect(requests.last.oldSounds, isTrue);
      answer();
      await settle();
      expect(player.playing, isTrue);
      player.update(player.settings.copyWith(tempo: 200));
      expect(requests, hasLength(2));
    });

    test('sings each verse in turn and stops at the end', () async {
      await open(first: 2);
      expect(requests.single.book, 1);
      expect(player.current!.verse, 2);
      expect(player.playing, isTrue);
      expect(player.word.value, 0);
      output.reach(player.score[4].start + 0.02);
      expect(player.syllable.value, 4);
      expect(player.word.value, 1);
      output.finish();
      await settle();
      expect(player.current!.verse, 3);
      expect(player.word.value, 0);
      output.finish();
      await settle();
      expect(player.playing, isFalse);
      expect(player.word.value, isNull);
      expect(output.played, hasLength(2));
      player.dispose();
    });

    test('one verse alone, over and over', () async {
      await open(first: 2, last: 2);
      player.setLoop(true);
      output.finish();
      await settle();
      expect((player.current!.verse, player.playing), (2, true));
      expect(output.played, hasLength(2));
      player.setLoop(false);
      output.finish();
      await settle();
      expect(player.playing, isFalse);
      player.dispose();
    });

    test('a change of tempo is taken up from the syllable reached', () async {
      await open();
      final before = player.score;
      output.reach(before[4].start + 0.02);
      player.update(player.settings.copyWith(tempo: 300));
      await settle(200);
      expect(output.played, hasLength(2));
      expect(player.syllable.value, 4);
      final sung = renders.lastWhere((r) => r.score.length == 4);
      expect(sung.score.first.length, closeTo(before[4].length / 2, 1e-9));
      // Its clock counts from that syllable.
      output.reach(sung.score[1].start - sung.score[0].start + 0.02);
      expect(player.syllable.value, 5);
      player.dispose();
    });

    test('pausing keeps the place; a change while paused is sung on', () async {
      await open();
      output.reach(player.score[3].start + 0.02);
      player.pause();
      expect(output.calls.last, 'pause');
      player.play();
      expect(output.calls.last, 'resume');
      expect(output.played, hasLength(1));
      player.pause();
      player.update(player.settings.copyWith(tonic: 57));
      player.play();
      await settle();
      expect(output.played, hasLength(2));
      expect(player.syllable.value, 3);
      player.dispose();
    });

    test('tempo marks hold from their word to the next mark', () async {
      await open();
      TempoMark mark(int verse, int word, double factor) => TempoMark(
        book: 1,
        chapter: 1,
        verse: verse,
        word: word,
        factor: factor,
      );
      player.setMark(mark(2, 1, 2));
      player.setMark(mark(1, 1, 0.5));
      expect(player.tempoAt(1, 0), 1);
      expect(player.tempoAt(1, 1), 0.5);
      expect(player.tempoAt(2, 0), 0.5);
      expect(player.tempoAt(3, 0), 2);
      await settle();
      // Another player reads them back, in this chapter only.
      final other = make();
      await other.open(1, 1);
      expect(other.marks.map((m) => m.factor), [0.5, 2]);
      await other.open(1, 2);
      expect(other.marks, isEmpty);
      other.dispose();
      player.removeMark(mark(1, 1, 0.5));
      expect(player.tempoAt(1, 1), 1);
      player.dispose();
    });

    test('says so when a chapter has nothing to sing', () async {
      await player.open(1, 1);
      answer(const []);
      await settle();
      expect(player.error, isNotNull);
      expect(player.playing, isFalse);
      player.dispose();
    });

    test('starting one player pauses another', () async {
      await open();
      final second = make();
      await second.open(1, 1);
      answer();
      await settle();
      expect((player.playing, second.playing), (false, true));
      player.dispose();
      second.dispose();
    });

    testWidgets('the panel sets the tempo and marks a change', (tester) async {
      tester.view.physicalSize = const Size(360, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await player.open(1, 1);
      answer();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: ChantPanel(
              player: player,
              bookName: 'Genesis',
              onClose: player.close,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Genesis 1:1'), findsOneWidget);
      expect(find.byKey(const ValueKey('chant-syllable')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('chant-play')));
      await tester.pump();
      expect(player.playing, isFalse);
      final before = player.settings.tempo;
      await tester.drag(
        find.byKey(const ValueKey('chant-tempo')),
        const Offset(60, 0),
      );
      await tester.pump();
      expect(player.settings.tempo, isNot(before));
      await tester.tap(find.byKey(const ValueKey('chant-tune')));
      await tester.pump();
      expect(find.textContaining('Exodus 15'), findsNothing);
      await tester.tap(find.text('Dance'));
      await tester.pump();
      expect(ChantKind.dance.matches(player.settings), isTrue);
      expect(find.textContaining('Exodus 15'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const ValueKey('chant-mark-verse')),
      );
      await tester.tap(find.byKey(const ValueKey('chant-mark-verse')));
      await tester.pump();
      expect(find.byKey(const ValueKey('chant-mark-1-0')), findsOneWidget);
      await tester.ensureVisible(find.text('Alto'));
      await tester.tap(find.text('Alto'));
      await tester.pump();
      expect(player.settings.tonic, ChantVoice.alto.home);
      expect(find.text('Mine alone'), findsNothing);
      await tester.tap(find.text('Sing in harmony'));
      await tester.pump();
      expect(player.settings.harmony, isTrue);
      expect(player.settings.voice, ChantVoice.alto);
      await tester.ensureVisible(find.text('Mine alone'));
      await tester.tap(find.text('Mine alone'));
      await tester.pump();
      expect(player.settings.singers, [(ChantVoice.alto, 1.0)]);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      player.dispose();
    });
  });
}
