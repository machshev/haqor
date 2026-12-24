import 'symbol_history_page.dart';

/// Where the doctrine of the Trinity comes from. Quotations are from the
/// translations linked in the sources.
const trinityHistory = SymbolHistory(
  page: 'trinity-origin',
  label: 'The Trinity',
  title: 'Where the Trinity came from',
  summary:
      'How the one God of Scripture came to be described as three persons: '
      'the steps from the apostles to the law of 380, what Greek philosophy '
      'gave to it, and how firmly each claim about it is known.',
  intro:
      'Scripture knows one God, the Father, and one Lord, Jesus Christ, his '
      'Son ([1 Cor 8:6](haqor:/1Cor.8.6)). It never says that God is three '
      'persons in one substance. No writer found says so for well over a '
      'century after the apostles, and it took until 381 to settle.\n\n'
      'The steps can be dated. In the second century men trained in Greek '
      'philosophy read John’s “Word” as the philosophers’ *Logos*, a second '
      'divine being beneath the first. About 180 the word “three” (*trias*) is '
      'first used of God. In 325 a council called by an emperor made the Son '
      '“of one substance” with the Father. In 380 another emperor made '
      'the Trinity law, and in 381 a second council settled the place of the '
      'Spirit.\n\n'
      '**Is it pagan?** Its language and its frame of thought owe much '
      'to Greek philosophy, and its own defenders say how near the two '
      'are. Behind that stand the triads of the nations. Revelation calls Rome '
      '“Babylon the great” ([Rev 17:5](haqor:/Rev.17.5)), and her feasts and '
      'signs show the same pagan roots. That her threefold God has them too '
      'is likely, though no early record says so outright.',
  forms: [
    (
      shape: SymbolShape.triangle,
      name: 'Triangle',
      note: 'Three equal sides in one figure; not a sign found in Scripture',
    ),
    (
      shape: SymbolShape.threeCircles,
      name: 'Three linked circles',
      note: 'A later picture of three persons in one God',
    ),
  ],
  claims: [
    (
      claim: 'The doctrine grew up after the apostles',
      grade: ClaimGrade.shown,
      text:
          'Each step is on record, and each says more than the last:\n\n'
          '- **Justin**, about 155, holds the Son “in the second place, and the '
          'prophetic Spirit in the third”.\n'
          '- **Theophilus**, about 180, is the first found to use the word '
          '*trias*: “of God, and His Word, and His wisdom”.\n'
          '- **Tertullian**, after 200, has *trinitas*, but calls the Son “a '
          'derivation and portion of the whole”.\n'
          '- **Nicaea**, 325, makes the Son “of one substance with the '
          'Father”. Of the Spirit it says only “And in the Holy Ghost”.\n'
          '- **Gregory of Nazianzus**, about 380, says that of “the wise men '
          'amongst ourselves” some take the Spirit for an activity, some for '
          'a creature, some for God, and some are unsure.\n\n'
          'The *Catholic Encyclopedia* itself says that “in Scripture there is '
          'as yet no single term by which the Three Divine Persons are denoted '
          'together”.',
    ),
    (
      claim: 'Greek philosophy shaped it',
      grade: ClaimGrade.likely,
      text:
          '**For it:**\n\n'
          '- The pattern was there first. A letter under Plato’s name ranks a '
          '“King of All”, a “Second” and a “Third”. Philo, a Jew of Alexandria '
          'in the time of Christ, calls the Word “the second deity”.\n'
          '- The early writers made the link themselves. Justin says that Plato '
          'gives “the second place to the Logos” and “the third place to the '
          'Spirit”. Origen of Alexandria is ready to call the Son “a second '
          'God”.\n'
          '- Augustine read “certain books of the Platonists” and found '
          'there, “not indeed in the same words, but to the selfsame effect”, '
          'that the Word was with God and was God. What he did *not* find was '
          'that the Word was made flesh.\n'
          '- The key terms, *ousia* (substance) and *hypostasis*, are the '
          'philosophers’ words. Bishops at Sirmium in 359 objected that '
          'Scripture nowhere uses *ousia* “of Father and Son”.\n\n'
          '**Against it:** these writers believed they were expounding '
          'Scripture, and Justin says that Plato borrowed from Moses. The '
          'philosophers’ three are also ranked one below another, not equal.',
    ),
    (
      claim: 'The triads of the pagans live on in it',
      grade: ClaimGrade.likely,
      text:
          '**For it:**\n\n'
          '- Revelation calls the woman on the seven hills, the city that '
          'reigned over the kings of the earth, “Babylon the great” ([Rev '
          '17:5](haqor:/Rev.17.5), [9](haqor:/Rev.17.9), '
          '[18](haqor:/Rev.17.18)). That is Rome, and the name says whose '
          'religion she carries on.\n'
          '- The pattern bears it out. Christmas took over much of the pagan '
          'midwinter, reverence for the cross was there before Christ, '
          'the halo came from the gods, and old statues were remade as saints. It would be strange if the '
          'doctrine of God alone had escaped.\n'
          '- The nations already worshipped gods in threes: Anu, Enlil and Ea '
          'in Babylon; Osiris, Isis and Horus in Egypt. Rome’s own chief '
          'temple, on the Capitol, belonged to three: Jupiter, Juno and '
          'Minerva. An Egyptian hymn of about 1200 BC comes nearest: “Three '
          'are all the gods, Amun, Re, and Ptah”, the name, face and body of '
          'one.\n'
          '- Scripture does not teach a threefold God, so the idea came from '
          'elsewhere. The law of 380 imposed it as the faith of the bishop of '
          'Rome, on an empire still full of pagans.\n\n'
          '**Against it:** no early writer found says that a triad was taken '
          'over, and the road that can be traced runs through the '
          'philosophers. Most triads were also families or partners, not one '
          'god in three; Rome’s was a god, his wife and his daughter. So '
          'the case rests on Revelation and the pattern, and not on a direct '
          'record.',
    ),
    (
      claim: 'An emperor put forward the word “of one substance”',
      grade: ClaimGrade.shown,
      text:
          'Eusebius of Caesarea was at Nicaea, and wrote home to explain '
          'himself. He had offered his own creed. Constantine approved it and '
          'advised all to sign, “with the insertion of the single word, '
          'One-in-essence” (*homoousios*). The word is not in Scripture. '
          'Constantine had not yet been baptized. Whether he thought of the '
          'word himself or was given it, Eusebius does not say.',
    ),
    (
      claim: 'It was made binding by law',
      grade: ClaimGrade.shown,
      text:
          'In February 380 Theodosius decreed: “let us believe in the one deity '
          'of the Father and of the Son and of the Holy Spirit, in equal '
          'majesty and in a holy Trinity”. Those who did not were “foolish '
          'madmen”, to be branded as heretics, and to suffer “the punishment of our '
          'authority”. The Council of Constantinople met the year '
          'after. From then on, to hold what Peter preached at Pentecost and '
          'no more was a crime.',
    ),
    (
      claim: 'Most believers once found it strange',
      grade: ClaimGrade.shown,
      text:
          'Tertullian, arguing for it, admits as much: “The simple, indeed, (I '
          'will not call them unwise and unlearned,) who always constitute the '
          'majority of believers, are startled at the dispensation (of the '
          'Three in One)”, because their rule of faith had brought them from '
          'many gods “to the one only true God”.',
    ),
    (
      claim: 'A Gnostic was the first to teach three persons',
      grade: ClaimGrade.possible,
      text:
          'Marcellus of Ancyra, a bishop who had been at Nicaea, is credited '
          'with the charge that Valentinus, a Gnostic of the second century, '
          '“was the first to devise the notion of three subsistent entities”, '
          'and that he had it from Hermes and Plato. Marcellus was attacking '
          'opponents, and the book of Valentinus he names is lost.',
    ),
    (
      claim: 'It was invented at Nicaea',
      grade: ClaimGrade.against,
      text:
          'The word is older by well over a century, and Ignatius, early in the '
          'second century, already writes “our God, Jesus Christ”. Nor did '
          'Nicaea finish it: its creed says almost nothing of the Spirit. For '
          'decades afterwards councils drew up creeds against it or '
          'around it.',
    ),
    (
      claim: '“These three are one” proves it (1 John 5:7)',
      grade: ClaimGrade.against,
      text:
          'The words “the Father, the Word, and the Holy Ghost: and these '
          'three are one”, in the King James Version, are not John’s. They '
          'are missing from nearly all Greek copies, and the oldest Greek '
          'copy to have them is of the fourteenth century. They are missing '
          'from the Syriac too. They came in through the Latin.',
    ),
    (
      claim: 'The threefold name in Matthew 28:19 was added later',
      grade: ClaimGrade.unproven,
      text:
          'Eusebius often quotes the verse as “in my name”, and in Acts baptism '
          'is in the name of Jesus ([Acts 2:38](haqor:/Acts.2.38)). But every '
          'Greek copy that has the verse has the three, and so does the '
          'early *Didache*.\n\nThe verse is no trouble as it stands ([Matt '
          '28:19](haqor:/Matt.28.19)). It names the Father, the Son and the '
          'Holy Spirit. It does not say that they are one God, or equal, or '
          'three persons.',
    ),
  ],
  sections: [
    (
      title: 'What Scripture says',
      text:
          '- **God is one.** “Hear, O Israel: Yahweh our God is one Yahweh” '
          '([Deut 6:4](haqor:/Deut.6.4)). Jesus calls it the first '
          'commandment of all ([Mark 12:29](haqor:/Mark.12.29)).\n'
          '- **That one is the Father.** Jesus prays to him as “the only '
          'true God” ([John 17:3](haqor:/John.17.3)). “To us there is but one '
          'God, the Father” ([1 Cor 8:6](haqor:/1Cor.8.6)).\n'
          '- **Jesus is his Son, and a man.** “One God, and one mediator between '
          'God and men, the man Christ Jesus” ([1 Tim '
          '2:5](haqor:/1Tim.2.5)). He is called the Son of God because of his '
          'birth by the power of God ([Luke 1:35](haqor:/Luke.1.35)).\n'
          '- **The Son is under the Father.** “My Father is greater than I” '
          '([John 14:28](haqor:/John.14.28)). There was a day he did not know '
          '([Mark 13:32](haqor:/Mark.13.32)). He was *made* Lord and Christ '
          '([Acts 2:36](haqor:/Acts.2.36)), and in the end he will himself be '
          'subject to God, “that God may be all in all” ([1 Cor '
          '15:28](haqor:/1Cor.15.28)).\n'
          '- **The Spirit is God’s power.** Gabriel sets the two side by side: '
          '“The Holy Ghost shall come upon thee, and the power of the Highest '
          'shall overshadow thee” ([Luke 1:35](haqor:/Luke.1.35)).',
    ),
    (
      title: 'The passages brought for it',
      text:
          '**“The Word was God”** ([John 1:1](haqor:/John.1.1)). To a reader of '
          'the Hebrew Scriptures God’s word is what he speaks and purposes: '
          '“By the word of Yahweh were the heavens made” ([Ps '
          '33:6](haqor:/Ps.33.6)). John says that this word was made flesh '
          '([John 1:14](haqor:/John.1.14)). He does not say that a second '
          'person was. That reading needs the philosophers’ Logos.\n\n'
          '**“I and my Father are one”** ([John 10:30](haqor:/John.10.30)). '
          'Jesus prays that his disciples may be one “even as we are one” '
          '([John 17:22](haqor:/John.17.22)). It is oneness of mind and '
          'work.\n\n'
          '**“My Lord and my God”** ([John 20:28](haqor:/John.20.28)). A few '
          'verses before, the risen Jesus speaks of “my God, and your God” '
          '([John 20:17](haqor:/John.20.17)). John then says what he wrote '
          'for: that we might believe “that Jesus is the Christ, the Son of '
          'God” ([John 20:31](haqor:/John.20.31)). Scripture can call those '
          'who bear God’s word by his title, as Jesus himself points out '
          '([John 10:34–36](haqor:/John.10.34-36)).\n\n'
          '**“In the form of God”** ([Phil 2:6](haqor:/Phil.2.6)). Paul is '
          'holding up a mind to copy. Because Christ humbled himself, “God also '
          'hath highly exalted him” ([Phil 2:9](haqor:/Phil.2.9)). One who was '
          'already God Most High could not be raised higher.',
    ),
    (
      title: 'Why it matters',
      text:
          'Jesus says that eternal life is to know “the only true God, and Jesus '
          'Christ, whom thou hast sent” ([John 17:3](haqor:/John.17.3)). If the '
          'Son were God from eternity, he could not truly be tempted, for “God '
          'cannot be tempted with evil” ([Jas 1:13](haqor:/Jas.1.13)); yet he '
          'was “in all points tempted like as we are” ([Heb '
          '4:15](haqor:/Heb.4.15)). Nor could he truly die. His victory was won '
          'as one of us, in our own nature ([Heb 2:14](haqor:/Heb.2.14)).',
    ),
  ],
  witnesses: [
    (
      '4th c. BC',
      'The Second Letter under Plato’s name (its author disputed): a first, a second and a third.',
    ),
    ('c. AD 40', 'Philo of Alexandria: the Word is “the second deity”.'),
    ('c. 110', 'Ignatius writes “our God, Jesus Christ”.'),
    ('c. 155', 'Justin: the Son second, the Spirit third.'),
    ('c. 180', 'Theophilus: *trias*, the first use found.'),
    ('after 200', 'Tertullian: *trinitas*; most believers are “startled”.'),
    ('c. 248', 'Origen: “a second God”.'),
    ('c. 260', 'Plotinus teaches three: the One, Mind and Soul.'),
    ('325', 'Nicaea: the Son “of one substance with the Father”.'),
    ('359', 'At Sirmium: *ousia* is not in Scripture, and should be dropped.'),
    ('380', 'Theodosius makes the Trinity the law of the empire.'),
    (
      '381',
      'Constantinople: the Spirit to be worshipped with the Father and the Son.',
    ),
    ('c. 386', 'Augustine reads the Platonists.'),
    ('c. 500', 'The “Athanasian” creed: three persons, coequal and coeternal.'),
  ],
  sources:
      'The early Christian writers are cited as history, not as Scripture.\n\n'
      '- Justin, [*First Apology* 13 and 60](https://www.newadvent.org/fathers/0126.htm)\n'
      '- [Theophilus, *To Autolycus* 2.15](https://www.newadvent.org/fathers/02042.htm)\n'
      '- [Tertullian, *Against Praxeas* 3 and 9](https://www.newadvent.org/fathers/0317.htm)\n'
      '- [Origen, *Against Celsus* 5.39](https://www.newadvent.org/fathers/04165.htm)\n'
      '- [Ignatius, *To the Ephesians*](https://www.newadvent.org/fathers/0104.htm)\n'
      '- [Philo, *Questions on Genesis* 2.62](https://www.earlychristianwritings.com/yonge/book42.html), Yonge\n'
      '- [Plato, *Letter* 2, 312e](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:1999.01.0164:letter=2)\n'
      '- [Eusebius’s letter on Nicaea](https://www.newadvent.org/fathers/2804.htm) '
      'and [the creed of 325](https://www.newadvent.org/fathers/3801.htm)\n'
      '- The creed of 359, in [Athanasius, *On the Councils* 8](https://www.newadvent.org/fathers/2817.htm)\n'
      '- [Gregory of Nazianzus, *Oration* 31.5](https://www.newadvent.org/fathers/310231.htm)\n'
      '- [The law of 380](https://sourcebooks.fordham.edu/source/theodcodeXVI.asp), Theodosian Code 16.1.2; quoted as in '
      '[Wikipedia](https://en.wikipedia.org/wiki/Edict_of_Thessalonica)\n'
      '- [Augustine, *Confessions* 7.9](https://www.newadvent.org/fathers/110107.htm)\n'
      '- [Marcellus on Valentinus](https://earlychristianwritings.com/text/valentinus-b.html), Layton\n'
      '- [*Catholic Encyclopedia*, “The Blessed Trinity”](https://www.newadvent.org/cathen/15047a.htm)\n'
      '- Not checked further, from Wikipedia: '
      '[1 John 5:7](https://en.wikipedia.org/wiki/Johannine_Comma), '
      '[Matthew 28:19](https://en.wikipedia.org/wiki/Matthew_28:19), '
      '[Plotinus](https://en.wikipedia.org/wiki/Plotinus), '
      '[triads of gods](https://en.wikipedia.org/wiki/Triple_deity) and '
      '[the Athanasian creed](https://en.wikipedia.org/wiki/Athanasian_Creed). '
      'The Egyptian hymn (Papyrus Leiden I 350) is quoted at second hand',
);
