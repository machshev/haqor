/// The traditions of Christmas and Chanukkah, each with where it comes from
/// and how firmly that is known, for the winter feasts reference page.
library;

/// How a tradition stands to the nations' feasts, as the sources found
/// show it.
enum TraditionOrigin {
  pagan(
    'Pagan',
    'Recorded in the nations’ own midwinter feasts before it was kept at '
        'this one.',
  ),
  likely(
    'Likely pagan',
    'Close to an older pagan custom, but no record joins the two.',
  ),
  claimed(
    'Claimed',
    'Often said to be pagan; the sources found do not show it, or tell '
        'against it.',
  ),
  shared(
    'Shared custom',
    'Taken from the neighbours’ general custom, not from their worship.',
  ),
  own('Its own', 'From the feast’s own beginnings, as its first record tells.'),
  later('Later', 'Grew up or was invented within the feast, long after.');

  const TraditionOrigin(this.label, this.meaning);

  final String label;
  final String meaning;
}

enum WinterFeast { christmas, chanukkah }

class WinterTradition {
  const WinterTradition(this.feast, this.name, this.origin, this.text);

  final WinterFeast feast;
  final String name;
  final TraditionOrigin origin;

  /// Markdown, with `haqor:` links for passages.
  final String text;
}

const _c = WinterFeast.christmas;
const _h = WinterFeast.chanukkah;

const winterTraditions = [
  // --- Christmas -------------------------------------------------------------
  WinterTradition(
    _c,
    'The date, 25 December',
    TraditionOrigin.likely,
    'The Roman calendar of 354 has the birthday of the Unconquered Sun on it. '
        'See “How the day was chosen” below for both sides.',
  ),
  WinterTradition(
    _c,
    'Feasting and good will',
    TraditionOrigin.pagan,
    'Libanius, a pagan of the fourth century, writes of the Kalends of '
        'January: “Everywhere may be seen carousals and well-laden tables … '
        'The impulse to spend seizes everyone … People are not only generous '
        'towards themselves, but also towards their fellow-men.” At the '
        'Saturnalia before it masters and slaves feasted as equals.',
  ),
  WinterTradition(
    _c,
    'Giving presents',
    TraditionOrigin.pagan,
    'At the Saturnalia Romans sent wax candles and little figures '
        '(*sigillaria*); at the New Year, *strenae*, whence the French '
        '*étrennes*. “A stream of presents pours itself out on all sides,” '
        'says Libanius. Tertullian blames believers for joining in, about AD '
        '200. The gifts of the magi ([Matt 2:11](haqor:/Matt.2.11)) were '
        'given as the reason later.',
  ),
  WinterTradition(
    _c,
    'Candles and lights',
    TraditionOrigin.pagan,
    'Wax candles were lit to Saturn and given at his feast (Macrobius 1.7, '
        '1.11). Tertullian speaks of lamps at the doors of the heathen on '
        'their feast days, and of believers copying them. Electric lights on '
        'the tree date from New York in 1882.',
  ),
  WinterTradition(
    _c,
    'Decking the house with greenery',
    TraditionOrigin.pagan,
    'At the Kalends people “decorate their houses with laurels and other '
        'greenery” (Libanius). Martin of Braga, about 575, asks of believers '
        '“celebrating the feast of Vulcan and the calends, decking tables, '
        'laying laurel wreaths … what else is this but worshipping the devil?”',
  ),
  WinterTradition(
    _c,
    'The wreath on the door',
    TraditionOrigin.likely,
    'Tertullian: “You will now-a-days find more doors of heathens without '
        'lamps and laurel-wreaths than of Christians” (*On Idolatry* 15). He '
        'means the public feasts of the emperors, not midwinter alone.',
  ),
  WinterTradition(
    _c,
    'Holly and ivy',
    TraditionOrigin.claimed,
    'Ivy was the plant of Bacchus: the Jews were made to carry it in his '
        'procession (2 Maccabees 6:7). Holly is often said to have been '
        'sacred to Saturn, but no ancient source for that was found. Both are '
        'green at midwinter, which is reason enough to use them.',
  ),
  WinterTradition(
    _c,
    'Mistletoe',
    TraditionOrigin.claimed,
    'Pliny says the druids held nothing more sacred than mistletoe on an oak, '
        'cut it with a golden sickle and sacrificed two white bulls (*Natural '
        'History* 16.95). But he does not set this at midwinter, and kissing '
        'under it is known only from eighteenth-century England.',
  ),
  WinterTradition(
    _c,
    'The Christmas tree',
    TraditionOrigin.claimed,
    'First clearly described at Strasbourg in 1605: fir-trees set up in the '
        'parlours and hung with paper roses, apples, wafers and sweets. Some '
        'put it a little earlier in the same region. The apples and wafers '
        'may come from the “tree of paradise” in plays of Adam and Eve given '
        'on 24 December. The nations did worship at green trees '
        '([Deut 12:2](haqor:/Deut.12.2)), but no line has been shown from '
        'that to this. [Jer 10:3–4](haqor:/Jer.10.3-4), often quoted of it, '
        'is of a tree cut and carved into an idol.',
  ),
  WinterTradition(
    _c,
    'The name Yule',
    TraditionOrigin.pagan,
    'The heathen midwinter feast of the north. King Hakon of Norway, in the '
        'tenth century, “made a law that the festival of Yule should begin at '
        'the same time as Christian people held it”: one feast laid upon the '
        'other by decree. The saga says it had been kept from midwinter night '
        'for three days.',
  ),
  WinterTradition(
    _c,
    'Christmas Eve',
    TraditionOrigin.likely,
    'Bede says the heathen English began their year on 25 December, and '
        'called that night *Modranecht*, “mothers’ night”, he suspects from '
        'the ceremonies they kept all through it. Beginning a holy day at '
        'evening is also the way of Scripture ([Lev 23:32](haqor:/Lev.23.32)), '
        'so the eve need not come from this.',
  ),
  WinterTradition(
    _c,
    'The Yule log',
    TraditionOrigin.likely,
    'Martin of Braga lists “throwing food and wine over the hearth-log” among '
        'the heathen customs of the Kalends, and pouring wine on the log was '
        'still done in France, Italy and the Balkans. The Christmas log '
        'itself is first firmly recorded in 1184.',
  ),
  WinterTradition(
    _c,
    'The boar’s head and the ham',
    TraditionOrigin.likely,
    'In the Norse sagas a boar, in one of them devoted to Freyr, is brought '
        'in on Yule Eve; men lay their hands on it to swear oaths, and it is '
        'sacrificed. The step from there to the Christmas ham is an inference.',
  ),
  WinterTradition(
    _c,
    'Drinking healths and wassailing',
    TraditionOrigin.likely,
    'Toasts were part of the Norse Yule sacrifice, and Hakon’s law bade every '
        'man brew ale for the new Yule as well. *Wassail* is “be in health”. '
        'Singing to the apple trees on Twelfth Night, and pouring them cider, '
        'looks like an offering, but is known only from late records.',
  ),
  WinterTradition(
    _c,
    'The Lord of Misrule and the king of the bean',
    TraditionOrigin.claimed,
    'The Saturnalia had its mock king chosen by lot, and the Christmas season '
        'later had a Lord of Misrule, a boy bishop, and a king found by the '
        'bean in the Twelfth Night cake. They are very alike, but centuries '
        'lie between them without a record.',
  ),
  WinterTradition(
    _c,
    'Mumming and dressing up',
    TraditionOrigin.likely,
    'Preachers again and again condemn people at the Kalends for going about '
        'in animal hides, masks and women’s clothes (compare '
        '[Deut 22:5](haqor:/Deut.22.5)). The mummers’ *plays* are known only '
        'from the eighteenth century.',
  ),
  WinterTradition(
    _c,
    'Carols and singing from door to door',
    TraditionOrigin.likely,
    'Libanius has the streets full of singing on the eve of the Kalends, and '
        'about 400 Asterius complains of children going from door to door at '
        'it for gifts. Songs of the birth itself are their own thing: the '
        'earliest English carols are in a manuscript of 1426.',
  ),
  WinterTradition(
    _c,
    'Games and gambling',
    TraditionOrigin.pagan,
    'On the day after the Kalends, Libanius says, it is customary “to stay at '
        'home playing dice, masters and slaves together”. The teetotum, a '
        'gambling top, was a Christmas game in England and Ireland, and '
        'became the dreidel.',
  ),
  WinterTradition(
    _c,
    'The twelve days',
    TraditionOrigin.later,
    'They join two rival dates for the feast, 25 December and 6 January. The '
        'Council of Tours in 567 kept three of them, at the New Year, as '
        'days of prayer and fasting, *against* the heathen Kalends.',
  ),
  WinterTradition(
    _c,
    'Santa Claus and Father Christmas',
    TraditionOrigin.later,
    'Santa is Nicholas, bishop of Myra, by way of the Dutch *Sinterklaas*; '
        'the sleigh, reindeer and chimney were fixed by an American poem of '
        '1823. The English Father Christmas was a separate figure, the feast '
        'itself made a person, from the fifteenth century. Many point to '
        'Odin, long-bearded, a night rider, and called *Jólnir*, “Yule man”; '
        'the likeness is real but no record joins them.',
  ),
  WinterTradition(
    _c,
    'Stockings by the fire',
    TraditionOrigin.later,
    'From the legend that Nicholas threw bags of gold by night into the house '
        'of three poor girls, one landing in a stocking.',
  ),
  WinterTradition(
    _c,
    'Krampus and Perchta',
    TraditionOrigin.claimed,
    'The horned companion of Nicholas is not found before the sixteenth '
        'century. Perchta, who goes about in the twelve nights in the Alps, '
        'has been called an old goddess, and also a figure of the Middle Ages.',
  ),
  WinterTradition(
    _c,
    'Lucy’s day and her crown of candles',
    TraditionOrigin.claimed,
    '13 December was the solstice by the old calendar in the late Middle '
        'Ages, which explains the lights. A goddess behind it is a guess.',
  ),
  WinterTradition(
    _c,
    'The nativity scene',
    TraditionOrigin.later,
    'Francis of Assisi staged one at Greccio in 1223. The common scene joins '
        'the shepherds at the manger ([Luke 2:16](haqor:/Luke.2.16)) with the '
        'magi, who came to a house ([Matt 2:11](haqor:/Matt.2.11)); no ox or '
        'ass is named, nor the number of the magi.',
  ),
  WinterTradition(
    _c,
    'The Advent wreath',
    TraditionOrigin.later,
    'Usually traced to Johann Wichern, a Lutheran pastor in Hamburg, who in '
        '1839 set candles on an old cartwheel to count the days.',
  ),
  WinterTradition(
    _c,
    'Mince pies and plum pudding',
    TraditionOrigin.later,
    'Medieval dishes of meat, fruit and spice that lost their meat in the '
        'eighteenth and nineteenth centuries.',
  ),
  WinterTradition(
    _c,
    'Boxing Day',
    TraditionOrigin.later,
    'Gifts to servants and the poor on the day after. The origin is '
        'uncertain; perhaps the alms boxes opened on Stephen’s day.',
  ),
  WinterTradition(
    _c,
    'Cards, crackers, candy canes, poinsettias',
    TraditionOrigin.later,
    'All of the nineteenth century. The first printed card is of 1843, '
        'crackers are named from 1847, and the “candy cane” from 1866; the '
        'poinsettia came from Mexico in the 1820s.',
  ),

  // --- Chanukkah -------------------------------------------------------------
  WinterTradition(
    _h,
    'The date, 25 Kislev',
    TraditionOrigin.own,
    'The day the heathen first sacrificed on the altar, chosen on purpose to '
        'undo it (1 Maccabees 4:54). So the day was a pagan one first, but '
        'the feast is set against it.',
  ),
  WinterTradition(
    _h,
    'Eight days',
    TraditionOrigin.own,
    '“As in the feast of the tabernacles” (2 Maccabees 10:6). The Talmud does '
        'know of eight-day feasts at midwinter among the nations (Avodah '
        'Zarah 8a), but does not join Chanukkah to them.',
  ),
  WinterTradition(
    _h,
    'Carrying branches (no longer done)',
    TraditionOrigin.own,
    'From Tabernacles ([Lev 23:40](haqor:/Lev.23.40)). 2 Maccabees 10:7 uses '
        'the word *thyrsoi*, the wands of Bacchus, whose ivy the Jews had '
        'been forced to carry: perhaps on purpose.',
  ),
  WinterTradition(
    _h,
    'Praise with the Hallel',
    TraditionOrigin.own,
    '“Dedicated with songs, and citherns, and harps, and cymbals” (1 '
        'Maccabees 4:54). The Hallel is [Psalm 113](haqor:/Ps.113) to '
        '[118](haqor:/Ps.118), and the Talmud appoints it for these days.',
  ),
  WinterTradition(
    _h,
    'The eight lights',
    TraditionOrigin.claimed,
    'Not in Maccabees. They are first described in the Talmud, and where the '
        'custom came from is not recorded. Lamp feasts at pagan temples are, '
        'so a borrowing is possible. See “The eight lights” below.',
  ),
  WinterTradition(
    _h,
    'The miracle of the oil',
    TraditionOrigin.later,
    'One day’s oil burning eight days. First told in the Talmud (Shabbat '
        '21b); neither book of Maccabees nor Josephus has it.',
  ),
  WinterTradition(
    _h,
    'The ninth light, the shamash',
    TraditionOrigin.later,
    'The eight may not be used to see by, so Raba in the Talmud asks for '
        '“another lamp” beside them. It became the “servant” that lights the '
        'rest.',
  ),
  WinterTradition(
    _h,
    'The lamp at the door or window',
    TraditionOrigin.claimed,
    'The Talmud sets it “by the door of one’s house on the outside”. Lamps at '
        'the door were also how the heathen kept their feasts, as Tertullian '
        'shows, and at Sais lamps burned all night round the houses '
        '(Herodotus 2.62). The likeness is close, but the reason given is to '
        'make the miracle known.',
  ),
  WinterTradition(
    _h,
    'Foods fried in oil',
    TraditionOrigin.later,
    'For the miracle of the oil. Maimon, the father of Maimonides, already '
        'called the eating of fritters an old custom in the twelfth century.',
  ),
  WinterTradition(
    _h,
    'Doughnuts (sufganiyot)',
    TraditionOrigin.shared,
    'The jam-filled doughnut is German, the *Berliner*, taken up by the Jews '
        'of Poland and from there brought to Israel, where the trade union '
        'federation promoted it from the 1920s.',
  ),
  WinterTradition(
    _h,
    'Latkes and cheese',
    TraditionOrigin.shared,
    'Pancakes were first of cheese, tied to the story of Judith, who gave '
        'Holofernes cheese to make him thirsty. Potato came only when Eastern '
        'Europe took up the potato in the nineteenth century.',
  ),
  WinterTradition(
    _h,
    'The dreidel',
    TraditionOrigin.shared,
    'The European teetotum, a Christmas gambling top, with German rules in '
        'Hebrew letters. See “The dreidel” below.',
  ),
  WinterTradition(
    _h,
    'Money (gelt)',
    TraditionOrigin.later,
    'In seventeenth-century Poland children were given coins to take to their '
        'teachers, and in time kept some. Chocolate coins are of the '
        'twentieth century.',
  ),
  WinterTradition(
    _h,
    'Playing games at Christmas',
    TraditionOrigin.shared,
    'By the seventeenth century some Jews of Europe did not study the Torah '
        'on Christmas Eve (*Nittel Nacht*), and stayed up with games instead. '
        'Some have suggested this is how the top reached Chanukkah.',
  ),
  WinterTradition(
    _h,
    'The song Maʿoz Tzur',
    TraditionOrigin.shared,
    'A hymn probably of twelfth-century Germany, telling of Egypt, Babylon, '
        'Haman and the Greeks. Its usual tune is a German folk song, which '
        'Luther also used for a hymn.',
  ),
  WinterTradition(
    _h,
    'Presents every night',
    TraditionOrigin.shared,
    'From living beside Christmas, above all in America. Gifts were the '
        'custom of Purim ([Esth 9:22](haqor:/Esth.9.22)).',
  ),
  WinterTradition(
    _h,
    'The Hanukkah bush',
    TraditionOrigin.shared,
    'A Christmas tree with Jewish ornaments, in some American homes, and '
        'much argued over.',
  ),
];
