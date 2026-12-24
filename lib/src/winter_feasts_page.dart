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
    'Neither feast is commanded in Scripture. Both fall about midwinter, both '
    'are kept with lights, and both are tied to a day the nations were already '
    'keeping. But the tie is not the same for each.\n\n'
    '- **Christmas** shares its date with the birthday of the Unconquered Sun, '
    'and its customs with the Saturnalia and the New Year. That the date was '
    '*taken* from the Sun is likely, but not directly recorded at the time.\n'
    '- **Chanukkah** is on its day *because of* a pagan rite: it undoes one '
    'done on that same day. Its oldest accounts make it a feast against the '
    'nations’ worship. That it also continues an older midwinter feast is an '
    'inference, and no ancient source says so. Its eight lights are not in '
    'the earliest record, and its dreidel is a Christmas game.';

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
    chanukkah: 'The altar dedicated again after three years',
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
        'None in Maccabees but the temple’s own; “Lights” in Josephus; eight, '
        'and the miracle of the oil, in the Talmud',
  ),
  (
    point: 'Game',
    nations:
        'Dice, allowed even to slaves at the **Saturnalia**, and played at '
        'home at the **Kalends**',
    christmas: 'The teetotum, a gambling top',
    chanukkah: 'The dreidel, the same top with Hebrew letters',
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
        'Macrobius tells of the wax candles sent as gifts at it, which some '
        'explained as the coming out of darkness “to the light” '
        '(*Saturnalia* 1.7.32), and of the little clay figures sold for it '
        '(1.11.49).\n\n'
        '**The Unconquered Sun.** The Roman calendar of 354 has at 25 December '
        '*N·INVICTI·CM·XXX*: the birthday of the Unconquered, thirty races '
        'ordered. In 362 the emperor Julian says that at the end of Saturn’s '
        'month “we celebrate in honour of Helios the most splendid games, and '
        'we dedicate the festival to the Invincible Sun”. Macrobius says the '
        'Egyptians brought the sun out of the shrine at the winter solstice as '
        'an infant, the day then being shortest (1.18.10).\n\n'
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
        'field, keeping watch over their flock by night” '
        '([Luke 2:8](haqor:/Luke.2.8)), and no writer says when in the year it '
        'was. The birthdays Scripture does describe being feasted are '
        'Pharaoh’s ([Gen 40:20](haqor:/Gen.40.20)) and Herod’s '
        '([Mark 6:21](haqor:/Mark.6.21)).\n\n'
        '**At first there was no feast.** About AD 200 Clement of Alexandria '
        'reports some who set the birth at 25 Pachon, in May. Tertullian, '
        'at about the same time, has no feast of the birth, but does complain '
        'that believers were keeping the nations’ ones:\n\n'
        '> By us, to whom Sabbaths are strange … the Saturnalia and New-year’s '
        'and Midwinter’s festivals and Matronalia are frequented; presents '
        'come and go.\n\n'
        'So the customs were among believers before the feast was.\n\n'
        '**Then it appears on the Sun’s day.** The same book that lists the '
        'birthday of the Unconquered also lists, at the head of its martyrs, '
        '“25 December, Christ born in Bethlehem of Judea”. That list is '
        'thought to go back to 336.\n\n'
        '**For the date being taken from the Sun:**\n\n'
        '- Writers of the time knew the two fell together and made use of it. '
        'One early sermon says: “they call it the ‘Birthday of the '
        'Unconquered’ … Or, if they say that it is the birthday of the Sun, He '
        'is the Sun of Justice.”\n'
        '- About 450 Leo of Rome speaks of some who honoured the day “not so '
        'much from the nativity of Christ as … from the rising of the new '
        'sun”, and of believers who turned on the steps of Peter’s basilica to '
        '“bow themselves towards the rising sun”. Ezekiel saw the same at '
        'the door of the temple ([Ezek 8:16](haqor:/Ezek.8.16)).\n'
        '- A note on a manuscript of the Syriac writer Dionysius bar Salibi '
        'says outright that the feast was moved from 6 January to 25 December '
        'because the pagans kept the Sun’s birthday then with lights. But he '
        'died in 1171, some eight hundred years after the change.\n\n'
        '**Against it, or for another cause:**\n\n'
        '- Augustine gives a reckoning instead. Christ was believed conceived '
        'on 25 March, “upon which day also He suffered”, and nine months on is '
        '25 December (*On the Trinity* 4.5).\n'
        '- The Sun’s feast and the birth of Christ are first recorded on that '
        'day in the same book, so the record alone does not show which came '
        'first.\n\n'
        'The two causes do not exclude each other: 25 March and 25 December '
        'were themselves the equinox and solstice of the Roman reckoning, so '
        'even the sum rests on the sun’s year.',
  ),
  (
    title: 'Christmas: how the customs came over',
    text:
        'Two ways are on record. One is by the people: Tertullian, Asterius, '
        'Leo and Martin of Braga all complain of believers who went on '
        'keeping the old feasts. The other is by policy. In 601 Gregory of '
        'Rome wrote of the English that their temples should be kept and only '
        'the idols destroyed, and that because they were used to killing oxen '
        'to devils “some solemnity must be substituted for them”. He names '
        'dedications and martyrs’ days, not Christmas. In Norway King Hakon '
        'moved Yule itself onto Christmas by law.\n\n'
        'It has also been refused. In 1647 the Puritan Parliament of England '
        'banned the feast, as having no warrant in Scripture.',
  ),
  (
    title: 'Chanukkah: the day and its cause',
    text:
        'Antiochus had an idol altar built on the altar of Yahweh, and '
        '“the five and twentieth day of the month they did sacrifice upon the '
        'idol altar” (1 Maccabees 1:59). Three years later Judas chose the '
        'same day to undo it:\n\n'
        '> Look, at what time and what day the heathen had profaned it, even '
        'in that was it dedicated with songs … And so they kept the dedication '
        'of the altar eight days. (1 Maccabees 4:54–56)\n\n'
        '2 Maccabees 10:5 and Josephus say the same. So the *day* does come '
        'from a pagan rite, but as its answer: “the reproach of the heathen '
        'was put away”.\n\n'
        '**Why the eight days?** 2 Maccabees 10:6 says it was “as in the feast '
        'of the tabernacles”, missed that year while they hid in the '
        'mountains; an earlier letter even calls it “the feast of tabernacles '
        'in the month Casleu” (1:9). Scripture has near patterns: Solomon '
        'dedicated the altar at that feast ([2 Chr 7:9](haqor:/2Chr.7.9)), and '
        'Hezekiah’s priests cleansed the house of Yahweh in eight days '
        '([2 Chr 29:17](haqor:/2Chr.29.17)).\n\n'
        '**Why that time of year?** Haggai had already marked the '
        'twenty-fourth of the ninth month, from the day “that the foundation '
        'of Yahweh’s temple was laid” ([Hag 2:18](haqor:/Hag.2.18)). The '
        'books of Maccabees do not mention it, but it is a cause for the '
        'season from within Israel.',
  ),
  (
    title: 'Chanukkah: is it the same midwinter feast?',
    text:
        '**What points that way:**\n\n'
        '- *The day was the nations’ first.* The Jews were forced to eat of '
        'the sacrifices “in the day of the king’s birth every month”, and at '
        'the feast of Bacchus “to go in procession to Bacchus, carrying ivy” '
        '(2 Maccabees 6:7). The verse does not say when in the year that '
        'feast was.\n'
        '- *The branches.* At the first Chanukkah they carried “branches, and '
        'fair boughs, and palms” (10:7). The Greek for the first is *thyrsoi*, '
        'the name of the wands of Bacchus. It may be a deliberate answer to '
        'the ivy; but Greek-speaking Jews also used the word of the branches '
        'of Tabernacles.\n'
        '- *The lights*, which the oldest record does not explain (see below).\n'
        '- *The rabbis’ own story of midwinter.* The Talmud (Avodah Zarah 8a) '
        'says the Saturnalia and Kalends are each eight days about the '
        'solstice. Adam saw the days shorten, fasted eight days, and when they '
        'lengthened feasted eight: “he fixed them for the sake of Heaven, but '
        'the [heathens] appointed them for the sake of idolatry”. Here an '
        'eight-day midwinter feast is held to be older than its pagan form. '
        'But the passage does not name Chanukkah.\n\n'
        '**What points away:**\n\n'
        '- The oldest accounts give a cause in history, and it is '
        'hostile to the nations’ worship.\n'
        '- The date is by the moon. It can fall from late November to late '
        'December, so it is not a feast of the solstice itself.\n'
        '- The eight days are explained from Tabernacles, not the sun. The '
        'house of Shammai even lit eight lamps and went *down* to one, after '
        'the bullocks of that feast (Shabbat 21b; '
        '[Num 29:13–32](haqor:/Num.29.13-32)).\n'
        '- It is older than any record of a feast of the Sun on 25 December, '
        'so it cannot have been drawn from that one.\n\n'
        'So the two can be set side by side as feasts men appointed at '
        'midwinter, each answering a pagan day. To call Chanukkah the *same* '
        'pagan tradition goes further than the sources do.',
  ),
  (
    title: 'Chanukkah: the eight lights',
    text:
        '**They are not in the early record.** 1 and 2 Maccabees give eight '
        '*days*, with sacrifices, songs and branches, but no eight lights and '
        'no miracle of oil. The only lamps are those of the temple’s own '
        'lampstand, lit again before the feast began: “the lamps that were '
        'upon the candlestick they lighted, that they might give light in the '
        'temple” (1 Maccabees 4:50). That lampstand had seven lamps, not eight '
        '([Exod 25:37](haqor:/Exod.25.37)).\n\n'
        '**How they come in:**\n\n'
        '- About AD 94 Josephus knows the name Lights but not the reason: '
        '“I suppose the reason was, because this liberty beyond our hopes '
        'appeared to us.” He mentions no miracle and no custom of lamps.\n'
        '- The Talmud has the houses of Hillel and Shammai, of about the first '
        'century, differ over whether to light one lamp and go up to eight, '
        'or eight and go down to one. One light for the whole household was '
        'enough.\n'
        '- The cruse of oil that burned eight days is told only there '
        '(Shabbat 21b) and in the notes to the Scroll of Fasts, centuries '
        'after the event.\n\n'
        '**Did they come from pagan temples?** Feasts of lamps were certainly '
        'kept at them. Herodotus (2.62) describes one at Sais in Egypt, and '
        'lamps were lit for Osiris in the month of Khoiak, about December. '
        'Lights in the dark of the year were common to the nations, and the '
        'silence of Maccabees leaves room for the custom to have come from '
        'them. In the nineteenth century Ewald and Wellhausen argued that '
        '25 Kislev was already a solstice feast before Judas. But no source '
        'found for this page describes *eight* lamps in a pagan temple, or '
        'says the Jews took the custom from one. The borrowing is possible; '
        'what is shown is that the miracle is a late explanation of it.',
  ),
  (
    title: 'Chanukkah: the dreidel',
    text:
        'The dreidel is a four-sided top, spun for stakes. It is not ancient, '
        'and it came from the nations: it is the *teetotum*, a gambling top of '
        'Europe that was played above all **at Christmas** in England and '
        'Ireland, where it is mentioned from about 1500.\n\n'
        'The letters are the rules of the game, from German by way of '
        'Yiddish:\n\n'
        '- נ *nun*: *nichts*, nothing\n'
        '- ג *gimel*: *ganz*, take all\n'
        '- ה *he*: *halb*, take half\n'
        '- ש *shin*: *stell ein*, put in\n\n'
        'The English top had the same four: T, H, P and N, for take all, half, '
        'put down and nothing. The Hebrew reading, נֵס גָּדוֹל הָיָה שָׁם '
        '(*nes gadol hayah sham*, “a great miracle happened there”), was '
        'fitted to the letters afterwards. In Israel the ש is often a פ, for '
        'פֹּה (*poh*, “here”).\n\n'
        'The story that children under Antiochus hid their study of the Torah '
        'behind the game has not been found in any book before 1890.\n\n'
        'So the dreidel is the clearest case of a custom passing from the one '
        'feast’s season to the other’s.',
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
        '- **To the ecclesias.** Paul feared for those who “observe days, and '
        'months, and times, and years” ([Gal 4:10–11](haqor:/Gal.4.10-11)), '
        'and also wrote “Let every man be fully persuaded in his own mind” '
        '([Rom 14:5–6](haqor:/Rom.14.5-6)).\n'
        '- **What was commanded** to be remembered of Christ is his death: '
        '“ye do shew the Lord’s death till he come” '
        '([1 Cor 11:26](haqor:/1Cor.11.26)).',
  ),
];

/// The date of each witness, and what it says.
const winterFeastsWitnesses = [
  ('520 BC', 'Haggai marks the 24th of the ninth month.'),
  ('167 BC', 'Antiochus’s sacrifice on the idol altar, 25 Kislev.'),
  ('164 BC', 'The altar dedicated again, on the same day.'),
  ('124 BC', 'A letter asks the Jews of Egypt to keep the days (2 Macc 1:9).'),
  ('c. AD 30', 'Jesus in the temple at the Dedication (John 10:22).'),
  ('c. 94', 'Josephus: “we celebrate this festival, and call it Lights”.'),
  ('c. 200', 'Clement: some set the birth of Christ in May.'),
  ('c. 200', 'Tertullian: believers are keeping the Saturnalia.'),
  (
    '336 / 354',
    'Rome: the birth of Christ, and the birthday of the Unconquered, both at '
        '25 December.',
  ),
  ('362', 'Julian: games to the Invincible Sun after the Saturnalia.'),
  ('c. 410', 'Augustine reckons 25 December from 25 March.'),
  ('c. 450', 'Leo rebukes believers bowing to the rising sun.'),
  ('c. 500', 'The Talmud: the cruse of oil; Adam’s eight days at midwinter.'),
  ('601', 'Gregory: substitute solemnities for the pagan sacrifices.'),
  ('12th c. on', 'The note on bar Salibi: the date moved to the Sun’s day.'),
  ('c. 1500', 'The teetotum, later the dreidel, first mentioned in English.'),
  ('1605', 'The Christmas tree, at Strasbourg.'),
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
    '[Avodah Zarah 8a](https://halakhah.com/zarah/zarah_8.html), Soncino\n'
    '- [The calendar of 354](https://www.tertullian.org/fathers/chronography_of_354_06_calendar.htm) '
    'and [its list of martyrs](https://www.tertullian.org/fathers/chronography_of_354_12_depositions_martyrs.htm)\n'
    '- [Julian, *Hymn to King Helios*](https://en.wikisource.org/wiki/Hymn_to_King_Helios), '
    'Wright\n'
    '- [Macrobius, *Saturnalia* 1](https://penelope.uchicago.edu/Thayer/L/Roman/Texts/Macrobius/Saturnalia/1%2A.html), '
    'in Latin\n'
    '- [Clement, *Stromata* 1.21](https://www.newadvent.org/fathers/02101.htm)\n'
    '- [Tertullian, *On Idolatry* 14](https://www.newadvent.org/fathers/0302.htm)\n'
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
    '- Ewald and Wellhausen: as reported in the '
    '[Jewish Encyclopedia, “Ḥanukkah”](https://www.jewishencyclopedia.com/articles/7233-hanukkah); '
    'Khoiak: [Lychnapsia](https://en.wikipedia.org/wiki/Lychnapsia)\n'
    '- [Pliny, *Natural History* 16.95](https://www.perseus.tufts.edu/hopper/text?doc=Plin.+Nat.+16.95&fromdoc=Perseus%3Atext%3A1999.02.0137)\n'
    '- [Martin of Braga, *On the Correction of Rustics* 16](https://roger-pearse.com/weblog/2014/01/08/an-english-translation-of-martin-of-bragas-de-correctione-rusticorum), '
    'Graham\n'
    '- [The Saga of Hakon the Good](https://www.gutenberg.org/files/598/598-h/598-h.htm), '
    'in the *Heimskringla*\n'
    '- The customs of the Saturnalia not in Macrobius: '
    '[Wikipedia, “Saturnalia”](https://en.wikipedia.org/wiki/Saturnalia)\n'
    '- Libanius, the Kalends preachers and the tree of 1605: in '
    '[Clement Miles, *Christmas in Ritual and Tradition*](https://www.gutenberg.org/files/19098/19098-h/19098-h.htm) (1912)\n'
    '- The dates of most later customs are from the Wikipedia article on '
    'each, and are not checked further\n'
    '- At second hand, the originals not checked: the early sermon from '
    'the '
    '[Catholic Encyclopedia, “Christmas”](https://www.newadvent.org/cathen/03724b.htm); '
    'the note on bar Salibi from '
    '[Biblical Archaeology](https://www.biblicalarchaeology.org/daily/biblical-topics/new-testament/how-december-25-became-christmas/)';
