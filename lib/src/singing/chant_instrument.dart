import 'chant_notation.dart';
import 'chant_settings.dart';

/// The strings of a lyre from G3 to A5 tuned in C, as they are usually sold
/// with sixteen strings.
const kLyreStrings = [
  StaffNote(25, 0), // G3
  StaffNote(26, 0),
  StaffNote(27, 0),
  StaffNote(28, 0), // C4
  StaffNote(29, 0),
  StaffNote(30, 0),
  StaffNote(31, 0),
  StaffNote(32, 0),
  StaffNote(33, 0),
  StaffNote(34, 0),
  StaffNote(35, 0), // C5
  StaffNote(36, 0),
  StaffNote(37, 0),
  StaffNote(38, 0),
  StaffNote(39, 0),
  StaffNote(40, 0), // A5
];

/// The notes from the lowest to the highest an instrument has.
(int, int)? rangeOf(ChantInstrument instrument) => switch (instrument) {
  ChantInstrument.harp => null,
  ChantInstrument.lyre => (kLyreStrings.first.midi, kLyreStrings.last.midi),
  // A concert flute, from middle C.
  ChantInstrument.flute => (60, 96),
};

/// How many octaves above the voice an instrument plays, for the most of the
/// melody to lie within it. The accents' own notes count before ornaments.
int octavesUp(ChantInstrument instrument, ChantSettings settings) {
  final range = rangeOf(instrument);
  if (range == null) return 0;
  final (low, high) = range;
  var best = 0, least = double.infinity;
  for (var octaves = 0; octaves <= 4; octaves++) {
    var missed = 0.0;
    for (var sign = 0; sign < 8; sign++) {
      for (final offset in const [0, -4, -2, 2, 4, 6]) {
        final note =
            settings.note(sign, offset: offset, poetic: false) + 12 * octaves;
        if (note < low || note > high) missed += offset == 0 ? 100 : 1;
      }
    }
    if (missed < least) (best, least) = (octaves, missed);
  }
  return best;
}

/// The settings with the home note where [instrument] plays it.
ChantSettings settingsFor(ChantInstrument instrument, ChantSettings settings) =>
    settings.copyWith(
      tonic: settings.tonic + 12 * octavesUp(instrument, settings),
    );

/// How a lyre is tuned to a scale: each string keeps its letter, raised or
/// lowered as the scale has it.
class LyreTuning {
  LyreTuning(ChantSettings settings, {required bool poetic})
    : this._(
        Spelling(settingsFor(ChantInstrument.lyre, settings), poetic: poetic),
      );

  LyreTuning._(Spelling spelling)
    : strings = [
        for (final s in kLyreStrings)
          StaffNote(s.step, spelling.scaleAlter(s.step)),
      ];

  final List<StaffNote> strings;

  late final Set<int> _notes = {for (final s in strings) s.midi};

  bool plays(StaffNote note) => _notes.contains(note.midi);

  /// The strings tuned away from the plain notes.
  List<StaffNote> get changed => [
    for (final s in strings)
      if (s.alter != 0) s,
  ];

  /// The letters to retune, as `G to G♯ (3 strings)`.
  String get directions {
    final letters = <int, List<StaffNote>>{};
    for (final s in changed) {
      (letters[s.step % 7] ??= []).add(s);
    }
    return letters.values
        .map((l) {
          final letter = 'CDEFGAB'[l.first.step % 7];
          return '$letter to ${l.first.name} (${l.length} strings)';
        })
        .join(', ');
  }
}

/// The home note nearest the present one with the fewest strings to retune,
/// or null if the present one is as good.
int? easierHomeNote(ChantSettings settings, {required bool poetic}) {
  (int, int) cost(int tonic) {
    final at = settings.copyWith(tonic: tonic);
    final tuning = LyreTuning(at, poetic: poetic);
    final lifted = settingsFor(ChantInstrument.lyre, at);
    final spelling = Spelling(lifted, poetic: poetic);
    final missed = [
      for (var sign = 0; sign < 8; sign++)
        if (!tuning.plays(spelling.write(sign))) sign,
    ].length;
    // Two semitones on one string count as more than one on two.
    final turns = tuning.changed.fold(0, (n, s) => n + s.alter * s.alter);
    return (missed, turns);
  }

  bool better((int, int) a, (int, int) b) =>
      a.$1 < b.$1 || (a.$1 == b.$1 && a.$2 < b.$2);
  var best = settings.tonic, least = cost(best);
  for (var away = 1; away <= 12; away++) {
    for (final tonic in [settings.tonic + away, settings.tonic - away]) {
      if (tonic < ChantSettings.minTonic || tonic > ChantSettings.maxTonic) {
        continue;
      }
      final now = cost(tonic);
      if (better(now, least)) (best, least) = (tonic, now);
    }
  }
  return best == settings.tonic ? null : best;
}
