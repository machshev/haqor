import 'symbol_history_page.dart';

/// Where the cross as a religious sign comes from. Quotations are from the
/// translations linked in the sources.
const crossHistory = SymbolHistory(
  page: 'cross-symbol',
  label: 'The sign of the cross',
  title: 'The cross before and after Christ',
  summary:
      'The cross as a sacred sign among the nations before Christ, how it '
      'came to be the sign of Christendom, and how firmly each link between '
      'the two is known.',
  intro:
      'The nations revered the cross long before Christ. In Assyria it was '
      'the sign of the sun god; in Egypt a looped cross was the sign of '
      'life, held by the gods. The stake Christ died on was pagan too: '
      'Rome’s tool for killing slaves and rebels.\n\n'
      'Scripture has no cross symbol, and tells us to revere no symbol at '
      'all. No one in the New Testament draws a cross, wears one or bows to '
      'one. By about AD 200 believers were tracing it on their foreheads, '
      'and Tertullian admits that Scripture does not command it. In the '
      'fourth century Constantine carried it at the head of an army.\n\n'
      'The reverence was there before, and it did not come from Scripture. '
      'The reasonable conclusion is that it carried on from the nations. In '
      'Egypt the takeover is on record; elsewhere it is inferred. Early '
      'Christian writers explain the sign by the death of Christ, but that '
      'gives an old symbol a new meaning. It does not explain why a symbol '
      'should be revered.',
  forms: [
    (
      shape: SymbolShape.equalCross,
      name: 'Equal-armed cross',
      note: 'Sign of the sun god in Assyria; also the old Hebrew letter tav',
    ),
    (
      shape: SymbolShape.ankh,
      name: 'Ankh',
      note: 'Egypt’s sign of life, later the Copts’ looped cross',
    ),
    (
      shape: SymbolShape.stake,
      name: 'Stake',
      note: 'The first meaning of the Greek stauros',
    ),
    (
      shape: SymbolShape.tau,
      name: 'Tau',
      note: 'The shape early writers give the stauros',
    ),
    (
      shape: SymbolShape.tauRho,
      name: 'Tau-rho',
      note: 'In early copies of the Gospels, within the word stauros',
    ),
    (
      shape: SymbolShape.chiRho,
      name: 'Chi-rho',
      note: 'The first two letters of Christ in Greek; Constantine’s sign',
    ),
    (
      shape: SymbolShape.latinCross,
      name: 'Latin cross',
      note: 'The usual cross of the churches',
    ),
  ],
  claims: [
    (
      claim: 'Reverence for the cross carried on from the nations',
      grade: ClaimGrade.likely,
      text:
          '**For it:**\n\n- The reverence is older than Christ, in Assyria and '
          'in Egypt.\n- Scripture does not prompt it. Tertullian himself rests '
          'the sign on tradition and custom.\n- Most converts came from the '
          'nations, and brought customs with them. At the temple of Serapis '
          'pagans and Christians claimed the same sign.\n- Minucius Felix, a '
          'Christian, calls adoring crosses a pagan practice. Later believers '
          'took it up.\n\n'
          '**Against it:** no early writer says the sign was kept from an older '
          'worship; they give the death of Christ as the reason. That explains '
          'the *shape*. It does not explain the reverence, which neither '
          'Christ nor the apostles taught.',
    ),
    (
      claim: 'The cross was a sacred sign before Christ',
      grade: ClaimGrade.shown,
      text:
          'On his stela from the temple of Nabu at Nimrud, of about 814 BC, '
          'Shamshi-Adad V of Assyria stands before the signs of his gods with a '
          'large cross on his chest. The British Museum’s label calls it “a '
          'symbol of the sun god”. The Egyptian ankh is older still. Crosses '
          'and wheel-crosses are also found in Bronze Age Europe, though what '
          'they meant there is a guess.\n\nTwo crossed lines are about the '
          'simplest mark there is, so not every cross was sacred, nor need '
          'one people have learned it from another.',
    ),
    (
      claim: 'Egypt’s cross of life became a Christian cross',
      grade: ClaimGrade.shown,
      text:
          'When the temple of Serapis at Alexandria was pulled down, about 391, '
          'signs “having the forms of crosses” were found cut in its stones. '
          'Socrates, writing within some fifty years, says both sides claimed '
          'them, and that converts who could read them said the sign meant “Life '
          'to come”. The Christians of Egypt went on to use the ankh itself as a '
          'form of the cross. This is the clearest case of a pagan sign '
          'taken over.',
    ),
    (
      claim: 'Rome already honoured crosses on its standards',
      grade: ClaimGrade.shown,
      text:
          'Christian writers said so to the Romans’ faces. Tertullian: “The '
          'camp religion of the Romans is all through a worship of the standards '
          '… All those hangings of your standards and banners are robes of '
          'crosses.” The trophy of victory was a cross-shaped frame too. They '
          'mean the *shape* of the frame; they do not say that the Romans '
          'called it a cross.',
    ),
    (
      claim: 'Constantine’s cross took the form of a Roman standard',
      grade: ClaimGrade.shown,
      text:
          'Eusebius says the emperor saw “the trophy of a cross of light in the '
          'heavens, above the sun, and bearing the inscription, Conquer by '
          'this”. The standard made from it was a gilded spear with a '
          'cross-bar, a banner hung from it with the emperor’s portrait, and '
          'the letters of Christ above. '
          'But believers '
          'used the sign for more than a century before him, so he spread it '
          'and did not begin it.',
    ),
    (
      claim: 'Tertullian found the same mark in the rites of Mithras',
      grade: ClaimGrade.possible,
      text:
          'He says that Mithras “sets his marks on the foreheads of his '
          'soldiers”, and calls it the devil’s copy of the things of God. He '
          'does not say what the mark was, nor which custom was the older.',
    ),
    (
      claim: 'The sign of the cross is the mark of the beast',
      grade: ClaimGrade.possible,
      text:
          'The beast has all people marked “in their right hand, or in their '
          'foreheads”, and no one may buy or sell without the mark ([Rev '
          '13:16–17](haqor:/Rev.13.16-17)). John Thomas argued in *Eureka*, in '
          'the 1860s, that this is the sign of the cross.\n\n'
          '**For it:**\n\n- The beast is Rome, and that is known without the '
          'cross. Daniel’s kingdoms run from Babylon ([Dan '
          '2:38](haqor:/Dan.2.38)) through Media-Persia and Greece ([Dan '
          '8:20–21](haqor:/Dan.8.20-21)) to a fourth beast with ten horns '
          '([Dan 7:7](haqor:/Dan.7.7)). Revelation’s beast has the ten horns, '
          'and the leopard, bear and lion of the first three ([Rev '
          '13:1–2](haqor:/Rev.13.1-2)). Its woman sits on seven hills, the '
          'city that reigned over the kings of the earth ([Rev '
          '17:9](haqor:/Rev.17.9), [18](haqor:/Rev.17.18)). So the mark to look '
          'for is one that Rome imposed.\n- The places match. The sign is '
          'made on the forehead, '
          'with the right hand, and Rome’s rite of ordination made it on the '
          'hands.\n- It was put on whole nations, through infant baptism.\n'
          '- Trade was cut off too. In 1179 the Third Lateran Council forbade '
          'anyone, under anathema, to trade with those it called heretics.\n'
          '- Those with the Lamb have the Father’s *name* on their foreheads '
          '([Rev 14:1](haqor:/Rev.14.1)). Nothing is said of a cross.\n\n'
          '**Against it:** Revelation does not say what the mark looks like, '
          'and ties it to the beast’s name and number: “the mark of his name” '
          '([Rev 14:11](haqor:/Rev.14.11)).',
    ),
    (
      claim: 'The cross is the T of Tammuz',
      grade: ClaimGrade.unproven,
      text:
          'Alexander Hislop said so in *The Two Babylons*, and W. E. Vine’s '
          'dictionary repeats that the cross “had its origin in ancient '
          'Chaldea” as the sign of Tammuz, being the first letter of his name. '
          'No ancient text or object was found that gives Tammuz this sign. '
          'His name was written in cuneiform, which has no letter T: its signs '
          'stand for syllables and words. In the old Hebrew alphabet tav was '
          'indeed cross-shaped, but Tammuz is only one of many names that begin with it.\n\n'
          'Tammuz himself is real enough: Ezekiel saw women weeping for him at '
          'the gate of Yahweh’s house ([Ezek 8:14](haqor:/Ezek.8.14)). The '
          'passage has no cross in it.',
    ),
    (
      claim: 'The cross came in only with Constantine',
      grade: ClaimGrade.against,
      text:
          'Tertullian describes the sign on the forehead a century '
          'before him, and copies of the Gospels from about 200 write the word '
          '*stauros* with a tau-rho that seems to picture it. What came '
          'in with Constantine was the cross as a public and '
          'imperial emblem.',
    ),
    (
      claim: 'Christ died on a plain stake, with no cross-beam',
      grade: ClaimGrade.possible,
      text:
          'The word allows it. *Stauros* means first an upright stake, and *xylon* a '
          'tree or timber; neither tells the shape. Seneca, of the '
          'same age, had seen “crosses not all alike”, some with the arms '
          'stretched out. But the early writers who give a shape give a '
          'cross-beam: the Epistle of Barnabas likens it to the letter T, and '
          'so does the pagan Lucian of such stakes in general. Scripture '
          'does not say, and lays no weight on it.',
    ),
  ],
  sections: [
    (
      title: 'What Scripture says',
      text:
          '- **A stake, and a tree.** The Greek word is *stauros*, first '
          'an upright stake. The Peshitta’s is *zqipha*, '
          'a thing raised upright. Peter says “tree”: “whom ye slew and hanged '
          'on a tree” ([Acts 5:30](haqor:/Acts.5.30)).\n'
          '- **A thing of shame.** “He that is hanged is accursed of God” ([Deut '
          '21:23](haqor:/Deut.21.23)), which Paul applies to Christ ([Gal '
          '3:13](haqor:/Gal.3.13)). He “endured the cross, despising the shame” '
          '([Heb 12:2](haqor:/Heb.12.2)).\n'
          '- **A thing to take up, not to wear.** “If any man will come after me, '
          'let him deny himself, and take up his cross daily” ([Luke '
          '9:23](haqor:/Luke.9.23)).\n'
          '- **The death, not the timber.** Paul glories “in the cross of our Lord '
          'Jesus Christ, by whom the world is crucified unto me” ([Gal '
          '6:14](haqor:/Gal.6.14)): in what was done there.\n\n'
          '**The mark in Ezekiel.** A man with an inkhorn is told to set a *tav* '
          'on the foreheads of those who sigh over the abominations ([Ezek '
          '9:4](haqor:/Ezek.9.4)). The word means a mark, and is the name of the '
          'last letter, which in the old Hebrew script was a cross. Tertullian '
          'took it for a forecast of the sign of the cross. The passage itself '
          'says nothing of that; the mark tells the faithful from '
          'the idolaters.',
    ),
    (
      title: 'How it became a sign',
      text:
          '**First in words.** The Epistle of Barnabas, of about AD 100–130, '
          'finds the cross in the number of Abraham’s servants, because 300 is '
          'written in Greek with a T. In the middle of the second century '
          'Justin sees its shape in masts, ploughs and the Roman standards.\n\n'
          '**Then on the forehead.** About 200 Tertullian writes that “in all '
          'the ordinary actions of daily life, we trace upon the forehead the '
          'sign”. He goes on:\n\n'
          '> If, for these and other such rules, you insist upon having positive '
          'Scripture injunction, you will find none. Tradition will be held '
          'forth to you as the originator of them, custom as their '
          'strengthener.\n\n'
          '**Yet still not worshipped.** The pagans charged Christians with '
          'adoring the cross. Minucius Felix answers: “Crosses, moreover, we '
          'neither worship nor wish for. You, indeed, who consecrate gods of '
          'wood, adore wooden crosses perhaps as parts of your gods.” To him '
          'the worship of a cross was a pagan thing.\n\n'
          '**Then a power.** By about 350 Cyril of Jerusalem calls it “our seal '
          'made with boldness by our fingers on our brow, and on everything; '
          'over the bread we eat, and the cups we drink”, and adds “Great is '
          'that preservative”.\n\n'
          '**And an ensign of war.** In 312 Constantine marked his soldiers’ '
          'shields with the letters of Christ, and later the cross went '
          'before his army.',
    ),
    (
      title: 'The serpent on the pole',
      text:
          'Scripture has its own case of a holy token turned into an idol. Moses '
          'set a serpent of bronze on a pole at Yahweh’s command, and those who '
          'looked at it lived ([Num 21:8–9](haqor:/Num.21.8-9)). Jesus makes it a '
          'figure of his own lifting up ([John 3:14](haqor:/John.3.14)).\n\n'
          'But in time “the children of Israel did burn incense to it”, and '
          'Hezekiah broke it in pieces and called it Nehushtan, a thing of '
          'bronze ([2 Kgs 18:4](haqor:/2Kgs.18.4)). He is praised for it. If a '
          'thing Yahweh himself commanded had to be destroyed once it was '
          'honoured so, much more a sign he never commanded.\n\n'
          'The law is plain: “Thou shalt not bow down thyself to them, nor serve '
          'them” ([Exod 20:4–5](haqor:/Exod.20.4-5)). What Christ left to '
          'remember his death by was bread and a cup ([1 Cor '
          '11:24–26](haqor:/1Cor.11.24-26)).',
    ),
  ],
  witnesses: [
    ('c. 814 BC', 'Shamshi-Adad V wears the cross of the sun god.'),
    ('c. AD 30', 'Christ put to death on the *stauros*.'),
    ('c. 100–130', 'The Epistle of Barnabas likens it to the letter T.'),
    ('c. 155', 'Justin sees its shape in the Roman standards.'),
    (
      '2nd century',
      'Lucian: tyrants took the shape of T as the model for the stake.',
    ),
    (
      'c. 200',
      'Tertullian: the sign on the forehead, by custom and not by Scripture.',
    ),
    (
      'c. 200',
      'A scratched drawing on the Palatine in Rome mocks a man worshipping a '
          'crucified figure with an ass’s head.',
    ),
    ('c. 200', 'The tau-rho in copies of the Gospels.'),
    (
      '2nd–3rd c.',
      'Minucius Felix: “Crosses … we neither worship nor wish for.”',
    ),
    ('312', 'Constantine’s soldiers bear the sign of Christ.'),
    ('c. 350', 'Cyril: the cross “our seal … on everything”.'),
    ('c. 391', 'The looped crosses found in the temple of Serapis.'),
    ('1179', 'The Third Lateran Council forbids trade with “heretics”.'),
    ('1858', 'Hislop’s *The Two Babylons*, with the T of Tammuz.'),
    ('1860s', 'John Thomas, *Eureka*: the sign is the mark of the beast.'),
  ],
  sources:
      'The early Christian writers are cited as history, not as Scripture.\n\n'
      '- [The label of the stela of Shamshi-Adad V](https://www.natnee.com/crosses/2015-museums/european-museums/the-british-museum/text-stela-of-shamshi-adad-v-lnx8gvhi) '
      'in the British Museum, as photographed there\n'
      '- [Socrates, *Church History* 5.17](https://www.newadvent.org/fathers/26015.htm); '
      'also [Sozomen 7.15](https://www.newadvent.org/fathers/26027.htm)\n'
      '- Tertullian, [*Apology* 16](https://www.newadvent.org/fathers/0301.htm), '
      '[*The Chaplet* 3–4](https://www.newadvent.org/fathers/0304.htm), '
      '[*Prescription* 40](https://www.newadvent.org/fathers/0311.htm) and '
      '[*Against Marcion* 3.22](https://www.newadvent.org/fathers/03123.htm)\n'
      '- [Minucius Felix, *Octavius* 29](https://www.newadvent.org/fathers/0410.htm)\n'
      '- [Justin, *First Apology* 55](https://www.newadvent.org/fathers/0126.htm)\n'
      '- [The Epistle of Barnabas 9](https://www.newadvent.org/fathers/0124.htm)\n'
      '- [Cyril of Jerusalem, *Lecture* 13.36](https://www.newadvent.org/fathers/310113.htm)\n'
      '- Eusebius, *Life of Constantine* [1.28–31](https://www.newadvent.org/fathers/25021.htm) '
      'and [4.21](https://www.newadvent.org/fathers/25024.htm); '
      '[Lactantius, *On the Deaths of the Persecutors* 44](https://www.newadvent.org/fathers/0705.htm)\n'
      '- [Lucian, *Trial in the Court of Vowels*](https://www.gutenberg.org/ebooks/6327), '
      'Fowler\n'
      '- [Seneca, *To Marcia* 20](https://en.wikisource.org/wiki/Of_Consolation:_To_Marcia)\n'
      '- [John Thomas, *Eureka*, “The Sign of the Beast”](https://www.eurekaonline.co.uk/node/442), '
      'also the source here for the rite of ordination\n'
      '- [The Third Lateran Council, canon 27](https://www.papalencyclicals.net/councils/ecum11.htm)\n'
      '- Vine and others on *stauros*, as quoted in '
      '[Wikipedia, “Stauros”](https://en.wikipedia.org/wiki/Stauros)\n'
      '- Not checked further, from Wikipedia: '
      '[the ankh](https://en.wikipedia.org/wiki/Ankh), '
      '[the tau-rho](https://en.wikipedia.org/wiki/Staurogram), '
      '[the drawing on the Palatine](https://en.wikipedia.org/wiki/Alexamenos_graffito), '
      '[Bronze Age crosses](https://en.wikipedia.org/wiki/Cross) and '
      '[Hislop](https://en.wikipedia.org/wiki/The_Two_Babylons)',
);
