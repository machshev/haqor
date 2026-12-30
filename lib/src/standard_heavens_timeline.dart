import 'standard_timelines.dart';
import 'study_timeline.dart';
import 'study_workspace.dart' show StudyPassage;

StudyPassage _ref(int book, int chapter, int verse, [int? endVerse]) =>
    StudyPassage(
      bookIndex: book,
      chapter: chapter,
      verse: verse,
      endVerse: endVerse,
    );

const _genesis = 0;
const _exodus = 1;
const _kings1 = 9;
const _isaiah = 11;
const _ezekiel = 13;
const _haggai = 23;
const _chronicles1 = 37;
const _matthew = 39;
const _luke = 41;
const _acts = 43;
const _corinthians1 = 45;
const _hebrews = 57;
const _peter1 = 59;
const _peter2 = 60;
const _revelation = 65;

const _heavens = 'Heavens and earth (2 Peter 3)';
const _kingdom = 'A kingdom: Yahweh dwelling with a people';
const _pilgrims = 'Strangers and pilgrims';
const _lamb = 'The lamb at the founding';
const _glory = 'The glory';
const _end = 'The end of a world';

const _years = TimelineDurationUnit.years;

StudyTimelineEntry _span(
  String id,
  String title,
  double from,
  double to,
  String category,
  String note,
  List<StudyPassage> verses, {
  String short = '',
  TimelineSpanStyle style = TimelineSpanStyle.bar,
}) => StudyTimelineEntry(
  id: id,
  title: title,
  shortTitle: short,
  timelineId: '',
  start: TimelineTime(from),
  end: TimelineTime(to),
  // No year zero: 1 BC runs on into AD 1.
  duration: TimelineDuration(to - from - (from < 0 && to > 0 ? 1 : 0), _years),
  category: category,
  note: note,
  verses: verses,
  style: style,
);

StudyTimelineEntry _event(
  String id,
  String title,
  double year,
  String category,
  String note,
  List<StudyPassage> verses, {
  String short = '',
}) => StudyTimelineEntry(
  id: id,
  title: title,
  shortTitle: short,
  timelineId: '',
  start: TimelineTime(year),
  category: category,
  note: note,
  verses: verses,
);

/// The three heavens and earths of 2 Peter 3, with the orders of worship
/// they hold, the times between them, the lamb at the founding of each and
/// the glory coming and going; in the years of the app's Bible timeline.
final heavensAndEarthsTimeline = StandardTimeline(
  id: 'heavens-and-earths',
  description:
      '2 Peter 3: the world that then was, the heavens and the earth which '
      'are now, and the new heavens and new earth; with the kingdoms they '
      'held, the times of strangers and pilgrims between, the lamb at the '
      'founding of each and the glory of Yahweh coming and going.',
  template: const StudyTimeline(
    id: '',
    title: 'The heavens and the earths',
    scale: TimelineScale.calendar,
    categoryColors: {
      _heavens: 4,
      _kingdom: 1,
      _pilgrims: 6,
      _lamb: 0,
      _glory: 2,
      _end: 3,
    },
    note:
        '"The world that then was, being overflowed with water, perished: '
        'but the heavens and the earth, which are now, by the same word are '
        'kept in store, reserved unto fire ... Nevertheless we, according to '
        'his promise, look for new heavens and a new earth" (2 Peter 3:6-7, '
        '13). Heavens and earth are read as an order of rulers and people, '
        'as Isaiah names them (Isaiah 1:2, 10), so that the heavens of the '
        'present world are those set up at Sinai and removed in AD 70. '
        'Peter\'s own boundary is the flood, and both are drawn. Years are '
        'those of the Bible timeline, from the creation in 4004 BC; AD 70 '
        'is the one year taken from outside Scripture. The time to come is '
        'not dated (Acts 1:7): it is drawn after the present only to show '
        'its order.',
  ),
  entries: [
    _span(
      'world-that-was',
      'The world that then was',
      -4004,
      -2348,
      _heavens,
      '"By the word of God the heavens were of old, and the earth standing '
          'out of the water and in the water: whereby the world that then '
          'was, being overflowed with water, perished" (2 Peter 3:5-6).',
      [_ref(_peter2, 3, 5, 6), _ref(_genesis, 6, 13)],
      short: 'The world that was',
    ),
    _span(
      'heavens-now',
      'The heavens and the earth which are now',
      -2348,
      70,
      _heavens,
      '"Kept in store, reserved unto fire" (2 Peter 3:7). Peter counts '
          'them from the flood. Their heavens, the order of rulers over a '
          'people, are planted at Sinai (Isaiah 51:16) and shaken and '
          'removed (Haggai 2:6; Hebrews 12:26-28): the "elements" that melt '
          '(2 Peter 3:10) are the word Paul uses for the rudiments of the '
          'law (Galatians 4:3, 9).',
      [
        _ref(_peter2, 3, 7),
        _ref(_peter2, 3, 10),
        _ref(_isaiah, 51, 16),
        _ref(_haggai, 2, 6),
        _ref(_hebrews, 12, 26, 28),
      ],
      short: 'The heavens which are now',
    ),
    _span(
      'new-heavens',
      'New heavens and a new earth (to come; not dated)',
      2026,
      3026,
      _heavens,
      '"We, according to his promise, look for new heavens and a new earth, '
          'wherein dwelleth righteousness" (2 Peter 3:13; Isaiah 65:17). '
          'When it begins is not given (Acts 1:7): the span is drawn after '
          'the present, and a thousand years long (Revelation 20:4), only to '
          'show its order. This time Yahweh does not leave: "the place of my '
          'throne ... where I will dwell in the midst of the children of '
          'Israel for ever" (Ezekiel 43:7).',
      [
        _ref(_peter2, 3, 13),
        _ref(_isaiah, 65, 17),
        _ref(_acts, 1, 7),
        _ref(_revelation, 20, 4),
        _ref(_ezekiel, 43, 7),
      ],
      short: 'New heavens (to come)',
      style: TimelineSpanStyle.dotted,
    ),
    _span(
      'eden-order',
      'Eden: offerings before the cherubim',
      -4004,
      -2348,
      _kingdom,
      'The mountain of Elohim (Ezekiel 28:13-14) and its one river (Genesis '
          '2:10). Outside the garden offerings are still brought "to '
          'Yahweh", before the cherubim set to dwell at its east (Genesis '
          '3:24; 4:3-4); Cain goes out from his presence (4:16), and men '
          'call on his name (4:26). Corrupted when the sons of Elohim took '
          'the daughters of men (6:2).',
      [
        _ref(_genesis, 2, 8, 10),
        _ref(_genesis, 3, 24),
        _ref(_genesis, 4, 3, 4),
        _ref(_genesis, 4, 26),
        _ref(_genesis, 6, 2),
        _ref(_ezekiel, 28, 13, 14),
      ],
      short: 'Eden',
    ),
    _span(
      'sinai-order',
      'Sinai: the kingdom of Yahweh over Israel',
      -1491,
      70,
      _kingdom,
      '"Ye shall be unto me a kingdom of priests" (Exodus 19:6): the '
          'mountain of Elohim, the rock and its water (Exodus 3:1; 17:6), '
          'and the camp in its four quarters. Sinai moves to Zion (Psalm '
          '68:18 in the Hebrew numbering), where Solomon sits "upon the '
          'throne of the kingdom of Yahweh over Israel" (1 Chronicles '
          '28:5). "The kingdom of God shall be taken from you" (Matthew '
          '21:43).',
      [
        _ref(_exodus, 19, 6),
        _ref(_exodus, 3, 1),
        _ref(_exodus, 17, 6),
        _ref(_chronicles1, 28, 5),
        _ref(_matthew, 21, 43),
      ],
      short: 'Sinai',
    ),
    _span(
      'noah-to-moses',
      'Strangers and pilgrims: Noah to Moses',
      -2347,
      -1491,
      _pilgrims,
      'Believers, but no nation: Noah at his altar (Genesis 8:20), '
          'Melchizedek priest of the most high El at Salem (14:18), the '
          'fathers in tents, who "confessed that they were strangers and '
          'pilgrims on the earth" (Hebrews 11:9-13).',
      [
        _ref(_genesis, 8, 20),
        _ref(_genesis, 14, 18),
        _ref(_hebrews, 11, 9, 13),
      ],
      short: 'Noah to Moses',
      style: TimelineSpanStyle.arrow,
    ),
    _span(
      'wilderness-now',
      'The wilderness: between the lamb and the land',
      30,
      2026,
      _pilgrims,
      'The foundation is laid and the stones are being made ready away from '
          'the site (1 Kings 6:7; 1 Peter 2:5), but the kingdom is not yet '
          'set up. "These things ... are written for our admonition, upon '
          'whom the ends of the ages are come" (1 Corinthians 10:11); '
          '"strangers and pilgrims" (1 Peter 2:11). It is still running: '
          'the span is drawn to the present, and its end is not given.',
      [
        _ref(_kings1, 6, 7),
        _ref(_peter1, 2, 5),
        _ref(_corinthians1, 10, 11),
        _ref(_peter1, 2, 11),
      ],
      short: 'The wilderness',
      style: TimelineSpanStyle.arrow,
    ),
    _event(
      'lamb-garden',
      'Coats of skins: the lamb slain in the garden',
      -4004,
      _lamb,
      '"Yahweh Elohim made coats of skins, and clothed them" (Genesis '
          '3:21): the skin of the Lamb slain "from the foundation of the '
          'world" (Revelation 13:8). Abel then brings of the firstlings of '
          'his flock (4:4), and his blood too is counted "from the '
          'foundation of the world" (Luke 11:50-51).',
      [
        _ref(_genesis, 3, 21),
        _ref(_revelation, 13, 8),
        _ref(_genesis, 4, 4),
        _ref(_luke, 11, 50, 51),
      ],
      short: 'Coats of skins',
    ),
    _event(
      'lamb-pesach',
      'Pesach (passover) in Egypt',
      -1491,
      _lamb,
      'The lamb at the founding of the order of Sinai: "it is the Pesach '
          'of Yahweh" (Exodus 12:11).',
      [_ref(_exodus, 12, 3, 13)],
      short: 'Pesach',
    ),
    _event(
      'lamb-christ',
      'Christ our passover',
      30,
      _lamb,
      '"Christ our passover is sacrificed for us" (1 Corinthians 5:7), "a '
          'lamb without blemish ... foreordained before the foundation of '
          'the world" (1 Peter 1:19-20).',
      [_ref(_corinthians1, 5, 7), _ref(_peter1, 1, 19, 20)],
    ),
    _event(
      'end-water',
      'The flood: the first world ended by water',
      -2348,
      _end,
      '"The world that then was, being overflowed with water, perished" '
          '(2 Peter 3:6).',
      [_ref(_genesis, 7, 17, 23), _ref(_peter2, 3, 6)],
      short: 'By water',
    ),
    _event(
      'end-fire',
      'Jerusalem and the house burned: ended by fire',
      70,
      _end,
      'The king "burned up their city" (Matthew 22:7); "there shall not be '
          'left here one stone upon another" (24:2). The year is not in '
          'Scripture, which foretells it; it is from Josephus.',
      [
        _ref(_matthew, 22, 7),
        _ref(_matthew, 24, 1, 2),
        _ref(_luke, 21, 20, 24),
      ],
      short: 'By fire',
    ),
    _event(
      'glory-tabernacle',
      'The glory of Yahweh fills the tabernacle',
      -1490,
      _glory,
      'At the mountain, on the first day of the second year (Exodus '
          '40:34-38).',
      [_ref(_exodus, 40, 34, 38)],
      short: 'Fills the tabernacle',
    ),
    _event(
      'glory-house',
      'The glory of Yahweh fills the house',
      -1004,
      _glory,
      'The ark is brought into Solomon\'s house, and the cloud fills it '
          '(1 Kings 8:10-11).',
      [_ref(_kings1, 8, 10, 11)],
      short: 'Fills the house',
    ),
    _event(
      'glory-departs',
      'The glory of Yahweh departs',
      -592,
      _glory,
      'From the threshold to the east gate, and to the mountain east of the '
          'city (Ezekiel 10:18-19; 11:22-23). It returns by the east gate '
          'to stay (43:1-7).',
      [
        _ref(_ezekiel, 10, 18, 19),
        _ref(_ezekiel, 11, 22, 23),
        _ref(_ezekiel, 43, 1, 7),
      ],
      short: 'Departs',
    ),
  ],
);
