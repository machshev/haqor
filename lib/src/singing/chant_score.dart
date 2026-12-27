import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../bindings/bindings.dart';
import 'chant_harmony.dart';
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
    this.level = 0,
    this.many = false,
    this.interlude = const [],
    this.parts = const {},
  });

  /// The lexical position of its word.
  final int word;
  final String onset, vowel, coda;

  /// MIDI notes, sung one after another: the melody.
  final List<int> notes;
  final bool stressed;

  /// Seconds from the start of the verse, how long it is sung, and the
  /// silence after it.
  final double start, length, rest;

  /// How loud it is sung, in dB from the middle.
  final double level;

  /// Whether many voices sing it.
  final bool many;

  /// MIDI notes the harp plays through the rest, evenly.
  final List<int> interlude;

  /// In harmony, the notes under [notes] of the other voices, as many.
  final Map<ChantVoice, List<int>> parts;

  /// The notes [voice] sings: the melody, unless it has a part of its own.
  List<int> notesOf(ChantVoice voice) => parts[voice] ?? notes;

  /// This syllable as [voice] sings it.
  SungSyllable sungBy(ChantVoice voice) => !parts.containsKey(voice)
      ? this
      : SungSyllable(
          word: word,
          onset: onset,
          vowel: vowel,
          coda: coda,
          notes: parts[voice]!,
          stressed: stressed,
          start: start,
          length: length,
          rest: rest,
          level: level,
          many: many,
        );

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

/// The rest after selah, in plain syllables.
const _selahRest = 6.0;

/// Where the phrase ending at [end] begins: after the last strong break.
int _phraseStart(List<ChantSyllableEntry> syllables, int end) {
  var start = end;
  while (start > 0 && syllables[start - 1].pause < 2) {
    start--;
  }
  return start;
}

/// How loud each syllable is sung, in dB from the middle, before the settings
/// have their say.
///
/// Nothing in the text marks loudness. This is what a singer would commonly do
/// with what it does give: grow into the middle of each phrase and fall away at
/// its break, further the stronger the break; lift the stresses and the
/// ornamented words; and rise with the melody.
List<double> verseLevels(
  List<ChantSyllableEntry> syllables,
  List<List<int>> notes,
) {
  final out = List.filled(syllables.length, 0.0);
  // Swells over the stretch each strength of break closes, one within another.
  void swell(int strength, double rise, double fall) {
    var from = 0;
    for (final (i, s) in syllables.indexed) {
      if (s.pause < strength && i + 1 < syllables.length) continue;
      final last = i - from;
      for (var n = 0; n <= last; n++) {
        final t = last == 0 ? 0.5 : n / last;
        // From nothing up to the crest, then down to the fall.
        const crest = 0.6;
        out[from + n] += t <= crest
            ? rise * math.sin(math.pi / 2 * t / crest)
            : rise - (rise + fall) * math.pow((t - crest) / (1 - crest), 2);
      }
      from = i + 1;
    }
  }

  swell(4, 1.5, 1.5);
  swell(3, 1.5, 1);
  swell(2, 2, 1);
  final sung = [for (final n in notes) n.fold(0, (a, b) => a + b) / n.length];
  final mean = sung.fold(0.0, (a, b) => a + b) / math.max(1, sung.length);
  for (final (i, s) in syllables.indexed) {
    out[i] +=
        (s.stressed ? 1.5 : (s.light ? -2 : -0.5)) +
        (s.ornate.length > s.signs.length ? 1 : 0) +
        (0.35 * (sung[i] - mean)).clamp(-2.5, 2.5);
  }
  // About a middle of nothing, so that more feeling is not simply louder.
  final middle = out.fold(0.0, (a, b) => a + b) / math.max(1, out.length);
  return [for (final x in out) x - middle];
}

/// How long a syllable is in plain syllables, before the singing slows into a
/// break or is fitted to a beat.
double plainLength(ChantSyllableEntry s, ChantSettings settings) =>
    _weight(s, settings) + _flourish(s, settings);

double _weight(ChantSyllableEntry s, ChantSettings settings) =>
    s.stressed ? settings.stress : (s.light ? 0.5 : 1.0);

double _flourish(ChantSyllableEntry s, ChantSettings settings) =>
    settings.ornaments
    ? settings.flourish * math.max(0, s.ornate.length - s.signs.length)
    : 0;

/// The rest at the break after a syllable, in plain syllables.
double plainRest(ChantSyllableEntry s, ChantSettings settings) =>
    settings.pauses * _rests[s.pause.clamp(0, 4)];

/// Places a verse's syllables in time, each word at [tempoOf] times the
/// settings' tempo.
List<SungSyllable> scoreVerse(
  ChantVerseEntry verse,
  ChantSettings settings, {
  double Function(int word)? tempoOf,
}) {
  settings = settings.placed;
  final syllables = verse.syllables;
  int strength(ChantSyllableEntry s) => s.pause.clamp(0, 4);
  final lengths = [
    for (final s in syllables)
      _weight(s, settings) * (1 + settings.easing * _drawn[strength(s)]) +
          _flourish(s, settings),
  ];
  final rests = [for (final s in syllables) plainRest(s, settings)];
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
  List<int> notesOf(ChantSyllableEntry s) => [
    if (settings.ornaments)
      for (final n in s.ornate)
        settings.note(n.sign, offset: n.offset, poetic: verse.poetic)
    else
      for (final sign in s.signs) settings.note(sign, poetic: verse.poetic),
  ];
  final notes = [for (final s in syllables) notesOf(s)];
  final chords = settings.harmony ? harmonize(verse, settings) : null;
  final levels = verseLevels(syllables, notes);
  // The harp gives back the notes of the phrase that selah closes.
  final interludes = <int, List<int>>{};
  for (final (i, s) in syllables.indexed) {
    final ends =
        s.selah &&
        (i + 1 == syllables.length || syllables[i + 1].word != s.word);
    if (!ends || settings.selah == ChantSelah.singOn) continue;
    var length = _selahRest;
    if (settings.selah == ChantSelah.harp) {
      final phrase = [
        for (final n in notes.sublist(_phraseStart(syllables, i), i + 1)) ...n,
      ];
      interludes[i] = phrase;
      length = math.max(length, phrase.length.toDouble());
    }
    // Whole beats, where the beat is steady.
    if (settings.steadyBeat) length = (length / _beat).ceil() * _beat;
    rests[i] += length;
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
          notes: notes[i],
          stressed: s.stressed,
          start: at,
          length: lengths[i] * unit,
          rest: rests[i] * unit,
          level: settings.swell * levels[i],
          many: settings.manyVoices && s.refrain,
          interlude: interludes[i] ?? const [],
          parts: {
            if (chords != null)
              for (final v in const [
                ChantVoice.alto,
                ChantVoice.tenor,
                ChantVoice.bass,
              ])
                v: [
                  for (final chord in chords[i])
                    settings.noteAt(2 * chord[v]!, poetic: verse.poetic),
                ],
          },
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
