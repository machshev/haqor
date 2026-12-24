import 'package:flutter/material.dart';

import 'element_ref.dart';
import 'widgets/element_actions.dart';
import 'widgets/markdown_note.dart';
import 'winter_feasts_table.dart';
import 'winter_feasts_traditions.dart';

/// Where Christmas and Chanukkah come from: what the oldest sources say of
/// each, what ties each to the nations' midwinter feasts, and how firm each
/// tie is. Quotations are from the translations linked beside them; the
/// passages of Scripture are `haqor:` links, in the reader's verse numbering.
class WinterFeastsPage extends StatelessWidget {
  const WinterFeastsPage({super.key});

  static const page = 'winter-feasts';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final quiet = theme.colorScheme.onSurfaceVariant;
    return Scaffold(
      appBar: AppBar(title: const Text('Christmas and Chanukkah')),
      body: SelectionArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
              children: [
                Text(
                  'REFERENCE · HISTORY',
                  style: text.labelSmall?.copyWith(
                    letterSpacing: 1.2,
                    color: quiet,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Two feasts of midwinter',
                  style: text.headlineMedium?.copyWith(fontFamily: 'Cardo'),
                ),
                ElementActions(
                  element: ElementRef.reference(
                    page: page,
                    label: 'Christmas and Chanukkah',
                    detail: 'Reference',
                  ),
                  padding: const EdgeInsets.only(top: 4),
                ),
                const SizedBox(height: 12),
                MarkdownNote(winterFeastsIntro, style: text.bodyLarge),
                const SizedBox(height: 24),
                _Heading('What the feasts share'),
                const SizedBox(height: 8),
                const WinterFeastsTable(),
                const SizedBox(height: 28),
                _Heading('Side by side'),
                const SizedBox(height: 8),
                for (final row in winterFeastsCompared) _Compared(row),
                const SizedBox(height: 28),
                _Heading('The traditions one by one'),
                const SizedBox(height: 8),
                const _Traditions(),
                for (final section in winterFeastsSections) ...[
                  const SizedBox(height: 28),
                  _Heading(section.title),
                  const SizedBox(height: 8),
                  MarkdownNote(section.text, style: text.bodyLarge),
                ],
                const SizedBox(height: 28),
                _Heading('The witnesses in order'),
                const SizedBox(height: 8),
                for (final (date, what) in winterFeastsWitnesses)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 96,
                          child: Text(
                            date,
                            style: text.labelLarge?.copyWith(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: MarkdownNote(what, style: text.bodyMedium),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 28),
                _Heading('Sources'),
                const SizedBox(height: 8),
                MarkdownNote(winterFeastsSources, style: text.bodyMedium),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      title,
      style: Theme.of(
        context,
      ).textTheme.headlineSmall?.copyWith(fontFamily: 'Cardo'),
    ),
  );
}

/// Every tradition, by feast, each opening to where it comes from; the marks
/// say how firmly it is tied to the nations' feasts.
class _Traditions extends StatefulWidget {
  const _Traditions();

  @override
  State<_Traditions> createState() => _TraditionsState();
}

class _TraditionsState extends State<_Traditions> {
  WinterFeast _feast = WinterFeast.christmas;
  TraditionOrigin? _origin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ofFeast = [
      for (final t in winterTraditions)
        if (t.feast == _feast) t,
    ];
    final shown = [
      for (final t in ofFeast)
        if (_origin == null || t.origin == _origin) t,
    ];
    final quiet = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SegmentedButton<WinterFeast>(
          segments: const [
            ButtonSegment(
              value: WinterFeast.christmas,
              label: Text('Christmas'),
            ),
            ButtonSegment(
              value: WinterFeast.chanukkah,
              label: Text('Chanukkah'),
            ),
          ],
          selected: {_feast},
          showSelectedIcon: false,
          onSelectionChanged: (s) => setState(() {
            _feast = s.single;
            _origin = null;
          }),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final origin in TraditionOrigin.values)
              if (ofFeast.any((t) => t.origin == origin))
                FilterChip(
                  label: Text(
                    '${origin.label} '
                    '${ofFeast.where((t) => t.origin == origin).length}',
                  ),
                  selected: _origin == origin,
                  onSelected: (on) =>
                      setState(() => _origin = on ? origin : null),
                ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          _origin?.meaning ??
              'Tap a tradition for where it comes from, or a mark for only '
                  'those of its kind.',
          style: quiet,
        ),
        const SizedBox(height: 4),
        for (final t in shown)
          ExpansionTile(
            key: ValueKey((t.feast, t.name)),
            tilePadding: const EdgeInsets.symmetric(horizontal: 4),
            childrenPadding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            title: Text(t.name),
            subtitle: Text(
              t.origin.label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: switch (t.origin) {
                  TraditionOrigin.adopted ||
                  TraditionOrigin.pagan => theme.colorScheme.error,
                  TraditionOrigin.likely => theme.colorScheme.tertiary,
                  TraditionOrigin.own => theme.colorScheme.primary,
                  _ => theme.colorScheme.onSurfaceVariant,
                },
              ),
            ),
            children: [MarkdownNote(t.text, style: theme.textTheme.bodyLarge)],
          ),
      ],
    );
  }
}

/// One point on which the two feasts are set beside each other.
class _Compared extends StatelessWidget {
  const _Compared(this.row);

  final WinterFeastsComparison row;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget side(String name, String what) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          MarkdownNote(what, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              row.point,
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 6),
            if (row.nations case final nations?) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: DefaultTextStyle.merge(
                  style: TextStyle(
                    color: theme.colorScheme.onTertiaryContainer,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'The nations',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onTertiaryContainer,
                        ),
                      ),
                      const SizedBox(height: 2),
                      MarkdownNote(
                        nations,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onTertiaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                side('Christmas', row.christmas),
                const SizedBox(width: 16),
                side('Chanukkah', row.chanukkah),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

typedef WinterFeastsComparison = ({
  String point,
  String? nations,
  String christmas,
  String chanukkah,
});

typedef WinterFeastsSection = ({String title, String text});

const winterFeastsIntro =
    'Neither feast is commanded in Scripture, and both have taken in '
    'customs of the nations.\n\n- **Christmas** took over much of the '
    'pagan midwinter. Presents, candles, greenery, feasting and '
    'gambling all belonged to the Saturnalia and the New Year first, '
    'and believers were already joining in those feasts about AD 200, '
    'before any feast of Christ’s birth is recorded. In Norway the '
    'pagan Yule was moved onto Christmas by law. Its day is the '
    'birthday of the Unconquered Sun, though whether it was chosen for '
    'that is disputed.\n- **Chanukkah** began as the opposite: the '
    'altar of Yahweh dedicated again on the day it had been defiled by '
    'a pagan sacrifice. But several of the customs it is kept with today '
    'are borrowed. The dreidel is a European gambling top with German '
    'rules, the doughnuts are German, and the usual tune of Maʿoz Tzur is '
    'a German folk song. The eight lights and the miracle of the oil are '
    'not in the first record either.\n\n'
    'The borrowing has grown with time. The first Chanukkah had sacrifices, '
    'psalms and branches, as at Tabernacles. The gambling top had joined it by '
    'about the eighteenth century, and in modern times the doughnuts, the '
    'nightly presents and even a decorated tree. The last two come from '
    'Christmas, which had itself taken over so much of the pagan midwinter.\n\n'
    'There is a deep irony in this. The feast that celebrates the cleansing of '
    'Yahweh’s altar from pagan sacrifice, and the refusal of the nations’ '
    'ways, has age by age taken on more of the customs of the nations: '
    'among them midwinter presents and gambling, which were kept at the '
    'Saturnalia long before.';

const List<WinterFeastsComparison> winterFeastsCompared = [
  (
    point: 'The day',
    nations:
        '**25 December:** the birthday of the Unconquered Sun. '
        '**25 Kislev:** Antiochus’s sacrifice on the idol altar. The '
        '**Saturnalia** ran 17–23 December, the **Kalends** from 1 January, '
        'and **Yule** fell at midwinter.',
    christmas: '25 December, the solstice in the Roman reckoning',
    chanukkah:
        '25th of the ninth month (Kislev), by the moon, so it moves against '
        'the solstice',
  ),
  (
    point: 'First recorded',
    nations:
        'The Saturnalia long before Christ; a feast of the Sun on '
        '25 December only in 354; Yule by Bede in the eighth century, and '
        'the sagas later',
    christmas:
        'Rome, in a list of about AD 336, over 300 years after the birth',
    chanukkah: '1 and 2 Maccabees, within about a century of the event',
  ),
  (
    point: 'Reason given',
    nations:
        'Saturn’s golden age, when none was slave or free; the sun '
        'turning back; the new year',
    christmas: 'The birth of Christ, on a day Scripture does not give',
    chanukkah: 'The altar dedicated again on the day it was profaned',
  ),
  (
    point: 'Length',
    nations:
        '**Saturnalia**, one day grown to seven; **Kalends**, up to five; '
        '**Yule**, three. The Talmud counts the first two as eight each.',
    christmas: 'One day; twelve by the sixth century',
    chanukkah: 'Eight days, “as in the feast of the tabernacles”',
  ),
  (
    point: 'Lights',
    nations:
        'Wax candles at the **Saturnalia**; lamps all night round the '
        'houses at **Sais**; 365 lamps for **Osiris**',
    christmas: 'Candles, then lights on the tree and house',
    chanukkah:
        'In Maccabees only the temple’s own; “Lights” in Josephus; a lamp '
        'outside a shop in the Mishnah; eight, and the oil, in the Talmud',
  ),
  (
    point: 'Game',
    nations:
        'Dice, allowed even to slaves at the **Saturnalia**, and played at '
        'home at the **Kalends**',
    christmas: 'The teetotum, a gambling top, in Britain and Ireland',
    chanukkah: 'The dreidel, a top of the same kind with Hebrew letters',
  ),
  (
    point: 'In Scripture',
    nations: null,
    christmas: 'The birth, but no feast of it',
    chanukkah: 'Named once, at [John 10:22](haqor:/John.10.22)',
  ),
];

const List<WinterFeastsSection> winterFeastsSections = [
  (
    title: 'What the nations kept',
    text:
        '**The Saturnalia** began on 17 December and came to run to the 23rd. '
        'Macrobius tells of the wax candles given at it, which some explained '
        'as the coming out of darkness “to the light” (*Saturnalia* 1.7.32), '
        'and of the little clay figures sold for it (1.11.49). In Lucian '
        'Saturn himself lists its business: “Drinking and being drunk, noise '
        'and games and dice, appointing of kings and feasting of slaves”.\n\n'
        '**The Unconquered Sun.** The Roman calendar of 354 has at 25 December '
        '*N·INVICTI·CM·XXX*: the birthday of the Unconquered, thirty races '
        'ordered. In 362 the emperor Julian says that at the end of Saturn’s '
        'month “we celebrate in honour of Helios the most splendid games, and '
        'we dedicate the festival to the Invincible Sun”. Macrobius likens '
        'the sun at the winter solstice, when the day is shortest, to an '
        'infant, and says the Egyptians brought such an image out of the '
        'shrine on a set day (1.18.10).\n\n'
        '**The New Year** (the Kalends of January) followed, with its own '
        'gifts.\n\n'
        'It is often said that Aurelian founded the Sun’s birthday on '
        '25 December in 274. He did honour the Sun with games, but the '
        'calendar of 354 is the oldest record that puts a feast of the Sun on '
        'that day.',
  ),
  (
    title: 'Christmas: how the day was chosen',
    text:
        '**Scripture gives no date.** Luke has shepherds “abiding in the '
        'field, keeping watch over their flock by night” ([Luke '
        '2:8](haqor:/Luke.2.8)), and no writer says when in the year it '
        'was. The birthdays Scripture describes being kept with a feast '
        'are Pharaoh’s ([Gen 40:20](haqor:/Gen.40.20)) and Herod’s '
        '([Mark 6:21](haqor:/Mark.6.21)).\n\n**The earliest writers name '
        'days, but no feast.** About AD 200 Clement of Alexandria '
        'reports some who set the birth at 25 Pachon, in May. '
        'Tertullian, at about the same time, mentions no feast of the '
        'birth, but does complain that believers were joining in the '
        'Roman ones:\n\n> By us, to whom Sabbaths are strange … the '
        'Saturnalia and New-year’s and Midwinter’s festivals and '
        'Matronalia are frequented; presents come and go.\n\n**Then it '
        'appears on the Sun’s day.** The book of 354 that lists the '
        'birthday of the Unconquered also lists, at the head of its '
        'martyrs, “25 December, Christ born in Bethlehem of Judea”. That '
        'list is thought to go back to 336.\n\n**For the day being taken '
        'from the Sun:**\n\n- Writers knew the two fell together and '
        'answered it. One early sermon says: “they call it the ‘Birthday '
        'of the Unconquered’ … Or, if they say that it is the birthday '
        'of the Sun, He is the Sun of Justice.”\n- About 450 Leo of Rome '
        'speaks of some who honoured the day “not so much from the '
        'nativity of Christ as … from the rising of the new sun”, and of '
        'believers who turned on the steps of Peter’s basilica to “bow '
        'themselves towards the rising sun”. Compare the men at the door '
        'of the temple in Ezekiel’s vision ([Ezek '
        '8:16](haqor:/Ezek.8.16)). This shows what the day meant to '
        'some, not why it was chosen.\n- A note in the margin of a work '
        'of Dionysius bar Salibi, a Syriac writer of the twelfth '
        'century, says outright that the feast was moved from 6 January '
        'to 25 December because the pagans kept the Sun’s birthday then '
        'with lights. Its writer is unknown, and wrote many centuries '
        'after the events.\n\n**For a reckoning instead:**\n\n- '
        'Christians were reckoning such days before any sure record of '
        'Christmas. Tertullian puts the death of Christ on 25 March. A '
        'writer of 243 puts his birth on 28 March, as the day the sun '
        'was made. A passage of Hippolytus, of the early third century, '
        'has 25 December itself, but its wording is disputed.\n- '
        'Augustine says Christ was believed to have been conceived on 25 '
        'March, “upon which day also He suffered”, and by tradition born '
        'on 25 December, and counts 276 days between (*On the Trinity* '
        '4.5).\n- The Sun’s feast and the birth of Christ are first '
        'recorded on that day in the same book, so the record does not '
        'show which came first.\n\nThe two do not exclude each other. '
        'The same early sermon that answers the Sun’s birthday also '
        'makes the reckoning from 25 March, and sets the conceptions and '
        'births of John and Jesus at the equinoxes and solstices of the '
        'Roman year.',
  ),
  (
    title: 'Christmas: how older customs went on',
    text:
        'Two ways are on record. One is by the people: Tertullian, '
        'Asterius, Leo and Martin of Braga all complain of believers who '
        'went on keeping pagan feasts or rites. The other is by policy. '
        'In 601 Gregory of Rome wrote of the English that their temples '
        'should be kept and only the idols destroyed, and that because '
        'they were used to killing oxen to devils “some solemnity must '
        'be substituted for them”. He names dedications and martyrs’ '
        'days, not Christmas. In Norway, the saga says, King Hakon moved '
        'Yule itself onto Christmas by law.\n\nSome Christians have also '
        'refused the feast: the Puritan Parliament of England banned it '
        'in 1647.',
  ),
  (
    title: 'Chanukkah: the day and its cause',
    text:
        'Antiochus had an idol altar set up on the altar of Yahweh on 15 '
        'Kislev, and “the five and twentieth day of the month they did '
        'sacrifice upon the idol altar” (1 Maccabees 1:54, 59). When '
        'Judas had cleansed the temple the new altar was dedicated on '
        'that same day of the year:\n\n> Look, at what time and what day '
        'the heathen had profaned it, even in that was it dedicated with '
        'songs … And so they kept the dedication of the altar eight '
        'days. (1 Maccabees 4:54–56)\n\n2 Maccabees 10:5 and Josephus '
        'give the same day. They differ on the years: three by 1 '
        'Maccabees and Josephus, two by 2 Maccabees 10:3. None of them '
        'says in so many words that Judas chose the day, but all make '
        'much of its being the same. There was “very great gladness among '
        'the people, for that the reproach of the heathen was put away”, '
        'and Judas and the congregation appointed the days to be kept '
        'yearly (1 Maccabees 4:58–59).'
        '\n\n**Why the eight days?** 2 Maccabees 10:6 says it '
        'was “as in the feast of the tabernacles”, which they had lately '
        'kept as fugitives in the mountains; a letter at the front of '
        'the book even calls it “the feast of tabernacles in the month '
        'Casleu”, that is, Kislev (1:9). Scripture has patterns near it: '
        'Solomon’s seven days of dedicating the altar were joined to the '
        'seven of that feast ([2 Chr 7:9](haqor:/2Chr.7.9)), and '
        'Hezekiah’s priests took eight days to sanctify the house of '
        'Yahweh ([2 Chr 29:17](haqor:/2Chr.29.17)).\n\n**Was the time of '
        'year marked before?** In Israel, yes: Haggai marks the '
        'twenty-fourth of the ninth month, from the day “that the '
        'foundation of Yahweh’s temple was laid” ([Hag '
        '2:18](haqor:/Hag.2.18)). Whether Judas had this in mind is not '
        'said.',
  ),
  (
    title: 'Chanukkah: is it the same midwinter feast?',
    text:
        '**What points that way:**\n\n- *A pagan rite on the day.* The '
        'sacrifice of 25 Kislev came first. Whether that day was already a '
        'yearly pagan feast is not recorded. The Jews were also forced to '
        'eat of the sacrifices “in the day of the king’s birth every '
        'month”, and at the feast of Bacchus “to go in procession to '
        'Bacchus, carrying ivy” (2 Maccabees 6:7); neither is dated.\n- '
        '*The branches.* At the first Chanukkah they carried “branches, '
        'and fair boughs, and palms” (10:7). The Greek for the first is '
        '*thyrsoi*, the name of the wands of Bacchus. The writer may be '
        'answering the ivy; but Greek-speaking Jews also used the word of '
        'the branches of Tabernacles.\n- *A Talmudic account of '
        'midwinter.* The Talmud (Avodah Zarah 8a) says the Saturnalia and '
        'Kalends are each eight days about the solstice. Adam saw the days '
        'shorten, fasted eight days, and when they lengthened feasted '
        'eight: “he fixed them for the sake of Heaven, but the [heathens] '
        'appointed them for the sake of idolatry”. Here an eight-day '
        'midwinter feast is held to be older than its pagan form. But the '
        'passage does not name Chanukkah.\n\n**What points away:**\n\n- '
        'The oldest accounts give a cause in history: the worship of '
        'Yahweh restored after the nations’ worship had been forced on his '
        'house.\n- The date is by the moon. It can fall from late November '
        'to late December, so it is not a feast of the solstice itself.\n- '
        'The eight days are explained from Tabernacles, not the sun. The '
        'school of Shammai even lit eight lamps and went *down* to one; '
        'one reason given is the bullocks of that feast, fewer each day '
        '(Shabbat 21b; [Num 29:13–32](haqor:/Num.29.13-32)).\n- It is '
        'recorded centuries before any feast of the Sun on 25 December, '
        'and nothing found joins the two.\n\nSo Chanukkah did not begin as '
        'a pagan feast, but as the undoing of a pagan rite. What it shares '
        'with the nations’ midwinter came later, as its people took up the '
        'customs around them: the gambling top, the doughnuts, the '
        'presents. Christmas took up far more of it.',
  ),
  (
    title: 'Chanukkah: the eight lights',
    text:
        '**They are not in the early record.** 1 and 2 Maccabees give '
        'eight *days*, with sacrifices, songs and branches, but no eight '
        'lights and no miracle of oil. The only lamps are those of the '
        'temple’s own lampstand, lit again before the feast began: “the '
        'lamps that were upon the candlestick they lighted, that they '
        'might give light in the temple” (1 Maccabees 4:50). The '
        'lampstand of the law has seven lamps, not eight ([Exod '
        '25:37](haqor:/Exod.25.37)).\n\n**How they come in:**\n\n- A '
        'letter in 2 Maccabees (1:18–36) joins the feast to a story of '
        '*fire*: the altar fire hidden at the exile, and kindled again '
        'for Nehemiah when the sun shone on it. It says nothing of '
        'lamps.\n- About AD 94 Josephus knows the name Lights but not '
        'the reason: “I suppose the reason was, because this liberty '
        'beyond our hopes appeared to us.” He mentions no miracle and no '
        'custom of lamps.\n- By about 200 the Mishnah takes for granted '
        'a Chanukkah lamp set outside a shop (Bava Kamma 6:6). It does '
        'not say how many were lit.\n- The Talmud says one light for the '
        'whole household is enough. It also reports two Jewish schools, '
        'of about the first century: Hillel’s lit one on the first night '
        'and went up to eight, and Shammai’s began with eight and went '
        'down to one.\n- The small jar of oil that burned eight days is '
        'told there (Shabbat 21b) and in the notes to the Scroll of '
        'Fasts, centuries after the event. How old the story was by then '
        'is not known.\n\nWhere the custom of eight lights came from is '
        'not recorded.',
  ),
  (
    title: 'Chanukkah: the dreidel',
    text:
        'The dreidel is a four-sided top, spun for stakes. It is a '
        'Jewish form of a European gambling top, in English the '
        '*teetotum*, which is mentioned from about 1500 and was a '
        'favourite at Christmas in England and Ireland.\n\nThe letters '
        'are the rules of the game, from German by way of Yiddish:\n\n- '
        'נ *nun*: *nichts*, nothing\n- ג *gimel*: *ganz*, take all\n- ה '
        '*he*: *halb*, take half\n- ש *shin*: *stell ein*, put in\n\nThe '
        'English top had the same four rules, marked T, H, P and N: take '
        'all, half, put down and nothing. The Hebrew reading, נֵס '
        'גָּדוֹל הָיָה שָׁם (*nes gadol hayah sham*, “a great miracle '
        'happened there”), was fitted to the letters afterwards. In '
        'Israel the ש is often a פ, for פֹּה (*poh*, “here”).\n\n**How '
        'it came to Chanukkah is not known.** By the seventeenth century '
        'some Jews of Europe did not study the Torah on Christmas Eve '
        '(*Nittel Nacht*), and games are mentioned that night soon '
        'after. Some suggest the top passed that way from the one season '
        'to the other, but no record says so.\n\nThe story that children '
        'under Antiochus hid their study of the Torah behind the game is '
        'a late one: Stephen Winick, who looked for its source, found '
        'nothing before 1890.\n\n'
        'David Golinkin, a rabbi, sees the irony: to celebrate “our victory '
        'over cultural assimilation, we play the dreidel game, which is an '
        'excellent example of cultural assimilation!” He adds that there is “a '
        'world of difference between imitating non-Jewish games and worshiping '
        'idols”.',
  ),
  (
    title: 'What Scripture says of such days',
    text:
        '- **Yahweh appointed his own.** “These are my feasts” '
        '([Lev 23:2](haqor:/Lev.23.2)): neither of these is among them.\n'
        '- **Not by the nations’ pattern.** Israel was not to ask “How did '
        'these nations serve their gods? even so will I do likewise” '
        '([Deut 12:30–31](haqor:/Deut.12.30-31)).\n'
        '- **A feast of man’s devising.** Jeroboam kept one “like unto the '
        'feast that is in Judah”, in a month “which he had devised of his own '
        'heart” ([1 Kgs 12:32–33](haqor:/1Kgs.12.32-33)).\n'
        '- **Yet days were added.** Purim was appointed by the Jews in Esther’s '
        'day ([Esth 9:27–28](haqor:/Esth.9.27-28)), and Jesus walked in the '
        'temple at the Dedication, “and it was winter” '
        '([John 10:22–23](haqor:/John.10.22-23)). John says he was there, and '
        'not that he kept it or spoke against it.\n'
        '- **Not adding to the law.** “Ye shall not add unto the word which I '
        'command you” ([Deut 4:2](haqor:/Deut.4.2)). A day men keep in '
        'memory is one thing; to say Yahweh commanded it is another.\n'
        '- **To the ecclesias.** Paul feared for those who “observe days, and '
        'months, and times, and years” ([Gal 4:10–11](haqor:/Gal.4.10-11)), '
        'and also wrote “Let every man be fully persuaded in his own mind” '
        '([Rom 14:5–6](haqor:/Rom.14.5-6)).\n'
        '- **What Christ commanded** was the bread and the cup, “in remembrance '
        'of me”: “ye do shew the Lord’s death till he come” '
        '([1 Cor 11:24–26](haqor:/1Cor.11.24-26)).',
  ),
];

/// The date of each witness, and what it says.
const winterFeastsWitnesses = [
  ('520 BC', 'Haggai marks the 24th of the ninth month.'),
  ('167 BC', 'Antiochus’s sacrifice on the idol altar, 25 Kislev.'),
  ('164 BC', 'The altar dedicated again, on the same day.'),
  (
    '124 BC',
    'A letter urges the Jews of Egypt to keep the days (2 Macc 1:1–10).',
  ),
  ('c. AD 30', 'Jesus in the temple at the Dedication (John 10:22).'),
  ('c. 94', 'Josephus: “we celebrate this festival, and call it Lights”.'),
  ('c. 200', 'The Mishnah: a Chanukkah lamp outside a shop.'),
  ('c. 200', 'Clement: some set the birth of Christ in May.'),
  (
    'c. 200',
    'Tertullian: believers are keeping the Saturnalia; Christ died on '
        '25 March.',
  ),
  ('243', 'A reckoning puts the birth of Christ on 28 March.'),
  (
    '354',
    'Rome: one book has the birth of Christ and the birthday of the '
        'Unconquered, both at 25 December; the first from a list of about 336.',
  ),
  ('362', 'Julian: games to the Invincible Sun after the Saturnalia.'),
  ('c. 410', 'Augustine: conceived 25 March, born 25 December.'),
  ('c. 450', 'Leo rebukes believers bowing to the rising sun.'),
  ('c. 500', 'The Talmud: the cruse of oil; Adam’s eight days at midwinter.'),
  ('601', 'Gregory: substitute solemnities for the pagan sacrifices.'),
  ('12th c. on', 'A marginal note: the feast was moved to the Sun’s day.'),
  ('c. 1500', 'The teetotum first mentioned in English.'),
  ('1605', 'Decorated fir trees in the rooms of Strasbourg.'),
];

const winterFeastsSources =
    'Maccabees, the Talmud and the later writers are cited as history, not as '
    'Scripture.\n\n'
    '- [1 Maccabees](https://en.wikisource.org/wiki/Bible_%28King_James%29/1_Maccabees) '
    'and [2 Maccabees](https://en.wikisource.org/wiki/Bible_%28King_James%29/2_Maccabees), '
    'King James Version\n'
    '- [Josephus, *Antiquities* 12.7.6–7](https://www.gutenberg.org/files/2848/2848-h/2848-h.htm), '
    'Whiston\n'
    '- Talmud, [Shabbat 21b](https://halakhah.com/shabbath/shabbath_21.html) and '
    '[Avodah Zarah 8a](https://halakhah.com/zarah/zarah_8.html), and the '
    'Mishnah in [Bava Kamma 62b](https://halakhah.com/babakamma/babakamma_62.html), '
    'Soncino\n'
    '- [Lucian, *Saturnalia*](https://www.gutenberg.org/ebooks/47242), Fowler\n'
    '- [The calendar of 354](https://www.tertullian.org/fathers/chronography_of_354_06_calendar.htm) '
    'and [its list of martyrs](https://www.tertullian.org/fathers/chronography_of_354_12_depositions_martyrs.htm)\n'
    '- [Julian, *Hymn to King Helios*](https://en.wikisource.org/wiki/Hymn_to_King_Helios), '
    'Wright\n'
    '- [Macrobius, *Saturnalia* 1](https://penelope.uchicago.edu/Thayer/L/Roman/Texts/Macrobius/Saturnalia/1%2A.html), '
    'in Latin\n'
    '- [Clement, *Stromata* 1.21](https://www.newadvent.org/fathers/02101.htm)\n'
    '- [Tertullian, *On Idolatry* 14](https://www.newadvent.org/fathers/0302.htm)\n'
    '- Tertullian, [*An Answer to the Jews* 8](https://www.newadvent.org/fathers/0308.htm); '
    '[*De Pascha Computus* 19, of 243](https://penelope.uchicago.edu/encyclopaedia_romana/calendar/invictus.html); '
    '[the text of Hippolytus](https://roger-pearse.com/weblog/2010/01/12/the-text-tradition-of-hippolytus-commentary-on-daniel/)\n'
    '- The early sermon, [*On the Solstices and Equinoxes*](https://www.roger-pearse.com/weblog/wp-content/uploads/2022/02/De-Solstitiis-et-Aequinoctiis-Image-2022.pdf), '
    'Image; its words on the Sun’s birthday as in the '
    '[Catholic Encyclopedia](https://www.newadvent.org/cathen/03724b.htm)\n'
    '- [Asterius, *Against the Kalends*](https://www.tertullian.org/fathers/asterius_04_sermon4.htm)\n'
    '- [The note in bar Salibi](https://roger-pearse.com/weblog/2023/12/21/scriptor-syrus-the-scholiast-on-dionysius-bar-salibi-oft-quoted-but-from-where/)\n'
    '- [Augustine, *On the Trinity* 4.5](https://www.newadvent.org/fathers/130104.htm)\n'
    '- Leo, [Sermon 22](https://www.newadvent.org/fathers/360322.htm) and '
    '[Sermon 27](https://www.newadvent.org/fathers/360327.htm)\n'
    '- [Gregory’s letter to Mellitus](https://sourcebooks.fordham.edu/source/bede1.asp), '
    'in Bede\n'
    '- [Herodotus 2.62](https://www.gutenberg.org/files/2707/2707-h/2707-h.htm), '
    'Macaulay\n'
    '- The dreidel: David Golinkin, '
    '[“The Origin of the Dreidel”](https://www.myjewishlearning.com/article/the-origin-of-the-dreidel/), '
    'and Stephen Winick, '
    '[Library of Congress](https://blogs.loc.gov/folklife/2022/12/the-truth-behind-the-hanukkah-dreidel-metafolklore-play-and-spin/)\n'
    '- The lamps of Osiris: [Wikipedia, “Lychnapsia”](https://en.wikipedia.org/wiki/Lychnapsia)\n'
    '- [Pliny, *Natural History* 16.95](https://www.perseus.tufts.edu/hopper/text?doc=Plin.+Nat.+16.95&fromdoc=Perseus%3Atext%3A1999.02.0137)\n'
    '- [Martin of Braga, *On the Correction of Rustics* 16](https://roger-pearse.com/weblog/2014/01/08/an-english-translation-of-martin-of-bragas-de-correctione-rusticorum), '
    'Graham\n'
    '- [The Saga of Hakon the Good](https://www.gutenberg.org/files/598/598-h/598-h.htm), '
    'in the *Heimskringla*\n'
    '- The customs of the Saturnalia not in Macrobius or Lucian: '
    '[Wikipedia, “Saturnalia”](https://en.wikipedia.org/wiki/Saturnalia)\n'
    '- Libanius, at second hand, and the tree of 1605: in '
    '[Clement Miles, *Christmas in Ritual and Tradition*](https://www.gutenberg.org/files/19098/19098-h/19098-h.htm) (1912)\n'
    '- The dates of most later customs are from the Wikipedia article on '
    'each, and are not checked further';
