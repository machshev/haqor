import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../bindings/bindings.dart';
import 'chant_harmony.dart';
import 'chant_score.dart';
import 'chant_settings.dart';

/// Semitones above C of the letters C to B.
const _naturals = [0, 2, 4, 5, 7, 9, 11];

/// The letters sharpened by a key signature in turn; flats come in reverse.
const _sharpened = [3, 0, 4, 1, 5, 2, 6];

/// A note as it is written: [step] counts letters up from C0, and [alter] is
/// its sharps, or flats if negative.
@immutable
class StaffNote {
  const StaffNote(this.step, this.alter);

  final int step, alter;

  /// Its letter with its sharps or flats.
  String get name =>
      '${'CDEFGAB'[step % 7]}${(alter < 0 ? '♭' : '♯') * alter.abs()}';

  int get midi => 12 * (step ~/ 7 + 1) + _naturals[step % 7] + alter;

  @override
  bool operator ==(Object other) =>
      other is StaffNote && other.step == step && other.alter == alter;
  @override
  int get hashCode => Object.hash(step, alter);
  @override
  String toString() => '$name${step ~/ 7}';
}

enum StaffClef {
  /// Treble, sung an octave below what is written.
  treble8(23),
  treble(30),
  bass(18);

  const StaffClef(this.bottom);

  /// The clef each of four voices reads.
  static StaffClef of(ChantVoice voice) => switch (voice) {
    ChantVoice.bass => bass,
    ChantVoice.tenor => treble8,
    ChantVoice.alto || ChantVoice.soprano => treble,
  };

  /// The step sounding on the bottom line.
  final int bottom;
}

/// How the notes of a scale are written: its letters, clef and key signature.
class Spelling {
  /// Without a [clef], the one that suits the home note.
  factory Spelling(
    ChantSettings settings, {
    required bool poetic,
    StaffClef? clef,
  }) {
    final tonic = settings.tonic;
    final degrees = settings.scale.degrees(poetic: poetic);
    // The signature that leaves fewest notes of a scale to mark one by one.
    (int, int) signatureOf(List<StaffNote> scale) {
      var best = 0, least = 8;
      for (final k in const [
        0,
        1,
        -1,
        2,
        -2,
        3,
        -3,
        4,
        -4,
        5,
        -5,
        6,
        -6,
        7,
        -7,
      ]) {
        final left = scale
            .where((n) => n.alter != signatureAlter(k, n.step))
            .length;
        if (left < least) (best, least) = (k, left);
      }
      return (best, least);
    }

    // Of the names the tonic could have, the one needing fewest signs.
    var name = 0, signature = 0, fewest = 100;
    for (var step = 14; step < 63; step++) {
      if ((tonic - StaffNote(step, 0).midi).abs() > 1) continue;
      final (k, left) = signatureOf([
        for (final (i, d) in degrees.indexed)
          StaffNote(step + i, tonic + d - StaffNote(step + i, 0).midi),
      ]);
      if (k.abs() + left < fewest) {
        (name, signature, fewest) = (step, k, k.abs() + left);
      }
    }
    return Spelling._(
      settings,
      poetic,
      name,
      signature,
      clef ??
          (tonic < 47
              ? StaffClef.bass
              : tonic < 59
              ? StaffClef.treble8
              : StaffClef.treble),
    );
  }

  const Spelling._(
    this._settings,
    this._poetic,
    this._tonic,
    this.signature,
    this.clef,
  );

  final ChantSettings _settings;
  final bool _poetic;
  final int _tonic;

  /// Sharps, or flats if negative.
  final int signature;
  final StaffClef clef;

  /// The sharp or flat a signature gives a step.
  static int signatureAlter(int signature, int step) {
    final at = _sharpened.indexOf(step % 7);
    if (signature > 0) return at < signature ? 1 : 0;
    return 6 - at < -signature ? -1 : 0;
  }

  int alterOf(int step) => signatureAlter(signature, step);

  /// The sharp or flat the scale itself gives a step, by signature or not.
  int scaleAlter(int step) {
    final up = (step - _tonic) % 7;
    final degree = _settings.scale.degrees(poetic: _poetic)[up];
    return _settings.tonic + degree - StaffNote(_tonic + up, 0).midi;
  }

  StaffNote write(int sign, {int offset = 0}) {
    return writeAt(_settings.halfDegrees(sign, offset: offset));
  }

  /// The note [half] half degrees above the tonic.
  StaffNote writeAt(int half) {
    final midi = _settings.noteAt(half, poetic: _poetic);
    StaffNote at(int step) => StaffNote(step, midi - StaffNote(step, 0).midi);
    final low = at(_tonic + (half / 2).floor());
    if (half.isEven) return low;
    // Between two degrees: the upper if that is its own note, else the lower
    // raised, unless that would be sharpened twice.
    final high = at(low.step + 1);
    final own = _settings.noteAt(half + 1, poetic: _poetic);
    final below = _settings.noteAt(half - 1, poetic: _poetic);
    return math.max(own, below) == midi || low.alter > 1 ? high : low;
  }
}

/// A written length, in quarter notes; a quarter is a plain syllable.
enum NoteValue {
  sixteenth(0.25, flags: 2),
  eighth(0.5, flags: 1),
  dottedEighth(0.75, flags: 1, dotted: true),
  quarter(1),
  dottedQuarter(1.5, dotted: true),
  half(2),
  dottedHalf(3, dotted: true),
  whole(4);

  const NoteValue(this.quarters, {this.flags = 0, this.dotted = false});

  final double quarters;
  final int flags;
  final bool dotted;

  /// The value closest in proportion to [quarters].
  static NoteValue nearest(double quarters) => values.reduce(
    (a, b) =>
        (math.log(b.quarters / quarters)).abs() <
            (math.log(a.quarters / quarters)).abs()
        ? b
        : a,
  );
}

/// One syllable as it is written on the staff.
@immutable
class WrittenSyllable {
  const WrittenSyllable({
    required this.word,
    required this.hebrew,
    required this.sounds,
    required this.stressed,
    required this.endsWord,
    required this.notes,
    this.places,
    required this.value,
    required this.rest,
    required this.pause,
    required this.hold,
    required this.above,
  });

  final int word;
  final String hebrew, sounds;
  final bool stressed, endsWord;

  /// Sung one after another, each for [value].
  final List<StaffNote> notes;
  final NoteValue value;

  /// Where each of [notes] falls among the melody's, of a part under it.
  final List<int>? places;

  /// The rest after it, if long enough to write.
  final NoteValue? rest;

  /// The break after it, from 0 (none) to 4 (the verse's end).
  final int pause;

  /// Whether the rest is the long one after selah.
  final bool hold;

  /// Directions written over it.
  final String? above;
}

/// The note a plain syllable is written as, in directions of tempo.
const kPlainNote = '♩';

/// Punctuation that belongs to a line of text and not to a syllable: maqaf,
/// paseq and sof pasuq.
final _punctuation = RegExp('[\u05BE\u05C0\u05C3]');

/// Where [steps] change; one that only goes on sounding is not written again.
List<int> _changes(List<int> steps) => [
  for (final (n, step) in steps.indexed)
    if (n == 0 || step != steps[n - 1]) n,
];

/// Writes a verse's syllables as notes. The slowing at breaks and the steady
/// beat are left to the singer: written out, they would hide the rhythm the
/// accents give.
///
/// [tempoOf] gives the tempo from a word on, written where it changes from
/// [tempoBefore]; likewise who sings, from [answeringBefore]. With a [part], it
/// writes what that voice sings in harmony; the soprano has the melody.
List<WrittenSyllable> writeVerse(
  ChantVerseEntry verse,
  ChantSettings settings,
  Spelling spelling, {
  required double Function(int word) tempoOf,
  double? tempoBefore,
  bool answeringBefore = false,
  ChantVoice part = ChantVoice.soprano,
}) {
  final chords = part == ChantVoice.soprano ? null : harmonize(verse, settings);
  final syllables = verse.syllables;
  final out = <WrittenSyllable>[];
  var tempo = tempoBefore;
  int? word;
  var answering = answeringBefore;
  for (final (i, s) in syllables.indexed) {
    final directions = <String>[];
    if (s.word != word) {
      word = s.word;
      final now = tempoOf(s.word);
      if (now != tempo) directions.add('$kPlainNote = ${now.round()}');
      tempo = now;
    }
    final many = settings.manyVoices && s.refrain;
    if (many != answering) directions.add(many ? 'all' : 'one');
    answering = many;
    final places = chords == null
        ? null
        : _changes([for (final chord in chords[i]) chord[part]!]);
    final notes = [
      if (places != null)
        for (final n in places) spelling.writeAt(2 * chords![i][n][part]!)
      else if (settings.ornaments)
        for (final n in s.ornate) spelling.write(n.sign, offset: n.offset)
      else
        for (final sign in s.signs) spelling.write(sign),
    ];
    final ends = i + 1 == syllables.length || syllables[i + 1].word != s.word;
    final rest = plainRest(s, settings);
    final hold = ends && s.selah && settings.selah != ChantSelah.singOn;
    if (hold && settings.selah == ChantSelah.harp) {
      directions.add(settings.instrument.label.toLowerCase());
    }
    out.add(
      WrittenSyllable(
        word: s.word,
        hebrew: s.text.replaceAll(_punctuation, ''),
        sounds: '${s.onset}${s.vowel}${s.coda}',
        stressed: s.stressed,
        endsWord: ends,
        notes: notes,
        places: places,
        value: NoteValue.nearest(plainLength(s, settings) / notes.length),
        rest: hold
            ? NoteValue.whole
            : rest < 0.35
            ? null
            : NoteValue.nearest(rest),
        pause: s.pause,
        hold: hold,
        above: directions.isEmpty ? null : directions.join('   '),
      ),
    );
  }
  return out;
}
