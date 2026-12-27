import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../bindings/bindings.dart';
import 'chant_settings.dart';

/// One syllable placed in time.
@immutable
class SungSyllable {
  const SungSyllable({
    required this.word,
    required this.onset,
    required this.vowel,
    required this.coda,
    required this.notes,
    required this.stressed,
    required this.start,
    required this.length,
    required this.rest,
  });

  /// The lexical position of its word.
  final int word;
  final String onset, vowel, coda;

  /// MIDI notes, sung one after another.
  final List<int> notes;
  final bool stressed;

  /// Seconds from the start of the verse, how long it is sung, and the
  /// silence after it.
  final double start, length, rest;

  double get end => start + length + rest;
  String get text => '$onset$vowel$coda';
}

/// Rests at each strength of break, and how far the syllable before it is
/// drawn out, in plain syllables.
const _rests = [0.0, 0.25, 0.7, 1.4, 2.2];
const _drawn = [0.0, 0.3, 0.8, 1.4, 1.8];

/// Plain syllables from one stress to the next when the beat is steady,
/// close to the mean in the text.
const _beat = 2.5;

/// Places a verse's syllables in time, each word at [tempoOf] times the
/// settings' tempo.
List<SungSyllable> scoreVerse(
  ChantVerseEntry verse,
  ChantSettings settings, {
  double Function(int word)? tempoOf,
}) {
  final syllables = verse.syllables;
  int strength(ChantSyllableEntry s) => s.pause.clamp(0, 4);
  final lengths = [
    for (final s in syllables)
      (s.stressed ? settings.stress : (s.light ? 0.5 : 1.0)) *
              (1 + settings.easing * _drawn[strength(s)]) +
          (settings.ornaments
              ? settings.flourish *
                    math.max(0, s.ornate.length - s.signs.length)
              : 0),
  ];
  final rests = [
    for (final s in syllables) settings.pauses * _rests[strength(s)],
  ];
  if (settings.steadyBeat) {
    // Each stress and the syllables up to the next fill one beat, and the
    // rests are whole beats.
    final stresses = [
      for (final (i, s) in syllables.indexed)
        if (s.stressed) i,
    ];
    for (final (n, first) in stresses.indexed) {
      final next = n + 1 < stresses.length ? stresses[n + 1] : syllables.length;
      final sum = lengths.sublist(first, next).fold(0.0, (a, b) => a + b);
      for (var i = first; i < next; i++) {
        lengths[i] *= _beat / sum;
      }
    }
    for (final (i, s) in syllables.indexed) {
      rests[i] = strength(s) >= 3 ? _beat * settings.pauses.round() : 0;
    }
  }
  var at = 0.0;
  return [
    for (final (i, s) in syllables.indexed)
      () {
        final unit = 60 / (settings.tempo * (tempoOf?.call(s.word) ?? 1));
        final sung = SungSyllable(
          word: s.word,
          onset: s.onset,
          vowel: s.vowel,
          coda: s.coda,
          notes: [
            if (settings.ornaments)
              for (final n in s.ornate)
                settings.note(n.sign, offset: n.offset, poetic: verse.poetic)
            else
              for (final sign in s.signs)
                settings.note(sign, poetic: verse.poetic),
          ],
          stressed: s.stressed,
          start: at,
          length: lengths[i] * unit,
          rest: rests[i] * unit,
        );
        at = sung.end;
        return sung;
      }(),
  ];
}

/// The syllable being sung [seconds] into the verse, or null past its end.
int? syllableAt(List<SungSyllable> score, double seconds) {
  if (score.isEmpty || seconds >= score.last.end) return null;
  var low = 0, high = score.length - 1;
  while (low < high) {
    final middle = (low + high + 1) >> 1;
    if (score[middle].start <= seconds) {
      low = middle;
    } else {
      high = middle - 1;
    }
  }
  return low;
}
