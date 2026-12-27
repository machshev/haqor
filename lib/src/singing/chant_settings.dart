import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Which note each sign below the text is given.
enum ChantKey {
  haikVantoura('Haïk-Vantoura'),
  upsideDown('Upside down'),
  shuffled('Shuffled'),
  oneNote('One note');

  const ChantKey(this.label);
  final String label;
}

/// The scale the steps are sung in. The signs give only the steps.
enum ChantScale {
  automatic('Her usual'),
  raisedThird('Raised third'),
  harmonicMinor('Harmonic minor'),
  minor('Minor'),
  major('Major');

  const ChantScale(this.label);
  final String label;

  /// Semitones above the tonic of each step of the octave.
  List<int> degrees({required bool poetic}) => switch (this) {
    ChantScale.automatic =>
      poetic
          ? harmonicMinor.degrees(poetic: true)
          : raisedThird.degrees(poetic: false),
    ChantScale.raisedThird => const [0, 1, 4, 5, 7, 8, 10],
    ChantScale.harmonicMinor => const [0, 2, 3, 5, 7, 8, 11],
    ChantScale.minor => const [0, 2, 3, 5, 7, 8, 10],
    ChantScale.major => const [0, 2, 4, 5, 7, 9, 11],
  };
}

enum ChantSound {
  voice('Voice'),
  harp('Instrument'),
  both('Both');

  const ChantSound(this.label);
  final String label;
}

/// Who sings: how high they are at home, and how small their mouth is beside
/// the measured voice's.
///
/// The melody with its ornaments runs from four semitones below the home note
/// to thirteen above it, so that each of these homes keeps to its voice's
/// compass.
enum ChantVoice {
  bass('Bass', 45, 0.92),
  tenor('Tenor', 52, 1),
  alto('Alto', 59, 1.13),
  soprano('Soprano', 64, 1.19);

  const ChantVoice(this.label, this.home, this.size);
  final String label;
  final int home;
  final double size;

  bool get high => index >= alto.index;
}

/// Which voices of the harmony are heard, to learn a part and then hold it
/// against the others.
enum ChantBalance {
  all('All alike', 1, 1),
  forward('Mine louder', 1, 0.3),
  alone('Mine alone', 1, 0),
  others('All but mine', 0, 1);

  const ChantBalance(this.label, this.mine, this.theirs);
  final String label;
  final double mine, theirs;
}

/// What plays the melody beside the voice, or without it.
enum ChantInstrument {
  harp('Harp'),
  lyre('Lyre'),
  flute('Flute');

  const ChantInstrument(this.label);
  final String label;
}

/// How the consonants are said; the divine name is Yahweh either way.
enum ChantSpeech {
  modern('Modern'),
  old('Old sounds');

  const ChantSpeech(this.label);
  final String label;
}

/// What the player does after the word selah. Scripture does not say what it
/// means, only that it belongs to the performance.
enum ChantSelah {
  singOn('Sing on'),
  pause('Pause'),
  harp('Instrument plays');

  const ChantSelah(this.label);
  final String label;
}

/// A kind of song Scripture describes, as a place to start from. That the kinds
/// differed is well attested; the tempo and the rest are guesses, for no
/// passage gives any.
enum ChantKind {
  plain('Plain', null),
  dance(
    'Dance',
    'With drums and dancing: Exodus 15:20–21, Psalm 149:3',
    tempo: 260,
    easing: 0,
    swell: 0.7,
    steadyBeat: true,
    drum: true,
    sound: ChantSound.both,
  ),
  procession(
    'Procession',
    'Singers, then players, among girls with drums: Psalm 68:25–26',
    tempo: 190,
    easing: 0.2,
    steadyBeat: true,
    drum: true,
    sound: ChantSound.both,
  ),
  lament(
    'Lament',
    'A skill women taught their daughters: Jeremiah 9:16–19, '
        '2 Samuel 1:17–27',
    tempo: 95,
    stress: 2,
    pauses: 1.8,
    easing: 0.8,
    swell: 1.8,
  ),
  prayer(
    'Prayer alone',
    'A song in the night, with the heart: Psalm 77:7, Psalm 42:9',
    tempo: 120,
    stress: 1.3,
    pauses: 1.5,
    easing: 0.5,
    swell: 1.4,
    sound: ChantSound.both,
  );

  const ChantKind(
    this.label,
    this.passages, {
    this.tempo = 150,
    this.stress = 1.5,
    this.pauses = 1,
    this.easing = 0.4,
    this.swell = 1,
    this.steadyBeat = false,
    this.drum = false,
    this.sound = ChantSound.voice,
  });

  final String label;

  /// Where Scripture describes it.
  final String? passages;
  final double tempo, stress, pauses, easing, swell;
  final bool steadyBeat, drum;
  final ChantSound sound;

  /// [settings] sung as this kind, its notes left as they are.
  ChantSettings of(ChantSettings settings) => settings.copyWith(
    tempo: tempo,
    stress: stress,
    pauses: pauses,
    easing: easing,
    swell: swell,
    steadyBeat: steadyBeat,
    drum: drum,
    sound: sound,
  );

  bool matches(ChantSettings s) =>
      s.tempo == tempo &&
      s.stress == stress &&
      s.pauses == pauses &&
      s.easing == easing &&
      s.swell == swell &&
      s.steadyBeat == steadyBeat &&
      s.drum == drum &&
      s.sound == sound;
}

/// How a passage is sung. Everything but the key's steps is the singer's to
/// choose: no accent is known to mark tempo.
@immutable
class ChantSettings {
  const ChantSettings({
    this.tempo = 150,
    this.stress = 1.5,
    this.pauses = 1,
    this.easing = 0.4,
    this.swell = 1,
    this.steadyBeat = false,
    this.drum = false,
    this.tonic = 52,
    this.key = ChantKey.haikVantoura,
    this.shuffle = 1,
    this.scale = ChantScale.automatic,
    this.sound = ChantSound.voice,
    this.instrument = ChantInstrument.harp,
    this.harp = 0.35,
    this.ornaments = true,
    this.flourish = 0,
    this.selah = ChantSelah.singOn,
    this.voice = ChantVoice.tenor,
    this.harmony = false,
    this.balance = ChantBalance.all,
    this.speech = ChantSpeech.modern,
    this.manyVoices = true,
    this.everySilluq = true,
    this.follow = true,
  });

  static const minTempo = 50.0, maxTempo = 400.0;
  static const minTonic = 40, maxTonic = 64;

  /// Plain syllables a minute.
  final double tempo;

  /// How many times longer a stressed syllable is than a plain one.
  final double stress;

  /// How long the rests at the breaks are; zero runs straight on.
  final double pauses;

  /// How much the singing slows into each break.
  final double easing;

  /// How far the singing swells and falls with the verse; zero sings all alike.
  final double swell;

  /// Whether the stresses fall at even times, the syllables between them
  /// hurrying or stretching to fit.
  final bool steadyBeat;

  /// A drum on each stress.
  final bool drum;

  /// The tonic, as a MIDI note; 52 is the E below middle C.
  final int tonic;
  final ChantKey key;

  /// Which shuffled key [ChantKey.shuffled] uses.
  final int shuffle;
  final ChantScale scale;
  final ChantSound sound;

  final ChantInstrument instrument;

  /// How loud the instrument goes with a voice.
  final double harp;

  /// Whether the signs above the words are sung, and how much longer each
  /// added note makes its syllable, in plain syllables; Haïk-Vantoura gives
  /// them no time of their own.
  final bool ornaments;
  final double flourish;

  final ChantSelah selah;

  /// The voice that sings, or the singer's own among the four in [harmony].
  final ChantVoice voice;

  /// Whether four voices sing in parts, the soprano having the melody.
  final bool harmony;
  final ChantBalance balance;

  final ChantSpeech speech;

  /// Whether many voices sing "for his kindness is for ever".
  final bool manyVoices;

  /// Whether the silluq-shaped marks inside a verse are sung as silluq, as
  /// Haïk-Vantoura does, or passed over as meteg.
  final bool everySilluq;

  /// Whether the reader keeps the verse being sung in view.
  final bool follow;

  /// These settings sung by [voice] alone, where it is at home.
  ChantSettings sungBy(ChantVoice voice) =>
      copyWith(voice: voice, harmony: false, tonic: voice.home);

  /// These settings in four parts, or by one voice again.
  ChantSettings inHarmony(bool on) =>
      on ? copyWith(harmony: true, tonic: 52) : sungBy(voice);

  /// These settings with the home note where the melody has it: in harmony,
  /// the soprano's, for [tonic] then gives only its name.
  ChantSettings get placed =>
      harmony ? copyWith(tonic: minPlaced + (tonic - minPlaced) % 12) : this;
  static const minPlaced = 58;

  /// The voices heard, and how loud each is.
  List<(ChantVoice, double)> get singers => !harmony
      ? [(voice, 1)]
      : [
          for (final v in ChantVoice.values.reversed)
            if ((v == voice ? balance.mine : balance.theirs) case final level
                when level > 0)
              (v, level),
        ];

  /// The step from the tonic each sign (0 to 7) is sung on.
  List<int> get steps => switch (key) {
    ChantKey.haikVantoura => const [-2, -1, 0, 1, 2, 3, 4, 5],
    ChantKey.upsideDown => const [2, 1, 0, -1, -2, -3, -4, -5],
    ChantKey.shuffled => [
      -2,
      -1,
      0,
      1,
      2,
      3,
      4,
      5,
    ]..shuffle(math.Random(shuffle)),
    ChantKey.oneNote => const [0, 0, 0, 0, 0, 0, 0, 0],
  };

  /// How many half degrees above the tonic a sign is sung, or an ornament
  /// [offset] half degrees from it: an odd number is a semitone above the
  /// degree below.
  int halfDegrees(int sign, {int offset = 0}) =>
      // A key turned upside down turns its ornaments over too.
      2 * steps[sign] + (key == ChantKey.upsideDown ? -offset : offset);

  /// The MIDI note of a sign, or of an ornament on it (see [halfDegrees]).
  int note(int sign, {int offset = 0, required bool poetic}) {
    return noteAt(halfDegrees(sign, offset: offset), poetic: poetic);
  }

  /// The MIDI note [half] half degrees above the tonic.
  int noteAt(int half, {required bool poetic}) {
    final step = (half / 2).floor();
    final octave = (step / 7).floor();
    final degree = scale.degrees(poetic: poetic)[step - 7 * octave];
    return tonic + 12 * octave + degree + (half.isOdd ? 1 : 0);
  }

  ChantSettings copyWith({
    double? tempo,
    double? stress,
    double? pauses,
    double? easing,
    double? swell,
    bool? steadyBeat,
    bool? drum,
    int? tonic,
    ChantKey? key,
    int? shuffle,
    ChantScale? scale,
    ChantSound? sound,
    ChantInstrument? instrument,
    double? harp,
    bool? ornaments,
    double? flourish,
    ChantSelah? selah,
    ChantVoice? voice,
    bool? harmony,
    ChantBalance? balance,
    ChantSpeech? speech,
    bool? manyVoices,
    bool? everySilluq,
    bool? follow,
  }) => ChantSettings(
    tempo: tempo ?? this.tempo,
    stress: stress ?? this.stress,
    pauses: pauses ?? this.pauses,
    easing: easing ?? this.easing,
    swell: swell ?? this.swell,
    steadyBeat: steadyBeat ?? this.steadyBeat,
    drum: drum ?? this.drum,
    tonic: tonic ?? this.tonic,
    key: key ?? this.key,
    shuffle: shuffle ?? this.shuffle,
    scale: scale ?? this.scale,
    sound: sound ?? this.sound,
    instrument: instrument ?? this.instrument,
    harp: harp ?? this.harp,
    ornaments: ornaments ?? this.ornaments,
    flourish: flourish ?? this.flourish,
    selah: selah ?? this.selah,
    voice: voice ?? this.voice,
    harmony: harmony ?? this.harmony,
    balance: balance ?? this.balance,
    speech: speech ?? this.speech,
    manyVoices: manyVoices ?? this.manyVoices,
    everySilluq: everySilluq ?? this.everySilluq,
    follow: follow ?? this.follow,
  );

  Map<String, Object> toJson() => {
    'tempo': tempo,
    'stress': stress,
    'pauses': pauses,
    'easing': easing,
    'swell': swell,
    'steadyBeat': steadyBeat,
    'drum': drum,
    'tonic': tonic,
    'key': key.name,
    'shuffle': shuffle,
    'scale': scale.name,
    'sound': sound.name,
    'instrument': instrument.name,
    'harp': harp,
    'ornaments': ornaments,
    'flourish': flourish,
    'selah': selah.name,
    'voice': voice.name,
    'harmony': harmony,
    'balance': balance.name,
    'speech': speech.name,
    'manyVoices': manyVoices,
    'everySilluq': everySilluq,
    'follow': follow,
  };

  /// Settings as saved, whatever is missing or out of range at its default.
  factory ChantSettings.fromJson(Map<String, Object?> json) {
    const d = ChantSettings();
    double number(String key, double low, double high, double fallback) =>
        switch (json[key]) {
          final num n when n >= low && n <= high => n.toDouble(),
          _ => fallback,
        };
    bool flag(String key, bool fallback) =>
        json[key] is bool ? json[key]! as bool : fallback;
    T choice<T extends Enum>(String key, List<T> values, T fallback) =>
        values.where((v) => v.name == json[key]).firstOrNull ?? fallback;
    return ChantSettings(
      tempo: number('tempo', minTempo, maxTempo, d.tempo),
      stress: number('stress', 1, 3, d.stress),
      pauses: number('pauses', 0, 3, d.pauses),
      easing: number('easing', 0, 1, d.easing),
      swell: number('swell', 0, 2, d.swell),
      steadyBeat: flag('steadyBeat', d.steadyBeat),
      drum: flag('drum', d.drum),
      tonic: number(
        'tonic',
        minTonic.toDouble(),
        maxTonic.toDouble(),
        d.tonic.toDouble(),
      ).round(),
      key: choice('key', ChantKey.values, d.key),
      shuffle: number('shuffle', 1, 1e9, 1).round(),
      scale: choice('scale', ChantScale.values, d.scale),
      sound: choice('sound', ChantSound.values, d.sound),
      instrument: choice('instrument', ChantInstrument.values, d.instrument),
      harp: number('harp', 0, 1, d.harp),
      ornaments: flag('ornaments', d.ornaments),
      flourish: number('flourish', 0, 1, d.flourish),
      selah: choice('selah', ChantSelah.values, d.selah),
      voice: choice('voice', ChantVoice.values, d.voice),
      harmony: flag('harmony', d.harmony),
      balance: choice('balance', ChantBalance.values, d.balance),
      speech: choice('speech', ChantSpeech.values, d.speech),
      manyVoices: flag('manyVoices', d.manyVoices),
      everySilluq: flag('everySilluq', d.everySilluq),
      follow: flag('follow', d.follow),
    );
  }
}

/// A change of tempo from one word on, until the next mark in its chapter.
@immutable
class TempoMark {
  const TempoMark({
    required this.book,
    required this.chapter,
    required this.verse,
    required this.word,
    required this.factor,
  });

  static const minFactor = 0.4, maxFactor = 2.5;

  /// 1-based book, as the database counts, and the word's lexical position.
  final int book, chapter, verse, word;

  /// How many times the settings' tempo it is sung at.
  final double factor;

  bool samePlace(TempoMark other) =>
      book == other.book &&
      chapter == other.chapter &&
      verse == other.verse &&
      word == other.word;

  bool startsBy(int verse, int word) =>
      this.verse < verse || (this.verse == verse && this.word <= word);

  TempoMark withFactor(double factor) => TempoMark(
    book: book,
    chapter: chapter,
    verse: verse,
    word: word,
    factor: factor,
  );

  List<num> toJson() => [book, chapter, verse, word, factor];

  static TempoMark? fromJson(Object? json) => switch (json) {
    [final int b, final int c, final int v, final int w, final num f]
        when f >= minFactor && f <= maxFactor =>
      TempoMark(book: b, chapter: c, verse: v, word: w, factor: f.toDouble()),
    _ => null,
  };
}

/// A MIDI note's name, as `E3`.
String noteName(int midi) =>
    '${const ['C', 'C♯', 'D', 'D♯', 'E', 'F', 'F♯', 'G', 'G♯', 'A', 'A♯', 'B'][midi % 12]}'
    '${midi ~/ 12 - 1}';
