import 'symbol_history_page.dart';

/// The signs of the sun in the worship and art of Rome. Quotations are from
/// the translations linked in the sources.
const sunHistory = SymbolHistory(
  page: 'sun-symbols',
  label: 'Signs of the sun in Rome',
  title: 'The sun in the worship of Rome',
  summary:
      'The halo, the obelisk, the rayed monstrance and other signs of the sun '
      'in Catholic worship: which came from the sun worship of pagan Rome, '
      'which were made later in the same image, and how firmly each is known. Also the pagan statues made into '
      'saints.',
  intro:
      'The sun was the last great god of pagan Rome. Aurelian raised the '
      'Unconquered Sun above the other gods in 274, and Constantine put him '
      'on his coins, even after the victory he credited to Christ.\n\n'
      'The sun’s signs did not go away with his temples. The halo was his '
      'before it was Christ’s. An Egyptian monument of the sun stands before '
      'St Peter’s. In the fifth century believers were still bowing '
      'to the sunrise on the steps of that very building, and a pope had to '
      'tell them to stop.\n\n'
      'And the imagery is still alive. In the fifteenth century, a thousand '
      'years after the sun’s last temples closed, Rome set the consecrated '
      'bread in a golden sun, and the letters IHS in another. These are new '
      'forms, but not a new idea. The sun already had its place in her '
      'tradition, inherited from pagan Rome. That she went on making such '
      'signs, and uses them today, shows that they still seem fitting to '
      'her.',
  forms: [
    (
      shape: SymbolShape.sunDisc,
      name: 'Rayed sun',
      note: 'The Unconquered Sun; later set round the letters IHS',
    ),
    (
      shape: SymbolShape.nimbus,
      name: 'Halo',
      note: 'On gods and emperors first, then on Christ and the saints',
    ),
    (
      shape: SymbolShape.crossNimbus,
      name: 'Halo with a cross',
      note: 'Kept for Christ from about the sixth century',
    ),
    (
      shape: SymbolShape.obelisk,
      name: 'Obelisk',
      note: 'Egypt’s monument to the sun, now before St Peter’s',
    ),
    (
      shape: SymbolShape.monstrance,
      name: 'Monstrance',
      note: 'The stand in which Rome shows the consecrated bread',
    ),
  ],
  claims: [
    (
      claim: 'Signs of the sun god were carried over to Christ',
      grade: ClaimGrade.likely,
      text:
          '**For it:**\n\n'
          '- The halo and the rays belonged to the sun god and the emperors '
          'before any picture of Christ had them.\n'
          '- A mosaic in a tomb under St Peter’s, of the third or early fourth '
          'century, shows a figure with a rayed head in the sun’s '
          'chariot. Jonah and a shepherd are pictured beside it, so it is '
          'usually taken for Christ.\n'
          '- Leo of Rome found believers bowing to the rising sun.\n\n'
          '**Against it:** Scripture has its own language of light: “the Sun of '
          'righteousness” ([Mal 3:20, or 4:2](haqor:/Mal.3.20)). Some '
          'of the art may have started there. But Scripture '
          'gives a figure of speech, and never a picture to '
          'revere.',
    ),
    (
      claim: 'The halo comes from pagan art',
      grade: ClaimGrade.shown,
      text:
          'The *Catholic Encyclopedia* says so: the nimbus “was early in use '
          'among the pagans who determined its form”, on “the heads of the '
          'gods, heroes, and other distinguished persons”. The rays were above all '
          'the sun’s. Christ is given it in the fourth century, and by the '
          'end of the sixth it is general for saints.\n\nIt was not the sun’s '
          'alone. Emperors wore it, and it is found on the Buddha too. By the time '
          'Christians took it up it could mean no more than greatness.',
    ),
    (
      claim: 'The obelisk at St Peter’s was a monument of the sun',
      grade: ClaimGrade.shown,
      text:
          'Pliny says that obelisks were “consecrated to the divinity of the '
          'Sun”, and shaped like his rays. This one is said to come from '
          'Heliopolis, the City of the Sun. Caligula brought it to Rome. '
          'Sixtus V had it set up before St Peter’s in 1586.\n\n'
          'He knew what it was. His inscriptions say it was “dedicated to the '
          'gods of the nations in impious worship”, and is now cleansed and '
          'consecrated to the cross. Scripture’s way with such things was '
          'different. Of that same city Jeremiah says: “He shall break also the '
          'images of Beth-shemesh”, the house of the sun, “that is in the land '
          'of Egypt” ([Jer 43:13](haqor:/Jer.43.13)).',
    ),
    (
      claim: 'Pagan statues were made into saints',
      grade: ClaimGrade.shown,
      text:
          '- **Peter, in the Vatican.** A marble Peter in the grottoes under '
          'the basilica is an ancient statue of a philosopher, remodelled. The '
          'famous bronze Peter above was modelled on it.\n'
          '- **Helena, from Juno.** In the basilica of Santa Croce in Rome the '
          'altar statue of Constantine’s mother is an ancient Juno from Ostia, '
          'with a cross added.\n'
          '- **Peter, in Trajan’s place.** In 1587, the year after the '
          'obelisk, Sixtus V set a bronze Peter on top of Trajan’s Column, where '
          'the emperor’s own statue had stood.\n'
          '- **The bronze pine cone.** It stood beside the temple of Isis in '
          'Rome, then in the forecourt of the old St Peter’s, and is in the '
          'Vatican still.\n\n'
          'Most of the pagan statues in the Vatican are another matter: they are '
          'shown in its museums as ancient art, under their own names.',
    ),
    (
      claim: 'The bronze Peter in the basilica is a statue of Jupiter',
      grade: ClaimGrade.against,
      text:
          'An old tradition says that Leo of Rome had it cast from the metal of '
          'the Jupiter of the Capitol. But nothing is recorded of the statue '
          'before the fifteenth century, and a test of the bronze in 1957 is '
          'reported to confirm a date in the late thirteenth. Some still '
          'argue for the fifth.\n\nWhat is done to it is not in doubt. Its '
          'foot is worn thin by the touching and kissing of pilgrims, and on '
          'his feast it is dressed in robes. When Cornelius fell at the living '
          'Peter’s feet, Peter raised him up: “Stand up; I myself also am a '
          'man” ([Acts 10:25–26](haqor:/Acts.10.25-26)).',
    ),
    (
      claim: 'Believers bowed to the sun at St Peter’s',
      grade: ClaimGrade.shown,
      text:
          'Leo of Rome, about 450, says that some, before entering the basilica, '
          '“turn round and bow themselves towards the rising sun and with bent '
          'neck do homage to its brilliant orb”. He puts it down partly to '
          'ignorance and “partly to the spirit of heathenism”, and forbids '
          'it. Ezekiel saw the same at the temple in Jerusalem ([Ezek '
          '8:16](haqor:/Ezek.8.16)).',
    ),
    (
      claim: 'Constantine joined the Sun to Christ',
      grade: ClaimGrade.likely,
      text:
          'His coins call the Unconquered Sun his companion, and went on '
          'showing the Sun until about 325. His law of 321 rests '
          'the courts and towns “on the venerable day of the Sun”, and does not '
          'mention Christ. At Constantinople in 330 his statue stood on a '
          'column in the likeness of the sun god. In between he built '
          'basilicas and called the bishops to Nicaea.\n\nWhat he himself '
          'believed cannot be known. In public he let the two stand '
          'together.',
    ),
    (
      claim: 'The rayed monstrance is made like the sun',
      grade: ClaimGrade.shown,
      text:
          'The *Catholic Encyclopedia* describes the vessel as “surrounded, like '
          'the sun, with rays”, a shape dating from the fifteenth century. The '
          'consecrated bread is set in the middle and people kneel to '
          'it.\n\nThe reason given is to draw “all eyes to the Sacred Host”. No '
          'record found ties the design to a sun god directly. But the sun was '
          'long at home in Rome’s worship by then, and here it frames the '
          'very thing that is adored as God. The form is later; the '
          'imagery is inherited, and still in use. Christ said, “this do in remembrance of me” ([1 Cor '
          '11:24](haqor:/1Cor.11.24)).',
    ),
    (
      claim: 'The round wafer is the sun disc',
      grade: ClaimGrade.unproven,
      text:
          'It is often said that the wafer copies a sun-shaped cake of Egypt or '
          'of Mithras. Justin does say that the rites of Mithras had bread and a '
          'cup of water, and calls it a copy of the Lord’s supper. He says '
          'nothing of a sun-shaped cake, and no early source for one was '
          'found. Loaves are commonly round.',
    ),
    (
      claim: 'IHS in a blazing sun is an old pagan sign',
      grade: ClaimGrade.against,
      text:
          'The letters are the first three of *Jesus* in Greek, not Isis, Horus '
          'and Seb. The blazing sun was made popular by Bernardino of Siena, a '
          'preacher of the fifteenth century, to displace the badges of '
          'warring parties. Opponents thought it a dangerous '
          'innovation, and in 1426 he was tried for it at Rome, but he was cleared, and the pope asked him to preach there. So '
          'the sign itself is not ancient. The sun in it is: that a preacher '
          'could put the name of Jesus in a blazing sun, and Rome '
          'allow it, shows how natural the old image had become.',
    ),
    (
      claim: 'Constantine began the keeping of Sunday',
      grade: ClaimGrade.against,
      text:
          'Justin, about 155, already describes believers meeting “on the day '
          'called Sunday”, because on it Jesus rose. The disciples broke bread '
          'on the first day of the week ([Acts 20:7](haqor:/Acts.20.7)). '
          'Tertullian knew that it looked like sun worship, and denied it: “from '
          'a far different reason than Sun-worship”. What Constantine added was '
          'a law, and the Sun’s name in it.',
    ),
  ],
  sections: [
    (
      title: 'What Scripture says',
      text:
          '- **The sun is a made thing.** God set it in the heavens to give '
          'light ([Gen 1:16–17](haqor:/Gen.1.16-17)). Genesis does not even '
          'name it, but calls it “the greater light”.\n'
          '- **It is not to be worshipped.** “Lest thou lift up thine eyes unto '
          'heaven, and when thou seest the sun … shouldest be driven to worship '
          'them” ([Deut 4:19](haqor:/Deut.4.19)). In Israel it was a matter of '
          'death ([Deut 17:3–5](haqor:/Deut.17.3-5)).\n'
          '- **Even a small gesture counts.** Job says he never beheld the '
          'sun and kissed his hand to it; to do so would be to deny “the God '
          'that is above” ([Job 31:26–28](haqor:/Job.31.26-28)).\n'
          '- **Its signs are to be cleared out.** Josiah took away the horses '
          'given to the sun from the entrance of Yahweh’s house, and burned '
          'the sun’s chariots ([2 Kgs 23:11](haqor:/2Kgs.23.11)). He did not '
          'consecrate them.\n'
          '- **The figure is another matter.** “Yahweh God is a sun and shield” '
          '([Ps 84:12](haqor:/Ps.84.12)). Christ’s face shone “as the sun” '
          '([Matt 17:2](haqor:/Matt.17.2)). In the city to come there is “no '
          'need of the sun” ([Rev 21:23](haqor:/Rev.21.23)).',
    ),
    (
      title: 'Turning to the east',
      text:
          'By about 200 believers prayed facing the sunrise. Clement of '
          'Alexandria explains it by the dawn, “an image of the day of birth”. '
          'Tertullian says that it made people think “that the sun is our god”.\n\n'
          'Their reason was not sun worship. But neither Christ nor the '
          'apostles taught the custom, and in Scripture the '
          'tabernacle’s own entrance was on the east ([Exod '
          '27:13–16](haqor:/Exod.27.13-16)), so that those who came to '
          'Yahweh had the sunrise *behind* them. The men Ezekiel saw had '
          'turned about: “their backs toward the temple of Yahweh, and their '
          'faces toward the east” ([Ezek 8:16](haqor:/Ezek.8.16)). Leo’s '
          'worshippers, two and a half centuries after Tertullian, show '
          'where the custom could lead.',
    ),
    (
      title: 'Cleansing, or keeping?',
      text:
          'Rome’s policy was often to keep a pagan thing and give it a new '
          'meaning. Gregory told his missionaries in 601 to keep the temples and '
          'destroy only the idols, and Sixtus did the same with the '
          'obelisk.\n\n'
          'The law goes the other way: “The graven images of their gods shall '
          'ye burn with fire” ([Deut 7:25](haqor:/Deut.7.25)). “Ye shall utterly destroy all the '
          'places”, and “enquire not after their gods, saying, How did these '
          'nations serve their gods? even so will I do likewise” ([Deut '
          '12:2](haqor:/Deut.12.2), [30](haqor:/Deut.12.30)). A new name does '
          'not make the old thing Yahweh’s.\n\n'
          'The birthday of the Unconquered Sun on 25 December is weighed on the '
          'page on Christmas and Chanukkah, and the cross as a sign of the '
          'sun god on the page on the sign of the cross.',
    ),
  ],
  witnesses: [
    ('c. 620 BC', 'Josiah burns the chariots of the sun.'),
    ('592 BC', 'Ezekiel sees men bowing to the sun at the temple.'),
    ('c. AD 40', 'Caligula brings the obelisk to Rome.'),
    ('c. 77', 'Pliny: obelisks are consecrated to the Sun.'),
    ('c. 155', 'Justin: believers meet on the day called Sunday.'),
    ('c. 197', 'Tertullian answers the charge of worshipping the sun.'),
    ('274', 'Aurelian raises the Unconquered Sun to chief god.'),
    ('3rd–4th c.', 'The rayed charioteer in the tomb under St Peter’s.'),
    ('321', 'Constantine’s law for “the venerable day of the Sun”.'),
    ('4th century', 'Christ is pictured with the halo.'),
    ('c. 450', 'Leo rebukes those who bow to the sunrise.'),
    ('15th century', 'The rayed monstrance, and IHS in the sun.'),
    ('1586', 'Sixtus V sets up the obelisk before St Peter’s.'),
    ('1587', 'He sets a bronze Peter on Trajan’s Column.'),
  ],
  sources:
      'The early Christian writers are cited as history, not as Scripture.\n\n'
      '- [Leo, *Sermon* 27.4](https://www.newadvent.org/fathers/360327.htm)\n'
      '- Tertullian, [*Apology* 16](https://www.newadvent.org/fathers/0301.htm) and '
      '[*To the Nations* 1.13](https://www.newadvent.org/fathers/03061.htm)\n'
      '- [Clement of Alexandria, *Stromata* 7.7](https://www.newadvent.org/fathers/02107.htm)\n'
      '- [Justin, *First Apology* 66–67](https://www.newadvent.org/fathers/0126.htm)\n'
      '- [Pliny, *Natural History* 36.14](https://www.perseus.tufts.edu/hopper/text?doc=Plin.+Nat.+36.14)\n'
      '- [Constantine’s law of 321](https://www.thelatinlibrary.com/justinian/codex3.shtml), '
      'Code of Justinian 3.12.2 there (often numbered 3.12.3), in Latin: *venerabili die solis*\n'
      '- *Catholic Encyclopedia*, [“Nimbus”](https://www.newadvent.org/cathen/11080b.htm) '
      'and [“Ostensorium”](https://www.newadvent.org/cathen/11344a.htm)\n'
      '- [Constantine’s coins of the Sun](https://heurist.huma-num.fr/judaism_and_rome/tpl/public-record/385), '
      '*Judaism and Rome*\n'
      '- The two statues of Peter: [University of Notre Dame](https://marble.nd.edu/item/4x51hh66b3k) '
      'and [stpetersbasilica.info](https://stpetersbasilica.info/Statues/StPeter/StPeter.htm)\n'
      '- Not checked further, from Wikipedia: '
      '[the Vatican obelisk](https://en.wikipedia.org/wiki/Vatican_obelisk) and its inscriptions, '
      '[Santa Croce](https://en.wikipedia.org/wiki/Santa_Croce_in_Gerusalemme), '
      '[Trajan’s Column](https://en.wikipedia.org/wiki/Trajan%27s_Column), '
      '[the pine cone](https://en.wikipedia.org/wiki/Fontana_della_Pigna), '
      '[the tomb of the Julii](https://en.wikipedia.org/wiki/Tomb_of_the_Julii), '
      '[the Unconquered Sun](https://en.wikipedia.org/wiki/Sol_Invictus), '
      '[the column of Constantine](https://en.wikipedia.org/wiki/Column_of_Constantine), '
      '[the halo](https://en.wikipedia.org/wiki/Halo_(religious_iconography)) and '
      '[Bernardino of Siena](https://en.wikipedia.org/wiki/Bernardino_of_Siena)',
);
