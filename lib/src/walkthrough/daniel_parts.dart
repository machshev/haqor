// What the visions of Daniel name, with their verses, what the text leaves
// open, and what each stands for as Christadelphians read it: the great
// image (Daniel 2), the four beasts and the judgment (Daniel 7), the ram and
// the he-goat (Daniel 8), and the seventy sevens (Daniel 9).

import 'walk_model.dart';

const _dan = ScripturePassage.daniel;
const _rev = ScripturePassage.revelation;
const _mat = ScripturePassage.matthew;
const _luke = ScripturePassage.luke;
const _acts = ScripturePassage.acts;

// The reader's books are in the Tanakh's order, then the New Testament's.
const _thess2 = 52;

const danielParts = <WalkPart>[
  // --- Daniel 2: the great image --------------------------------------------
  WalkPart(
    id: 'head',
    name: 'The head of fine gold',
    hebrew: 'רֵאשֵׁהּ דִּי־דְהַב טָב',
    transliteration: 'reshe di-dehav tav',
    text:
        '"Thou, O king, sawest, and behold a great image. This great image, '
        'whose brightness was excellent, stood before thee; and the form '
        'thereof was terrible. This image\'s head was of fine gold" (Daniel '
        '2:31–32). "Thou, O king, art a king of kings: for the God of heaven '
        'hath given thee a kingdom, power, and strength, and glory … Thou art '
        'this head of gold" (2:37–38).',
    meaning:
        'Babylon, under Nebuchadnezzar: the interpretation names it (2:38). '
        'The image is the kingdoms of men from his day to the return of '
        'Christ, "what shall be in the latter days" (2:28), seen as one man. '
        'Babylon held Jerusalem from 605 BC until it fell to the Medes and '
        'Persians in 539 BC (5:28–6:1).',
    passages: [
      ScripturePassage(_dan, 2, 31, 32),
      ScripturePassage(_dan, 2, 37, 38),
    ],
    seeAlso: [
      ScripturePassage(_dan, 2, 28),
      ScripturePassage(ScripturePassage.jeremiah, 27, 6, 7),
    ],
    notStated:
        'The image\'s height is not given. It is drawn sixty cubits high, '
        'the height of the image of gold Nebuchadnezzar set up on the plain '
        'of Dura (3:1), standing on the ground with no pedestal. Its face, '
        'beard and crown are not described and are drawn as a king of '
        'Babylon\'s.',
  ),
  WalkPart(
    id: 'silver',
    name: 'The breast and arms of silver',
    hebrew: 'חֲדוֹהִי וּדְרָעוֹהִי דִּי כְסַף',
    transliteration: 'ḥadohi udraʿohi di khesaf',
    text:
        '"His breast and his arms of silver" (Daniel 2:32). "And after thee '
        'shall arise another kingdom inferior to thee" (2:39).',
    meaning:
        'Media and Persia, one kingdom of two peoples, as the two arms: the '
        'kingdom that took Babylon in 539 BC, "Thy kingdom is divided, and '
        'given to the Medes and Persians" (5:28). The ram\'s two horns '
        '(8:20) and the bear raised up on one side (7:5) are the same '
        'kingdom.',
    passages: [ScripturePassage(_dan, 2, 32), ScripturePassage(_dan, 2, 39)],
    seeAlso: [
      ScripturePassage(_dan, 5, 28, 30),
      ScripturePassage(_dan, 6, 1),
      ScripturePassage(_dan, 8, 20),
    ],
  ),
  WalkPart(
    id: 'brass',
    name: 'The belly and thighs of brass',
    hebrew: 'מְעוֹהִי וְיַרְכָתֵהּ דִּי נְחָשׁ',
    transliteration: 'meʿohi veyarkhateh di neḥash',
    text:
        '"His belly and his thighs of brass" (Daniel 2:32); "another third '
        'kingdom of brass, which shall bear rule over all the earth" (2:39).',
    meaning:
        'Greece: the kingdom of Alexander, who overthrew Persia from 334 to '
        '331 BC, and of the kingdoms his generals parted it into. The '
        'he-goat is named "the king of Grecia" (8:21); the leopard with four '
        'heads is the same kingdom (7:6).',
    passages: [ScripturePassage(_dan, 2, 32), ScripturePassage(_dan, 2, 39)],
    seeAlso: [ScripturePassage(_dan, 8, 21)],
  ),
  WalkPart(
    id: 'iron',
    name: 'The legs of iron',
    hebrew: 'שָׁקוֹהִי דִּי פַרְזֶל',
    transliteration: 'shaqohi di farzel',
    text:
        '"His legs of iron" (Daniel 2:33). "And the fourth kingdom shall be '
        'strong as iron: forasmuch as iron breaketh in pieces and subdueth '
        'all things: and as iron that breaketh all these, shall it break in '
        'pieces and bruise" (2:40).',
    meaning:
        'Rome, which broke the kingdoms of the Greeks and took Judea in '
        '63 BC. The two legs are its two halves, the empire of the west '
        'ruled from Rome and of the east from Constantinople, parted for '
        'good in AD 395. The fourth beast\'s great iron teeth (7:7) are the '
        'same iron.',
    passages: [ScripturePassage(_dan, 2, 33), ScripturePassage(_dan, 2, 40)],
    seeAlso: [ScripturePassage(_dan, 7, 7), ScripturePassage(_dan, 7, 23)],
  ),
  WalkPart(
    id: 'feet',
    name: 'The feet and toes, part of iron and part of clay',
    hebrew: 'רַגְלוֹהִי מִנְּהֵין דִּי פַרְזֶל וּמִנְּהֵין דִּי חֲסַף',
    transliteration: 'raglohi minnehen di farzel uminnehen di ḥasaf',
    text:
        '"His feet part of iron and part of clay" (Daniel 2:33). "The '
        'kingdom shall be divided … as the toes of the feet were part of '
        'iron, and part of clay, so the kingdom shall be partly strong, and '
        'partly broken … they shall mingle themselves with the seed of men: '
        'but they shall not cleave one to another, even as iron is not mixed '
        'with clay" (2:41–43).',
    meaning:
        'The kingdoms in the lands of Rome after the empire fell: the iron '
        'of Rome\'s rule mixed with the clay of the peoples, never one '
        'again. The ten toes are the ten horns of the fourth beast, "ten '
        'kings that shall arise" out of it (7:24; Revelation 17:12). It is '
        'on these feet, in the latter days, that the stone strikes.',
    passages: [
      ScripturePassage(_dan, 2, 33),
      ScripturePassage(_dan, 2, 41, 43),
    ],
    seeAlso: [
      ScripturePassage(_dan, 7, 24),
      ScripturePassage(_rev, 17, 12, 13),
    ],
    notStated:
        'How the iron and the clay lie in the feet is not stated. They are '
        'drawn as iron patched with clay, and the ten toes as iron and clay '
        'by turns.',
  ),
  WalkPart(
    id: 'stone',
    name: 'The stone cut out without hands',
    hebrew: 'אֶבֶן דִּי־לָא בִידַיִן',
    transliteration: 'even di-la vidayin',
    text:
        '"Thou sawest till that a stone was cut out without hands, which '
        'smote the image upon his feet that were of iron and clay, and brake '
        'them to pieces" (Daniel 2:34). "In the days of these kings shall '
        'the God of heaven set up a kingdom, which shall never be destroyed '
        '… Forasmuch as thou sawest that the stone was cut out of the '
        'mountain without hands" (2:44–45).',
    meaning:
        'Christ at his return, with his saints: the stone the builders '
        'rejected (Psalm 118:22), which "on whomsoever it shall fall, it will '
        'grind him to powder" (Luke 20:18). Cut out without hands, by the '
        'power of God and not of man. It strikes the feet, the kingdoms of '
        'the last days, and not the iron legs, so it is not the gospel '
        'spreading under Rome but the kingdom set up suddenly when Christ '
        'comes. The image falls all at once, "broken to pieces together" '
        '(2:35): the powers of all four kingdoms\' lands stand together '
        'against him at the end, as Gog\'s host does (Ezekiel 38).',
    passages: [
      ScripturePassage(_dan, 2, 34),
      ScripturePassage(_dan, 2, 44, 45),
    ],
    seeAlso: [
      ScripturePassage(ScripturePassage.psalms, 118, 22),
      ScripturePassage(_luke, 20, 17, 18),
      ScripturePassage(ScripturePassage.isaiah, 28, 16),
    ],
    notStated:
        'The stone\'s size and the mountain it was cut from are not '
        'described. The stone is drawn some ten cubits across, at the feet, '
        'and the mountain as a rocky hill to the north with the hollow it '
        'was cut from.',
  ),
  WalkPart(
    id: 'chaff',
    name: 'Broken to pieces together, as chaff',
    hebrew: 'כְּעוּר מִן־אִדְּרֵי־קַיִט',
    transliteration: 'keʿur min-iddere-qayit',
    text:
        '"Then was the iron, the clay, the brass, the silver, and the gold, '
        'broken to pieces together, and became like the chaff of the summer '
        'threshingfloors; and the wind carried them away, that no place was '
        'found for them" (Daniel 2:35).',
    meaning:
        'The kingdoms of men wholly ended at Christ\'s coming, none left to '
        'rise again: "The kingdoms of this world are become the kingdoms of '
        'our Lord, and of his Christ" (Revelation 11:15).',
    passages: [ScripturePassage(_dan, 2, 35)],
    seeAlso: [
      ScripturePassage(_rev, 11, 15),
      ScripturePassage(ScripturePassage.isaiah, 41, 15, 16),
    ],
  ),
  WalkPart(
    id: 'mountain',
    name: 'A great mountain that filled the whole earth',
    hebrew: 'טוּר רַב',
    transliteration: 'tur rav',
    text:
        '"And the stone that smote the image became a great mountain, and '
        'filled the whole earth" (Daniel 2:35). "It shall break in pieces '
        'and consume all these kingdoms, and it shall stand for ever" '
        '(2:44).',
    meaning:
        'The kingdom of God on the earth, under Christ, from Jerusalem: "the '
        'mountain of Yahweh\'s house shall be established in the top of the '
        'mountains … and all nations shall flow unto it" (Isaiah 2:2). It is '
        'the kingdom the saints take and possess for ever (7:18, 27).',
    passages: [ScripturePassage(_dan, 2, 35), ScripturePassage(_dan, 2, 44)],
    seeAlso: [
      ScripturePassage(ScripturePassage.isaiah, 2, 2, 3),
      ScripturePassage(_dan, 7, 27),
      ScripturePassage(ScripturePassage.psalms, 72, 8),
    ],
    notStated:
        'It fills the whole earth; it is drawn as a mountain rising where '
        'the image stood, as far as can be seen from about it.',
  ),

  // --- Daniel 7: the four beasts and the judgment ---------------------------
  WalkPart(
    id: 'sea',
    name: 'The four winds strove upon the great sea',
    hebrew: 'יַמָּא רַבָּא',
    transliteration: 'yamma rabba',
    text:
        '"I saw in my vision by night, and, behold, the four winds of the '
        'heaven strove upon the great sea. And four great beasts came up '
        'from the sea, diverse one from another" (Daniel 7:2–3). "These great '
        'beasts, which are four, are four kings, which shall arise out of '
        'the earth" (7:17).',
    meaning:
        'The great sea is the Mediterranean, the sea that bounds the land '
        '(Numbers 34:6; Joshua 1:4), about which all four kingdoms rose. '
        'Waters are peoples (Revelation 17:15): the kingdoms came up out of '
        'the strife of the nations.',
    passages: [ScripturePassage(_dan, 7, 2, 3), ScripturePassage(_dan, 7, 17)],
    seeAlso: [
      ScripturePassage(ScripturePassage.numbers, 34, 6),
      ScripturePassage(_rev, 17, 15),
      ScripturePassage(_rev, 13, 1),
    ],
    notStated:
        'The winds are not described. They are drawn as four whirlwinds '
        'coming in from the four quarters upon the sea.',
  ),
  WalkPart(
    id: 'lion',
    name: 'The lion with eagle\'s wings',
    hebrew: 'אַרְיֵה וְגַפִּין דִּי־נְשַׁר',
    transliteration: 'aryeh vegappin di-neshar',
    text:
        '"The first was like a lion, and had eagle\'s wings: I beheld till '
        'the wings thereof were plucked, and it was lifted up from the '
        'earth, and made stand upon the feet as a man, and a man\'s heart '
        'was given to it" (Daniel 7:4).',
    meaning:
        'Babylon, the head of gold. The lion and the eagle are the prophets\' '
        'own figures for Nebuchadnezzar (Jeremiah 4:7; 49:22; Ezekiel 17:3). '
        'The wings plucked and a man\'s heart given are his humbling, when '
        'his heart was a beast\'s for seven times, and his restoring, when '
        'he knew "that the most High ruleth in the kingdom of men" '
        '(4:13, 29–31).',
    passages: [ScripturePassage(_dan, 7, 4)],
    seeAlso: [
      ScripturePassage(ScripturePassage.jeremiah, 4, 7),
      ScripturePassage(ScripturePassage.ezekiel, 17, 3),
      ScripturePassage(_dan, 4, 30, 31),
    ],
    notStated:
        'The beasts\' sizes are not given; they are drawn great, some six '
        'times a beast\'s size. The lion is shown as it first came up, with '
        'its wings.',
  ),
  WalkPart(
    id: 'bear',
    name: 'The bear raised up on one side',
    hebrew: 'דֹב וְלִשְׂטַר־חַד הֳקִמַת',
    transliteration: 'dov velistar-ḥad hoqimat',
    text:
        '"And behold another beast, a second, like to a bear, and it raised '
        'up itself on one side, and it had three ribs in the mouth of it '
        'between the teeth of it: and they said thus unto it, Arise, devour '
        'much flesh" (Daniel 7:5).',
    meaning:
        'Media and Persia, the arms of silver. Raised on one side because '
        'Persia, the later of the two, rose above Media, as the ram\'s '
        'higher horn "came up last" (8:3, 20). The three ribs are the three '
        'kingdoms it devoured: Lydia (546 BC), Babylon (539 BC) and Egypt '
        '(525 BC).',
    passages: [ScripturePassage(_dan, 7, 5)],
    seeAlso: [ScripturePassage(_dan, 8, 3, 4), ScripturePassage(_dan, 8, 20)],
  ),
  WalkPart(
    id: 'leopard',
    name: 'The leopard with four wings and four heads',
    hebrew: 'נְמַר … וְאַרְבְּעָה רֵאשִׁין',
    transliteration: 'nemar … vearbeʿah reshin',
    text:
        '"After this I beheld, and lo another, like a leopard, which had '
        'upon the back of it four wings of a fowl; the beast had also four '
        'heads; and dominion was given to it" (Daniel 7:6).',
    meaning:
        'Greece, the brass. Four wings for the speed of Alexander\'s '
        'conquest, as the goat that "touched not the ground" (8:5). The '
        'four heads are the four kingdoms his empire was parted into after '
        'his death: Cassander\'s in Macedonia, Lysimachus\'s in Thrace and '
        'Asia Minor, Seleucus\'s in Syria and the east, and Ptolemy\'s in '
        'Egypt, as the goat\'s four horns (8:8, 22).',
    passages: [ScripturePassage(_dan, 7, 6)],
    seeAlso: [ScripturePassage(_dan, 8, 8), ScripturePassage(_dan, 8, 22)],
  ),
  WalkPart(
    id: 'fourth',
    name: 'The fourth beast, dreadful and terrible',
    hebrew: 'חֵיוָה רְבִיעָאָה דְּחִילָה וְאֵימְתָנִי',
    transliteration: 'ḥevah reviʿaʾah deḥilah veʾemtani',
    text:
        '"A fourth beast, dreadful and terrible, and strong exceedingly; and '
        'it had great iron teeth: it devoured and brake in pieces, and '
        'stamped the residue with the feet of it: and it was diverse from '
        'all the beasts that were before it" (Daniel 7:7), "whose teeth were '
        'of iron, and his nails of brass" (7:19). "The fourth beast shall be '
        'the fourth kingdom upon earth" (7:23).',
    meaning:
        'Rome, the iron legs, which trampled what was left of the kingdoms '
        'before it. "I beheld even till the beast was slain, and his body '
        'destroyed, and given to the burning flame" (7:11): its power ends '
        'in the judgment at Christ\'s return, as the image falls when the '
        'stone strikes. John\'s beast of the sea has the lion\'s mouth, the '
        'bear\'s feet and the leopard\'s body (Revelation 13:2): Rome, heir '
        'of all three.',
    passages: [
      ScripturePassage(_dan, 7, 7),
      ScripturePassage(_dan, 7, 11),
      ScripturePassage(_dan, 7, 19),
      ScripturePassage(_dan, 7, 23),
    ],
    seeAlso: [ScripturePassage(_rev, 13, 1, 2)],
    notStated:
        'It is likened to no beast. It is drawn heavy and dark as iron, '
        'with iron teeth and brass claws.',
  ),
  WalkPart(
    id: 'tenHorns',
    name: 'The ten horns',
    hebrew: 'קַרְנַיִן עֲשַׂר',
    transliteration: 'qarnayin ʿasar',
    text:
        '"And it had ten horns" (Daniel 7:7). "And the ten horns out of this '
        'kingdom are ten kings that shall arise" (7:24).',
    meaning:
        'The kingdoms the western empire of Rome was parted into as it fell, '
        'the ten toes of the image (2:42): the "ten kings, which have '
        'received no kingdom as yet; but receive power as kings one hour '
        'with the beast" (Revelation 17:12). Three were plucked up before '
        'the little horn and lie at the beast\'s feet.',
    passages: [ScripturePassage(_dan, 7, 7), ScripturePassage(_dan, 7, 24)],
    seeAlso: [ScripturePassage(_dan, 2, 42), ScripturePassage(_rev, 17, 12)],
  ),
  WalkPart(
    id: 'littleHorn',
    name: 'The little horn with eyes and a mouth',
    hebrew: 'קֶרֶן אָחֳרִי זְעֵירָה',
    transliteration: 'qeren ʾoḥori zeʿerah',
    text:
        '"I considered the horns, and, behold, there came up among them '
        'another little horn, before whom there were three of the first '
        'horns plucked up by the roots: and, behold, in this horn were eyes '
        'like the eyes of man, and a mouth speaking great things" (Daniel '
        '7:8), "whose look was more stout than his fellows … and the same '
        'horn made war with the saints, and prevailed against them" '
        '(7:20–21). "He shall speak great words against the most High … and '
        'think to change times and laws: and they shall be given into his '
        'hand until a time and times and the dividing of time" (7:25).',
    meaning:
        'The Papacy, as Christadelphians have long read it: a horn diverse '
        'from the others (7:24), a power both religious and civil, rising '
        'among the kingdoms of the west. Its eyes of a man are '
        'an overseer\'s (episkopos), and its mouth speaks great things against '
        'God, "the man of sin … who opposeth and exalteth himself above all '
        'that is called God" (2 Thessalonians 2:3–4). The three horns plucked '
        'before it are the three powers removed for the Pope\'s own '
        'dominion: the Heruli, the Ostrogoths and the Lombards. A time, '
        'times and the dividing of time are three and a half years of 360 '
        'days, 1,260 days, a day for a year (Ezekiel 4:6; Revelation 12:6, '
        '14; 13:5). "But the judgment shall sit, and they shall take away '
        'his dominion" (7:26).',
    passages: [
      ScripturePassage(_dan, 7, 8),
      ScripturePassage(_dan, 7, 20, 21),
      ScripturePassage(_dan, 7, 24, 26),
    ],
    seeAlso: [
      ScripturePassage(_thess2, 2, 3, 4),
      ScripturePassage(_rev, 13, 5, 7),
      ScripturePassage(ScripturePassage.ezekiel, 4, 6),
    ],
    notStated:
        'The eyes and mouth are drawn as a man\'s face on the horn. The '
        'horn is drawn taller and thicker than the rest, "more stout than '
        'his fellows" (7:20), though it came up little.',
  ),
  WalkPart(
    id: 'thrones',
    name: 'The thrones were placed',
    hebrew: 'כָרְסָוָן רְמִיו',
    transliteration: 'khorsavan remiv',
    text:
        '"I beheld till the thrones were cast down (set in place), and the '
        'Ancient of days did sit" (Daniel 7:9). "Until the Ancient of days '
        'came, and judgment was given to the saints of the most High; and '
        'the time came that the saints possessed the kingdom" (7:22).',
    meaning:
        'Thrones for the saints, who judge and reign with Christ when he '
        'comes: "To him that overcometh will I grant to sit with me in my '
        'throne" (Revelation 3:21); "I saw thrones, and they sat upon them, '
        'and judgment was given unto them" (Revelation 20:4); "ye also shall '
        'sit upon twelve thrones" (Matthew 19:28).',
    passages: [ScripturePassage(_dan, 7, 9), ScripturePassage(_dan, 7, 22)],
    seeAlso: [
      ScripturePassage(_rev, 20, 4),
      ScripturePassage(_mat, 19, 28),
      ScripturePassage(_rev, 3, 21),
    ],
    notStated:
        'Remiv is "were thrown", here of thrones set down in place. Their '
        'number is not given; twelve are drawn, after Matthew 19:28.',
  ),
  WalkPart(
    id: 'ancientOfDays',
    name: 'The Ancient of days',
    hebrew: 'עַתִּיק יוֹמִין',
    transliteration: 'ʿattiq yomin',
    text:
        '"The Ancient of days did sit, whose garment was white as snow, and '
        'the hair of his head like the pure wool: his throne was like the '
        'fiery flame, and his wheels as burning fire" (Daniel 7:9).',
    meaning:
        'Yahweh, the Father, on his throne in heaven: the one to whom the '
        'son of man comes to receive the kingdom (7:13). The risen Christ is '
        'seen in his Father\'s likeness, "his head and his hairs were white '
        'like wool, as white as snow" (Revelation 1:14). The wheels are those '
        'of the throne Ezekiel saw (Ezekiel 1:15–26; 10:2).',
    passages: [ScripturePassage(_dan, 7, 9)],
    seeAlso: [
      ScripturePassage(ScripturePassage.ezekiel, 1, 15, 26),
      ScripturePassage(_rev, 1, 14),
      ScripturePassage(_rev, 4, 2, 5),
    ],
    notStated:
        'No face is described, and none is drawn: the face is drawn as '
        'light. He is drawn seated, some four times a man\'s size.',
  ),
  WalkPart(
    id: 'fieryStream',
    name: 'The fiery stream',
    hebrew: 'נְהַר דִּי־נוּר',
    transliteration: 'nehar di-nur',
    text:
        '"A fiery stream issued and came forth from before him" (Daniel '
        '7:10). "I beheld even till the beast was slain, and his body '
        'destroyed, and given to the burning flame" (7:11).',
    meaning:
        'The judgment that goes out from God upon the kingdoms at Christ\'s '
        'return, "in flaming fire taking vengeance on them that know not '
        'God" (2 Thessalonians 1:8); the beast "cast alive into a lake of '
        'fire" (Revelation 19:20).',
    passages: [ScripturePassage(_dan, 7, 10, 11)],
    seeAlso: [
      ScripturePassage(_thess2, 1, 7, 8),
      ScripturePassage(_rev, 19, 20),
    ],
    notStated:
        'Its course is not described. It is drawn running from before the '
        'throne to the fourth beast.',
  ),
  WalkPart(
    id: 'ministers',
    name: 'Thousand thousands ministered unto him',
    hebrew: 'אֶלֶף אַלְפִין יְשַׁמְּשׁוּנֵּהּ',
    transliteration: 'ʾelef ʾalfin yeshammeshunneh',
    text:
        '"Thousand thousands ministered unto him, and ten thousand times ten '
        'thousand stood before him: the judgment was set, and the books were '
        'opened" (Daniel 7:10).',
    meaning:
        'The angels, "ministering spirits" (Hebrews 1:14), "ten thousand '
        'times ten thousand, and thousands of thousands" about the throne '
        '(Revelation 5:11). The books opened are the record by which the '
        'judgment is given (Revelation 20:12).',
    passages: [ScripturePassage(_dan, 7, 10)],
    seeAlso: [
      ScripturePassage(ScripturePassage.hebrews, 1, 14),
      ScripturePassage(_rev, 5, 11),
      ScripturePassage(_rev, 20, 12),
    ],
    notStated:
        'A few ranks stand for the thousands, either side of the throne, '
        'with one open book on a stand before it.',
  ),
  WalkPart(
    id: 'sonOfMan',
    name: 'One like the son of man',
    hebrew: 'כְּבַר אֱנָשׁ',
    transliteration: 'kevar ʾenash',
    text:
        '"Behold, one like the Son of man came with the clouds of heaven, '
        'and came to the Ancient of days, and they brought him near before '
        'him. And there was given him dominion, and glory, and a kingdom, '
        'that all people, nations, and languages, should serve him: his '
        'dominion is an everlasting dominion" (Daniel 7:13–14).',
    meaning:
        'Jesus, taken up in a cloud (Acts 1:9) to his Father to receive the '
        'kingdom: his ascension. The generation that crucified him saw it '
        'shown in the judgment on Jerusalem in AD 70 (Matthew 24:30; '
        '26:64), and the saints receive the kingdom with him at his return '
        '(7:18, 27).',
    passages: [ScripturePassage(_dan, 7, 13, 14)],
    seeAlso: [
      ScripturePassage(_acts, 1, 9, 11),
      ScripturePassage(_mat, 26, 64),
      ScripturePassage(_mat, 24, 30),
      ScripturePassage(_dan, 7, 18),
    ],
    notStated:
        'He is drawn as a man robed, on a cloud, being brought before the '
        'throne.',
  ),

  // --- Daniel 8: the ram and the he-goat ------------------------------------
  WalkPart(
    id: 'ulai',
    name: 'The river Ulai, by Shushan',
    hebrew: 'אוּבַל אוּלָי',
    transliteration: 'ʾuval ʾulai',
    text:
        '"I was at Shushan in the palace, which is in the province of Elam; '
        'and I saw in a vision, and I was by the river of Ulai" (Daniel '
        '8:2). "And I heard a man\'s voice between the banks of Ulai" '
        '(8:16).',
    meaning:
        'Shushan (Susa) was to be a royal city of the Persians: Daniel sees '
        'the vision of Persia\'s fall where Persia would reign.',
    passages: [ScripturePassage(_dan, 8, 2), ScripturePassage(_dan, 8, 16)],
    seeAlso: [ScripturePassage(ScripturePassage.nehemiah, 1, 1)],
    notStated:
        'The vision is drawn on open ground by a river, without Shushan.',
  ),
  WalkPart(
    id: 'ram',
    name: 'The ram with two high horns',
    hebrew: 'אַיִל … וְלוֹ קְרָנָיִם',
    transliteration: 'ʾayil … velo qeranayim',
    text:
        '"Behold, there stood before the river a ram which had two horns: '
        'and the two horns were high; but one was higher than the other, and '
        'the higher came up last. I saw the ram pushing westward, and '
        'northward, and southward" (Daniel 8:3–4). "The ram which thou '
        'sawest having two horns are the kings of Media and Persia" (8:20).',
    meaning:
        'Media and Persia, named by the angel. The higher horn that came up '
        'last is Persia under Cyrus, who rose over the Medes. It pushed '
        'west to Lydia and Asia Minor, north to Armenia and the Caspian, and '
        'south to Egypt.',
    passages: [ScripturePassage(_dan, 8, 3, 4), ScripturePassage(_dan, 8, 20)],
    notStated:
        'The horns\' shape is not given; they are drawn rising high and '
        'curling, the right one higher.',
  ),
  WalkPart(
    id: 'goat',
    name: 'The he-goat with a notable horn',
    hebrew: 'צְפִיר הָעִזִּים … קֶרֶן חָזוּת',
    transliteration: 'tsefir haʿizzim … qeren ḥazut',
    text:
        '"Behold, an he goat came from the west on the face of the whole '
        'earth, and touched not the ground: and the goat had a notable horn '
        'between his eyes … and smote the ram, and brake his two horns" '
        '(Daniel 8:5–7). "And the rough goat is the king of Grecia: and the '
        'great horn that is between his eyes is the first king" (8:21).',
    meaning:
        'Greece, named by the angel, and its first king Alexander, who came '
        'out of the west so swiftly he seemed not to touch the ground, and '
        'broke Persia at the Granicus (334 BC), Issus (333 BC) and '
        'Gaugamela (331 BC).',
    passages: [ScripturePassage(_dan, 8, 5, 7), ScripturePassage(_dan, 8, 21)],
    notStated: 'It is drawn as it charges the ram, above the ground.',
  ),
  WalkPart(
    id: 'fourHorns',
    name: 'Four notable horns toward the four winds',
    hebrew: 'חָזוּת אַרְבַּע',
    transliteration: 'ḥazut ʾarbaʿ',
    text:
        '"Therefore the he goat waxed very great: and when he was strong, '
        'the great horn was broken; and for it came up four notable ones '
        'toward the four winds of heaven" (Daniel 8:8). "Four kingdoms shall '
        'stand up out of the nation, but not in his power" (8:22).',
    meaning:
        'Alexander died in 323 BC at the height of his power, and his '
        'kingdom was parted among four of his generals: Cassander, '
        'Lysimachus, Seleucus and Ptolemy, the leopard\'s four heads (7:6).',
    passages: [ScripturePassage(_dan, 8, 8), ScripturePassage(_dan, 8, 22)],
    seeAlso: [ScripturePassage(_dan, 7, 6)],
    notStated:
        'The goat is drawn a second time, grown great, with the stump of the '
        'great horn and four horns spreading toward the quarters.',
  ),
  WalkPart(
    id: 'goatHorn',
    name: 'The little horn that waxed exceeding great',
    hebrew: 'קֶרֶן־אַחַת מִצְּעִירָה',
    transliteration: 'qeren-ʾaḥat mitseʿirah',
    text:
        '"Out of one of them came forth a little horn, which waxed exceeding '
        'great, toward the south, and toward the east, and toward the '
        'pleasant land … Yea, he magnified himself even to the prince of the '
        'host, and by him the daily sacrifice was taken away, and the place '
        'of his sanctuary was cast down" (Daniel 8:9–11). "In the latter '
        'time of their kingdom … a king of fierce countenance … shall also '
        'stand up against the Prince of princes; but he shall be broken '
        'without hand" (8:23–25).',
    meaning:
        'Rome, rising in the lands of the Greek kingdoms when it took '
        'Macedonia, the horn of Cassander, in 168 BC, and growing south to '
        'Egypt, east to Syria, and to the pleasant land, Judea, in 63 BC. It '
        'stood up against the Prince of princes when it crucified Christ, '
        'and took away the daily sacrifice and cast down the sanctuary in '
        'AD 70. "A nation of fierce countenance" is Moses\' own word for the '
        'eagle nation from far (Deuteronomy 28:49–50). It is "broken without '
        'hand" (8:25) as the image is by the stone cut out without hands, '
        'at Christ\'s return.',
    passages: [
      ScripturePassage(_dan, 8, 9, 12),
      ScripturePassage(_dan, 8, 23, 25),
    ],
    seeAlso: [
      ScripturePassage(ScripturePassage.deuteronomy, 28, 49, 50),
      ScripturePassage(_mat, 24, 15),
      ScripturePassage(_dan, 2, 34),
    ],
    notStated:
        'It is drawn growing out of the foremost of the four horns, '
        'reaching forward and up.',
  ),

  // --- Daniel 9: the seventy sevens -----------------------------------------
  WalkPart(
    id: 'decree',
    name: 'The going forth of the commandment',
    hebrew: 'מֹצָא דָבָר לְהָשִׁיב וְלִבְנוֹת יְרוּשָׁלִַם',
    transliteration: 'motsa davar lehashiv velivnot yerushalaim',
    text:
        '"Seventy weeks are determined upon thy people and upon thy holy '
        'city … Know therefore and understand, that from the going forth of '
        'the commandment to restore and to build Jerusalem unto the Messiah '
        'the Prince shall be seven weeks, and threescore and two weeks" '
        '(Daniel 9:24–25).',
    meaning:
        'The commandment of Artaxerxes to Ezra in the seventh year of his '
        'reign, 457 BC, giving him leave to set up the law, appoint judges '
        'and beautify the house of God at Jerusalem (Ezra 7:7–26). The weeks '
        'are sevens of years, a day for a year (Numbers 14:34; Ezekiel '
        '4:6): seventy sevens are 490 years, drawn here as a road of years, '
        'three cubits to a year.',
    passages: [ScripturePassage(_dan, 9, 24, 25)],
    seeAlso: [
      ScripturePassage(ScripturePassage.ezra, 7, 11, 26),
      ScripturePassage(ScripturePassage.numbers, 14, 34),
    ],
    notStated:
        'Which commandment is meant is not stated: Cyrus\'s (538 BC), '
        'Darius\'s (Ezra 6), Artaxerxes\'s to Ezra (457 BC) and to Nehemiah '
        '(444 BC) have each been taken for it. The year 457 BC is taken here.',
  ),
  WalkPart(
    id: 'sevenSevens',
    name: 'Seven sevens: the street and the wall built again',
    hebrew: 'שָׁבֻעִים שִׁבְעָה',
    transliteration: 'shavuʿim shivʿah',
    text:
        '"Seven weeks … the street shall be built again, and the wall, even '
        'in troublous times" (Daniel 9:25).',
    meaning:
        'Forty-nine years, from 457 to 408 BC: the work of Ezra and '
        'Nehemiah, who built the wall with a weapon in one hand (Nehemiah '
        '4:11), and the restoring of the city to the close of the Old '
        'Testament.',
    passages: [ScripturePassage(_dan, 9, 25)],
    seeAlso: [
      ScripturePassage(ScripturePassage.nehemiah, 4, 11, 12),
      ScripturePassage(ScripturePassage.nehemiah, 6, 15),
    ],
  ),
  WalkPart(
    id: 'sixtyTwo',
    name: 'Threescore and two sevens',
    hebrew: 'שָׁבֻעִים שִׁשִּׁים וּשְׁנַיִם',
    transliteration: 'shavuʿim shishshim ushenayim',
    text: '"And threescore and two weeks" (Daniel 9:25).',
    meaning:
        'Four hundred and thirty-four years more, from 408 BC, through the '
        'kingdoms of Persia and Greece and into Rome\'s, to AD 27: in all '
        '483 years unto Messiah the Prince.',
    passages: [ScripturePassage(_dan, 9, 25)],
  ),
  WalkPart(
    id: 'messiah',
    name: 'Unto Messiah the Prince',
    hebrew: 'עַד־מָשִׁיחַ נָגִיד',
    transliteration: 'ʿad-mashiaḥ nagid',
    text:
        '"Unto the Messiah the Prince shall be seven weeks, and threescore '
        'and two weeks" (Daniel 9:25).',
    meaning:
        'Jesus anointed with the holy spirit at his baptism, "God anointed '
        'Jesus of Nazareth with the Holy Ghost and with power" (Acts 10:38), '
        'in the fifteenth year of Tiberius Caesar (Luke 3:1, 21–23), AD 27: '
        '483 years from 457 BC, there being no year nought.',
    passages: [ScripturePassage(_dan, 9, 25)],
    seeAlso: [
      ScripturePassage(_luke, 3, 21, 23),
      ScripturePassage(_acts, 10, 38),
      ScripturePassage(ScripturePassage.mark, 1, 15),
    ],
    notStated:
        'It is drawn as a white pillar with a crown, beside the road at the '
        'end of the sixty-ninth seven.',
  ),
  WalkPart(
    id: 'cutOff',
    name: 'Messiah cut off, in the midst of the seven',
    hebrew: 'יִכָּרֵת מָשִׁיחַ וְאֵין לוֹ',
    transliteration: 'yikkaret mashiaḥ veʾen lo',
    text:
        '"And after threescore and two weeks shall Messiah be cut off, but '
        'not for himself" (Daniel 9:26). "And in the midst of the week he '
        'shall cause the sacrifice and the oblation to cease" (9:27).',
    meaning:
        'The crucifixion, three and a half years after his anointing, at '
        'the Passover of AD 30/31. His one offering made the sacrifices to '
        'cease as a way to God: the veil was rent (Matthew 27:51), and "this '
        'man, after he had offered one sacrifice for sins for ever, sat down '
        'on the right hand of God" (Hebrews 10:12).',
    passages: [ScripturePassage(_dan, 9, 26), ScripturePassage(_dan, 9, 27)],
    seeAlso: [
      ScripturePassage(_mat, 27, 50, 51),
      ScripturePassage(ScripturePassage.hebrews, 10, 12, 18),
      ScripturePassage(ScripturePassage.isaiah, 53, 8),
    ],
    notStated:
        'It is drawn as the stake and crossbeam of the Roman cross, halfway '
        'through the last seven.',
  ),
  WalkPart(
    id: 'lastSeven',
    name: 'The covenant confirmed for one seven',
    hebrew: 'שָׁבוּעַ אֶחָד',
    transliteration: 'shavuaʿ ʾeḥad',
    text:
        '"And he shall confirm the covenant with many for one week" (Daniel '
        '9:27).',
    meaning:
        'Christ confirmed the covenant first with Israel: three and a half '
        'years in his own ministry, "a minister of the circumcision … to '
        'confirm the promises made unto the fathers" (Romans 15:8), and '
        'three and a half more by his apostles in Jerusalem and Judea, to '
        'about AD 34, before the gospel went out to Samaria and the Gentiles '
        '(Acts 8; 10).',
    passages: [ScripturePassage(_dan, 9, 27)],
    seeAlso: [
      ScripturePassage(ScripturePassage.romans, 15, 8),
      ScripturePassage(_acts, 3, 25, 26),
    ],
  ),
  WalkPart(
    id: 'desolation',
    name: 'The city and the sanctuary destroyed',
    hebrew: 'וְהָעִיר וְהַקֹּדֶשׁ יַשְׁחִית',
    transliteration: 'vehaʿir vehaqqodesh yashḥit',
    text:
        '"And the people of the prince that shall come shall destroy the city '
        'and the sanctuary; and the end thereof shall be with a flood, and '
        'unto the end of the war desolations are determined … and for the '
        'overspreading of abominations he shall make it desolate" (Daniel '
        '9:26–27).',
    meaning:
        'The Romans under Titus, who burned the temple and laid the city '
        'waste in AD 70, forty years after the cross: "When ye therefore '
        'shall see the abomination of desolation, spoken of by Daniel the '
        'prophet … then let them which be in Judaea flee into the mountains" '
        '(Matthew 24:15–16); "when ye shall see Jerusalem compassed with '
        'armies, then know that the desolation thereof is nigh" (Luke '
        '21:20). The road goes on past the seventy sevens to the ruin.',
    passages: [ScripturePassage(_dan, 9, 26, 27)],
    seeAlso: [
      ScripturePassage(_mat, 24, 15, 16),
      ScripturePassage(_luke, 21, 20, 24),
      ScripturePassage(_luke, 19, 43, 44),
    ],
    sources: ['Josephus, War 6.4–6.10'],
  ),
];
