import 'package:flutter/foundation.dart';

import 'standard_heavens_timeline.dart';
import 'study_timeline.dart';
import 'study_workspace.dart' show StudyPassage;

/// A timeline that comes with the app, which a study may hold, linked (see
/// [StudyTimeline.standardId]): its entries are read from here, so that
/// corrections reach every study holding it, and a study builds on it
/// rather than changing it (see [StudyTimeline.baseId]).
@immutable
class StandardTimeline {
  const StandardTimeline({
    required this.id,
    required this.template,
    required this.entries,
    required this.description,
    this.variants = const [],
  });

  final String id;

  /// How a study's timeline linked to it starts out: its title, scale,
  /// months, note and colours, which the study may then change.
  final StudyTimeline template;

  /// Its entries, their pins to one another by these ids.
  final List<StudyTimelineEntry> entries;

  /// What it is, as offered to add.
  final String description;

  /// Its readings, each entry in one (see [StudyTimelineEntry.variant]),
  /// the first shown first; none for a timeline of one reading.
  final List<TimelineVariant> variants;
}

/// The standard timelines a study may add.
final standardTimelines = [_moadim, _yovel, heavensAndEarthsTimeline];

/// The standard timeline [id], if there is one.
StandardTimeline? standardTimelineById(String? id) =>
    standardTimelines.where((s) => s.id == id).firstOrNull;

const _standardLink = 'standard:';

/// The [TimelineLink.timelineId] by which an entry of a standard timeline
/// links to one of the standard timeline [standardId]: a study holding
/// that one leads the link to its own timeline linked to it; elsewhere it
/// opens the standard as it is (see [standardTimelineLinkedAs]).
String standardLinkTimelineId(String standardId) => '$_standardLink$standardId';

/// The standard timeline a link to [timelineId] leads to, where made by
/// [standardLinkTimelineId] and not yet led to a study's timeline.
StandardTimeline? standardTimelineLinkedAs(String timelineId) =>
    timelineId.startsWith(_standardLink)
    ? standardTimelineById(timelineId.substring(_standardLink.length))
    : null;

/// Links back to each entry of the standard timelines that links to
/// [entryId] of the standard timeline [standardId], so that every link
/// between them is read both ways.
List<TimelineLink> standardLinksBackTo(String standardId, String entryId) {
  final target = standardLinkTimelineId(standardId);
  return [
    for (final standard in standardTimelines)
      for (final e in standard.entries)
        if (e.links.any((l) => l.timelineId == target && l.entryId == entryId))
          TimelineLink(
            standardLinkTimelineId(standard.id),
            e.id,
            title: e.title,
          ),
  ];
}

StudyPassage _ref(int book, int chapter, int verse, [int? endVerse]) =>
    StudyPassage(
      bookIndex: book,
      chapter: chapter,
      verse: verse,
      endVerse: endVerse,
    );

const _genesis = 0;
const _exodus = 1;
const _leviticus = 2;
const _numbers = 3;
const _deuteronomy = 4;
const _kings1 = 9;
const _psalms = 26;
const _ezra = 35;
const _daniel = 34;
const _isaiah = 11;
const _jeremiah = 12;
const _ezekiel = 13;
const _nehemiah = 36;
const _chronicles2 = 38;
const _mark = 40;
const _luke = 41;
const _john = 42;
const _acts = 43;
const _corinthians = 45;
const _chag = 'Chag (pilgrimage)';
const _before = 'Penei Yahweh (before Yahweh)';
const _qodesh = 'Miqra qodesh (a calling of holiness)';
const _qorban = 'Qorban (a bringing near)';

const _day = TimelineDurationUnit.days;

/// The appointed times of Yahweh, Leviticus 23, with their offerings from
/// Numbers 28-29 and Deuteronomy 16; dated as the text dates them, by the
/// number of the month and day, and counted where the text counts. Names
/// are the text's, glossed literally, and verses rendered literally.
final _moadim = StandardTimeline(
  id: 'moadim',
  description:
      'Leviticus 23: Pesach, Chag haMatzot, the ʿomer, Shavuot, Yom '
      'Teruah, Yom haKippurim and Chag haSukkot, each with its verses; the '
      'ʿomer and Shavuot counted from the weekly Sabbath; and as kept at the '
      'going out and in the second year, by Solomon and Hezekiah, in '
      'Ezekiel\'s house, and fulfilled in the Messiah, each a reading to '
      'show alone or side by side.',
  template: const StudyTimeline(
    id: '',
    title: 'Moʿadei Yahweh (appointed times of Yahweh)',
    scale: TimelineScale.annual,
    extent: TimelineExtent.year,
    monthNaming: TimelineMonthNaming.numbered,
    showSeasons: true,
    categoryColors: {
      _before: 5,
      _chag: 0,
      _qodesh: 3,
      _qorban: 2,
      _kipper: 4,
      _qiddush: 1,
      _aremot: 6,
      _masa: 7,
      _evel: 6,
      _torah: 4,
    },
    note:
        'מוֹעֲדֵי יְהוָה, "the appointed times of Yahweh, which ye shall call '
        'callings of holiness" (Leviticus 23:2, 4), dated as the text dates '
        'them, by the number of the month. "The morrow of the sabbath" '
        '(Leviticus 23:11, 15-16) is read as the weekly Sabbath, so the '
        'ʿomer and Shavuot fall on the first day of the week: set the day '
        'of the week the 1st of the 1st month falls on to see a year\'s '
        'weeks. Names are glossed, and verses rendered, literally. Each '
        'chag is a pilgrimage: "three times in the year shall all thy males '
        'appear before Yahweh thy God in the place which he shall choose" '
        '(Deuteronomy 16:16); "I went with them to the house of God ... a '
        'multitude keeping pilgrimage (chogeg)" (Psalm 42:4). The three '
        'times before Yahweh are shown as the days spent at the place, the '
        'feasts of each pinned to it; the seven sabbaths run from the first '
        'to the second.',
  ),
  variants: [for (final r in _readings) r.variant],
  entries: [for (final r in _readings) ..._read(r.variant.id, r.entries)],
);

/// The entries of the Torah's reading, Leviticus 23 with Numbers 28-29
/// and Deuteronomy 16.
final _torahEntries = <StudyTimelineEntry>[
  StudyTimelineEntry(
    id: 'before-1',
    title: 'Penei Yahweh (before Yahweh): 1st time',
    shortTitle: 'Penei Yahweh, 1st',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 14),
    end: const TimelineTime(0, month: 1, day: 21),
    duration: const TimelineDuration(8, _day),
    category: _before,
    lead: _up1,
    trail: _home1,
    style: TimelineSpanStyle.bracket,
    verses: [
      _ref(_deuteronomy, 16, 16),
      _ref(_exodus, 23, 17),
      _ref(_deuteronomy, 16, 5, 8),
      _ref(_chronicles2, 30, 21),
      _ref(_chronicles2, 35, 17),
      _ref(_luke, 2, 41, 43),
      _ref(_john, 11, 55),
    ],
    note:
        '"Three times (shalosh peʿamim) in the year shall all thy males '
        'appear before Yahweh thy God in the place which he shall choose: '
        'in the chag of the matzot, and in the chag of the shavuot, and in '
        'the chag of the sukkot" (Deuteronomy 16:16). The first, from '
        'the pesach, sacrificed "at the place which Yahweh thy God shall '
        'choose" (Deuteronomy 16:5-6), through the seven days of the '
        'matzot: "they kept the chag of the matzot seven days" (2 '
        'Chronicles 35:17); "his parents went to Jerusalem every year at '
        'the pilgrimage of the pascha ... and having fulfilled the days, '
        'as they returned" (Luke 2:41, 43). "Thou shalt turn in the '
        'morning and go to thy tents" (Deuteronomy 16:7) follows the '
        'pesach, before the six days of matzot and the ʿatzeret of the '
        'seventh (Deuteronomy 16:8).',
  ),
  StudyTimelineEntry(
    id: 'pesach',
    title: 'Pesach (the passing over)',
    shortTitle: 'Pesach',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 14),
    part: TimelineDayPart.evening,
    pin: const TimelinePin('before-1', TimelineDuration(1, _day)),
    // A single day, kept where the pilgrims came up for Chag haMatzot, and
    // named with it, but not a chag of its own.
    category: _qorban,
    verses: [
      _ref(_leviticus, 23, 5),
      _ref(_exodus, 12, 6),
      _ref(_exodus, 12, 13),
      _ref(_numbers, 28, 16),
      _ref(_exodus, 34, 25),
      _ref(_deuteronomy, 16, 5, 7),
      _ref(_ezekiel, 45, 21),
      _ref(_john, 11, 55),
    ],
    note:
        '"In the first month, in the fourteenth of the month, between the '
        'evenings, a passing over (pesach) to Yahweh" (Leviticus 23:5); "I '
        'will pass over (ufasachti) you" (Exodus 12:13). A single day, '
        'kept where the pilgrims came up, the evening before Chag '
        'haMatzot: "thou mayest not sacrifice the pesach within any of thy '
        'gates, but at the place which Yahweh thy God shall choose ... and '
        'thou shalt turn in the morning and go to thy tents" (Deuteronomy '
        '16:5-7); "many went up to Jerusalem out of the country before the '
        'pascha" (John 11:55). Named with the pilgrimage that follows it: '
        '"the sacrifice of the pilgrimage of the passing over (zevach chag '
        'hapesach)" (Exodus 34:25); "the pesach, a pilgrimage of seven '
        'days" (Ezekiel 45:21), the seven those of Matzot.',
  ),
  StudyTimelineEntry(
    id: 'matzot',
    title: 'Chag haMatzot (pilgrimage of the unleavened)',
    shortTitle: 'Chag haMatzot',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 15),
    end: const TimelineTime(0, month: 1, day: 21),
    duration: const TimelineDuration(7, _day),
    category: _chag,
    pin: const TimelinePin('before-1', TimelineDuration(2, _day)),
    verses: [
      _ref(_leviticus, 23, 6, 8),
      _ref(_exodus, 12, 15, 20),
      _ref(_deuteronomy, 16, 3, 8),
      _ref(_deuteronomy, 16, 16),
    ],
    note:
        '"And on the fifteenth day of this month, a pilgrimage of the '
        'unleavened (chag hamatzot) to Yahweh: seven days unleavened things '
        'ye shall eat" (Leviticus 23:6).',
  ),
  StudyTimelineEntry(
    id: 'matzot-1',
    title: 'Miqra qodesh (1st day of Matzot)',
    shortTitle: 'Miqra qodesh',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 15),
    sabbath: true,
    category: _qodesh,
    pin: const TimelinePin('matzot', TimelineDuration(1, _day)),
    verses: [_ref(_leviticus, 23, 7)],
    note:
        '"On the first day a calling of holiness shall be to you; any work '
        'of service ye shall not do" (Leviticus 23:7).',
  ),
  StudyTimelineEntry(
    id: 'matzot-7',
    title: 'Miqra qodesh (7th day of Matzot)',
    shortTitle: 'Miqra qodesh',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 21),
    sabbath: true,
    category: _qodesh,
    pin: const TimelinePin('matzot', TimelineDuration(7, _day)),
    verses: [_ref(_leviticus, 23, 8)],
    note:
        '"On the seventh day a calling of holiness; any work of service ye '
        'shall not do" (Leviticus 23:8).',
  ),
  StudyTimelineEntry(
    id: 'omer',
    title: 'ʿOmer haTenufah (sheaf of the waving)',
    shortTitle: 'ʿOmer',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 16),
    category: _qorban,
    pin: const TimelinePin('matzot', TimelineDuration(1, _day), weekday: 1),
    verses: [
      _ref(_leviticus, 23, 9, 14),
      _ref(_mark, 16, 2),
      _ref(_corinthians, 15, 20, 23),
    ],
    note:
        '"Ye shall bring the sheaf of the beginning (reshit) of your harvest '
        'to the priest, and he shall wave the sheaf before Yahweh for your '
        'acceptance; from the morrow of the sabbath (mimmochorat hashabbat) '
        'the priest shall wave it" (Leviticus 23:10-11). Read as the weekly '
        'Sabbath in Chag haMatzot, it falls on the first day of the week, '
        'when they came to the tomb "very early on the first of the '
        'sabbaths (mia tōn sabbatōn)" (Mark 16:2): "Christ has been raised '
        'from the dead, a first portion (aparchē) of those fallen asleep" '
        '(1 Corinthians 15:20, 23).',
  ),
  StudyTimelineEntry(
    id: 'count',
    title: 'Sheva shabbatot temimot (seven complete sabbaths)',
    shortTitle: 'Sheva shabbatot',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 16),
    end: const TimelineTime(0, month: 3, day: 6),
    duration: const TimelineDuration(50, _day),
    counted: true,
    style: TimelineSpanStyle.arrow,
    pin: const TimelinePin('omer', TimelineDuration(1, _day)),
    verses: [_ref(_leviticus, 23, 15, 16)],
    note:
        '"And ye shall count for yourselves from the morrow of the sabbath, '
        'from the day of your bringing the sheaf of the waving: seven '
        'complete sabbaths (sheva shabbatot temimot) they shall be. Until '
        'the morrow of the seventh sabbath ye shall count fifty days" '
        '(Leviticus 23:15-16).',
  ),
  StudyTimelineEntry(
    id: 'before-2',
    title: 'Penei Yahweh (before Yahweh): 2nd time',
    shortTitle: 'Penei Yahweh, 2nd',
    timelineId: '',
    start: const TimelineTime(0, month: 3, day: 6),
    end: const TimelineTime(0, month: 3, day: 6),
    duration: const TimelineDuration(1, _day),
    category: _before,
    lead: _up2,
    trail: _home2,
    style: TimelineSpanStyle.bracket,
    pin: const TimelinePin('omer', TimelineDuration(50, _day)),
    verses: [
      _ref(_deuteronomy, 16, 16),
      _ref(_deuteronomy, 16, 11),
      _ref(_acts, 2, 1, 5),
      _ref(_acts, 20, 16),
    ],
    note:
        'The second of the three times, the fiftieth day, the one day the '
        'text gives: "thou shalt rejoice before Yahweh thy God ... in the '
        'place which Yahweh thy God shall choose" (Deuteronomy 16:11); '
        '"there were dwelling at Jerusalem Jews, devout men, out of every '
        'nation under heaven" (Acts 2:5); "he hastened, if it were possible '
        'for him, to be at Jerusalem the day of the fiftieth" (Acts '
        '20:16).',
  ),
  StudyTimelineEntry(
    id: 'shavuot',
    title: 'Chag Shavuot (pilgrimage of weeks)',
    shortTitle: 'Chag Shavuot',
    timelineId: '',
    start: const TimelineTime(0, month: 3, day: 6),
    // A span of its one day, to stand with the other pilgrimages.
    end: const TimelineTime(0, month: 3, day: 6),
    duration: const TimelineDuration(1, _day),
    category: _chag,
    pin: const TimelinePin('before-2', TimelineDuration(1, _day)),
    verses: [
      _ref(_leviticus, 23, 15, 21),
      _ref(_exodus, 34, 22),
      _ref(_numbers, 28, 26),
      _ref(_deuteronomy, 16, 9, 10),
      _ref(_acts, 2, 1),
      _ref(_leviticus, 25, 8, 10),
      _ref(_daniel, 9, 25),
    ],
    links: [_yovelLink('yovel', _yovelTitle)],
    note:
        'The fiftieth day, "the morrow of the seventh sabbath" (Leviticus '
        '23:16): the first day of the week. "A pilgrimage of weeks '
        '(shavuot, sevens) thou shalt make for thee, the first-ripe of the '
        'wheat harvest" (Exodus 34:22); "the day of the first-ripe (yom '
        'habikkurim)" (Numbers 28:26). "In the day of the fiftieth '
        '(pentēkostē) being fulfilled" (Acts 2:1). The yovel is counted in '
        'the same words, days here and years there: "ye shall count for '
        'yourselves (u-sefartem lakhem) ... seven complete sabbaths ... '
        'fifty days" (Leviticus 23:15-16); "thou shalt count for thee '
        '(ve-safarta lekha) seven sabbaths of years, seven years seven '
        'times; and the days of the seven sabbaths of years shall be to '
        'thee nine and forty years ... and ye shall hallow the year of the '
        'fiftieth year" (Leviticus 25:8, 10), the years called days, as a '
        'day is given for a year (Numbers 14:34; Ezekiel 4:6). Both counts '
        'begin "when ye come into the land" (Leviticus 23:10; 25:2). Daniel '
        'counts years in the feast\'s own word: "seven sevens (shavuʿim '
        'shivʿah)" (Daniel 9:25), forty-nine years.',
  ),
  StudyTimelineEntry(
    id: 'shavuot-qodesh',
    title: 'Miqra qodesh (Shavuot)',
    shortTitle: 'Miqra qodesh',
    timelineId: '',
    start: const TimelineTime(0, month: 3, day: 6),
    sabbath: true,
    category: _qodesh,
    pin: const TimelinePin('shavuot', TimelineDuration(1, _day)),
    verses: [_ref(_leviticus, 23, 21)],
    note:
        '"And ye shall call on the bone of this day (beʿetsem hayom hazeh): '
        'a calling of holiness it shall be to you; any work of service ye '
        'shall not do" (Leviticus 23:21).',
  ),
  StudyTimelineEntry(
    id: 'teruah',
    title: 'Yom Teruah (day of the shout and blast)',
    shortTitle: 'Yom Teruah',
    timelineId: '',
    start: const TimelineTime(0, month: 7, day: 1),
    category: _qodesh,
    verses: [
      _ref(_leviticus, 23, 23, 25),
      _ref(_numbers, 29, 1, 6),
      _ref(_numbers, 10, 9),
    ],
    note:
        '"In the seventh month, on the first of the month, shall be to you '
        'a ceasing (shabbaton), a remembrance of shout and blast (zikhron '
        'teruah), a calling of holiness" (Leviticus 23:24); "a day of '
        'shout and blast (yom teruah) it shall be to you" (Numbers 29:1). '
        'Teruah, from rua, is the shout of the people at Jericho (Joshua '
        '6:5, 20) and the blast of alarm sounded (Numbers 10:5-9).',
  ),
  StudyTimelineEntry(
    id: 'teruah-shabbaton',
    title: 'Shabbaton (a ceasing, Yom Teruah)',
    shortTitle: 'Shabbaton',
    timelineId: '',
    start: const TimelineTime(0, month: 7, day: 1),
    sabbath: true,
    category: _qodesh,
    pin: const TimelinePin('teruah', TimelineDuration(1, _day)),
    verses: [_ref(_leviticus, 23, 24, 25)],
  ),
  StudyTimelineEntry(
    id: 'kippurim',
    title: 'Yom haKippurim (day of the coverings)',
    shortTitle: 'Yom haKippurim',
    timelineId: '',
    start: const TimelineTime(0, month: 7, day: 10),
    category: _qodesh,
    verses: [
      _ref(_leviticus, 23, 26, 32),
      _ref(_leviticus, 16, 29, 34),
      _ref(_numbers, 29, 7, 11),
      _ref(_genesis, 6, 14),
      _ref(_leviticus, 25, 9),
    ],
    links: [_yovelLink('shofar', _shofarTitle)],
    note:
        '"Only, on the tenth of this seventh month, a day of the coverings '
        '(yom hakippurim) it is: a calling of holiness it shall be to you, '
        'and ye shall humble your souls" (Leviticus 23:27); "a ceasing of '
        'ceasing (shabbat shabbaton) it is to you ... from evening to '
        'evening ye shall cease your ceasing" (Leviticus 23:32). Kippurim '
        'is plural, from kaphar, to cover: "thou shalt cover (kaphar) it '
        'within and without with covering (kopher)" (Genesis 6:14). In the '
        'fiftieth year the shofar sounds on it: "in the day of the '
        'coverings ye shall cause the shofar to pass through all your land" '
        '(Leviticus 25:9).',
  ),
  StudyTimelineEntry(
    id: 'kippurim-shabbaton',
    title: 'Shabbat shabbaton (a ceasing of ceasing, Yom haKippurim)',
    shortTitle: 'Shabbat shabbaton',
    timelineId: '',
    start: const TimelineTime(0, month: 7, day: 10),
    sabbath: true,
    category: _qodesh,
    pin: const TimelinePin('kippurim', TimelineDuration(1, _day)),
    verses: [_ref(_leviticus, 23, 32)],
  ),
  StudyTimelineEntry(
    id: 'before-3',
    title: 'Penei Yahweh (before Yahweh): 3rd time',
    shortTitle: 'Penei Yahweh, 3rd',
    timelineId: '',
    start: const TimelineTime(0, month: 7, day: 15),
    end: const TimelineTime(0, month: 7, day: 22),
    duration: const TimelineDuration(8, _day),
    category: _before,
    lead: _up3,
    trail: _home3,
    style: TimelineSpanStyle.bracket,
    verses: [
      _ref(_deuteronomy, 16, 15, 16),
      _ref(_chronicles2, 7, 8, 10),
      _ref(_nehemiah, 8, 18),
      _ref(_leviticus, 23, 34),
      _ref(_leviticus, 23, 39),
      _ref(_numbers, 29, 12),
      _ref(_ezekiel, 45, 21),
      _ref(_ezekiel, 45, 23, 25),
      _ref(_nehemiah, 8, 14, 15),
    ],
    note:
        'The third of the three times, the seven days of the sukkot and '
        'the eighth: "seven days shalt thou keep pilgrimage to Yahweh thy '
        'God in the place which Yahweh shall choose" (Deuteronomy 16:15); '
        '"they kept the chag seven days, and on the eighth day an '
        'ʿatzeret, according to the judgment" (Nehemiah 8:18); "and in the '
        'eighth day they made an ʿatzeret ... and on the twenty-third day '
        'of the seventh month he sent the people away to their tents" (2 '
        'Chronicles 7:9-10). The first time is named by its first day, '
        '"the pesach, a chag of seven days" (Ezekiel 45:21), the pesach '
        'running on into the matzot; but Yom Teruah and Yom haKippurim '
        'stand apart from the sukkot, and are each a calling of holiness, '
        'not a chag. Each time the text counts this chag, it counts from '
        'the fifteenth: "the fifteenth day of this seventh month is the '
        'chag of the sukkot, seven days to Yahweh" (Leviticus 23:34; so '
        '23:39 and Numbers 29:12); and Ezekiel, who names the first by '
        'the pesach, begins this one "in the seventh month, in the '
        'fifteenth day of the month, in the chag, shall he do the like '
        '(kaʾelleh) seven days, according to the sin offering, according '
        'to the burnt offering" (Ezekiel 45:25), the two weeks a pair, '
        'each with seven bulls and seven rams a day, and a he-goat for a '
        'sin offering (Ezekiel 45:23). Gathered at Jerusalem on the first '
        'of the month, on the second they found the sukkot written, and "proclaimed in all '
        'their cities, and in Jerusalem, saying, Go forth unto the mount" '
        '(Nehemiah 8:14-15).',
  ),
  StudyTimelineEntry(
    id: 'sukkot',
    title: 'Chag haSukkot (pilgrimage of the booths)',
    shortTitle: 'Chag haSukkot',
    timelineId: '',
    start: const TimelineTime(0, month: 7, day: 15),
    end: const TimelineTime(0, month: 7, day: 21),
    duration: const TimelineDuration(7, _day),
    category: _chag,
    pin: const TimelinePin('before-3', TimelineDuration(1, _day)),
    dayNotes: const {
      1: '13 bulls, 2 rams, 14 lambs (Numbers 29:13)',
      2: '12 bulls, 2 rams, 14 lambs (Numbers 29:17)',
      3: '11 bulls, 2 rams, 14 lambs (Numbers 29:20)',
      4: '10 bulls, 2 rams, 14 lambs (Numbers 29:23)',
      5: '9 bulls, 2 rams, 14 lambs (Numbers 29:26)',
      6: '8 bulls, 2 rams, 14 lambs (Numbers 29:29)',
      7: '7 bulls, 2 rams, 14 lambs (Numbers 29:32)',
    },
    verses: [
      _ref(_leviticus, 23, 33, 43),
      _ref(_numbers, 29, 12, 34),
      _ref(_deuteronomy, 16, 13, 16),
    ],
    note:
        '"On the fifteenth day of this seventh month, a pilgrimage of the '
        'booths (chag hasukkot), seven days, to Yahweh" (Leviticus 23:34); '
        '"in the booths ye shall dwell seven days" (Leviticus 23:42).',
  ),
  StudyTimelineEntry(
    id: 'sukkot-1',
    title: 'Shabbaton (a ceasing, 1st day of Sukkot)',
    shortTitle: 'Shabbaton',
    timelineId: '',
    start: const TimelineTime(0, month: 7, day: 15),
    sabbath: true,
    category: _qodesh,
    pin: const TimelinePin('sukkot', TimelineDuration(1, _day)),
    verses: [_ref(_leviticus, 23, 35), _ref(_leviticus, 23, 39)],
  ),
  StudyTimelineEntry(
    id: 'atzeret',
    title: 'Shemini ʿAtzeret (the eighth, a restraint)',
    shortTitle: 'Shemini ʿAtzeret',
    timelineId: '',
    start: const TimelineTime(0, month: 7, day: 22),
    category: _qodesh,
    pin: const TimelinePin('before-3', TimelineDuration(8, _day)),
    verses: [
      _ref(_leviticus, 23, 36),
      _ref(_leviticus, 23, 39),
      _ref(_numbers, 29, 35, 38),
    ],
    note:
        '"On the eighth day a calling of holiness shall be to you ... a '
        'restraint (ʿatzeret) it is; any work of service ye shall not do" '
        '(Leviticus 23:36); ʿatzeret from ʿatzar, to restrain, shut in. 1 '
        'bull, 1 ram, 7 lambs (Numbers 29:36).',
  ),
  StudyTimelineEntry(
    id: 'atzeret-shabbaton',
    title: 'Shabbaton (a ceasing, the eighth day)',
    shortTitle: 'Shabbaton',
    timelineId: '',
    start: const TimelineTime(0, month: 7, day: 22),
    sabbath: true,
    category: _qodesh,
    pin: const TimelinePin('atzeret', TimelineDuration(1, _day)),
    verses: [_ref(_leviticus, 23, 39)],
  ),
];

/// The days on the way to and from each of the three times, from Galilee,
/// as the family of Luke 2:41-44 went up from Nazareth. The text gives no
/// count of days for it: [_wayDays] is reckoned from Abraham's way from
/// Beersheba to the place, seen "on the third day" (Genesis 22:4), Galilee
/// lying further off.
const _wayDays = 4;

const _wayNote =
    'The text gives no count of days for the way: four from Galilee '
    'is reckoned from Abraham\'s, who went from Beersheba (Genesis 22:19) '
    'and "on the third day lifted up his eyes, and saw the place afar off" '
    '(Genesis 22:4); Judah lay nearer, Dan further. "Neither shall any man '
    'desire thy land, when thou goest up to appear before Yahweh thy God '
    'three times in the year" (Exodus 34:24). "If the way (hadderekh) be '
    'too long for thee ... the place too far from thee" (Deuteronomy '
    '14:24); "it is too much for you to go up to Jerusalem" (1 Kings '
    '12:28). One "in a way far off (bederekh rechoqah)" kept the pesach in '
    'the second month (Numbers 9:10-11).';

TimelineTaper _up(String note, List<StudyPassage> verses) => TimelineTaper(
  days: _wayDays,
  title: 'Maʿalah (going up)',
  note: '$note $_wayNote',
  verses: [...verses, _ref(_genesis, 22, 4), _ref(_deuteronomy, 14, 24)],
);

TimelineTaper _home(String note, List<StudyPassage> verses) => TimelineTaper(
  days: _wayDays,
  title: 'Leʾohalekha (to thy tents)',
  note: '$note $_wayNote',
  verses: [...verses, _ref(_genesis, 22, 4)],
);

final _up1 = _up(
  '"Many went up out of the country to Jerusalem before the pascha, to '
  'purify themselves" (John 11:55): one unclean by the dead was so seven '
  'days (Numbers 19:11-12), and came up the sooner.',
  [_ref(_john, 11, 55), _ref(_luke, 2, 41, 42), _ref(_numbers, 9, 10)],
);

final _home1 = _home(
  '"And having fulfilled the days, as they returned ... supposing him to '
  'have been in the company, they went a day\'s journey" (Luke 2:43-44).',
  [_ref(_luke, 2, 43, 44)],
);

final _up2 = _up(
  'In the wheat harvest (Exodus 34:22), for the one day: "blessed is the '
  'man whose strength is in thee, the highways in their heart ... they go '
  'from strength to strength, he appeareth before God in Zion" (Psalm 84:5, '
  '7).',
  [_ref(_psalms, 84, 5, 7), _ref(_exodus, 34, 22)],
);

final _home2 = _home('Back to the wheat harvest (Exodus 34:22).', [
  _ref(_exodus, 34, 22),
]);

final _up3 = _up(
  '"Our feet shall stand within thy gates, O Jerusalem ... whither the '
  'tribes go up (ʿalu), the tribes of Yah" (Psalm 122:2, 4); the going up '
  '(hammaʿalah) from Babylon took from the first of the first month to the '
  'first of the fifth (Ezra 7:9).',
  [_ref(_psalms, 122, 1, 4), _ref(_ezra, 7, 9)],
);

final _home3 = _home(
  '"On the twenty-third day of the seventh month he sent the people away '
  'to their tents (leʾohaleihem)" (2 Chronicles 7:10); "they went unto '
  'their tents joyful and glad of heart" (1 Kings 8:66).',
  [_ref(_kings1, 8, 66), _ref(_chronicles2, 7, 10)],
);

const _kipper = 'Kipper (a covering)';
const _qiddush = 'Qiddush (a hallowing)';
const _aremot = 'ʿAremot (heaps)';

/// The seven bulls, seven rams and he-goat of each day of both of
/// Ezekiel's weeks (Ezekiel 45:23), alike for both (Ezekiel 45:25).
const _ezekielDay = '7 bulls, 7 rams, 1 he-goat (Ezekiel 45:23)';

/// The appointed times as Ezekiel gives them, Ezekiel 45:18-25: the
/// sanctuary covered at the head of the year, and two weeks alike, the
/// pesach's in the first month and the chag's in the seventh.
final _ezekielEntries = <StudyTimelineEntry>[
  StudyTimelineEntry(
    id: 'cleanse-1',
    title: 'Chitte hammiqdash (cleansing the sanctuary)',
    shortTitle: 'Chitte hammiqdash',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 1),
    category: _kipper,
    verses: [_ref(_ezekiel, 45, 18, 19)],
    note:
        '"In the first month, on the first of the month, thou shalt take a '
        'young bull without blemish, and thou shalt cleanse (chitteta) the '
        'sanctuary; and the priest shall take of the blood of the sin '
        'offering and put it on the posts of the house, and on the four '
        'corners of the ledge of the altar, and on the posts of the gate '
        'of the inner court" (Ezekiel 45:18-19).',
  ),
  StudyTimelineEntry(
    id: 'cleanse-2',
    title: 'Kipper habbayit (covering the house)',
    shortTitle: 'Kipper habbayit',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 7),
    category: _kipper,
    pin: const TimelinePin('cleanse-1', TimelineDuration(7, _day)),
    verses: [_ref(_ezekiel, 45, 20)],
    note:
        '"And so thou shalt do on the seventh in the month (beshivʿah '
        'bachodesh) for every one that strayeth, and for the simple: so ye '
        'shall cover (vekhippartem) the house" (Ezekiel 45:20), as the '
        'Hebrew reads. The Septuagint reads "in the seventh month, on the '
        'first of the month" (en tō hebdomō mēni mia tou mēnos): see the '
        'Kipper habbayit of the seventh month.',
  ),
  StudyTimelineEntry(
    id: 'cleanse-7',
    title: 'Kipper habbayit (covering the house), as the Septuagint reads',
    shortTitle: 'Kipper habbayit (LXX)',
    timelineId: '',
    start: const TimelineTime(0, month: 7, day: 1),
    category: _kipper,
    verses: [_ref(_ezekiel, 45, 20)],
    note:
        '"And so shalt thou do in the seventh month, on the first of the '
        'month (en tō hebdomō mēni mia tou mēnos)" (Ezekiel 45:20, '
        'Septuagint), where the Hebrew reads "on the seventh in the month" '
        'of the first. So read, each half of the year opens with the house '
        'covered on the first of the month, and its week follows at the '
        'full moon: the day of Yom Teruah (Leviticus 23:24), a covering '
        'done by the priest, not a calling up of the people.',
  ),
  StudyTimelineEntry(
    id: 'before-1',
    title: 'Penei Yahweh (before Yahweh): the first month',
    shortTitle: 'Penei Yahweh, 1st',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 14),
    end: const TimelineTime(0, month: 1, day: 21),
    duration: const TimelineDuration(8, _day),
    category: _before,
    style: TimelineSpanStyle.bracket,
    verses: [_ref(_ezekiel, 46, 9, 10)],
    note:
        '"And when the people of the land come before Yahweh (lifnei '
        'Yahweh) in the moʿadim, he that entereth by the way of the north '
        'gate to worship shall go out by the way of the south gate ... and '
        'the prince in the midst of them, when they go in, shall go in" '
        '(Ezekiel 46:9-10).',
  ),
  StudyTimelineEntry(
    id: 'pesach',
    title: 'Pesach (the passing over)',
    shortTitle: 'Pesach',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 14),
    part: TimelineDayPart.evening,
    category: _qorban,
    pin: const TimelinePin('before-1', TimelineDuration(1, _day)),
    verses: [_ref(_ezekiel, 45, 21, 22)],
    note:
        '"In the first month, on the fourteenth day of the month, the '
        'pesach shall be to you, a chag of weeks of days (shevuʿot '
        'yamim); matzot shall be eaten. And the prince shall prepare on '
        'that day, for himself and for all the people of the land, a bull '
        'for a sin offering" (Ezekiel 45:21-22). "Weeks of days" is most '
        'often read "seven days" (shivʿat yamim), as Ezekiel 45:23.',
  ),
  StudyTimelineEntry(
    id: 'chag-1',
    title: 'Chag (pilgrimage) of seven days: the first month',
    shortTitle: 'Chag, 1st month',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 15),
    end: const TimelineTime(0, month: 1, day: 21),
    duration: const TimelineDuration(7, _day),
    category: _chag,
    pin: const TimelinePin('before-1', TimelineDuration(2, _day)),
    dayNotes: const {
      1: _ezekielDay,
      2: _ezekielDay,
      3: _ezekielDay,
      4: _ezekielDay,
      5: _ezekielDay,
      6: _ezekielDay,
      7: _ezekielDay,
    },
    verses: [_ref(_ezekiel, 45, 23, 24)],
    note:
        '"And the seven days of the chag he shall prepare a burnt offering '
        'to Yahweh, seven bulls and seven rams without blemish daily the '
        'seven days, and a he-goat daily for a sin offering; and a meal '
        'offering, an ephah for a bull and an ephah for a ram, and a hin '
        'of oil for an ephah" (Ezekiel 45:23-24). Numbers gives two bulls '
        'a day (Numbers 28:19).',
  ),
  StudyTimelineEntry(
    id: 'before-7',
    title: 'Penei Yahweh (before Yahweh): the seventh month',
    shortTitle: 'Penei Yahweh, 7th',
    timelineId: '',
    start: const TimelineTime(0, month: 7, day: 15),
    end: const TimelineTime(0, month: 7, day: 21),
    duration: const TimelineDuration(7, _day),
    category: _before,
    style: TimelineSpanStyle.bracket,
    verses: [_ref(_ezekiel, 46, 9, 11)],
    note:
        'The people of the land before Yahweh "in the moʿadim" (Ezekiel '
        '46:9), and "in the chaggim and in the moʿadim" (Ezekiel 46:11). '
        'Ezekiel gives the chag of the seventh month seven days, with no '
        'eighth.',
  ),
  StudyTimelineEntry(
    id: 'chag-7',
    title: 'Chag (pilgrimage) of seven days: the seventh month',
    shortTitle: 'Chag, 7th month',
    timelineId: '',
    start: const TimelineTime(0, month: 7, day: 15),
    end: const TimelineTime(0, month: 7, day: 21),
    duration: const TimelineDuration(7, _day),
    category: _chag,
    pin: const TimelinePin('before-7', TimelineDuration(1, _day)),
    dayNotes: const {
      1: _ezekielDay,
      2: _ezekielDay,
      3: _ezekielDay,
      4: _ezekielDay,
      5: _ezekielDay,
      6: _ezekielDay,
      7: _ezekielDay,
    },
    verses: [_ref(_ezekiel, 45, 25), _ref(_kings1, 8, 2)],
    note:
        '"In the seventh month, on the fifteenth day of the month, in the '
        'chag, he shall do the like (kaʾelleh) seven days, according to the '
        'sin offering, according to the burnt offering, and according to '
        'the meal offering, and according to the oil" (Ezekiel 45:25): the '
        'week of the first month again. "The chag", as "in the month '
        'Ethanim, in the chag, which is the seventh month" (1 Kings 8:2). '
        'Numbers gives thirteen bulls on its first day, falling to seven '
        '(Numbers 29:13-32).',
  ),
];

/// Hezekiah's pesach, 2 Chronicles 29-31: in the first year of his reign
/// the house hallowed through the first month, the pesach kept in the
/// second, and the chag of the matzot kept twice over.
final _hezekiahEntries = <StudyTimelineEntry>[
  StudyTimelineEntry(
    id: 'hallow',
    title: 'Qiddush habbayit (hallowing the house)',
    shortTitle: 'Qiddush habbayit',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 1),
    end: const TimelineTime(0, month: 1, day: 16),
    duration: const TimelineDuration(16, _day),
    category: _qiddush,
    verses: [_ref(_chronicles2, 29, 3, 19)],
    note:
        '"And they began on the first of the first month to hallow, and on '
        'the eighth day of the month they came to the porch of Yahweh; and '
        'they hallowed the house of Yahweh in eight days, and on the '
        'sixteenth day of the first month they made an end" (2 Chronicles '
        '29:17). "Carry forth the uncleanness (hanniddah) out of the holy '
        'place" (2 Chronicles 29:5).',
  ),
  StudyTimelineEntry(
    id: 'porch',
    title: 'Ulam Yahweh (the porch of Yahweh)',
    shortTitle: 'The porch',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 8),
    category: _qiddush,
    pin: const TimelinePin('hallow', TimelineDuration(8, _day)),
    verses: [_ref(_chronicles2, 29, 16, 17)],
    note:
        'The court cleansed in eight days, "and on the eighth day of the '
        'month they came to the porch of Yahweh" (2 Chronicles 29:17): the '
        'house within in eight more. "The priests went into the inner part '
        'of the house of Yahweh to cleanse it, and brought out all the '
        'uncleanness ... and the Levites took it, to carry it out abroad '
        'into the brook Kidron" (2 Chronicles 29:16).',
  ),
  StudyTimelineEntry(
    id: 'pesach-1',
    title: 'Pesach of the first month, not kept',
    shortTitle: 'Pesach, not kept',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 14),
    part: TimelineDayPart.evening,
    category: _qorban,
    verses: [_ref(_chronicles2, 30, 2, 3), _ref(_leviticus, 23, 5)],
    note:
        'The fourteenth fell within the hallowing: "for they could not keep '
        'it at that time, because the priests had not hallowed themselves '
        'enough, and the people had not gathered themselves to Jerusalem" '
        '(2 Chronicles 30:3).',
  ),
  StudyTimelineEntry(
    id: 'chattat',
    title: 'Chattat (sin offering) for the kingdom',
    shortTitle: 'Chattat',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 17),
    category: _qorban,
    pin: const TimelinePin('hallow', TimelineDuration(17, _day)),
    verses: [_ref(_chronicles2, 29, 20, 24)],
    note:
        'The text gives no day: "then Hezekiah the king rose early" (2 '
        'Chronicles 29:20), after the making an end on the sixteenth, so '
        'shown the morning after. "Seven bulls, and seven rams, and seven '
        'lambs, and seven he-goats, for a sin offering for the kingdom, and '
        'for the sanctuary, and for Judah ... to cover (lekhapper) for all '
        'Israel" (2 Chronicles 29:21, 24).',
  ),
  StudyTimelineEntry(
    id: 'before',
    title: 'Penei Yahweh (before Yahweh): the second month',
    shortTitle: 'Penei Yahweh',
    timelineId: '',
    start: const TimelineTime(0, month: 2, day: 14),
    end: const TimelineTime(0, month: 2, day: 28),
    duration: const TimelineDuration(15, _day),
    category: _before,
    lead: _upHezekiah,
    trail: _homeHezekiah,
    style: TimelineSpanStyle.bracket,
    verses: [_ref(_chronicles2, 30, 1, 13)],
    note:
        '"And Hezekiah sent to all Israel and Judah, and wrote letters also '
        'to Ephraim and Manasseh, that they should come to the house of '
        'Yahweh at Jerusalem, to keep the pesach to Yahweh God of Israel" '
        '(2 Chronicles 30:1); "and there gathered at Jerusalem much '
        'people, to keep the chag of the matzot in the second month, a very '
        'great congregation" (2 Chronicles 30:13).',
  ),
  StudyTimelineEntry(
    id: 'pesach',
    title: 'Pesach (the passing over) in the second month',
    shortTitle: 'Pesach',
    timelineId: '',
    start: const TimelineTime(0, month: 2, day: 14),
    part: TimelineDayPart.evening,
    category: _qorban,
    pin: const TimelinePin('before', TimelineDuration(1, _day)),
    verses: [_ref(_chronicles2, 30, 15, 20), _ref(_numbers, 9, 10, 11)],
    note:
        '"Then they killed the pesach on the fourteenth of the second '
        'month" (2 Chronicles 30:15), as "in the second month, on the '
        'fourteenth day, between the evenings" (Numbers 9:11). Many "had '
        'not cleansed themselves, yet did they eat the pesach otherwise '
        'than it was written; but Hezekiah prayed for them, saying, '
        'Yahweh the good cover (yekhapper) for every one ... and Yahweh '
        'hearkened to Hezekiah, and healed the people" (2 Chronicles '
        '30:18-20).',
  ),
  StudyTimelineEntry(
    id: 'matzot',
    title: 'Chag haMatzot (pilgrimage of the unleavened)',
    shortTitle: 'Chag haMatzot',
    timelineId: '',
    start: const TimelineTime(0, month: 2, day: 15),
    end: const TimelineTime(0, month: 2, day: 21),
    duration: const TimelineDuration(7, _day),
    category: _chag,
    pin: const TimelinePin('before', TimelineDuration(2, _day)),
    verses: [_ref(_chronicles2, 30, 21, 22)],
    note:
        '"And the children of Israel that were found at Jerusalem kept the '
        'chag of the matzot seven days with great gladness" (2 Chronicles '
        '30:21).',
  ),
  StudyTimelineEntry(
    id: 'other-seven',
    title: 'Shivʿat yamim acherim (other seven days)',
    shortTitle: 'Other seven days',
    timelineId: '',
    start: const TimelineTime(0, month: 2, day: 22),
    end: const TimelineTime(0, month: 2, day: 28),
    duration: const TimelineDuration(7, _day),
    category: _chag,
    pin: const TimelinePin('before', TimelineDuration(9, _day)),
    verses: [
      _ref(_chronicles2, 30, 23, 27),
      _ref(_kings1, 8, 65),
      _ref(_chronicles2, 7, 8, 9),
    ],
    note:
        '"And the whole assembly took counsel to keep other seven days; '
        'and they kept other seven days with gladness" (2 Chronicles '
        '30:23). Hezekiah gave a thousand bulls and seven thousand sheep, '
        'and the princes a thousand bulls and ten thousand sheep (2 '
        'Chronicles 30:24). Fourteen days, as Solomon\'s "seven days and '
        'seven days" (1 Kings 8:65).',
  ),
  StudyTimelineEntry(
    id: 'heaps',
    title: 'ʿAremot (heaps) of the firstfruits and the tithe',
    shortTitle: 'ʿAremot',
    timelineId: '',
    start: const TimelineTime(0, month: 3),
    end: const TimelineTime(0, month: 7),
    category: _aremot,
    verses: [_ref(_chronicles2, 31, 4, 10)],
    note:
        '"In the third month they began to lay the foundation of the '
        'heaps, and in the seventh month they made an end" (2 Chronicles '
        '31:7): from the wheat harvest of Shavuot to the ingathering of '
        'Sukkot. "The children of Israel brought in abundance the '
        'firstfruits of grain, wine, and oil, and honey, and of all the '
        'increase of the field; and the tithe of all things" (2 Chronicles '
        '31:5).',
  ),
];

final _upHezekiah = _up(
  '"So the runners passed from city to city through the land of Ephraim '
  'and Manasseh, even unto Zebulun; but they laughed them to scorn ... '
  'nevertheless men of Asher and Manasseh and of Zebulun humbled '
  'themselves, and came to Jerusalem" (2 Chronicles 30:10-11).',
  [_ref(_chronicles2, 30, 6, 11), _ref(_numbers, 9, 10)],
);

final _homeHezekiah = _home(
  '"All Israel that were found went out to the cities of Judah, and broke '
  'the pillars ... then all the children of Israel returned, every man to '
  'his possession, into their own cities" (2 Chronicles 31:1).',
  [_ref(_chronicles2, 31, 1)],
);

const _masa = 'Masaʿ (a journeying)';
const _evel = 'Evel (mourning)';
const _torah = 'Torah (a teaching)';
const _messiah = 'Mashiach (the anointed)';

/// [entries] as the reading [variant] of the moʿadim: each in it, its id
/// and its pin's anchor prefixed with the reading's but for the Torah's.
List<StudyTimelineEntry> _read(
  String variant,
  List<StudyTimelineEntry> entries,
) {
  String own(String id) => variant == _torahReading ? id : '$variant-$id';
  return [
    for (final e in entries)
      StudyTimelineEntry.fromJson({
        ...e.toJson(),
        'id': own(e.id),
        'variant': variant,
        if (e.pin case final pin?)
          'pin': TimelinePin(
            own(pin.anchorId),
            pin.offset,
            weekday: pin.weekday,
          ).toJson(),
      })!,
  ];
}

const _torahReading = 'torah';

/// The readings of the moʿadim, in the order of the text: the Torah's;
/// the year of the going out, the second year and the fortieth;
/// Solomon's, Hezekiah's and Ezekiel's; and the Messiah's.
final _readings = <({TimelineVariant variant, List<StudyTimelineEntry> entries})>[
  (
    variant: const TimelineVariant(
      id: _torahReading,
      title: 'The Torah: Leviticus 23',
      shortTitle: 'Torah',
    ),
    entries: _torahEntries,
  ),
  (
    variant: const TimelineVariant(
      id: 'going-out',
      title: 'The going out: Exodus 12-39',
      shortTitle: 'Going out',
      note:
          'The first year, "this month shall be to you the beginning of '
          'months" (Exodus 12:2): the lamb taken on the tenth, the pesach on '
          'the fourteenth, the going out on the fifteenth, the manna and the '
          'first sabbath in the second month, and the words at Sinai in the '
          'third; then Moses in the mount forty days, the calf, forty days '
          'fallen down before Yahweh, forty with the second tablets, and the '
          'work of the mishkan to the year\'s end. The text dates the going '
          'out, Sin and Sinai; the rest is reckoned from them by the days it '
          'gives, each from the morrow of the last, the soonest the text '
          'allows. The camps of Numbers 33 are tents; those the text leaves '
          'between two dated, from Elim to Rephidim, are windows, hatched, '
          'from the soonest to the latest the text allows. The ʿomer and '
          'Shavuot were not yet kept, "when ye come into the land" '
          '(Leviticus 23:10); the text does not tie Shavuot to '
          'Sinai, though counted from the morrow of the pesach the fiftieth '
          'day falls in the first days of the third month. Verses rendered '
          'literally.',
    ),
    entries: _goingOutEntries,
  ),
  (
    variant: const TimelineVariant(
      id: 'second-year',
      title: 'The second year: Exodus 40, Leviticus 8-10, Numbers 1-14',
      shortTitle: 'Second year',
      note:
          '"In the first month in the second year, on the first of the month, '
          'the mishkan was raised up" (Exodus 40:17): the priests filled seven '
          'days and the eighth day, the pesach kept at Sinai, and one kept a '
          'month on by those unclean, whence Hezekiah\'s; then from Sinai to '
          'Kadesh, the month of flesh, Miriam shut out, and the forty days of '
          'the spies. The camps of Numbers 33:16-18 are tents. As '
          'Ezekiel\'s altar: '
          '"seven days shall they cover the altar ... and when these days are '
          'fulfilled, on the eighth day and onward" (Ezekiel 43:26-27). The '
          'text dates the raising, the pesach, the counting and the going on; '
          'the filling and the princes\' days are reckoned from the raising, '
          'when the anointing was commanded (Exodus 40:9-15), and the way '
          'from Sinai to Kadesh by the days the text gives, each from the '
          'morrow of the last. Verses rendered literally.',
    ),
    entries: _secondYearEntries,
  ),
  (
    variant: const TimelineVariant(
      id: 'fortieth-year',
      title: 'The fortieth year: Numbers 20-36, Deuteronomy 1-34',
      shortTitle: 'Fortieth year',
      note:
          '"These are the journeys (masʿei) of the children of Israel ... '
          'and Moses wrote their goings out according to their journeys by '
          'the commandment of Yahweh" (Numbers 33:1-2): from Kadesh in the '
          'first month, by Hor hahar, where Aaron died on the first of the '
          'fifth month, round Edom and through Moab to the plains by the '
          'Jordan, and Moses\' words there on the first of the eleventh. The '
          'text dates Aaron\'s death and the words; the stations between it '
          'leaves undated, so each is shown as a window, hatched, from the '
          'soonest to the latest it allows. The stations of the thirty-eight '
          'years before, from Ritmah to Ezion-geber (Numbers 33:18-35), are '
          'undated by any year, and not shown. Verses rendered literally.',
    ),
    entries: _fortiethYearEntries,
  ),
  (
    variant: const TimelineVariant(
      id: 'solomon',
      title: 'Solomon\'s dedication: 1 Kings 8, 2 Chronicles 5-7',
      shortTitle: 'Solomon',
      note:
          '"All the men of Israel assembled themselves to king Solomon at the '
          'chag, in the month Ethanim, which is the seventh month" (1 Kings '
          '8:2): the altar dedicated seven days and the chag seven days, '
          '"fourteen days" (1 Kings 8:65), the eighth an ʿatzeret, and the '
          'people sent home on the twenty-third (2 Chronicles 7:9-10). The '
          'house was founded in Ziv, the second month, of his fourth year, and '
          'finished in Bul, the eighth, of his eleventh (1 Kings 6:1, 37-38). '
          'Of the times kept after: "according to the commandment of Moses, '
          'on the sabbaths, and on the new moons, and on the moʿadim, three '
          'times in the year: in the chag of the matzot, and in the chag of '
          'the shavuot, and in the chag of the sukkot" (2 Chronicles 8:13). '
          'Verses rendered literally.',
    ),
    entries: _solomonEntries,
  ),
  (
    variant: const TimelineVariant(
      id: 'hezekiah',
      title: 'Hezekiah\'s pesach: 2 Chronicles 29-31',
      shortTitle: 'Hezekiah',
      note:
          '"In the first year of his reign, in the first month, he opened the '
          'doors of the house of Yahweh, and repaired them" (2 Chronicles '
          '29:3), dated as the text dates it. The house was being hallowed '
          'through the fourteenth of the first month, so the pesach was kept '
          'in the second, as the Torah allows one unclean or "in a way far '
          'off" (Numbers 9:10-11); and having kept the matzot seven days they '
          'kept "other seven days" (2 Chronicles 30:23), fourteen days, as at '
          'Solomon\'s dedication, "seven days and seven days, fourteen days" '
          '(1 Kings 8:65): "since the time of Solomon the son of David king '
          'of Israel there was not the like in Jerusalem" (2 Chronicles '
          '30:26). As in Ezekiel, the house is cleansed from the first of the '
          'month (Ezekiel 45:18), and a sin offering of sevens made "for all '
          'Israel" (2 Chronicles 29:21, 24). Verses rendered literally.',
    ),
    entries: _hezekiahEntries,
  ),
  (
    variant: const TimelineVariant(
      id: 'ezekiel',
      title: 'Ezekiel\'s house: Ezekiel 45:18-25',
      shortTitle: 'Ezekiel',
      note:
          'The times of the house Ezekiel was shown (Ezekiel 40-48), as he '
          'dates them: "it shall be the prince\'s part to give burnt '
          'offerings ... in the chaggim, and in the new moons, and in the '
          'sabbaths, in all the moʿadim of the house of Israel: he shall '
          'prepare the sin offering ... to make a covering (lekhapper) for the '
          'house of Israel" (Ezekiel 45:17). Of the moʿadim of Leviticus 23 '
          'Ezekiel gives the two weeks, and makes them alike, "he shall do '
          'the like (kaʾelleh)" (Ezekiel 45:25), with no Shavuot, Yom Teruah '
          'or Yom haKippurim; the covering is done in the cleansings at the '
          'head of the year (Ezekiel 45:18-20) and in the sin offering of each '
          'day of both weeks. Matzot opens the year, "the beginning of months" '
          '(Exodus 12:2), and the chag of the ingathering is "at the turn of '
          'the year" (Exodus 34:22); both remember the going out of Egypt '
          '(Exodus 23:15; Leviticus 23:43), as Ezekiel\'s is a new going out: '
          '"I will bring you out from the peoples ... into the wilderness of '
          'the peoples" (Ezekiel 20:34-35). Verses rendered literally.',
    ),
    entries: _ezekielEntries,
  ),
  (
    variant: const TimelineVariant(
      id: 'messiah',
      title: 'The Messiah: the Gospels and Acts',
      shortTitle: 'Messiah',
      note:
          '"For even Christ our pascha was sacrificed for us; therefore let us '
          'keep the feast, not with old leaven" (1 Corinthians 5:7-8); "now '
          'Christ has been raised from the dead, a first portion (aparchē) of '
          'those fallen asleep" (1 Corinthians 15:20); "and in the day of the '
          'fiftieth being fulfilled" (Acts 2:1). Dated as John dates the '
          'pesach, "the preparation of the pascha" (John 19:14), and the '
          'resurrection on the morrow of the sabbath, as the ʿomer is here: '
          'set the day of the week the 1st of the 1st month falls on to see '
          'the weeks. John\'s Sukkot and Dedication are of the autumn and '
          'winter before (John 7:2; 10:22). Verses rendered literally.',
    ),
    entries: _messiahEntries,
  ),
];

/// The first year, from the lamb taken to the words at Sinai.
final _goingOutEntries = <StudyTimelineEntry>[
  StudyTimelineEntry(
    id: 'lamb',
    title: 'Seh (a lamb) taken',
    shortTitle: 'Lamb taken',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 10),
    category: _qorban,
    verses: [_ref(_exodus, 12, 3, 6)],
    note:
        '"On the tenth of this month they shall take to them every man a '
        'lamb (seh), according to the house of the fathers ... and ye shall '
        'keep it until the fourteenth day of this month" (Exodus 12:3, 6).',
  ),
  StudyTimelineEntry(
    id: 'pesach',
    title: 'Pesach (the passing over) in Egypt',
    shortTitle: 'Pesach',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 14),
    part: TimelineDayPart.evening,
    category: _qorban,
    pin: const TimelinePin('lamb', TimelineDuration(5, _day)),
    verses: [_ref(_exodus, 12, 6, 13)],
    note:
        '"And the whole assembly of the congregation of Israel shall kill it '
        'between the evenings; and they shall take of the blood, and put it '
        'on the two side posts and on the lintel ... and when I see the '
        'blood, I will pass over (ufasachti) you" (Exodus 12:6-7, 13).',
  ),
  StudyTimelineEntry(
    id: 'smiting',
    title: 'Makkat bekhorot (the smiting of the firstborn)',
    shortTitle: 'The firstborn',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 15),
    part: TimelineDayPart.night,
    category: _qorban,
    pin: const TimelinePin('pesach', TimelineDuration(2, _day)),
    verses: [_ref(_exodus, 12, 29, 33)],
    note:
        '"And it came to pass at midnight, that Yahweh smote all the '
        'firstborn in the land of Egypt" (Exodus 12:29): the night after '
        'the lamb was killed, the day running from sunset.',
  ),
  StudyTimelineEntry(
    id: 'going-out',
    title: 'Yetziʾat Mitzrayim (the going out of Egypt)',
    shortTitle: 'The going out',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 15),
    end: const TimelineTime(0, month: 3, day: 1),
    category: _masa,
    pin: const TimelinePin('pesach', TimelineDuration(2, _day)),
    verses: [
      _ref(_numbers, 33, 3, 15),
      _ref(_exodus, 12, 41),
      _ref(_exodus, 13, 4),
    ],
    note:
        '"And they journeyed from Rameses in the first month, on the '
        'fifteenth day of the first month; on the morrow of the pesach the '
        'children of Israel went out with a high hand" (Numbers 33:3); "on '
        'the bone of this day (beʿetsem hayom hazzeh) all the hosts of '
        'Yahweh went out" (Exodus 12:41); "this day ye go out, in the month '
        'Abib" (Exodus 13:4). By Succoth, Etham, the sea, Marah, Elim, the '
        'wilderness of Sin and Rephidim to Sinai (Numbers 33:5-15).',
  ),
  StudyTimelineEntry(
    id: 'matzot',
    title: 'Matzot (the unleavened), seven days',
    shortTitle: 'Matzot',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 15),
    end: const TimelineTime(0, month: 1, day: 21),
    duration: const TimelineDuration(7, _day),
    category: _chag,
    pin: const TimelinePin('pesach', TimelineDuration(2, _day)),
    verses: [_ref(_exodus, 12, 15, 20), _ref(_exodus, 12, 39)],
    note:
        '"They baked unleavened cakes of the dough which they brought forth '
        'out of Egypt, for it was not leavened; because they were thrust out '
        'of Egypt, and could not tarry" (Exodus 12:39); "seven days shall ye '
        'eat matzot" (Exodus 12:15).',
  ),
  StudyTimelineEntry(
    id: 'succoth',
    title: 'Sukkot (booths)',
    shortTitle: 'Sukkot',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 15),
    camp: true,
    category: _masa,
    pin: const TimelinePin('going-out', TimelineDuration(1, _day)),
    verses: [_ref(_numbers, 33, 5), _ref(_exodus, 12, 37)],
    note:
        '"And the children of Israel removed from Rameses, and pitched in '
        'Sukkot" (Numbers 33:5); "about six hundred thousand on foot that '
        'were men, beside little ones" (Exodus 12:37). The first camp, at '
        'the end of the day they went out.',
  ),
  StudyTimelineEntry(
    id: 'etham',
    title: 'Etham, in the edge of the wilderness',
    shortTitle: 'Etham',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 16),
    camp: true,
    category: _masa,
    pin: const TimelinePin('succoth', TimelineDuration(2, _day)),
    verses: [_ref(_numbers, 33, 6), _ref(_exodus, 13, 20, 22)],
    note:
        '"And they departed from Sukkot, and pitched in Etham, which is in '
        'the edge (biqtseh) of the wilderness" (Numbers 33:6); "and Yahweh '
        'went before them by day in a pillar of a cloud ... and by night in '
        'a pillar of fire" (Exodus 13:21). Undated: a day on from Sukkot, '
        'the soonest the text allows.',
  ),
  StudyTimelineEntry(
    id: 'pi-hahiroth',
    title: 'Pi hachirot, before Baal-zephon',
    shortTitle: 'Pi hachirot',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 17),
    camp: true,
    category: _masa,
    pin: const TimelinePin('etham', TimelineDuration(2, _day)),
    verses: [_ref(_numbers, 33, 7), _ref(_exodus, 14, 1, 4)],
    note:
        '"Speak unto the children of Israel, that they turn (veyashuvu) '
        'and pitch before Pi hachirot, between Migdol and the sea, before '
        'Baal-zephon" (Exodus 14:2); "and they removed from Etham, and '
        'turned again unto Pi hachirot" (Numbers 33:7). Undated: a day on '
        'from Etham, the soonest the text allows; camped there until the '
        'sea, which the rabbis place on the twenty-first.',
  ),
  StudyTimelineEntry(
    id: 'sea',
    title: 'Yam Suf (the sea of reeds)',
    shortTitle: 'Yam Suf',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 21),
    end: const TimelineTime(0, month: 1, day: 21),
    duration: const TimelineDuration(1, _day),
    category: _masa,
    style: TimelineSpanStyle.dotted,
    verses: [
      _ref(_exodus, 14, 5, 9),
      _ref(_exodus, 14, 21, 31),
      _ref(_exodus, 13, 6),
      _ref(_numbers, 33, 5, 8),
    ],
    note:
        'From Rameses to Succoth, to Etham, to Pi-hahiroth, "and they '
        'passed through the midst of the sea into the wilderness" (Numbers '
        '33:5-8); "and Yahweh caused the sea to go back by a strong east '
        'wind all the night" (Exodus 14:21). The text gives no day, only '
        'the first month: placed, dotted, where the rabbis place it, on the '
        'twenty-first, the seventh day of matzot (Seder Olam 5; Sotah 12b). '
        'Their grounds: "on the seventh day shall be a chag to Yahweh" '
        '(Exodus 13:6), set apart as the first and nowhere explained, read '
        'as the day of the song of the sea; and Moses had asked "three '
        'days\' journey into the wilderness" (Exodus 5:3), so that when '
        '"it was told the king of Egypt that the people fled" (Exodus '
        '14:5), the Mekhilta reckons Pharaoh\'s officers went with them '
        'three days, from the fifteenth, told him on the fourth, and Egypt '
        'pursued two days more, overtaking them at the sea, three camps '
        'from Rameses (Numbers 33:5-7). Grounds that fit, not a date the '
        'text gives.',
  ),
  StudyTimelineEntry(
    id: 'marah',
    title: 'Marah (bitter): three days without water',
    shortTitle: 'Marah',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 22),
    end: const TimelineTime(0, month: 1, day: 24),
    duration: const TimelineDuration(3, _day),
    counted: true,
    category: _masa,
    style: TimelineSpanStyle.dotted,
    pin: const TimelinePin('sea', TimelineDuration(2, _day)),
    verses: [_ref(_exodus, 15, 22, 27), _ref(_numbers, 33, 8, 9)],
    note:
        '"And they went three days in the wilderness, and found no water. '
        'And when they came to Marah, they could not drink of the waters of '
        'Marah, for they were bitter" (Exodus 15:22-23); "there he made for '
        'them a statute and an ordinance, and there he proved them ... for '
        'I am Yahweh that healeth thee" (Exodus 15:25-26). The three days '
        'from the morrow of the sea, placed, as the sea is, where the rabbis '
        'place it.',
  ),
  StudyTimelineEntry(
    id: 'elim',
    title: 'Elim (great trees): twelve springs, seventy palms',
    shortTitle: 'Elim',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 25),
    end: const TimelineTime(0, month: 2, day: 13),
    category: _masa,
    style: TimelineSpanStyle.hatched,
    verses: [_ref(_exodus, 15, 27), _ref(_numbers, 33, 9)],
    note:
        '"And they came to Elim, where were twelve springs of water, and '
        'threescore and ten palm trees: and they pitched there by the '
        'waters" (Exodus 15:27). Undated: a window, from the morrow of '
        'Marah to two camps before the wilderness of Sin on the fifteenth '
        'of the second month.',
  ),
  StudyTimelineEntry(
    id: 'by-the-sea',
    title: 'ʿAl Yam Suf (by the sea of reeds) again',
    shortTitle: 'By Yam Suf',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 26),
    end: const TimelineTime(0, month: 2, day: 14),
    category: _masa,
    style: TimelineSpanStyle.hatched,
    verses: [_ref(_numbers, 33, 10)],
    note:
        '"And they removed from Elim, and pitched by Yam Suf" (Numbers '
        '33:10), a camp Exodus does not name. Undated: a window, from a day '
        'after Elim\'s soonest to the eve of the wilderness of Sin.',
  ),
  StudyTimelineEntry(
    id: 'sin',
    title: 'Midbar Sin (the wilderness of Sin): the quail',
    shortTitle: 'Wilderness of Sin',
    timelineId: '',
    start: const TimelineTime(0, month: 2, day: 15),
    part: TimelineDayPart.evening,
    camp: true,
    category: _masa,
    verses: [_ref(_exodus, 16, 1, 13), _ref(_numbers, 33, 11)],
    note:
        '"They came to the wilderness of Sin ... on the fifteenth day of the '
        'second month after their going out of the land of Egypt" (Exodus '
        '16:1); "between the evenings ye shall eat flesh, and in the morning '
        'ye shall be filled with bread ... and at evening the quail came '
        'up" (Exodus 16:12-13).',
  ),
  StudyTimelineEntry(
    id: 'manna',
    title: 'Man (the manna): six days gathered',
    shortTitle: 'Manna',
    timelineId: '',
    start: const TimelineTime(0, month: 2, day: 16),
    end: const TimelineTime(0, month: 2, day: 21),
    duration: const TimelineDuration(6, _day),
    counted: true,
    category: _qorban,
    pin: const TimelinePin('sin', TimelineDuration(2, _day)),
    verses: [_ref(_exodus, 16, 13, 26)],
    note:
        '"And in the morning the dew lay round about the camp ... and they '
        'said one to another, Man hu (what is it)?" (Exodus 16:13, 15); '
        '"six days ye shall gather it" (Exodus 16:26). The text does not '
        'say the six days began the morning after the quail; so reckoned.',
  ),
  StudyTimelineEntry(
    id: 'sabbath',
    title: 'Shabbaton (a ceasing): the sabbath first named',
    shortTitle: 'The first sabbath',
    timelineId: '',
    start: const TimelineTime(0, month: 2, day: 22),
    sabbath: true,
    category: _qodesh,
    pin: const TimelinePin('manna', TimelineDuration(7, _day)),
    verses: [_ref(_exodus, 16, 22, 30)],
    note:
        '"Tomorrow is a ceasing (shabbaton), a sabbath of holiness to '
        'Yahweh ... six days ye shall gather it; but on the seventh day, the '
        'sabbath, in it there shall be none" (Exodus 16:23, 26); "so the '
        'people ceased (vayyishbetu) on the seventh day" (Exodus 16:30). '
        'The seventh from the first morning of manna, as reckoned.',
  ),
  StudyTimelineEntry(
    id: 'dophkah',
    title: 'Dofqah',
    shortTitle: 'Dofqah',
    timelineId: '',
    start: const TimelineTime(0, month: 2, day: 23),
    end: const TimelineTime(0, month: 2, day: 27),
    category: _masa,
    style: TimelineSpanStyle.hatched,
    verses: [_ref(_numbers, 33, 12)],
    note:
        '"And they took their journey out of the wilderness of Sin, and '
        'encamped in Dofqah" (Numbers 33:12), a camp Exodus does not name, '
        'going "after their journeys (lemasʿehem)" (Exodus 17:1). Undated: '
        'a window, from the morrow of the first sabbath to three camps '
        'before Sinai.',
  ),
  StudyTimelineEntry(
    id: 'alush',
    title: 'Alush',
    shortTitle: 'Alush',
    timelineId: '',
    start: const TimelineTime(0, month: 2, day: 24),
    end: const TimelineTime(0, month: 2, day: 28),
    category: _masa,
    style: TimelineSpanStyle.hatched,
    verses: [_ref(_numbers, 33, 13)],
    note:
        '"And they departed from Dofqah, and encamped in Alush" (Numbers '
        '33:13), a camp Exodus does not name. Undated: a window, a day '
        'after Dofqah\'s, to two camps before Sinai.',
  ),
  StudyTimelineEntry(
    id: 'amalek',
    title: 'Rephidim: no water, and Amalek',
    shortTitle: 'Rephidim',
    timelineId: '',
    start: const TimelineTime(0, month: 2, day: 25),
    end: const TimelineTime(0, month: 2, day: 29),
    category: _masa,
    style: TimelineSpanStyle.hatched,
    verses: [
      _ref(_exodus, 17, 1, 16),
      _ref(_numbers, 33, 14),
      _ref(_exodus, 19, 2),
    ],
    note:
        '"And they removed from Alush, and encamped at Rephidim, where was '
        'no water for the people to drink" (Numbers 33:14); "and he called '
        'the name of the place Massah and Meribah" (Exodus 17:7); "choose '
        'us out men, and go out, fight with Amalek: tomorrow I will stand '
        'on the top of the hill" (Exodus 17:9); "and his hands were steady '
        'until the going down of the sun" (Exodus 17:12). Undated: a '
        'window, after Dofqah and Alush, to the eve of Sinai on the first '
        'of the third month, "for they were departed from Rephidim" '
        '(Exodus 19:2).',
  ),
  StudyTimelineEntry(
    id: 'sinai',
    title: 'Midbar Sinai (the wilderness of Sinai)',
    shortTitle: 'Sinai',
    timelineId: '',
    start: const TimelineTime(0, month: 3, day: 1),
    camp: true,
    category: _masa,
    verses: [_ref(_exodus, 19, 1, 2), _ref(_numbers, 33, 15)],
    note:
        '"In the third month (bachodesh hashlishi) after the children of '
        'Israel were gone out of the land of Egypt, on this day (bayyom '
        'hazzeh) they came into the wilderness of Sinai" (Exodus 19:1): '
        'chodesh, month, is the new moon, and "this day" read as its first.',
  ),
  StudyTimelineEntry(
    id: 'before',
    title: 'Penei Yahweh (before Yahweh): the day of the assembly',
    shortTitle: 'Penei Yahweh',
    timelineId: '',
    start: const TimelineTime(0, month: 3, day: 3),
    end: const TimelineTime(0, month: 3, day: 3),
    duration: const TimelineDuration(1, _day),
    category: _before,
    style: TimelineSpanStyle.bracket,
    pin: const TimelinePin('sinai', TimelineDuration(3, _day)),
    verses: [
      _ref(_exodus, 19, 10, 17),
      _ref(_deuteronomy, 4, 10),
      _ref(_deuteronomy, 10, 4),
    ],
    note:
        '"Hallow them today and tomorrow ... and be ready for the third day, '
        'for on the third day Yahweh will come down in the sight of all the '
        'people upon mount Sinai" (Exodus 19:10-11); "and Moses brought '
        'forth the people out of the camp to meet God" (Exodus 19:17); "the '
        'day that thou stoodest before Yahweh thy God (lifnei Yahweh) in '
        'Horeb" (Deuteronomy 4:10), "the day of the assembly (yom '
        'haqqahal)" (Deuteronomy 10:4). The text does not say how long '
        'Moses\' going up and down took (Exodus 19:3-9): shown the third day '
        'from the coming, the soonest it allows; the rabbis reckon the sixth '
        'or seventh (Shabbat 86b).',
  ),
  StudyTimelineEntry(
    id: 'words',
    title: 'ʿAseret haddevarim (the ten words)',
    shortTitle: 'The ten words',
    timelineId: '',
    start: const TimelineTime(0, month: 3, day: 3),
    part: TimelineDayPart.daytime,
    category: _torah,
    pin: const TimelinePin('before', TimelineDuration(1, _day)),
    verses: [_ref(_exodus, 19, 16, 19), _ref(_exodus, 20, 1, 17)],
    note:
        '"And it came to pass on the third day, when it was morning, that '
        'there were voices and lightnings ... and the voice of the shofar '
        'exceeding loud" (Exodus 19:16); "and God spake all these words" '
        '(Exodus 20:1).',
  ),
  StudyTimelineEntry(
    id: 'covenant',
    title: 'Dam habberit (the blood of the covenant)',
    shortTitle: 'The covenant',
    timelineId: '',
    start: const TimelineTime(0, month: 3, day: 4),
    part: TimelineDayPart.daytime,
    category: _qorban,
    pin: const TimelinePin('words', TimelineDuration(2, _day)),
    verses: [_ref(_exodus, 24, 3, 11)],
    note:
        '"And Moses wrote all the words of Yahweh, and rose up early in the '
        'morning, and builded an altar under the mount, and twelve pillars" '
        '(Exodus 24:4); "behold the blood of the covenant (dam habberit), '
        'which Yahweh hath cut with you" (Exodus 24:8); and the elders "saw '
        'the God of Israel ... and did eat and drink" (Exodus 24:10-11). '
        'The morning read as the morrow of the words.',
  ),
  StudyTimelineEntry(
    id: 'cloud',
    title: 'Heʿanan (the cloud) covers the mount six days',
    shortTitle: 'The cloud, six days',
    timelineId: '',
    start: const TimelineTime(0, month: 3, day: 5),
    end: const TimelineTime(0, month: 3, day: 10),
    duration: const TimelineDuration(6, _day),
    counted: true,
    category: _torah,
    pin: const TimelinePin('covenant', TimelineDuration(2, _day)),
    verses: [_ref(_exodus, 24, 12, 16)],
    note:
        '"Come up to me into the mount, and be there: and I will give thee '
        'tablets of stone" (Exodus 24:12); "and the glory of Yahweh abode '
        'upon mount Sinai, and the cloud covered it six days: and the '
        'seventh day he called unto Moses out of the midst of the cloud" '
        '(Exodus 24:16). Reckoned from the morrow of the covenant; some of '
        'the rabbis set the six days before the words (Yoma 4a).',
  ),
  StudyTimelineEntry(
    id: 'mount',
    title: 'Bahar (in the mount): forty days and forty nights',
    shortTitle: 'In the mount',
    timelineId: '',
    start: const TimelineTime(0, month: 3, day: 11),
    end: const TimelineTime(0, month: 4, day: 20),
    duration: const TimelineDuration(40, _day),
    counted: true,
    category: _torah,
    pin: const TimelinePin('cloud', TimelineDuration(7, _day)),
    verses: [
      _ref(_exodus, 24, 18),
      _ref(_exodus, 31, 18),
      _ref(_deuteronomy, 9, 9, 11),
    ],
    note:
        '"And Moses went into the midst of the cloud, and gat him up into '
        'the mount: and Moses was in the mount forty days and forty nights" '
        '(Exodus 24:18); "I abode in the mount forty days and forty nights, '
        'I neither did eat bread nor drink water ... and it came to pass at '
        'the end of forty days and forty nights, that Yahweh gave me the '
        'two tablets of stone" (Deuteronomy 9:9, 11). From the seventh day '
        'of the cloud; the rabbis reckon from the seventh of the third '
        'month to the seventeenth of the fourth (Taʿanit 28b).',
  ),
  StudyTimelineEntry(
    id: 'calf',
    title: 'ʿEgel masekhah (a molten calf): "tomorrow is a chag"',
    shortTitle: 'The calf',
    timelineId: '',
    start: const TimelineTime(0, month: 4, day: 20),
    category: _qorban,
    pin: const TimelinePin('mount', TimelineDuration(40, _day)),
    verses: [_ref(_exodus, 32, 1, 6), _ref(_deuteronomy, 9, 12)],
    note:
        '"The people saw that Moses delayed (boshesh) to come down out of '
        'the mount" (Exodus 32:1); "Aaron made proclamation, and said, '
        'Tomorrow is a chag to Yahweh. And they rose up early on the '
        'morrow, and offered burnt offerings" (Exodus 32:5-6); "arise, get '
        'thee down quickly ... they have made them a molten image" '
        '(Deuteronomy 9:12). Shown on the last of the forty, when Moses '
        'came down to it.',
  ),
  StudyTimelineEntry(
    id: 'broken',
    title: 'Hallukhot (the tablets) broken',
    shortTitle: 'Tablets broken',
    timelineId: '',
    start: const TimelineTime(0, month: 4, day: 20),
    category: _torah,
    pin: const TimelinePin('mount', TimelineDuration(40, _day)),
    verses: [_ref(_exodus, 32, 15, 29), _ref(_deuteronomy, 9, 15, 17)],
    note:
        '"As soon as he came nigh unto the camp, that he saw the calf, and '
        'the dancing: and Moses\' anger waxed hot, and he cast the tablets '
        'out of his hands, and brake them beneath the mount" (Exodus '
        '32:19); "and there fell of the people that day about three '
        'thousand men" (Exodus 32:28).',
  ),
  StudyTimelineEntry(
    id: 'fallen',
    title: 'Vaʾetnappal (and I fell down): forty days and forty nights',
    shortTitle: 'Fallen down',
    timelineId: '',
    start: const TimelineTime(0, month: 4, day: 21),
    end: const TimelineTime(0, month: 6, day: 1),
    duration: const TimelineDuration(40, _day),
    counted: true,
    category: _kipper,
    pin: const TimelinePin('broken', TimelineDuration(2, _day)),
    verses: [
      _ref(_exodus, 32, 30, 34),
      _ref(_deuteronomy, 9, 18, 21),
      _ref(_deuteronomy, 9, 25, 29),
    ],
    note:
        '"And it came to pass on the morrow, that Moses said unto the '
        'people ... now I will go up unto Yahweh; peradventure I shall '
        'make a covering (akhapperah) for your sin" (Exodus 32:30); "and I '
        'fell down before Yahweh, as at the first, forty days and forty '
        'nights: I did neither eat bread, nor drink water" (Deuteronomy '
        '9:18). Read as forty of their own, as the rabbis read them (Seder '
        'Olam 6); some read them as the forty with the second tablets.',
  ),
  StudyTimelineEntry(
    id: 'tablets',
    title: 'Luchot shenim (two tablets) hewn: forty days and forty nights',
    shortTitle: 'The second tablets',
    timelineId: '',
    start: const TimelineTime(0, month: 6, day: 2),
    end: const TimelineTime(0, month: 7, day: 12),
    duration: const TimelineDuration(40, _day),
    counted: true,
    category: _torah,
    pin: const TimelinePin('fallen', TimelineDuration(41, _day)),
    verses: [
      _ref(_exodus, 34, 1, 9),
      _ref(_exodus, 34, 27, 35),
      _ref(_deuteronomy, 10, 1, 5),
      _ref(_deuteronomy, 10, 10),
    ],
    note:
        '"Hew thee two tablets of stone like unto the first ... and be '
        'ready in the morning, and come up in the morning unto mount Sinai" '
        '(Exodus 34:1-2); "and he was there with Yahweh forty days and '
        'forty nights; he did neither eat bread, nor drink water" (Exodus '
        '34:28); "I stayed in the mount, according to the first days, forty '
        'days and forty nights" (Deuteronomy 10:10). And he came down, "the '
        'skin of his face shone" (Exodus 34:29). The rabbis end the forty '
        'on Yom haKippurim, the tenth of the seventh month (Seder Olam 6).',
  ),
  StudyTimelineEntry(
    id: 'work',
    title: 'Melekhet hammishkan (the work of the dwelling)',
    shortTitle: 'The work of the mishkan',
    timelineId: '',
    start: const TimelineTime(0, month: 7, day: 13),
    end: const TimelineTime(0, month: 12, day: 29),
    category: _qiddush,
    style: TimelineSpanStyle.dotted,
    pin: const TimelinePin('tablets', TimelineDuration(41, _day)),
    verses: [
      _ref(_exodus, 35, 1, 5),
      _ref(_exodus, 36, 3, 7),
      _ref(_exodus, 39, 32, 43),
    ],
    note:
        '"And Moses gathered all the congregation of the children of '
        'Israel together" (Exodus 35:1); "and they brought yet unto him '
        'free offerings every morning" (Exodus 36:3); "thus was finished '
        'all the work of the mishkan of the tent of meeting" (Exodus '
        '39:32). Undated: from Moses\' coming down to the raising on the '
        'first of the first month of the second year (Exodus 40:2, 17).',
  ),
];

/// The second year, from the raising of the mishkan to the going on from
/// Sinai.
final _secondYearEntries = <StudyTimelineEntry>[
  StudyTimelineEntry(
    id: 'mishkan',
    title: 'Hakamat hammishkan (the raising of the dwelling)',
    shortTitle: 'The mishkan raised',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 1),
    category: _qiddush,
    verses: [_ref(_exodus, 40, 1, 17), _ref(_exodus, 40, 34, 35)],
    note:
        '"On the first day of the first month shalt thou raise up the '
        'mishkan of the tent of meeting ... and thou shalt anoint it" '
        '(Exodus 40:2, 9); "then the cloud covered the tent of meeting, and '
        'the glory of Yahweh filled the mishkan" (Exodus 40:34).',
  ),
  StudyTimelineEntry(
    id: 'milluim',
    title: 'Yemei milluʾim (the days of filling)',
    shortTitle: 'Milluʾim',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 1),
    end: const TimelineTime(0, month: 1, day: 7),
    duration: const TimelineDuration(7, _day),
    counted: true,
    category: _kipper,
    pin: const TimelinePin('mishkan', TimelineDuration(1, _day)),
    verses: [_ref(_leviticus, 8, 33, 35), _ref(_exodus, 29, 35, 37)],
    note:
        '"Ye shall not go out from the door of the tent of meeting seven '
        'days, until the days of your filling (milluʾeikhem) be fulfilled; '
        'for seven days shall he fill your hand" (Leviticus 8:33); "seven '
        'days thou shalt cover (tekhapper) for the altar" (Exodus 29:37). '
        'Reckoned from the raising, the text not dating them.',
  ),
  StudyTimelineEntry(
    id: 'eighth',
    title: 'Yom hashemini (the eighth day): fire from before Yahweh',
    shortTitle: 'The eighth day',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 8),
    category: _qorban,
    pin: const TimelinePin('milluim', TimelineDuration(8, _day)),
    verses: [_ref(_leviticus, 9, 1, 24), _ref(_ezekiel, 43, 26, 27)],
    note:
        '"And it came to pass on the eighth day, that Moses called Aaron and '
        'his sons" (Leviticus 9:1); "and there came forth fire from before '
        'Yahweh (millifnei Yahweh), and consumed upon the altar the burnt '
        'offering ... and all the people saw, and shouted, and fell on '
        'their faces" (Leviticus 9:24).',
  ),
  StudyTimelineEntry(
    id: 'strange-fire',
    title: 'Esh zarah (strange fire): Nadab and Abihu',
    shortTitle: 'Strange fire',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 8),
    category: _qorban,
    pin: const TimelinePin('eighth', TimelineDuration(1, _day)),
    verses: [_ref(_leviticus, 10, 1, 7), _ref(_leviticus, 10, 19)],
    note:
        '"And Nadab and Abihu ... offered strange fire (esh zarah) before '
        'Yahweh, which he commanded them not. And there went out fire from '
        'before Yahweh, and devoured them" (Leviticus 10:1-2); "behold, '
        'this day have they offered their sin offering" (Leviticus 10:19): '
        'the eighth day.',
  ),
  StudyTimelineEntry(
    id: 'princes',
    title: 'Chanukkat hammizbeach (the dedicating of the altar): the princes',
    shortTitle: 'The princes',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 1),
    end: const TimelineTime(0, month: 1, day: 12),
    duration: const TimelineDuration(12, _day),
    counted: true,
    category: _qiddush,
    pin: const TimelinePin('mishkan', TimelineDuration(1, _day)),
    verses: [
      _ref(_numbers, 7, 1, 2),
      _ref(_numbers, 7, 10, 12),
      _ref(_numbers, 7, 84, 89),
    ],
    note:
        '"On the day that Moses had made an end of raising the mishkan, and '
        'had anointed it ... the princes offered for the dedicating of the '
        'altar (chanukkat hammizbeach) ... each prince on his day" (Numbers '
        '7:1, 10-11), twelve days. Reckoned from the raising.',
  ),
  StudyTimelineEntry(
    id: 'pesach',
    title: 'Pesach (the passing over) at Sinai',
    shortTitle: 'Pesach',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 14),
    part: TimelineDayPart.evening,
    category: _qorban,
    verses: [_ref(_numbers, 9, 1, 5)],
    note:
        '"And they kept the pesach in the first month, on the fourteenth day '
        'of the month, between the evenings, in the wilderness of Sinai" '
        '(Numbers 9:5): the one pesach the text tells of in the wilderness.',
  ),
  StudyTimelineEntry(
    id: 'census',
    title: 'Seʾu et rosh (lift up the head): the counting',
    shortTitle: 'The counting',
    timelineId: '',
    start: const TimelineTime(0, month: 2, day: 1),
    category: _masa,
    verses: [_ref(_numbers, 1, 1, 3), _ref(_numbers, 1, 18)],
    note:
        '"On the first of the second month, in the second year after they '
        'were come out of the land of Egypt, saying, Lift up the head of all '
        'the congregation" (Numbers 1:1-2).',
  ),
  StudyTimelineEntry(
    id: 'pesach-sheni',
    title: 'Pesach (the passing over) in the second month',
    shortTitle: 'Pesach, 2nd month',
    timelineId: '',
    start: const TimelineTime(0, month: 2, day: 14),
    part: TimelineDayPart.evening,
    category: _qorban,
    verses: [_ref(_numbers, 9, 6, 14)],
    note:
        '"There were certain men, who were unclean by the soul of a man, '
        'that they could not keep the pesach on that day" (Numbers 9:6); '
        '"if any man be unclean by reason of a soul, or be in a way far off '
        '... in the second month, on the fourteenth day, between the '
        'evenings they shall keep it" (Numbers 9:10-11). Hezekiah kept it '
        'so (2 Chronicles 30:2, 15).',
  ),
  StudyTimelineEntry(
    id: 'onward',
    title: 'Naʿalah heʿanan (the cloud taken up)',
    shortTitle: 'The cloud taken up',
    timelineId: '',
    start: const TimelineTime(0, month: 2, day: 20),
    category: _masa,
    verses: [_ref(_numbers, 10, 11, 13)],
    note:
        '"And it came to pass in the second year, in the second month, on '
        'the twentieth of the month, that the cloud was taken up from over '
        'the mishkan of the testimony; and the children of Israel journeyed '
        'from the wilderness of Sinai" (Numbers 10:11-12).',
  ),
  StudyTimelineEntry(
    id: 'three-days',
    title: 'Derekh sheloshet yamim (three days\' journey)',
    shortTitle: 'Three days\' journey',
    timelineId: '',
    start: const TimelineTime(0, month: 2, day: 20),
    end: const TimelineTime(0, month: 2, day: 22),
    duration: const TimelineDuration(3, _day),
    counted: true,
    category: _masa,
    pin: const TimelinePin('onward', TimelineDuration(1, _day)),
    verses: [_ref(_numbers, 10, 33, 36)],
    note:
        '"And they departed from the mount of Yahweh three days\' journey: '
        'and the ark of the covenant of Yahweh went before them in the three '
        'days\' journey, to search out a resting place for them" (Numbers '
        '10:33).',
  ),
  StudyTimelineEntry(
    id: 'kibroth',
    title: 'Qivrot hattaʾavah (the graves of the craving)',
    shortTitle: 'Qivrot hattaʾavah',
    timelineId: '',
    start: const TimelineTime(0, month: 2, day: 22),
    camp: true,
    category: _masa,
    pin: const TimelinePin('three-days', TimelineDuration(3, _day)),
    verses: [
      _ref(_numbers, 33, 16),
      _ref(_numbers, 11, 3),
      _ref(_numbers, 11, 34),
    ],
    note:
        '"And they removed from the wilderness of Sinai, and pitched at '
        'Qivrot hattaʾavah" (Numbers 33:16), the resting place at the end '
        'of the three days; "because there they buried the people that '
        'craved" (Numbers 11:34). Numbers 11:3 names the burning there '
        'Taberah, a name the stations do not give.',
  ),
  StudyTimelineEntry(
    id: 'quail',
    title: 'Qivrot hattaʾavah (the graves of the craving): a month of flesh',
    shortTitle: 'A month of flesh',
    timelineId: '',
    start: const TimelineTime(0, month: 2, day: 23),
    end: const TimelineTime(0, month: 3, day: 23),
    duration: const TimelineDuration(30, _day),
    counted: true,
    category: _masa,
    pin: const TimelinePin('three-days', TimelineDuration(4, _day)),
    verses: [
      _ref(_numbers, 11, 1, 3),
      _ref(_numbers, 11, 18, 23),
      _ref(_numbers, 11, 31, 35),
    ],
    note:
        '"Ye shall not eat one day, nor two days ... but a month of days '
        '(chodesh yamim), until it come out at your nostrils" (Numbers '
        '11:19-20); "and the people stood up all that day, and all that '
        'night, and all the next day, and they gathered the quails" '
        '(Numbers 11:32). After the burning at Taberah (Numbers 11:1-3), '
        'undated; reckoned from the morrow of the three days, as the rabbis '
        'reckon it (Taʿanit 29a).',
  ),
  StudyTimelineEntry(
    id: 'hazeroth',
    title: 'Chatserot (enclosures)',
    shortTitle: 'Chatserot',
    timelineId: '',
    start: const TimelineTime(0, month: 3, day: 24),
    camp: true,
    category: _masa,
    pin: const TimelinePin('quail', TimelineDuration(31, _day)),
    verses: [_ref(_numbers, 11, 35), _ref(_numbers, 33, 17)],
    note:
        '"The people journeyed from Qivrot hattaʾavah unto Chatserot; and '
        'abode at Chatserot" (Numbers 11:35). On the morrow of the month '
        'of flesh, the soonest the text allows.',
  ),
  StudyTimelineEntry(
    id: 'miriam',
    title: 'Miriam shut out seven days',
    shortTitle: 'Miriam shut out',
    timelineId: '',
    start: const TimelineTime(0, month: 3, day: 24),
    end: const TimelineTime(0, month: 3, day: 30),
    duration: const TimelineDuration(7, _day),
    counted: true,
    category: _kipper,
    pin: const TimelinePin('quail', TimelineDuration(31, _day)),
    verses: [_ref(_numbers, 11, 35), _ref(_numbers, 12, 1, 16)],
    note:
        '"Let her be shut out from the camp seven days, and after that let '
        'her be received in again. And Miriam was shut out from the camp '
        'seven days: and the people journeyed not till Miriam was brought '
        'in again" (Numbers 12:14-15), at Hazeroth.',
  ),
  StudyTimelineEntry(
    id: 'rithmah',
    title: 'Ritmah (broom), in the wilderness of Paran',
    shortTitle: 'Ritmah',
    timelineId: '',
    start: const TimelineTime(0, month: 4, day: 1),
    camp: true,
    category: _masa,
    pin: const TimelinePin('miriam', TimelineDuration(8, _day)),
    verses: [
      _ref(_numbers, 12, 16),
      _ref(_numbers, 33, 18),
      _ref(_numbers, 13, 26),
    ],
    note:
        '"And they departed from Chatserot, and pitched in Ritmah" '
        '(Numbers 33:18); "afterward the people removed from Chatserot, and '
        'pitched in the wilderness of Paran" (Numbers 12:16), whence the '
        'spies went and returned "unto the wilderness of Paran, to Kadesh" '
        '(Numbers 13:26). Read, as the rabbis read it, as the camp at '
        'Kadesh (Rashi on Numbers 33:18). On the morrow of Miriam\'s seven '
        'days, the soonest the text allows. The stations after it, to '
        'Ezion-geber (Numbers 33:19-35), are undated, in the thirty-eight '
        'years.',
  ),
  StudyTimelineEntry(
    id: 'spies',
    title: 'Latur et haʾarets (to search the land): forty days',
    shortTitle: 'The spies',
    timelineId: '',
    start: const TimelineTime(0, month: 4, day: 1),
    end: const TimelineTime(0, month: 5, day: 11),
    duration: const TimelineDuration(40, _day),
    counted: true,
    category: _masa,
    pin: const TimelinePin('miriam', TimelineDuration(8, _day)),
    verses: [
      _ref(_numbers, 12, 16),
      _ref(_numbers, 13, 1, 3),
      _ref(_numbers, 13, 17, 26),
      _ref(_deuteronomy, 1, 2),
    ],
    note:
        '"Afterward the people removed from Hazeroth, and pitched in the '
        'wilderness of Paran" (Numbers 12:16); "now the days were the days '
        'of the first-ripe grapes" (Numbers 13:20); "and they returned from '
        'searching the land at the end of forty days" (Numbers 13:25), to '
        'Kadesh. In the second year: "the days in which we came from '
        'Kadesh-barnea, until we were come over the brook Zered, were '
        'thirty and eight years" (Deuteronomy 2:14).',
  ),
  StudyTimelineEntry(
    id: 'weeping',
    title: 'Vayyivku haʿam (and the people wept) that night',
    shortTitle: 'The weeping',
    timelineId: '',
    start: const TimelineTime(0, month: 5, day: 12),
    part: TimelineDayPart.night,
    category: _masa,
    pin: const TimelinePin('spies', TimelineDuration(41, _day)),
    verses: [
      _ref(_numbers, 14, 1, 4),
      _ref(_numbers, 14, 26, 35),
      _ref(_deuteronomy, 2, 14),
    ],
    note:
        '"And all the congregation lifted up their voice, and cried; and '
        'the people wept that night" (Numbers 14:1); "after the number of '
        'the days in which ye searched the land, forty days, each day for '
        'a year, shall ye bear your iniquities, forty years" (Numbers '
        '14:34). The rabbis set the weeping on the ninth of the fifth month '
        '(Taʿanit 29a).',
  ),
  StudyTimelineEntry(
    id: 'hormah',
    title: 'ʿAd hachormah (unto Hormah): going up unbidden',
    shortTitle: 'Unto Hormah',
    timelineId: '',
    start: const TimelineTime(0, month: 5, day: 12),
    part: TimelineDayPart.daytime,
    category: _masa,
    pin: const TimelinePin('weeping', TimelineDuration(1, _day)),
    verses: [_ref(_numbers, 14, 39, 45), _ref(_deuteronomy, 1, 41, 46)],
    note:
        '"And they rose up early in the morning, and gat them up into the '
        'top of the mountain ... then the Amalekites came down, and the '
        'Canaanites ... and smote them, and discomfited them, even unto '
        'Hormah (ʿad hachormah)" (Numbers 14:40, 45); "so ye abode in '
        'Kadesh many days" (Deuteronomy 1:46). The morning after the night '
        'of weeping, the same day as the day runs from sunset.',
  ),
];

/// The fortieth year, from Kadesh to the plains of Moab, by the stations
/// of Numbers 33:36-49.
final _fortiethYearEntries = <StudyTimelineEntry>[
  StudyTimelineEntry(
    id: 'kadesh',
    title: 'Midbar Tsin (the wilderness of Zin), which is Kadesh',
    shortTitle: 'Kadesh',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 1),
    end: const TimelineTime(0, month: 1, day: 30),
    category: _masa,
    style: TimelineSpanStyle.hatched,
    verses: [_ref(_numbers, 20, 1), _ref(_numbers, 33, 36)],
    note:
        '"Then came the children of Israel, the whole congregation, into '
        'the wilderness of Zin in the first month: and the people abode in '
        'Kadesh; and Miriam died there, and was buried there" (Numbers '
        '20:1); "they removed from Ezion-geber, and pitched in the '
        'wilderness of Zin, which is Kadesh" (Numbers 33:36). The text '
        'gives the month and not the day, nor the year, which is read as '
        'the fortieth from Aaron\'s death after it (Numbers 33:38): a '
        'window, the first month. The rabbis set Miriam\'s death on the '
        'tenth (Shulchan Arukh, Orach Chayyim 580:2).',
  ),
  StudyTimelineEntry(
    id: 'hor',
    title: 'Hor hahar (Hor the mountain)',
    shortTitle: 'Hor hahar',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 2),
    end: const TimelineTime(0, month: 4, day: 29),
    category: _masa,
    style: TimelineSpanStyle.hatched,
    verses: [_ref(_numbers, 20, 14, 22), _ref(_numbers, 33, 37)],
    note:
        '"And they removed from Kadesh, and pitched in Hor hahar, in the '
        'edge of the land of Edom" (Numbers 33:37), after the water of '
        'Meribah and Edom\'s refusal (Numbers 20:2-21). Undated: a window, '
        'from a day after Kadesh\'s soonest to the eve of Aaron\'s death.',
  ),
  StudyTimelineEntry(
    id: 'aaron',
    title: 'Aaron dies in Hor hahar',
    shortTitle: 'Aaron dies',
    timelineId: '',
    start: const TimelineTime(0, month: 5, day: 1),
    category: _evel,
    verses: [_ref(_numbers, 33, 38, 39), _ref(_numbers, 20, 23, 28)],
    note:
        '"And Aaron the priest went up into Hor hahar at the commandment of '
        'Yahweh, and died there, in the fortieth year after the children of '
        'Israel were come out of the land of Egypt, in the fifth month, on '
        'the first of the month. And Aaron was a hundred and twenty and '
        'three years old" (Numbers 33:38-39); "and Moses stripped Aaron of '
        'his garments, and put them upon Eleazar his son" (Numbers 20:28).',
  ),
  StudyTimelineEntry(
    id: 'aaron-mourned',
    title: 'Vayyivku et Aharon (and they wept for Aaron): thirty days',
    shortTitle: 'Aaron mourned',
    timelineId: '',
    start: const TimelineTime(0, month: 5, day: 2),
    end: const TimelineTime(0, month: 6, day: 1),
    duration: const TimelineDuration(30, _day),
    counted: true,
    category: _evel,
    pin: const TimelinePin('aaron', TimelineDuration(2, _day)),
    verses: [_ref(_numbers, 20, 29)],
    note:
        '"And when all the congregation saw that Aaron was dead, they wept '
        'for Aaron thirty days, even all the house of Israel" (Numbers '
        '20:29). Reckoned from the morrow of his death.',
  ),
  ..._fortiethYearStations,
  StudyTimelineEntry(
    id: 'words',
    title: 'Elleh haddevarim (these are the words)',
    shortTitle: 'These are the words',
    timelineId: '',
    start: const TimelineTime(0, month: 11, day: 1),
    category: _torah,
    verses: [_ref(_deuteronomy, 1, 1, 5)],
    note:
        '"And it came to pass in the fortieth year, in the eleventh month, '
        'on the first of the month, that Moses spake unto the children of '
        'Israel, according unto all that Yahweh had given him in commandment '
        'unto them ... beyond the Jordan, in the land of Moab" (Deuteronomy '
        '1:3, 5).',
  ),
  StudyTimelineEntry(
    id: 'moses',
    title: 'Moses dies in the land of Moab',
    shortTitle: 'Moses dies',
    timelineId: '',
    start: const TimelineTime(0, month: 12, day: 7),
    end: const TimelineTime(0, month: 12, day: 7),
    duration: const TimelineDuration(1, _day),
    category: _evel,
    style: TimelineSpanStyle.dotted,
    verses: [
      _ref(_deuteronomy, 34, 1, 8),
      _ref(_joshua, 1, 11),
      _ref(_joshua, 4, 19),
    ],
    note:
        '"So Moses the servant of Yahweh died there in the land of Moab, '
        'according to the word of Yahweh" (Deuteronomy 34:5); "and the '
        'children of Israel wept for Moses in the plains of Moab thirty '
        'days" (Deuteronomy 34:8). The text gives no day: placed, dotted, '
        'where the rabbis place it, on the seventh of the twelfth month '
        '(Kiddushin 38a), so that the thirty days and the three of Joshua '
        '1:11 end at the crossing, "on the tenth of the first month" '
        '(Joshua 4:19).',
  ),
];

/// The stations from Hor hahar to the plains of Moab, Numbers 33:41-49,
/// each a window: from a day after the last's soonest, the first on the
/// morrow of the mourning for Aaron, to the latest that leaves a day for
/// each after it before the words on the first of the eleventh month.
final _fortiethYearStations = [
  for (final (i, s) in const [
    (
      id: 'zalmonah',
      title: 'Tsalmonah',
      verse: 41,
      note:
          '"And they departed from Hor hahar, and pitched in Tsalmonah" '
          '(Numbers 33:41), going "by the way of Yam Suf, to compass the '
          'land of Edom", where the serpents bit and the serpent of '
          'bronze was set up (Numbers 21:4-9).',
    ),
    (
      id: 'punon',
      title: 'Punon',
      verse: 42,
      note:
          '"And they departed from Tsalmonah, and pitched in Punon" '
          '(Numbers 33:42).',
    ),
    (
      id: 'oboth',
      title: 'Ovot (water-skins)',
      verse: 43,
      note:
          '"And they departed from Punon, and pitched in Ovot" (Numbers '
          '33:43; 21:10).',
    ),
    (
      id: 'iye-abarim',
      title: 'ʿIyyei haʿavarim (the ruins of the crossings)',
      verse: 44,
      note:
          '"And they departed from Ovot, and pitched in ʿIyyei '
          'haʿavarim, in the border of Moab" (Numbers 33:44); thence by '
          'the brook Zered and over the Arnon (Numbers 21:11-13), "the '
          'days in which we came from Kadesh-barnea, until we were come '
          'over the brook Zered, were thirty and eight years" '
          '(Deuteronomy 2:14).',
    ),
    (
      id: 'dibon-gad',
      title: 'Divon Gad',
      verse: 45,
      note:
          '"And they departed from ʿIyyim, and pitched in Divon Gad" '
          '(Numbers 33:45). Numbers 21:16-20 names on the way Beer, '
          'Mattanah, Nachaliel and Bamot, as the stations do not.',
    ),
    (
      id: 'almon-diblathaim',
      title: 'ʿAlmon Divlatayemah',
      verse: 46,
      note:
          '"And they removed from Divon Gad, and encamped in ʿAlmon '
          'Divlatayemah" (Numbers 33:46).',
    ),
    (
      id: 'abarim',
      title: 'Harei haʿavarim (the mountains of the crossings), before Nebo',
      verse: 47,
      note:
          '"And they removed from ʿAlmon Divlatayemah, and pitched in '
          'the mountains of Abarim, before Nebo" (Numbers 33:47); and '
          'Sihon and Og were smitten (Numbers 21:21-35).',
    ),
    (
      id: 'plains',
      title: 'ʿArvot Moʾav (the plains of Moab)',
      verse: 48,
      note:
          '"And they departed from the mountains of Abarim, and pitched '
          'in the plains of Moab by Jordan near Jericho ... from '
          'Beth-jeshimoth unto Abel-shittim" (Numbers 33:48-49), where '
          'Balaam blessed them and the rest of Numbers was spoken.',
    ),
  ].indexed)
    StudyTimelineEntry(
      id: s.id,
      title: s.title,
      shortTitle: s.title.split(' (').first,
      timelineId: '',
      start: TimelineTime(0, month: 6, day: 2 + i),
      end: TimelineTime(0, month: 10, day: 22 + i),
      category: _masa,
      style: TimelineSpanStyle.hatched,
      verses: [_ref(_numbers, 33, s.verse, s.verse == 48 ? 49 : null)],
      note:
          '${s.note} Undated: a window, between the mourning for Aaron '
          'and the words of the eleventh month, a day for each camp '
          'either side.',
    ),
];

/// Solomon's dedication of the house, in the seventh month.
final _solomonEntries = <StudyTimelineEntry>[
  StudyTimelineEntry(
    id: 'glory',
    title: 'Hakkavod (the glory) fills the house',
    shortTitle: 'The glory',
    timelineId: '',
    start: const TimelineTime(0, month: 7),
    category: _qiddush,
    verses: [
      _ref(_kings1, 8, 1, 11),
      _ref(_chronicles2, 5, 2, 14),
      _ref(_chronicles2, 7, 1, 3),
    ],
    note:
        'The text gives the month, not the day: "at the chag, in the month '
        'Ethanim" (1 Kings 8:2). The ark brought up, "the cloud filled the '
        'house of Yahweh, so that the priests could not stand to minister '
        'because of the cloud" (1 Kings 8:10-11); and when Solomon had made '
        'an end of praying, "the fire came down from heaven, and consumed '
        'the burnt offering" (2 Chronicles 7:1), as on the eighth day of '
        'the filling (Leviticus 9:24).',
  ),
  StudyTimelineEntry(
    id: 'before',
    title: 'Penei Yahweh (before Yahweh): fourteen days',
    shortTitle: 'Penei Yahweh',
    timelineId: '',
    start: const TimelineTime(0, month: 7, day: 8),
    end: const TimelineTime(0, month: 7, day: 22),
    duration: const TimelineDuration(15, _day),
    category: _before,
    lead: _upSolomon,
    trail: _homeSolomon,
    style: TimelineSpanStyle.bracket,
    verses: [_ref(_kings1, 8, 65, 66), _ref(_chronicles2, 7, 8, 10)],
    note:
        '"And at that time Solomon kept the chag, and all Israel with him, '
        'a great congregation, from the entering in of Hamath to the brook '
        'of Egypt, before Yahweh our God (lifnei Yahweh eloheinu), seven '
        'days and seven days, fourteen days" (1 Kings 8:65), and the eighth '
        'after.',
  ),
  StudyTimelineEntry(
    id: 'dedication',
    title: 'Chanukkat hammizbeach (the dedicating of the altar)',
    shortTitle: 'Chanukkat hammizbeach',
    timelineId: '',
    start: const TimelineTime(0, month: 7, day: 8),
    end: const TimelineTime(0, month: 7, day: 14),
    duration: const TimelineDuration(7, _day),
    category: _qiddush,
    pin: const TimelinePin('before', TimelineDuration(1, _day)),
    verses: [_ref(_chronicles2, 7, 4, 9), _ref(_kings1, 8, 62, 64)],
    note:
        '"For they kept the dedicating of the altar seven days, and the chag '
        'seven days" (2 Chronicles 7:9): counted back from the twenty-third, '
        'the eighth to the fourteenth. "Solomon offered a sacrifice of '
        'peace offerings ... two and twenty thousand oxen, and a hundred '
        'and twenty thousand sheep" (1 Kings 8:63). The tenth, Yom '
        'haKippurim, falls within them; the text does not speak of it.',
  ),
  StudyTimelineEntry(
    id: 'chag',
    title: 'Hechag (the chag) seven days',
    shortTitle: 'Hechag',
    timelineId: '',
    start: const TimelineTime(0, month: 7, day: 15),
    end: const TimelineTime(0, month: 7, day: 21),
    duration: const TimelineDuration(7, _day),
    category: _chag,
    pin: const TimelinePin('before', TimelineDuration(8, _day)),
    verses: [_ref(_chronicles2, 7, 8, 9), _ref(_kings1, 8, 65)],
    note:
        '"Also at the same time Solomon kept the chag seven days, and all '
        'Israel with him, a very great congregation" (2 Chronicles 7:8).',
  ),
  StudyTimelineEntry(
    id: 'atzeret',
    title: 'ʿAtzeret (a restraint): the eighth day',
    shortTitle: 'ʿAtzeret',
    timelineId: '',
    start: const TimelineTime(0, month: 7, day: 22),
    category: _qodesh,
    pin: const TimelinePin('before', TimelineDuration(15, _day)),
    verses: [_ref(_chronicles2, 7, 9)],
    note:
        '"And on the eighth day they made an ʿatzeret" (2 Chronicles 7:9). '
        '"On the eighth day he sent the people away" (1 Kings 8:66): the '
        'eighth of the chag, the people going on the morrow.',
  ),
];

final _upSolomon = _up(
  '"From the entering in of Hamath to the brook of Egypt" (1 Kings 8:65): '
  'the land at its widest, "before Yahweh our God".',
  [_ref(_kings1, 8, 65)],
);

final _homeSolomon = _home(
  '"And on the twenty-third day of the seventh month he sent the people '
  'away to their tents, glad and merry in heart" (2 Chronicles 7:10).',
  [_ref(_kings1, 8, 66), _ref(_chronicles2, 7, 10)],
);

/// The Messiah's feasts: John's Sukkot and Dedication, the pesach at which
/// he was lifted up, the resurrection on the morrow of the sabbath, the forty
/// days, and the fiftieth.
final _messiahEntries = <StudyTimelineEntry>[
  StudyTimelineEntry(
    id: 'bethany',
    title: 'Bethany, six days before the pascha',
    shortTitle: 'Bethany',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 8),
    category: _messiah,
    verses: [_ref(_john, 12, 1, 8)],
    note:
        '"Then Jesus six days before the pascha came to Bethany" (John '
        '12:1), counted back from the fourteenth; "she hath kept this '
        'against the day of my burying" (John 12:7).',
  ),
  StudyTimelineEntry(
    id: 'entry',
    title: 'Hoshaʿna (save now): the coming into Jerusalem',
    shortTitle: 'Hoshaʿna',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 9),
    category: _messiah,
    pin: const TimelinePin('bethany', TimelineDuration(2, _day)),
    verses: [
      _ref(_john, 12, 12, 15),
      _ref(_exodus, 12, 3),
      _ref(_psalms, 118, 25, 27),
    ],
    note:
        '"On the morrow (tē epaurion) much people that were come to the '
        'feast ... took branches of palm trees, and went forth to meet him, '
        'and cried, Hosanna" (John 12:12-13), from "save now (hoshiʿah na) '
        '... bind the chag with cords" (Psalm 118:25, 27). The lamb was '
        'taken on the tenth (Exodus 12:3): by John\'s count the ninth, or '
        'the tenth if the six days are counted to the fifteenth.',
  ),
  StudyTimelineEntry(
    id: 'supper',
    title: 'The supper, in the night he was handed over',
    shortTitle: 'The supper',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 14),
    part: TimelineDayPart.night,
    category: _messiah,
    verses: [
      _ref(_john, 13, 1, 2),
      _ref(_luke, 22, 15, 20),
      _ref(_corinthians, 11, 23, 26),
    ],
    note:
        '"Now before the feast of the pascha ... and supper being ended" '
        '(John 13:1-2); "with desire I have desired to eat this pascha with '
        'you before I suffer" (Luke 22:15); "the Lord Jesus, in the night in '
        'which he was handed over, took bread" (1 Corinthians 11:23). The '
        'night that begins the fourteenth, the day running from sunset.',
  ),
  StudyTimelineEntry(
    id: 'stake',
    title: 'To pascha hēmōn (our pascha) sacrificed',
    shortTitle: 'Our pascha',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 14),
    part: TimelineDayPart.evening,
    category: _qorban,
    verses: [
      _ref(_john, 19, 14, 16),
      _ref(_john, 19, 31, 36),
      _ref(_corinthians, 5, 7, 8),
      _ref(_exodus, 12, 46),
    ],
    note:
        '"And it was the preparation of the pascha, and about the sixth '
        'hour" (John 19:14); "and at the ninth hour Jesus cried with a loud '
        'voice" (Mark 15:34), between the evenings, when the pesach was '
        'killed (Exodus 12:6). "These things were done, that the scripture '
        'should be fulfilled, A bone of him shall not be broken" (John '
        '19:36; Exodus 12:46). "Christ our pascha was sacrificed for us" (1 '
        'Corinthians 5:7).',
  ),
  StudyTimelineEntry(
    id: 'tomb',
    title: 'The burial, before the high day',
    shortTitle: 'The burial',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 14),
    part: TimelineDayPart.evening,
    category: _messiah,
    pin: const TimelinePin('stake', TimelineDuration(1, _day)),
    verses: [
      _ref(_john, 19, 31),
      _ref(_john, 19, 38, 42),
      _ref(_mark, 15, 42, 46),
    ],
    note:
        '"That the bodies should not remain upon the stake (stauros) on the '
        'sabbath, '
        'for that sabbath day was a high day (megalē)" (John 19:31): the '
        'fifteenth, the first day of matzot, a calling of holiness '
        '(Leviticus 23:7). "There laid they Jesus therefore because of the '
        'preparation" (John 19:42).',
  ),
  StudyTimelineEntry(
    id: 'matzot',
    title: 'The days of the unleavened',
    shortTitle: 'Matzot',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 15),
    end: const TimelineTime(0, month: 1, day: 21),
    duration: const TimelineDuration(7, _day),
    category: _chag,
    verses: [_ref(_luke, 22, 1), _ref(_corinthians, 5, 8)],
    note:
        '"The feast of the unleavened drew nigh, which is called the '
        'pascha" (Luke 22:1); "let us keep the feast, not with old leaven ... '
        'but with the unleavened of sincerity and truth" (1 Corinthians '
        '5:8).',
  ),
  StudyTimelineEntry(
    id: 'raised',
    title: 'Aparchē (a first portion): raised',
    shortTitle: 'Raised',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 16),
    category: _messiah,
    pin: const TimelinePin('matzot', TimelineDuration(1, _day), weekday: 1),
    verses: [
      _ref(_mark, 16, 1, 6),
      _ref(_john, 20, 1, 17),
      _ref(_corinthians, 15, 20, 23),
      _ref(_leviticus, 23, 10, 11),
    ],
    note:
        '"Very early on the first of the sabbaths (mia tōn sabbatōn) they '
        'came to the tomb" (Mark 16:2); "he is risen, he is not here" (Mark '
        '16:6); "touch me not, for I am not yet ascended to my Father" (John '
        '20:17). The day of the ʿomer, the sheaf of the beginning waved '
        '"on the morrow of the sabbath" (Leviticus 23:11): "Christ the first '
        'portion (aparchē), afterward they that are Christ\'s" (1 '
        'Corinthians 15:23).',
  ),
  StudyTimelineEntry(
    id: 'forty',
    title: 'Tessarakonta hēmerai (forty days) appearing',
    shortTitle: 'Forty days',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 16),
    end: const TimelineTime(0, month: 2, day: 25),
    duration: const TimelineDuration(40, _day),
    counted: true,
    category: _messiah,
    pin: const TimelinePin('raised', TimelineDuration(1, _day)),
    verses: [_ref(_acts, 1, 3), _ref(_corinthians, 15, 5, 8)],
    note:
        '"To whom also he shewed himself alive after his suffering by many '
        'proofs, being seen of them through forty days, and speaking of the '
        'things of the kingdom of God" (Acts 1:3).',
  ),
  StudyTimelineEntry(
    id: 'ascended',
    title: 'Analēmphthē (taken up)',
    shortTitle: 'Taken up',
    timelineId: '',
    start: const TimelineTime(0, month: 2, day: 25),
    category: _messiah,
    pin: const TimelinePin('raised', TimelineDuration(40, _day)),
    verses: [_ref(_acts, 1, 4, 12), _ref(_luke, 24, 49, 53)],
    note:
        '"While they beheld, he was taken up; and a cloud received him out '
        'of their sight" (Acts 1:9), the fortieth day as Acts 1:3 is read. '
        '"Tarry ye in the city of Jerusalem, until ye be clothed with power '
        'from on high" (Luke 24:49).',
  ),
  StudyTimelineEntry(
    id: 'count',
    title: 'Sheva shabbatot temimot (seven complete sabbaths)',
    shortTitle: 'Sheva shabbatot',
    timelineId: '',
    start: const TimelineTime(0, month: 1, day: 16),
    end: const TimelineTime(0, month: 3, day: 6),
    duration: const TimelineDuration(50, _day),
    counted: true,
    style: TimelineSpanStyle.arrow,
    pin: const TimelinePin('raised', TimelineDuration(1, _day)),
    verses: [_ref(_leviticus, 23, 15, 16)],
    note:
        'Counted from the day of the ʿomer, the day he was raised '
        '(Leviticus 23:15-16).',
  ),
  StudyTimelineEntry(
    id: 'pentecost',
    title: 'Hē hēmera tēs pentēkostēs (the day of the fiftieth)',
    shortTitle: 'The fiftieth',
    timelineId: '',
    start: const TimelineTime(0, month: 3, day: 6),
    category: _chag,
    pin: const TimelinePin('raised', TimelineDuration(50, _day)),
    verses: [
      _ref(_acts, 2, 1, 13),
      _ref(_acts, 2, 41),
      _ref(_exodus, 32, 28),
      _ref(_jeremiah, 31, 33),
    ],
    links: [_yovelLink('messiah-common', _commonTitle)],
    note:
        '"And in the day of the fiftieth (pentēkostē) being fulfilled, they '
        'were all with one accord in one place ... and they were all filled '
        'with the Holy Spirit" (Acts 2:1, 4); "there were dwelling at '
        'Jerusalem Jews, devout men, out of every nation under heaven" (Acts '
        '2:5), come up for Shavuot. "About three thousand souls" were added '
        '(Acts 2:41), as at Sinai "there fell of the people that day about '
        'three thousand men" (Exodus 32:28): "I will put my law in their '
        'inward parts, and write it in their hearts" (Jeremiah 31:33).',
  ),
  StudyTimelineEntry(
    id: 'sukkot',
    title: 'Skēnopēgia (the pitching of booths)',
    shortTitle: 'Sukkot in John',
    timelineId: '',
    start: const TimelineTime(0, month: 7, day: 15),
    end: const TimelineTime(0, month: 7, day: 22),
    duration: const TimelineDuration(8, _day),
    category: _chag,
    verses: [_ref(_john, 7, 2, 14)],
    note:
        '"Now the feast of the Jews, the pitching of booths (skēnopēgia), '
        'was at hand" (John 7:2); "now about the middle of the feast Jesus '
        'went up into the temple, and taught" (John 7:14). The autumn '
        'before the pascha at which he was lifted up.',
  ),
  StudyTimelineEntry(
    id: 'great-day',
    title: 'The last day, the great day of the feast',
    shortTitle: 'The great day',
    timelineId: '',
    start: const TimelineTime(0, month: 7, day: 22),
    category: _messiah,
    pin: const TimelinePin('sukkot', TimelineDuration(8, _day)),
    verses: [_ref(_john, 7, 37, 39), _ref(_isaiah, 12, 3)],
    note:
        '"In the last day, that great day of the feast, Jesus stood and '
        'cried, saying, If any man thirst, let him come unto me, and drink" '
        '(John 7:37); "with joy shall ye draw water out of the wells of '
        'salvation" (Isaiah 12:3). Shown on the eighth, the ʿatzeret, a '
        'calling of holiness (Leviticus 23:36); some read the seventh.',
  ),
  StudyTimelineEntry(
    id: 'dedication',
    title: 'Ta enkainia (the dedication)',
    shortTitle: 'Dedication',
    timelineId: '',
    start: const TimelineTime(0, month: 9, day: 25),
    category: _qiddush,
    verses: [_ref(_john, 10, 22, 30)],
    note:
        '"And it was at Jerusalem the dedication (ta enkainia), and it was '
        'winter; and Jesus walked in the temple in Solomon\'s porch" (John '
        '10:22-23): the altar dedicated again on the twenty-fifth of the '
        'ninth month (1 Maccabees 4:52-59), not of the moʿadim of the '
        'Torah; the day from Maccabees.',
  ),
];

const _joshua = 5;
const _year = TimelineDurationUnit.years;

/// A link from an entry of the moʿadim to the yovel's [entryId], or from
/// one of the yovel's to another of its own.
TimelineLink _yovelLink(String entryId, String title) =>
    TimelineLink(standardLinkTimelineId('yovel'), entryId, title: title);

/// A link from an entry of the yovel to the moʿadim's [entryId].
TimelineLink _moadimLink(String entryId, String title) =>
    TimelineLink(standardLinkTimelineId('moadim'), entryId, title: title);

const _yovelTitle = 'Shnat haYovel (the year of the yovel)';
const _shofarTitle = 'Shofar teruʿah (the horn of the shout)';
const _commonTitle = 'Hapanta koina (all things common)';

const _land = 'Shabbat haʾarets (a sabbath of the land)';
const _berakhah = 'Berakhah (a blessing)';
const _deror = 'Deror (liberty)';
const _navi = 'Navi (a prophet)';

/// The yovel, Leviticus 25: seven sabbaths of years counted from the
/// coming into the land, and the fiftieth hallowed; counted as the fifty
/// days to Shavuot are, in years. Each year a year of the land; names
/// glossed literally, and verses rendered literally.
final _yovel = StandardTimeline(
  id: 'yovel',
  description:
      'Leviticus 25: seven sabbaths of years from the coming into the land, '
      'the shofar on Yom haKippurim and the fiftieth year hallowed, counted '
      'as the fifty days to Shavuot; with the yovel in the prophets and in '
      'the Messiah, each a reading to show alone or side by side.',
  template: const StudyTimeline(
    id: '',
    title: 'HaYovel (the jubilee): seven sabbaths of years',
    scale: TimelineScale.years,
    extent: TimelineExtent.hayovel,
    unit: 'Year',
    monthNaming: TimelineMonthNaming.numbered,
    categoryColors: {
      _land: 0,
      _qiddush: 1,
      _berakhah: 2,
      _deror: 3,
      _kipper: 4,
      _messiah: 5,
      _torah: 6,
      _navi: 7,
    },
    note:
        '"Thou shalt count for thee seven sabbaths of years, seven years '
        'seven times; and the days of the seven sabbaths of years shall be '
        'to thee nine and forty years ... and ye shall hallow the year of '
        'the fiftieth year" (Leviticus 25:8, 10): the count of the fifty '
        'days to Shavuot (Leviticus 23:15-16) made in years, each counted '
        'from the coming into the land (Leviticus 23:10; 25:2). Years are '
        'counted from the first in the land, each a year of the land, from '
        'ingathering to ingathering: the chag of the ingathering is "in the '
        'going out of the year" (Exodus 23:16), "at the turn of the year" '
        '(Exodus 34:22), and the fiftieth is hallowed by the shofar on the '
        'tenth of the seventh month (Leviticus 25:9-10). The fiftieth day is '
        '"the morrow of the seventh sabbath" (Leviticus 23:16), the first '
        'of a new week; whether the fiftieth year is likewise the first of '
        'the next forty-nine the text does not say, and both it and the '
        'forty-ninth are rested (Leviticus 25:4, 11). Names are glossed, '
        'and verses rendered, literally.',
  ),
  variants: [for (final r in _yovelReadings) r.variant],
  entries: [
    ..._yovelFrame,
    for (final r in _yovelReadings) ..._read(r.variant.id, r.entries),
  ],
);

const _sabbathYearNote =
    '"Six years thou shalt sow thy field ... and in the seventh year a '
    'sabbath of ceasing (shabbat shabbaton) shall be to the land, a sabbath '
    'to Yahweh: thy field thou shalt not sow, and thy vineyard thou shalt '
    'not prune" (Leviticus 25:3-4); "that the poor of thy people may eat" '
    '(Exodus 23:11). "At the end of seven years thou shalt make a release '
    '(shemittah)" (Deuteronomy 15:1).';

const _ordinals = ['7th', '14th', '21st', '28th', '35th', '42nd', '49th'];

/// What every reading of the yovel shows: the forty-nine years counted,
/// their seven sabbaths, and the fiftieth.
final _yovelFrame = <StudyTimelineEntry>[
  StudyTimelineEntry(
    id: 'count',
    title: 'Sheva shabbetot shanim (seven sabbaths of years)',
    shortTitle: 'Seven sabbaths of years',
    timelineId: '',
    start: const TimelineTime(1),
    end: const TimelineTime(50),
    duration: const TimelineDuration(49, _year),
    counted: true,
    style: TimelineSpanStyle.arrow,
    verses: [
      _ref(_leviticus, 25, 8),
      _ref(_leviticus, 25, 15, 16),
      _ref(_leviticus, 23, 15, 16),
    ],
    links: [_moadimLink('count', 'Sheva shabbatot temimot')],
    note:
        '"And thou shalt count for thee (ve-safarta lekha) seven sabbaths of '
        'years (sheva shabbetot shanim), seven years seven times; and the '
        'days of the seven sabbaths of years shall be to thee nine and forty '
        'years" (Leviticus 25:8), as "ye shall count for yourselves (u-'
        'sefartem lakhem) ... seven complete sabbaths" of days (Leviticus '
        '23:15). Every sale of the land is reckoned by it: "according to the '
        'number of years after the yovel thou shalt buy ... according to the '
        'number of years of the crops he shall sell to thee" (Leviticus '
        '25:15).',
  ),
  for (final (i, ordinal) in _ordinals.indexed)
    StudyTimelineEntry(
      id: 'shabbat-${i + 1}',
      title: 'Shabbat shabbaton (a sabbath of ceasing): the $ordinal year',
      shortTitle: 'Sabbath of the land, ${i + 1}',
      timelineId: '',
      start: TimelineTime(7.0 * (i + 1)),
      end: TimelineTime(7.0 * (i + 1) + 1),
      duration: const TimelineDuration(1, _year),
      category: _land,
      verses: [
        _ref(_leviticus, 25, 2, 7),
        _ref(_exodus, 23, 10, 11),
        _ref(_deuteronomy, 15, 1, 2),
      ],
      note: i < 6
          ? _sabbathYearNote
          : '$_sabbathYearNote The seventh sabbath of years, after which '
                'the fiftieth is hallowed (Leviticus 25:8-10), as the '
                'seventh sabbath of the count of days before Shavuot '
                '(Leviticus 23:16).',
    ),
  StudyTimelineEntry(
    id: 'yovel',
    title: _yovelTitle,
    shortTitle: 'Yovel',
    timelineId: '',
    start: const TimelineTime(50),
    end: const TimelineTime(51),
    duration: const TimelineDuration(1, _year),
    category: _qiddush,
    verses: [
      _ref(_leviticus, 25, 10, 12),
      _ref(_leviticus, 23, 16),
      _ref(_leviticus, 27, 24),
    ],
    links: [_moadimLink('shavuot', 'Chag Shavuot (pilgrimage of weeks)')],
    note:
        '"And ye shall hallow the year of the fiftieth year (shnat '
        'hachamishim shanah), and proclaim liberty (deror) in the land to '
        'all its inhabitants: a yovel it shall be to you" (Leviticus 25:10); '
        '"ye shall not sow, nor reap its aftergrowth ... for it is a yovel; '
        'holiness it shall be to you" (Leviticus 25:11-12). The fiftieth '
        'year, as Shavuot is the fiftieth day, "the morrow of the seventh '
        'sabbath" (Leviticus 23:16).',
  ),
];

/// The Torah's yovel: Leviticus 25 and 27, with Deuteronomy 15 and 31.
final _yovelTorahEntries = <StudyTimelineEntry>[
  StudyTimelineEntry(
    id: 'land',
    title: 'Ki tavoʾu el haʾarets (when ye come into the land)',
    shortTitle: 'Into the land',
    timelineId: '',
    start: const TimelineTime(1),
    verses: [_ref(_leviticus, 25, 1, 2), _ref(_leviticus, 23, 10)],
    note:
        '"When ye come into the land which I give you, then shall the land '
        'keep a sabbath to Yahweh" (Leviticus 25:2), as the count of days '
        'begins "when ye come into the land ... and reap its harvest" '
        '(Leviticus 23:10).',
  ),
  StudyTimelineEntry(
    id: 'jericho',
    title: 'Shofarot hayyovelim (horns of the yovelim) at Jericho',
    shortTitle: 'Horns at Jericho',
    timelineId: '',
    start: const TimelineTime(1),
    verses: [_ref(_joshua, 6, 4, 5), _ref(_joshua, 6, 15, 20)],
    note:
        '"And seven priests shall bear before the ark seven horns of the '
        'yovelim (shofarot hayyovelim); and the seventh day ye shall '
        'compass the city seven times ... and when they make a long blast '
        'with the horn of the yovel ... all the people shall shout with a '
        'great shout (teruʿah)" (Joshua 6:4-5): the land entered as it is '
        'given back, with the horn of the yovel and the shout.',
  ),
  StudyTimelineEntry(
    id: 'blessing',
    title: 'Birkhati (my blessing): fruit for three years',
    shortTitle: 'Three years\' fruit',
    timelineId: '',
    start: const TimelineTime(6),
    end: const TimelineTime(9),
    duration: const TimelineDuration(3, _year),
    category: _berakhah,
    verses: [_ref(_leviticus, 25, 18, 22)],
    note:
        '"And if ye shall say, What shall we eat in the seventh year? ... '
        'then I will command my blessing upon you in the sixth year, and it '
        'shall bring forth fruit for the three years; and ye shall sow the '
        'eighth year, and eat of old fruit until the ninth year" (Leviticus '
        '25:20-22). Shown for the first seven; the text gives no '
        'reckoning for the forty-ninth and fiftieth both rested.',
  ),
  StudyTimelineEntry(
    id: 'reading',
    title: 'Tiqraʾ et hattorah (thou shalt read the torah)',
    shortTitle: 'The torah read',
    timelineId: '',
    start: const TimelineTime(7),
    category: _torah,
    verses: [_ref(_deuteronomy, 31, 10, 13)],
    note:
        '"At the end of seven years, in the moʿed of the year of the release '
        '(shnat hashemittah), in the chag of the sukkot, when all Israel is '
        'come to appear before Yahweh thy God in the place which he shall '
        'choose, thou shalt read this torah before all Israel in their '
        'ears" (Deuteronomy 31:10-11): so every seventh year.',
  ),
  StudyTimelineEntry(
    id: 'release',
    title: 'Shemittah (a release) of every creditor',
    shortTitle: 'Release',
    timelineId: '',
    start: const TimelineTime(7),
    category: _deror,
    verses: [_ref(_deuteronomy, 15, 1, 11)],
    note:
        '"Every creditor shall release that which he lent to his neighbour; '
        'he shall not exact it of his neighbour, or of his brother, because '
        'Yahweh\'s release has been called" (Deuteronomy 15:2); "only that '
        'there shall be no needy one among you" (Deuteronomy 15:4): so '
        'every seventh year.',
  ),
  StudyTimelineEntry(
    id: 'shofar',
    title: _shofarTitle,
    shortTitle: 'Shofar',
    timelineId: '',
    start: const TimelineTime(50),
    date: 'The 10th of the 7th month,',
    category: _kipper,
    verses: [_ref(_leviticus, 25, 9), _ref(_leviticus, 23, 27)],
    links: [_moadimLink('kippurim', 'Yom haKippurim (day of the coverings)')],
    note:
        '"Then thou shalt cause the shofar of the shout (shofar teruʿah) to '
        'pass through in the seventh month, on the tenth of the month; in '
        'the day of the coverings (beyom hakkippurim) ye shall cause the '
        'shofar to pass through all your land" (Leviticus 25:9): liberty '
        'proclaimed on the day the people are covered.',
  ),
  StudyTimelineEntry(
    id: 'return',
    title: 'Ish el achuzzato (each to his possession)',
    shortTitle: 'Each to his possession',
    timelineId: '',
    start: const TimelineTime(50),
    category: _deror,
    verses: [
      _ref(_leviticus, 25, 10),
      _ref(_leviticus, 25, 13),
      _ref(_leviticus, 25, 23, 34),
      _ref(_leviticus, 27, 16, 24),
      _ref(_numbers, 36, 4),
    ],
    note:
        '"Ye shall return each to his possession, and each to his family ye '
        'shall return" (Leviticus 25:10); "the land shall not be sold for '
        'ever (litsmitut), for the land is mine; for ye are strangers and '
        'sojourners with me" (Leviticus 25:23); "it shall go out in the '
        'yovel, and he shall return to his possession" (Leviticus 25:28). '
        'A house in a walled city stays with the buyer after a year '
        '(Leviticus 25:30); the houses of the villages and of the Levites go '
        'out (Leviticus 25:31-33).',
  ),
  StudyTimelineEntry(
    id: 'servant',
    title: 'Veyatsaʾ (and he shall go out): the bought brother',
    shortTitle: 'The brother goes out',
    timelineId: '',
    start: const TimelineTime(50),
    category: _deror,
    verses: [_ref(_leviticus, 25, 39, 55)],
    note:
        '"Until the year of the yovel he shall serve with thee; and he shall '
        'go out from thee, he and his children with him, and shall return to '
        'his own family, and to the possession of his fathers shall he '
        'return; for they are my servants, which I brought forth out of the '
        'land of Egypt" (Leviticus 25:40-42); "and he shall reckon with him '
        'that bought him from the year he was sold to him unto the year of '
        'the yovel" (Leviticus 25:50).',
  ),
];

/// The yovel in the prophets: Jeremiah, Ezekiel, Isaiah and Daniel, with
/// the land's sabbaths.
final _yovelProphetsEntries = <StudyTimelineEntry>[
  StudyTimelineEntry(
    id: 'weeks',
    title: 'Shavuʿim shivʿah (seven sevens)',
    shortTitle: 'Seven sevens',
    timelineId: '',
    start: const TimelineTime(1),
    end: const TimelineTime(50),
    duration: const TimelineDuration(49, _year),
    category: _navi,
    style: TimelineSpanStyle.bracket,
    verses: [_ref(_daniel, 9, 24, 27)],
    links: [_moadimLink('shavuot', 'Chag Shavuot (pilgrimage of weeks)')],
    note:
        '"Seventy sevens (shavuʿim shivʿim) are cut out upon thy people and '
        'upon thy holy city" (Daniel 9:24); "from the going forth of the '
        'word to restore and to build Jerusalem unto Messiah the Prince '
        'shall be seven sevens (shavuʿim shivʿah), and sixty and two sevens" '
        '(Daniel 9:25). The sevens of the feast of sevens (chag shavuot, '
        'Exodus 34:22), counted in years: the first seven sevens a yovel\'s '
        'forty-nine, the seventy ten of them.',
  ),
  StudyTimelineEntry(
    id: 'zedekiah',
    title: 'Deror (liberty) proclaimed and taken back',
    shortTitle: 'Zedekiah\'s deror',
    timelineId: '',
    start: const TimelineTime(7),
    category: _navi,
    verses: [_ref(_jeremiah, 34, 8, 22)],
    note:
        'Zedekiah made a covenant "to proclaim liberty (deror) to them" '
        '(Jeremiah 34:8), and they let their servants go and caused them to '
        'return (Jeremiah 34:10-11). "At the end of seven years let ye go '
        'every man his brother a Hebrew" (Jeremiah 34:14): shown at the '
        'seventh, as cited. "Behold, I proclaim a liberty (deror) for you, '
        'saith Yahweh, to the sword, to the pestilence, and to the famine" '
        '(Jeremiah 34:17).',
  ),
  StudyTimelineEntry(
    id: 'ezekiel-head',
    title: 'Berosh hashanah (at the head of the year), on the tenth',
    shortTitle: 'Ezekiel\'s tenth',
    timelineId: '',
    start: const TimelineTime(25),
    date: 'The 10th, at the head of',
    category: _navi,
    verses: [_ref(_ezekiel, 40, 1, 4), _ref(_leviticus, 25, 9)],
    note:
        '"In the five and twentieth year of our captivity, at the head of '
        'the year (berosh hashanah), on the tenth of the month ... the hand '
        'of Yahweh was upon me" (Ezekiel 40:1): the tenth, the day the '
        'shofar of the yovel sounds (Leviticus 25:9), in the twenty-fifth '
        'year, half of fifty; the text names no yovel. Shown at its year.',
  ),
  StudyTimelineEntry(
    id: 'land-sabbaths',
    title:
        'Tirtseh haʾarets et shabbetoteha (the land shall enjoy her '
        'sabbaths)',
    shortTitle: 'The land\'s sabbaths',
    timelineId: '',
    start: const TimelineTime(49),
    category: _land,
    verses: [
      _ref(_leviticus, 26, 34, 35),
      _ref(_chronicles2, 36, 20, 21),
      _ref(_daniel, 9, 2),
    ],
    note:
        '"Then shall the land enjoy her sabbaths, all the days of its '
        'desolation ... because it did not rest in your sabbaths, when ye '
        'dwelt upon it" (Leviticus 26:34-35); "until the land had enjoyed '
        'her sabbaths: all the days of the desolation she kept sabbath, to '
        'fulfil seventy years" (2 Chronicles 36:21), the seventy years '
        'Daniel read before the seventy sevens (Daniel 9:2, 24). Each yovel '
        'holds seven of the land\'s sabbaths; seventy are ten yovels.',
  ),
  StudyTimelineEntry(
    id: 'prince',
    title: 'Shnat hadderor (the year of liberty): the prince\'s gift',
    shortTitle: 'The prince\'s gift',
    timelineId: '',
    start: const TimelineTime(50),
    category: _navi,
    verses: [_ref(_ezekiel, 46, 16, 18)],
    note:
        '"If he give a gift of his inheritance to one of his servants, then '
        'it shall be his to the year of liberty (shnat hadderor); after it '
        'shall return to the prince" (Ezekiel 46:17), in the house Ezekiel '
        'was shown.',
  ),
  StudyTimelineEntry(
    id: 'acceptable',
    title: 'Shnat ratson (the year of acceptance) of Yahweh',
    shortTitle: 'Year of acceptance',
    timelineId: '',
    start: const TimelineTime(50),
    category: _navi,
    verses: [
      _ref(_isaiah, 61, 1, 3),
      _ref(_isaiah, 63, 4),
      _ref(_isaiah, 49, 8, 9),
    ],
    links: [_yovelLink('messiah-nazareth', 'This day fulfilled: Nazareth')],
    note:
        '"To proclaim liberty (deror) to the captives, and the opening of '
        'the prison to them that are bound; to proclaim the year of '
        'acceptance (shnat ratson) of Yahweh, and the day of vengeance of '
        'our God" (Isaiah 61:1-2): deror, the yovel\'s word (Leviticus '
        '25:10), and a year beside a day, as again, "the day of vengeance '
        'is in mine heart, and the year of my redeemed is come" (Isaiah '
        '63:4); "to cause to inherit the desolate heritages, saying to the '
        'prisoners, Go forth" (Isaiah 49:8-9).',
  ),
];

/// The yovel in the Messiah: Luke 4 and Acts 2-4.
final _yovelMessiahEntries = <StudyTimelineEntry>[
  StudyTimelineEntry(
    id: 'nazareth',
    title: 'Sēmeron peplērōtai (this day is fulfilled)',
    shortTitle: 'Nazareth',
    timelineId: '',
    start: const TimelineTime(50),
    category: _messiah,
    verses: [_ref(_luke, 4, 16, 21), _ref(_isaiah, 61, 1, 2)],
    links: [
      _yovelLink(
        'prophets-acceptable',
        'Shnat ratson (the year of acceptance) of Yahweh',
      ),
    ],
    note:
        '"To preach release (aphesis) to the captives ... to send away in '
        'release (en aphesei) them that are bruised, to preach the '
        'acceptable year of the Lord. And he closed the book ... This day is '
        'this scripture fulfilled in your ears" (Luke 4:18-21): read to "the '
        'year of acceptance" and closed before "the day of vengeance" '
        '(Isaiah 61:2).',
  ),
  StudyTimelineEntry(
    id: 'common',
    title: _commonTitle,
    shortTitle: 'All things common',
    timelineId: '',
    start: const TimelineTime(50),
    category: _deror,
    verses: [
      _ref(_acts, 2, 1),
      _ref(_acts, 2, 44, 45),
      _ref(_acts, 4, 32, 35),
      _ref(_deuteronomy, 15, 4),
    ],
    links: [
      _moadimLink(
        'messiah-pentecost',
        'Hē hēmera tēs pentēkostēs (the day of the fiftieth)',
      ),
    ],
    note:
        'From "the day of the fiftieth" (Acts 2:1): "all that believed were '
        'together, and had all things common, and sold their possessions '
        'and goods, and parted them to all, as every man had need" (Acts '
        '2:44-45); "neither was there any among them that lacked" (Acts '
        '4:34), as the release would have it, "only that there shall be no '
        'needy one among you" (Deuteronomy 15:4).',
  ),
  StudyTimelineEntry(
    id: 'restitution',
    title: 'Chronoi apokatastaseōs (times of restoration) of all things',
    shortTitle: 'Restoration',
    timelineId: '',
    start: const TimelineTime(50),
    category: _messiah,
    verses: [_ref(_acts, 3, 19, 21), _ref(_leviticus, 25, 10)],
    note:
        '"That times of refreshing may come from the presence of the Lord, '
        'and he may send Jesus Christ ... whom the heaven must receive until '
        'the times of restoration (apokatastasis) of all things, which God '
        'has spoken by the mouth of all his holy prophets" (Acts 3:19-21): '
        'as in the yovel "ye shall return each to his possession" '
        '(Leviticus 25:10).',
  ),
];

/// The readings of the yovel: the Torah's, the prophets', the Messiah's.
final _yovelReadings =
    <({TimelineVariant variant, List<StudyTimelineEntry> entries})>[
      (
        variant: const TimelineVariant(
          id: _torahReading,
          title: 'The Torah: Leviticus 25',
          shortTitle: 'Torah',
        ),
        entries: _yovelTorahEntries,
      ),
      (
        variant: const TimelineVariant(
          id: 'prophets',
          title: 'The prophets: Jeremiah, Ezekiel, Isaiah, Daniel',
          shortTitle: 'Prophets',
          note:
              'The yovel\'s liberty (deror) and its count of sevens in the '
              'prophets: proclaimed and broken under Zedekiah, kept in '
              'Ezekiel\'s house, proclaimed by the anointed one of Isaiah 61, '
              'and counted in Daniel\'s sevens. Shown at the year each '
              'answers to; the text dates none of them in a yovel. Verses '
              'rendered literally.',
        ),
        entries: _yovelProphetsEntries,
      ),
      (
        variant: const TimelineVariant(
          id: 'messiah',
          title: 'The Messiah: Luke 4, Acts 2-4',
          shortTitle: 'Messiah',
          note:
              'The year of acceptance read in Nazareth as fulfilled that day '
              '(Luke 4:21), and from the day of the fiftieth (Acts 2:1) the '
              'possessions of the believers held in common, none lacking, '
              'until the times of restoration of all things (Acts 3:21). '
              'Shown at the fiftieth year. Verses rendered literally.',
        ),
        entries: _yovelMessiahEntries,
      ),
    ];
