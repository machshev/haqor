import 'package:flutter/material.dart';

import 'widgets/markdown_note.dart';

/// A feast of the table: the nations' first, then the two compared.
enum TableFeast {
  saturnalia('Saturnalia', 'Rome, 17–23 December, to Saturn'),
  sun('The Sun’s birthday', 'Rome, 25 December, to the Unconquered Sun'),
  kalends('Kalends', 'The Roman New Year, from 1 January'),
  yule('Yule', 'The north, at midwinter'),
  antiochus(
    'Antiochus’s rites',
    'Forced on the Jews from 167 BC: the sacrifice of 25 Kislev, the king’s '
        'birthday each month, and the procession of Bacchus',
  ),
  lamps(
    'Egypt’s lamp feasts',
    'At Sais, and for Osiris on 22 Khoiak, about December in Roman times',
  ),
  christmas('Christmas', '25 December', nations: false),
  chanukkah('Chanukkah', 'From 25 Kislev', nations: false);

  const TableFeast(this.label, this.about, {this.nations = true});

  final String label;
  final String about;
  final bool nations;
}

/// One element and the feasts it is found in: [clear] where it is recorded
/// of that feast, early or late; [partly] where that is uncertain or indirect,
/// or it was only one part or time of it.
class FeastElement {
  const FeastElement(
    this.name, {
    required this.clear,
    this.partly = const {},
    required this.note,
  });

  final String name;
  final Set<TableFeast> clear;
  final Set<TableFeast> partly;

  /// Where each mark comes from, in Markdown.
  final String note;
}

const feastElements = [
  FeastElement(
    'At midwinter',
    clear: {
      TableFeast.saturnalia,
      TableFeast.sun,
      TableFeast.kalends,
      TableFeast.yule,
      TableFeast.christmas,
      TableFeast.chanukkah,
    },
    partly: {TableFeast.antiochus, TableFeast.lamps},
    note:
        'Of Antiochus’s rites only the sacrifice of 25 Kislev is dated '
        'to this season. Of the lamp feasts, that of Osiris was about '
        'December, and Herodotus gives no date for the one at Sais.',
  ),
  FeastElement(
    'The 25th day',
    clear: {
      TableFeast.sun,
      TableFeast.antiochus,
      TableFeast.christmas,
      TableFeast.chanukkah,
    },
    partly: {TableFeast.yule},
    note:
        'Of December for the Sun and Christmas; of Kislev, by the moon, for '
        'Antiochus and Chanukkah (1 Maccabees 1:59, 4:52). Bede says the '
        'heathen English began their year on 25 December; the Norse Yule was '
        'on another night.',
  ),
  FeastElement(
    'Eight days',
    clear: {TableFeast.chanukkah},
    partly: {TableFeast.saturnalia, TableFeast.kalends},
    note:
        'The Talmud counts eight days each for the Saturnalia and the Kalends '
        '(Avodah Zarah 8a). The Romans kept the Saturnalia for up to seven, '
        'and Libanius has the Kalends fade by the fifth.',
  ),
  FeastElement(
    'Lights',
    clear: {
      TableFeast.saturnalia,
      TableFeast.kalends,
      TableFeast.lamps,
      TableFeast.christmas,
      TableFeast.chanukkah,
    },
    partly: {TableFeast.sun},
    note:
        'Candles were lit to Saturn and given at his feast (Macrobius); '
        'houses were lit at the Kalends; at Sais lamps burned all night '
        '(Herodotus 2.62). For the Sun’s birthday lights are named only '
        'in the late note on bar Salibi. Chanukkah’s are first told of '
        'about AD 200, and its eight later still.',
  ),
  FeastElement(
    'Lights outside or at the door',
    clear: {TableFeast.lamps, TableFeast.christmas, TableFeast.chanukkah},
    partly: {TableFeast.kalends},
    note:
        'At Sais “in the open air round about the houses”, and by those '
        'who stayed at home as well; the Chanukkah lamp “by the door of '
        'one’s house on the outside” (Shabbat 21b). Tertullian has lamps '
        'at the doors of the heathen on public feasts, without naming '
        'the Kalends.',
  ),
  FeastElement(
    'Greenery and branches',
    clear: {TableFeast.kalends, TableFeast.antiochus, TableFeast.christmas},
    partly: {TableFeast.chanukkah},
    note:
        'Laurel at the Kalends (Libanius, Martin of Braga); ivy for Bacchus '
        '(2 Maccabees 6:7); “branches, and fair boughs, and palms” are recorded '
        'of the first Chanukkah (10:7), as at Tabernacles, and not since.',
  ),
  FeastElement(
    'Presents',
    clear: {
      TableFeast.saturnalia,
      TableFeast.kalends,
      TableFeast.christmas,
      TableFeast.chanukkah,
    },
    note:
        'Candles and little figures at the Saturnalia, *strenae* at the '
        'New Year. At Chanukkah they are late: money from about the '
        'seventeenth century, and other presents later still, beside '
        'Christmas.',
  ),
  FeastElement(
    'Feasting',
    clear: {
      TableFeast.saturnalia,
      TableFeast.kalends,
      TableFeast.yule,
      TableFeast.christmas,
      TableFeast.chanukkah,
    },
    partly: {TableFeast.antiochus},
    note:
        'Under Antiochus it was no free feast: the Jews were brought “by '
        'bitter constraint to eat of the sacrifices” (2 Maccabees 6:7). '
        'Judas “feasted them upon very rich and splendid sacrifices” '
        '(Josephus).',
  ),
  FeastElement(
    'Sacrifice',
    clear: {
      TableFeast.saturnalia,
      TableFeast.sun,
      TableFeast.yule,
      TableFeast.antiochus,
      TableFeast.lamps,
    },
    partly: {TableFeast.chanukkah},
    note:
        'Julian speaks of Rome’s yearly sacrifices at the feast of the '
        'Sun. At the first Chanukkah there were burnt offerings to '
        'Yahweh on the new altar (1 Maccabees 4:56), which ended with '
        'the temple.',
  ),
  FeastElement(
    'Dice and games of chance',
    clear: {
      TableFeast.saturnalia,
      TableFeast.kalends,
      TableFeast.christmas,
      TableFeast.chanukkah,
    },
    note:
        '“Noise and games and dice” at the Saturnalia (Lucian); dice at '
        'home at the Kalends (Libanius). The teetotum at Christmas and '
        'the dreidel at Chanukkah are tops of the same kind, both much '
        'later.',
  ),
  FeastElement(
    'Songs or processions',
    clear: {
      TableFeast.saturnalia,
      TableFeast.kalends,
      TableFeast.antiochus,
      TableFeast.christmas,
      TableFeast.chanukkah,
    },
    note:
        'Singing at the Saturnalia (Lucian) and in the streets on the '
        'eve of the Kalends (Libanius); the procession of Bacchus (2 '
        'Maccabees 6:7); psalms, harps and cymbals at the dedication (1 '
        'Maccabees 4:54).',
  ),
  FeastElement(
    'Drinking and toasts',
    clear: {
      TableFeast.saturnalia,
      TableFeast.kalends,
      TableFeast.yule,
      TableFeast.christmas,
    },
    note:
        '“Drinking and being drunk” heads Lucian’s list for the '
        'Saturnalia. Toasts were part of the Yule sacrifice, and King '
        'Hakon’s law required every man to brew ale for it; hence, '
        'perhaps, the wassail.',
  ),
  FeastElement(
    'Mock king, ranks reversed',
    clear: {TableFeast.saturnalia, TableFeast.christmas},
    partly: {TableFeast.kalends},
    note:
        '“Appointing of kings and feasting of slaves” at the Saturnalia '
        '(Lucian); a Lord of Misrule at Christmas. At the Kalends '
        'masters and slaves played together.',
  ),
  FeastElement(
    'Masks and disguise',
    clear: {TableFeast.kalends, TableFeast.christmas},
    partly: {TableFeast.saturnalia},
    note:
        'Animal hides and masks at the Kalends, often condemned; mumming '
        'at Christmas. For the Saturnalia Lucian has only blackened '
        'faces, ducked in cold water.',
  ),
  FeastElement(
    'A birth or birthday',
    clear: {TableFeast.sun, TableFeast.christmas},
    partly: {TableFeast.antiochus},
    note:
        '“Birthday of the Unconquered” and “Christ born in Bethlehem of '
        'Judea”, both at 25 December in the book of 354. The king’s '
        'birthday was kept every month under Antiochus (2 Maccabees 6:7).',
  ),
];

/// Which elements each feast has, the nations' beside Christmas and
/// Chanukkah: a filled square where it is recorded, an outlined one where that
/// is uncertain or only in part. An element opens to where its marks come from; a
/// feast's heading marks its column and says what it was.
class WinterFeastsTable extends StatefulWidget {
  const WinterFeastsTable({super.key});

  @override
  State<WinterFeastsTable> createState() => _WinterFeastsTableState();
}

class _WinterFeastsTableState extends State<WinterFeastsTable> {
  FeastElement? _open;
  TableFeast? _feast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final quiet = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    Color fill(TableFeast f) => f.nations ? scheme.tertiary : scheme.primary;
    Color? column(TableFeast f) =>
        f == _feast ? scheme.surfaceContainerHighest : null;

    Widget mark(TableFeast f, {required bool clear}) => Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: clear ? fill(f) : null,
        border: Border.all(color: fill(f), width: 2),
        borderRadius: BorderRadius.circular(4),
      ),
    );

    Widget cell(FeastElement e, TableFeast f) {
      final clear = e.clear.contains(f);
      final partly = e.partly.contains(f);
      return Expanded(
        child: Semantics(
          label:
              '${f.label}: '
              '${clear
                  ? 'yes'
                  : partly
                  ? 'uncertain, or in part'
                  : 'not found'}',
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            color: column(f),
            alignment: Alignment.center,
            child: clear || partly ? mark(f, clear: clear) : null,
          ),
        ),
      );
    }

    Widget head(TableFeast f) => Expanded(
      child: InkWell(
        onTap: () => setState(() => _feast = _feast == f ? null : f),
        child: Container(
          height: 150,
          color: column(f),
          alignment: Alignment.bottomCenter,
          padding: const EdgeInsets.only(bottom: 6),
          child: RotatedBox(
            quarterTurns: 3,
            child: Text(
              f.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: fill(f),
                fontWeight: f.nations ? null : FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );

    Widget key(Widget mark, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 6),
        Flexible(child: Text(label, style: quiet)),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: [
            key(mark(TableFeast.saturnalia, clear: true), 'The nations’'),
            key(mark(TableFeast.christmas, clear: true), 'The two compared'),
            key(
              mark(TableFeast.saturnalia, clear: false),
              'Uncertain, or in part',
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Tap an element for its sources and whether it is early or late, or a '
          'feast for what it was. A blank '
          'means nothing was found in the sources used here. A shared element '
          'does not of itself show that one feast took it from another.',
          style: quiet,
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Expanded(flex: 4, child: SizedBox()),
            Expanded(
              flex: 8,
              child: Row(
                children: [for (final f in TableFeast.values) head(f)],
              ),
            ),
          ],
        ),
        if (_feast case final feast?)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              '${feast.label}: ${feast.about}.',
              style: theme.textTheme.bodyMedium,
            ),
          ),
        for (final e in feastElements) ...[
          const Divider(height: 1),
          InkWell(
            onTap: () => setState(() => _open = identical(_open, e) ? null : e),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 4,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(e.name, style: theme.textTheme.bodyMedium),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 8,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [for (final f in TableFeast.values) cell(e, f)],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (identical(_open, e))
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 4, 0, 12),
              child: MarkdownNote(e.note, style: theme.textTheme.bodyMedium),
            ),
        ],
      ],
    );
  }
}
