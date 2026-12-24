/// The traditions of Christmas and Chanukkah, each with where it comes from
/// and how firmly that is known, for the winter feasts reference page.
library;

/// How a tradition stands to the nations' feasts, as the sources found
/// show it.
enum TraditionOrigin {
  adopted(
    'Adopted',
    'A record tells of the pagan feast or custom itself being taken over.',
  ),
  pagan(
    'Pagan precedent',
    'Recorded at an earlier pagan midwinter feast. How far it passed from '
        'there to this one may be uncertain.',
  ),
  likely(
    'Possibly pagan',
    'Like an older pagan custom, but whether it comes from it is uncertain.',
  ),
  claimed(
    'Unproven',
    'Often said to be pagan; the sources found do not show it, or tell '
        'against it.',
  ),
  shared(
    'Borrowed custom',
    'Taken from the neighbours’ general custom, not from their worship.',
  ),
  own('Its own', 'From the feast’s own beginnings, as its first record tells.'),
  later('Later', 'First recorded within the feast long after it began.');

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
    'The Roman calendar of 354 has the birthday of the Unconquered '
        'Sun on it. But the day can also be reached by a Christian '
        'reckoning. See “How the day was chosen” below for both.',
  ),
  WinterTradition(
    _c,
    'Feasting and good will',
    TraditionOrigin.pagan,
    'Libanius, a pagan of the fourth century, writes of the Kalends of '
        'January: “Everywhere may be seen carousals and well-laden tables … '
        'The impulse to spend seizes everyone … People are not only generous '
        'towards themselves, but also towards their fellow-men.” At the '
        'Saturnalia before it masters feasted their slaves. Meals and good '
        'will are common to all feasts, of course.',
  ),
  WinterTradition(
    _c,
    'Giving presents',
    TraditionOrigin.pagan,
    'At the Saturnalia Romans sent wax candles and little figures '
        '(*sigillaria*); at the New Year, *strenae*, whence the French '
        '*étrennes*. “A stream of presents pours itself out on all sides,” '
        'says Libanius. Tertullian blames believers for joining in, about AD '
        '200. The magi gave gifts to the child ([Matt '
        '2:11](haqor:/Matt.2.11)), but nothing is said of giving them to one '
        'another at his birth.',
  ),
  WinterTradition(
    _c,
    'Candles and lights',
    TraditionOrigin.pagan,
    'Wax candles were lit to Saturn and given at his feast (Macrobius 1.7, '
        '1.11), and houses were lit at the Kalends. Tertullian speaks of '
        'lamps at the doors of the heathen on '
        'their feast days, and of believers copying them. Electric lights on '
        'the tree date from New York in 1882.',
  ),
  WinterTradition(
    _c,
    'Decking the house with greenery',
    TraditionOrigin.pagan,
    'Libanius tells of houses decorated with laurel and other greenery at '
        'the Kalends. Martin of Braga, about 575, asks of believers '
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
        'sacred to Saturn, but no ancient source for that was found. Both '
        'stay green in winter, which may itself explain their use.',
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
    'An account of Strasbourg in 1605 has fir trees set up in the parlours '
        'and hung with paper roses, apples, wafers and sweets. Some put it a '
        'little earlier in the same region. The apples and wafers '
        'may come from the “tree of paradise” in plays of Adam and Eve given '
        'on 24 December. The nations did worship at green trees '
        '([Deut 12:2](haqor:/Deut.12.2)), but no line has been shown from '
        'that to this. [Jer 10:3–5](haqor:/Jer.10.3-5), often quoted of it, '
        'is of a tree cut and carved into an idol.',
  ),
  WinterTradition(
    _c,
    'Yule',
    TraditionOrigin.adopted,
    'The heathen midwinter feast of the north. A saga of the '
        'thirteenth century says of Hakon, king of Norway in the tenth, '
        'that he “made a law that the festival of Yule should begin at '
        'the same time as Christian people held it”: one feast laid upon '
        'the other by decree. Before that, it says, Yule began on '
        'midwinter night and was kept three days.',
  ),
  WinterTradition(
    _c,
    'Christmas Eve',
    TraditionOrigin.claimed,
    'Bede says the heathen English began their year on 25 December, '
        'and called that night *Modranecht*, “mothers’ night”, he '
        'suspects from the ceremonies they kept all through it. But '
        'Christians kept other feasts with a night watch by about 200 '
        '(Clement), and the Day of Atonement too begins at evening ([Lev '
        '23:32](haqor:/Lev.23.32)), so the eve need not come from this.',
  ),
  WinterTradition(
    _c,
    'The Yule log',
    TraditionOrigin.likely,
    'Martin of Braga condemns “throwing food and wine over the '
        'hearth-log” in one list with keeping the Kalends, and pouring '
        'wine on the log was still done in France, Italy and the Balkans '
        'in later times. The Christmas log itself is said to be first '
        'recorded in 1184, and whether it comes from the older rite is '
        'uncertain.',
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
    'Toasts were part of the Norse Yule sacrifice, and Hakon’s law '
        'required every man to brew ale for the new Yule as well. '
        '*Wassail* is “be in health”. Singing to the apple trees on '
        'Twelfth Night and pouring cider for them resemble an offering, '
        'but are recorded only late.',
  ),
  WinterTradition(
    _c,
    'The Lord of Misrule and the king of the bean',
    TraditionOrigin.likely,
    '“Appointing of kings” was part of the Saturnalia (Lucian), and '
        'the Christmas season later had a Lord of Misrule, a boy bishop, '
        'and a king found by the bean in the Twelfth Night cake. They '
        'are very alike, but centuries lie between them without a record.',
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
    'Carols and going from door to door',
    TraditionOrigin.likely,
    'Libanius has the streets full of singing on the eve of the '
        'Kalends, and about 400 Asterius complains of children going '
        'from house to house then, giving small gifts to get larger. '
        'Songs of the birth itself are another thing: English carols '
        'survive from the early fifteenth century.',
  ),
  WinterTradition(
    _c,
    'Games and gambling',
    TraditionOrigin.pagan,
    'On the day after the Kalends, Libanius says, masters and slaves stayed '
        'at home and played dice together; “noise and games and dice” were '
        'part of the Saturnalia too (Lucian). The teetotum, a gambling top, '
        'was later a Christmas game in England and Ireland.',
  ),
  WinterTradition(
    _c,
    'The twelve days',
    TraditionOrigin.later,
    'From Christmas to the eve of Epiphany, 6 January, a feast of the birth '
        'in some places and of the baptism in others. The '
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
    'In the American poem of 1823. Later tellings join them to the '
        'old story that Nicholas threw bags of gold by night into the '
        'house of three poor girls, by having one land in a stocking.',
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
    '13 December fell on the solstice by the old calendar in the '
        'late Middle Ages, which may explain the lights. The Swedish '
        'custom of a girl crowned with candles is recorded much later, '
        'and the goddess sometimes put behind it is not shown.',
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
    'The first printed card is of 1843, crackers are named from '
        '1847, and the “candy cane” from 1866. The poinsettia was '
        'already a Christmas flower in Mexico when it was taken to the '
        'United States in the 1820s.',
  ),

  // --- Chanukkah -------------------------------------------------------------
  WinterTradition(
    _h,
    'The date, 25 Kislev',
    TraditionOrigin.own,
    'The day the heathen had sacrificed on the altar, and the same '
        'day on which the new one was dedicated (1 Maccabees 4:54). It '
        'is tied to a pagan rite, then, but as its undoing. That it was '
        'already a yearly pagan feast is not recorded.',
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
        'been forced to carry. The writer may mean the contrast; but the word '
        'was also used of the branches of Tabernacles.',
  ),
  WinterTradition(
    _h,
    'Songs of praise',
    TraditionOrigin.own,
    '“Dedicated with songs, and citherns, and harps, and cymbals” (1 '
        'Maccabees 4:54). The Talmud appoints the Hallel for these days, '
        '[Psalm 113](haqor:/Ps.113) to [118](haqor:/Ps.118).',
  ),
  WinterTradition(
    _h,
    'The eight lights',
    TraditionOrigin.claimed,
    'Not in Maccabees. A Chanukkah lamp is known to the Mishnah, about 200; '
        'the eight are first described in the Talmud, and where the custom '
        'came from is not recorded. Lamp feasts at pagan temples are, '
        'so a borrowing is possible. See “The eight lights” below.',
  ),
  WinterTradition(
    _h,
    'The story of the miracle of the oil',
    TraditionOrigin.later,
    'One day’s oil burning eight days. First told in the Talmud (Shabbat '
        '21b); neither book of Maccabees nor Josephus has it. '
        'How old it was by then is not known.',
  ),
  WinterTradition(
    _h,
    'The ninth light, the shamash',
    TraditionOrigin.later,
    'The eight are not to be used for ordinary light, so Raba in the '
        'Talmud asks for “another lamp” to see by, unless there is a '
        'fire. The *shamash*, “servant”, which also lights the rest, '
        'came later.',
  ),
  WinterTradition(
    _h,
    'The lamp at the door or window',
    TraditionOrigin.claimed,
    'The Talmud sets it “by the door of one’s house on the outside”. The '
        'Mishnah already knows one outside a shop. Lamps at the door were also '
        'how the heathen kept their public feasts, as Tertullian '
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
    'The jam-filled doughnut belongs to northern Europe, where the '
        'Germans call it a *Berliner*. The Jews of Poland took it up, '
        'and it became the common Chanukkah food of Israel in the '
        'twentieth century.',
  ),
  WinterTradition(
    _h,
    'Latkes and cheese',
    TraditionOrigin.shared,
    'Many of the older pancakes were of cheese, tied to a later '
        'telling of the story of Judith, in which she gives Holofernes '
        'cheese to make him thirsty. Potato ones became usual once '
        'Eastern Europe had taken up the potato, in the nineteenth '
        'century.',
  ),
  WinterTradition(
    _h,
    'The dreidel',
    TraditionOrigin.shared,
    'A European gambling top with German rules in Hebrew letters. The same '
        'kind of top was played at Christmas in England and Ireland; how it '
        'came to Chanukkah is not known. See “The dreidel” below.',
  ),
  WinterTradition(
    _h,
    'Money (gelt)',
    TraditionOrigin.later,
    'Giving money at this season to teachers and to the poor is told '
        'of the Jews of Poland from about the seventeenth century, and '
        'giving it to children grew from there. Chocolate coins are of '
        'the twentieth century.',
  ),
  WinterTradition(
    _h,
    'The song Maʿoz Tzur',
    TraditionOrigin.later,
    'A Hebrew hymn probably of twelfth-century Germany, telling of '
        'Egypt, Babylon, Haman and the Greeks. Only its usual tune is '
        'borrowed: a German folk song, which Luther also used for a hymn.',
  ),
  WinterTradition(
    _h,
    'Presents every night',
    TraditionOrigin.shared,
    'In some homes, above all in America, where the custom grew '
        'beside Christmas. Gifts to one another were appointed for Purim '
        '([Esth 9:22](haqor:/Esth.9.22)).',
  ),
  WinterTradition(
    _h,
    'The Chanukkah bush',
    TraditionOrigin.shared,
    'A Christmas tree with Jewish ornaments, in some American Jewish '
        'homes; others there object to it.',
  ),
];
