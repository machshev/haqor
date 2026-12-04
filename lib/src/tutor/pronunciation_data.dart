/// How each Hebrew sound is made in the mouth, for the pronunciation page's
/// diagram, with the recorded sample that plays it.
///
/// The recordings are IPA samples from Wikimedia Commons: consonants recorded
/// by Peter Isotalo (each between two [a]s, as in [aba]), vowels by
/// Denelson83, the lateral fricative by tFighterPilot, all CC BY-SA 3.0.
/// See `assets/audio/ATTRIBUTION.md`.
library;

/// Where in the mouth the sound is shaped, front to back.
enum Place {
  bilabial('both lips'),
  labiodental('the lower lip and the upper teeth'),
  dental('the tongue tip and the upper teeth'),
  alveolar('the tongue tip and the ridge behind the upper teeth'),
  postalveolar('the tongue blade, just behind the ridge'),
  palatal('the front of the tongue and the hard palate'),
  velar('the back of the tongue and the soft palate'),
  uvular('the back of the tongue and the uvula'),
  pharyngeal('the tongue root and the back of the throat'),
  glottal('the vocal folds in the larynx'),

  /// A vowel: no closure, only the shape of the tongue and lips.
  vowel('the open mouth');

  const Place(this.parts);

  /// The parts that meet, as a phrase: "both lips".
  final String parts;
}

/// How the air passes the place where the sound is made.
enum Manner {
  stop('Stop', 'The air is shut off completely, then released with a pop.'),
  fricative(
    'Fricative',
    'The parts come close but do not touch, and the air hisses through the '
        'narrow gap.',
  ),
  affricate(
    'Affricate',
    'A stop released straight into a hiss at the same place: t then s.',
  ),
  nasal(
    'Nasal',
    'The mouth is shut, the soft palate drops, and the air flows out '
        'through the nose.',
  ),
  trill(
    'Trill',
    'The tongue tip is held loosely against the ridge and the air makes it '
        'flap several times.',
  ),
  approximant(
    'Approximant',
    'The parts come near each other but leave room for the air to flow '
        'smoothly, with no hiss.',
  ),
  lateral(
    'Lateral',
    'The tongue tip touches the ridge and the air flows out around the '
        'sides of the tongue.',
  ),
  lateralFricative(
    'Lateral fricative',
    'The tongue tip touches the ridge and the air hisses out around the '
        'sides of the tongue.',
  ),
  vowel('Vowel', 'The air flows freely; the tongue and lips give the colour.');

  const Manner(this.label, this.explanation);
  final String label;
  final String explanation;
}

/// One way of saying a sound: where and how it is made, and its sample.
class Articulation {
  final String ipa;
  final Place place;
  final Manner manner;
  final bool voiced;

  /// Lips pushed forward and rounded.
  final bool rounded;

  /// The tongue root also pulled back towards the throat (the "emphatic"
  /// consonants of ancient Hebrew).
  final bool emphatic;

  /// For a vowel: how far forward the tongue is, 0 (back) to 1 (front), and
  /// how high, 0 (low, mouth open) to 1 (high, mouth nearly closed).
  final double front, high;

  /// The bundled sample, a path under `assets/audio/ipa/`, or null when no
  /// recording exists (the emphatics).
  final String? audio;

  /// A practical hint for an English speaker.
  final String hint;

  const Articulation({
    required this.ipa,
    required this.place,
    required this.manner,
    required this.voiced,
    required this.audio,
    required this.hint,
    this.rounded = false,
    this.emphatic = false,
    this.front = 0.5,
    this.high = 0.5,
  });

  const Articulation.vowel({
    required this.ipa,
    required this.front,
    required this.high,
    required this.audio,
    required this.hint,
    this.rounded = false,
  }) : place = Place.vowel,
       manner = Manner.vowel,
       voiced = true,
       emphatic = false;

  String get assetPath => 'audio/ipa/$audio.mp3';

  /// "Voiced alveolar stop", in the plain words the page uses.
  String get summary {
    if (manner == Manner.vowel) {
      final height = high > 0.8
          ? 'Close'
          : high > 0.55
          ? 'Close-mid'
          : high > 0.3
          ? 'Open-mid'
          : 'Open';
      final backness = front > 0.7
          ? 'front'
          : front < 0.3
          ? 'back'
          : 'central';
      return '$height $backness${rounded ? ' rounded' : ''} vowel';
    }
    final v = voiced ? 'Voiced' : 'Voiceless';
    final e = emphatic ? ' emphatic' : '';
    return '$v$e ${place.name} ${manner.label.toLowerCase()}';
  }
}

/// One reading of a sign: a label saying when it applies, and how it is said.
typedef Reading = ({String label, Articulation sound});

/// A letter or vowel sign and the ways of saying it, the modern (the app's
/// default) first.
class SoundSign {
  final String glyph;
  final String name;
  final List<Reading> readings;
  final bool isVowel;

  /// For an older Semitic consonant, the Hebrew letter that writes it.
  final String? writtenAs;

  const SoundSign(
    this.glyph,
    this.name,
    this.readings, {
    this.isVowel = false,
    this.writtenAs,
  });

  /// An older Semitic consonant, shown by its transliteration.
  bool get isOlder => writtenAs != null;
}

// The consonant samples.
const _glottalStop = Articulation(
  ipa: 'ʔ',
  place: Place.glottal,
  manner: Manner.stop,
  voiced: false,
  audio: 'glottal_stop',
  hint: 'The catch in the middle of “uh-oh”.',
);
const _b = Articulation(
  ipa: 'b',
  place: Place.bilabial,
  manner: Manner.stop,
  voiced: true,
  audio: 'voiced_bilabial_plosive',
  hint: 'As in “boy”.',
);
const _v = Articulation(
  ipa: 'v',
  place: Place.labiodental,
  manner: Manner.fricative,
  voiced: true,
  audio: 'voiced_labiodental_fricative',
  hint: 'As in “vine”.',
);
const _beta = Articulation(
  ipa: 'β',
  place: Place.bilabial,
  manner: Manner.fricative,
  voiced: true,
  audio: 'voiced_bilabial_fricative',
  hint: 'A v made with both lips, as if blowing gently while saying b.',
);
const _g = Articulation(
  ipa: 'g',
  place: Place.velar,
  manner: Manner.stop,
  voiced: true,
  audio: 'voiced_velar_plosive',
  hint: 'As in “girl”.',
);
const _gh = Articulation(
  ipa: 'ɣ',
  place: Place.velar,
  manner: Manner.fricative,
  voiced: true,
  audio: 'voiced_velar_fricative',
  hint: 'A g that is not quite closed, so it buzzes: a voiced “Bach” sound.',
);
const _d = Articulation(
  ipa: 'd',
  place: Place.alveolar,
  manner: Manner.stop,
  voiced: true,
  audio: 'voiced_alveolar_plosive',
  hint: 'As in “door”.',
);
const _dh = Articulation(
  ipa: 'ð',
  place: Place.dental,
  manner: Manner.fricative,
  voiced: true,
  audio: 'voiced_dental_fricative',
  hint: 'The th of “this”.',
);
const _h = Articulation(
  ipa: 'h',
  place: Place.glottal,
  manner: Manner.fricative,
  voiced: false,
  audio: 'voiceless_glottal_fricative',
  hint: 'As in “hay”: breath through open vocal folds.',
);
const _w = Articulation(
  ipa: 'w',
  place: Place.velar,
  manner: Manner.approximant,
  voiced: true,
  rounded: true,
  audio: 'voiced_labiovelar_approximant',
  hint: 'As in “way”: rounded lips with the back of the tongue raised.',
);
const _z = Articulation(
  ipa: 'z',
  place: Place.alveolar,
  manner: Manner.fricative,
  voiced: true,
  audio: 'voiced_alveolar_fricative',
  hint: 'As in “zebra”.',
);
const _chUvular = Articulation(
  ipa: 'χ',
  place: Place.uvular,
  manner: Manner.fricative,
  voiced: false,
  audio: 'voiceless_uvular_fricative',
  hint: 'The ch of “Bach”, scraped against the uvula.',
);
const _chVelar = Articulation(
  ipa: 'x',
  place: Place.velar,
  manner: Manner.fricative,
  voiced: false,
  audio: 'voiceless_velar_fricative',
  hint: 'The ch of Scottish “loch”: a k that is not quite closed.',
);
const _hPharyngeal = Articulation(
  ipa: 'ħ',
  place: Place.pharyngeal,
  manner: Manner.fricative,
  voiced: false,
  audio: 'voiceless_pharyngeal_fricative',
  hint:
      'A strong, breathy h squeezed from deep in the throat, like fogging a '
      'mirror with the throat tightened.',
);
const _t = Articulation(
  ipa: 't',
  place: Place.alveolar,
  manner: Manner.stop,
  voiced: false,
  audio: 'voiceless_alveolar_plosive',
  hint: 'As in “tin”.',
);
const _tEmphatic = Articulation(
  ipa: 'tˤ',
  place: Place.alveolar,
  manner: Manner.stop,
  voiced: false,
  emphatic: true,
  audio: null,
  hint:
      'A t said with the tongue root pulled back into the throat, which '
      'darkens the vowels around it.',
);
const _th = Articulation(
  ipa: 'θ',
  place: Place.dental,
  manner: Manner.fricative,
  voiced: false,
  audio: 'voiceless_dental_fricative',
  hint: 'The th of “thin”.',
);
const _y = Articulation(
  ipa: 'j',
  place: Place.palatal,
  manner: Manner.approximant,
  voiced: true,
  audio: 'palatal_approximant',
  hint: 'As in “yes”.',
);
const _k = Articulation(
  ipa: 'k',
  place: Place.velar,
  manner: Manner.stop,
  voiced: false,
  audio: 'voiceless_velar_plosive',
  hint: 'As in “king”.',
);
const _l = Articulation(
  ipa: 'l',
  place: Place.alveolar,
  manner: Manner.lateral,
  voiced: true,
  audio: 'alveolar_lateral_approximant',
  hint: 'As in “look”.',
);
const _m = Articulation(
  ipa: 'm',
  place: Place.bilabial,
  manner: Manner.nasal,
  voiced: true,
  audio: 'bilabial_nasal',
  hint: 'As in “mother”.',
);
const _n = Articulation(
  ipa: 'n',
  place: Place.alveolar,
  manner: Manner.nasal,
  voiced: true,
  audio: 'alveolar_nasal',
  hint: 'As in “now”.',
);
const _s = Articulation(
  ipa: 's',
  place: Place.alveolar,
  manner: Manner.fricative,
  voiced: false,
  audio: 'voiceless_alveolar_sibilant',
  hint: 'As in “sun”.',
);
const _ayin = Articulation(
  ipa: 'ʕ',
  place: Place.pharyngeal,
  manner: Manner.fricative,
  voiced: true,
  audio: 'voiced_pharyngeal_fricative',
  hint:
      'A voiced squeeze deep in the throat, as when gagging slightly; the '
      'voice of ח.',
);
const _p = Articulation(
  ipa: 'p',
  place: Place.bilabial,
  manner: Manner.stop,
  voiced: false,
  audio: 'voiceless_bilabial_plosive',
  hint: 'As in “pay”.',
);
const _f = Articulation(
  ipa: 'f',
  place: Place.labiodental,
  manner: Manner.fricative,
  voiced: false,
  audio: 'voiceless_labiodental_fricative',
  hint: 'As in “fish”.',
);
const _ts = Articulation(
  ipa: 'ts',
  place: Place.alveolar,
  manner: Manner.affricate,
  voiced: false,
  audio: 'voiceless_alveolar_sibilant_affricate',
  hint: 'The ts of “cats”.',
);
const _sEmphatic = Articulation(
  ipa: 'sˤ',
  place: Place.alveolar,
  manner: Manner.fricative,
  voiced: false,
  emphatic: true,
  audio: null,
  hint:
      'An s said with the tongue root pulled back into the throat, which '
      'darkens the vowels around it.',
);
const _q = Articulation(
  ipa: 'q',
  place: Place.uvular,
  manner: Manner.stop,
  voiced: false,
  audio: 'voiceless_uvular_plosive',
  hint: 'A k made further back, against the uvula; it sounds hollow.',
);
const _rUvular = Articulation(
  ipa: 'ʁ',
  place: Place.uvular,
  manner: Manner.fricative,
  voiced: true,
  audio: 'voiced_uvular_fricative',
  hint: 'The r of French “Paris”: a soft gargle at the uvula.',
);
const _rTrill = Articulation(
  ipa: 'r',
  place: Place.alveolar,
  manner: Manner.trill,
  voiced: true,
  audio: 'alveolar_trill',
  hint: 'A rolled r, as in Spanish “perro”.',
);
const _sh = Articulation(
  ipa: 'ʃ',
  place: Place.postalveolar,
  manner: Manner.fricative,
  voiced: false,
  rounded: true,
  audio: 'voiceless_postalveolar_fricative',
  hint: 'As in “ship”.',
);

const _modern = 'Modern';
const _classical = 'Classical';

/// The consonants in alphabet order, with the dagesh pairs that sound
/// different side by side.
const List<SoundSign> kConsonantSounds = [
  SoundSign('א', 'Alef', [
    (label: 'A glottal stop, or silent', sound: _glottalStop),
  ]),
  SoundSign('בּ', 'Bet', [(label: 'With dagesh', sound: _b)]),
  SoundSign('ב', 'Vet', [
    (label: _modern, sound: _v),
    (label: _classical, sound: _beta),
  ]),
  SoundSign('ג', 'Gimel', [
    (label: 'With dagesh, and modern', sound: _g),
    (label: 'Classical, without dagesh', sound: _gh),
  ]),
  SoundSign('ד', 'Dalet', [
    (label: 'With dagesh, and modern', sound: _d),
    (label: 'Classical, without dagesh', sound: _dh),
  ]),
  SoundSign('ה', 'He', [(label: 'Always', sound: _h)]),
  SoundSign('ו', 'Vav', [
    (label: _modern, sound: _v),
    (label: _classical, sound: _w),
  ]),
  SoundSign('ז', 'Zayin', [(label: 'Always', sound: _z)]),
  SoundSign('ח', 'Het', [
    (label: _modern, sound: _chUvular),
    (label: _classical, sound: _hPharyngeal),
  ]),
  SoundSign('ט', 'Tet', [
    (label: _modern, sound: _t),
    (label: '$_classical (no recording)', sound: _tEmphatic),
  ]),
  SoundSign('י', 'Yod', [(label: 'Always', sound: _y)]),
  SoundSign('כּ', 'Kaf', [(label: 'With dagesh', sound: _k)]),
  SoundSign('כ', 'Khaf', [
    (label: _modern, sound: _chUvular),
    (label: _classical, sound: _chVelar),
  ]),
  SoundSign('ל', 'Lamed', [(label: 'Always', sound: _l)]),
  SoundSign('מ', 'Mem', [(label: 'Always', sound: _m)]),
  SoundSign('נ', 'Nun', [(label: 'Always', sound: _n)]),
  SoundSign('ס', 'Samekh', [(label: 'Always', sound: _s)]),
  SoundSign('ע', 'Ayin', [
    (label: _modern, sound: _glottalStop),
    (label: _classical, sound: _ayin),
  ]),
  SoundSign('פּ', 'Pe', [(label: 'With dagesh', sound: _p)]),
  SoundSign('פ', 'Fe', [(label: 'Without dagesh', sound: _f)]),
  SoundSign('צ', 'Tsadi', [
    (label: _modern, sound: _ts),
    (label: '$_classical (no recording)', sound: _sEmphatic),
  ]),
  SoundSign('ק', 'Qof', [
    (label: _modern, sound: _k),
    (label: _classical, sound: _q),
  ]),
  SoundSign('ר', 'Resh', [
    (label: _modern, sound: _rUvular),
    (label: _classical, sound: _rTrill),
  ]),
  SoundSign('שׁ', 'Shin', [(label: 'Always', sound: _sh)]),
  SoundSign('שׂ', 'Sin', [(label: 'Always', sound: _s)]),
  SoundSign('ת', 'Tav', [
    (label: 'With dagesh, and modern', sound: _t),
    (label: 'Classical, without dagesh', sound: _th),
  ]),
];

const _a = Articulation.vowel(
  ipa: 'a',
  front: 0.65,
  high: 0.0,
  audio: 'open_front_unrounded_vowel',
  hint: 'The a of “father”, mouth wide open.',
);
const _e = Articulation.vowel(
  ipa: 'e',
  front: 0.9,
  high: 0.7,
  audio: 'closemid_front_unrounded_vowel',
  hint: 'The e of “they”, without the y glide.',
);
const _eOpen = Articulation.vowel(
  ipa: 'ɛ',
  front: 0.85,
  high: 0.4,
  audio: 'openmid_front_unrounded_vowel',
  hint: 'The e of “bed”.',
);
const _i = Articulation.vowel(
  ipa: 'i',
  front: 1.0,
  high: 1.0,
  audio: 'close_front_unrounded_vowel',
  hint: 'The i of “machine”.',
);
const _o = Articulation.vowel(
  ipa: 'o',
  front: 0.05,
  high: 0.7,
  rounded: true,
  audio: 'closemid_back_rounded_vowel',
  hint: 'The o of “bone”, without the w glide.',
);
const _oOpen = Articulation.vowel(
  ipa: 'ɔ',
  front: 0.05,
  high: 0.4,
  rounded: true,
  audio: 'openmid_back_rounded_vowel',
  hint: 'The o of British “soft”.',
);
const _u = Articulation.vowel(
  ipa: 'u',
  front: 0.0,
  high: 1.0,
  rounded: true,
  audio: 'close_back_rounded_vowel',
  hint: 'The u of “flute”.',
);
const _schwa = Articulation.vowel(
  ipa: 'ə',
  front: 0.5,
  high: 0.5,
  audio: 'midcentral_vowel',
  hint: 'The relaxed “uh” of the a in “about”.',
);

/// The vowel points, shown on a dotted circle like the tutor does.
const List<SoundSign> kVowelSounds = [
  SoundSign('◌ַ', 'Patah', [(label: 'Always', sound: _a)], isVowel: true),
  SoundSign('◌ָ', 'Qamats', [(label: 'Always', sound: _a)], isVowel: true),
  SoundSign('◌ֶ', 'Segol', [(label: 'Always', sound: _eOpen)], isVowel: true),
  SoundSign('◌ֵ', 'Tsere', [(label: 'Always', sound: _e)], isVowel: true),
  SoundSign('◌ִ', 'Hiriq', [(label: 'Always', sound: _i)], isVowel: true),
  SoundSign('◌ֹ', 'Holam', [(label: 'Always', sound: _o)], isVowel: true),
  SoundSign('◌ֻ', 'Qubuts', [(label: 'Always', sound: _u)], isVowel: true),
  SoundSign('וּ', 'Shureq', [(label: 'Always', sound: _u)], isVowel: true),
  SoundSign('◌ְ', 'Sheva', [
    (label: 'When sounded', sound: _schwa),
  ], isVowel: true),
  SoundSign('◌ׇ', 'Qamats Qatan', [
    (label: 'Always', sound: _oOpen),
  ], isVowel: true),
];

const _lateral = Articulation(
  ipa: 'ɬ',
  place: Place.alveolar,
  manner: Manner.lateralFricative,
  voiced: false,
  audio: 'voiceless_alveolar_lateral_fricative',
  hint:
      'The ll of Welsh “Llanelli”: set the tongue for l and blow, so the air '
      'hisses past its sides.',
);
const _lateralEmphatic = Articulation(
  ipa: 'ɬˤ',
  place: Place.alveolar,
  manner: Manner.lateralFricative,
  voiced: false,
  emphatic: true,
  audio: null,
  hint:
      'The sideways hiss of ś said with the tongue root pulled back into the '
      'throat. Arabic ض comes from it.',
);
const _thEmphatic = Articulation(
  ipa: 'θˤ',
  place: Place.dental,
  manner: Manner.fricative,
  voiced: false,
  emphatic: true,
  audio: null,
  hint:
      'The th of “thin” said with the tongue root pulled back into the '
      'throat. Arabic ظ comes from it.',
);
const _ghayin = Articulation(
  ipa: 'ɣ',
  place: Place.velar,
  manner: Manner.fricative,
  voiced: true,
  audio: 'voiced_velar_fricative',
  hint:
      'A voiced ḫ, a soft gargle at the back of the mouth, as in Arabic غ; '
      'close to the French r.',
);

const _older = 'Older sound';
const _today = 'Modern Hebrew';

/// The 29 older Semitic consonants, in the order of the Hebrew letters that
/// write them: the sounds a Hebrew letter may stand for, which cognates in
/// languages that kept them apart tell apart. Where modern Hebrew says the
/// letter differently, that is given second.
const List<SoundSign> kSemiticSounds = [
  SoundSign('ʾ', 'Older ʾ', [
    (label: _older, sound: _glottalStop),
  ], writtenAs: 'א'),
  SoundSign('b', 'Older b', [(label: _older, sound: _b)], writtenAs: 'ב'),
  SoundSign('g', 'Older g', [(label: _older, sound: _g)], writtenAs: 'ג'),
  SoundSign('d', 'Older d', [(label: _older, sound: _d)], writtenAs: 'ד'),
  SoundSign('ḏ', 'Older ḏ', [
    (label: _older, sound: _dh),
    (label: _today, sound: _z),
  ], writtenAs: 'ז'),
  SoundSign('h', 'Older h', [(label: _older, sound: _h)], writtenAs: 'ה'),
  SoundSign('w', 'Older w', [
    (label: _older, sound: _w),
    (label: _today, sound: _v),
  ], writtenAs: 'ו'),
  SoundSign('z', 'Older z', [(label: _older, sound: _z)], writtenAs: 'ז'),
  SoundSign('ḥ', 'Older ḥ', [
    (label: _older, sound: _hPharyngeal),
    (label: _today, sound: _chUvular),
  ], writtenAs: 'ח'),
  SoundSign('ḫ', 'Older ḫ', [
    (label: _older, sound: _chVelar),
    (label: _today, sound: _chUvular),
  ], writtenAs: 'ח'),
  SoundSign('ṭ', 'Older ṭ', [
    (label: '$_older (no recording)', sound: _tEmphatic),
    (label: _today, sound: _t),
  ], writtenAs: 'ט'),
  SoundSign('ṯ̣', 'Older ṯ̣', [
    (label: '$_older (no recording)', sound: _thEmphatic),
    (label: _today, sound: _ts),
  ], writtenAs: 'צ'),
  SoundSign('y', 'Older y', [(label: _older, sound: _y)], writtenAs: 'י'),
  SoundSign('k', 'Older k', [(label: _older, sound: _k)], writtenAs: 'כ'),
  SoundSign('l', 'Older l', [(label: _older, sound: _l)], writtenAs: 'ל'),
  SoundSign('m', 'Older m', [(label: _older, sound: _m)], writtenAs: 'מ'),
  SoundSign('n', 'Older n', [(label: _older, sound: _n)], writtenAs: 'נ'),
  SoundSign('s', 'Older s', [(label: _older, sound: _s)], writtenAs: 'ס'),
  SoundSign('ś', 'Older ś', [
    (label: _older, sound: _lateral),
    (label: _today, sound: _s),
  ], writtenAs: 'שׂ'),
  SoundSign('š', 'Older š', [(label: _older, sound: _sh)], writtenAs: 'שׁ'),
  SoundSign('ṣ', 'Older ṣ', [
    (label: '$_older (no recording)', sound: _sEmphatic),
    (label: _today, sound: _ts),
  ], writtenAs: 'צ'),
  SoundSign('ṣ́', 'Older ṣ́', [
    (label: '$_older (no recording)', sound: _lateralEmphatic),
    (label: _today, sound: _ts),
  ], writtenAs: 'צ'),
  SoundSign('ʿ', 'Older ʿ', [
    (label: _older, sound: _ayin),
    (label: _today, sound: _glottalStop),
  ], writtenAs: 'ע'),
  SoundSign('ġ', 'Older ġ', [
    (label: _older, sound: _ghayin),
    (label: _today, sound: _glottalStop),
  ], writtenAs: 'ע'),
  SoundSign('p', 'Older p', [(label: _older, sound: _p)], writtenAs: 'פ'),
  SoundSign('q', 'Older q', [
    (label: _older, sound: _q),
    (label: _today, sound: _k),
  ], writtenAs: 'ק'),
  SoundSign('r', 'Older r', [
    (label: _older, sound: _rTrill),
    (label: _today, sound: _rUvular),
  ], writtenAs: 'ר'),
  SoundSign('ṯ', 'Older ṯ', [
    (label: _older, sound: _th),
    (label: _today, sound: _sh),
  ], writtenAs: 'שׁ'),
  SoundSign('t', 'Older t', [(label: _older, sound: _t)], writtenAs: 'ת'),
];

/// The older Semitic consonant written [translit] (`ḫ`), as the lexicon's
/// cognates and the Semitic sounds table name them.
SoundSign? semiticSoundFor(String translit) {
  final key = translit.trim();
  for (final s in kSemiticSounds) {
    if (s.glyph == key) return s;
  }
  return null;
}

/// Every sign on the page, for looking one up by its glyph.
SoundSign? soundSignFor(String glyph) {
  final bare = glyph.replaceAll('◌', '');
  for (final s in [...kConsonantSounds, ...kVowelSounds, ...kSemiticSounds]) {
    if (s.glyph.replaceAll('◌', '') == bare) return s;
  }
  // Final forms and dageshed letters without a pair of their own.
  const finals = {
    'ך': 'כ',
    'ם': 'מ',
    'ן': 'נ',
    'ף': 'פ',
    'ץ': 'צ',
    'גּ': 'ג',
    'דּ': 'ד',
    'תּ': 'ת',
    'שׁ': 'שׁ',
  };
  final base = finals[bare];
  return base == null || base == bare ? null : soundSignFor(base);
}
