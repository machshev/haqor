// What Ezekiel saw by the river Chebar (Ezekiel 1), with its verses, what
// the text leaves open, and what each stands for. The vision is read twice
// over: in Ezekiel's day, the glory of Yahweh coming out of the north as
// Babylon came, to judge Jerusalem, and leaving the temple and the city
// (10:18–19; 11:22–23); and in the age to come, as John Thomas read it
// (Elpis Israel ch. 5; Eureka vol. 2 ch. 4), Christ upon his throne with
// his saints about him, made glorious by the spirit.

import 'walk_model.dart';

const _ezk = ScripturePassage.ezekiel;
const _rev = ScripturePassage.revelation;
const _num = ScripturePassage.numbers;
const _dan = ScripturePassage.daniel;

const ezekielVisionParts = <WalkPart>[
  WalkPart(
    id: 'chebar',
    name: 'The river Chebar',
    hebrew: 'נְהַר־כְּבָר',
    transliteration: 'nehar-kevar',
    text:
        '"Now it came to pass in the thirtieth year, in the fourth month, in '
        'the fifth day of the month, as I was among the captives by the river '
        'of Chebar, that the heavens were opened, and I saw visions of God" '
        '(Ezekiel 1:1). "The word of Yahweh came expressly unto Ezekiel the '
        'priest, the son of Buzi, in the land of the Chaldeans by the river '
        'Chebar" (1:3).',
    meaning:
        'The glory of Yahweh came to his people in captivity, far from the '
        'temple, in the fifth year of Jehoiachin\'s captivity (1:2), 593 BC: '
        'Yahweh was "a little sanctuary" to them in the countries where they '
        'were scattered (11:16), while the house at Jerusalem stood empty of '
        'his glory and waited for its fall.',
    passages: [ScripturePassage(_ezk, 1, 1, 3)],
    seeAlso: [
      ScripturePassage(_ezk, 3, 15),
      ScripturePassage(_ezk, 11, 16),
      ScripturePassage(ScripturePassage.psalms, 137, 1),
    ],
    notStated:
        'The river is not described. It is drawn as a canal of the flat '
        'land of the Chaldeans, running east and west, with reeds.',
  ),
  WalkPart(
    id: 'ezekiel',
    name: 'Ezekiel among the captives',
    hebrew: 'יְחֶזְקֵאל',
    transliteration: 'yeḥezqel',
    text:
        '"I was among the captives by the river of Chebar" (Ezekiel 1:1); '
        '"and the hand of Yahweh was there upon him" (1:3). "And when I saw '
        'it, I fell upon my face, and I heard a voice of one that spake" '
        '(1:28).',
    meaning:
        'A priest (1:3) who would never serve in the temple, made a watchman '
        'to the house of Israel (3:17). He falls on his face as John did '
        'before the glorified Christ (Revelation 1:17) and Daniel before the '
        'man clothed in linen (Daniel 10:9).',
    passages: [ScripturePassage(_ezk, 1, 1, 3), ScripturePassage(_ezk, 1, 28)],
    seeAlso: [
      ScripturePassage(_ezk, 3, 17),
      ScripturePassage(_rev, 1, 17),
      ScripturePassage(_dan, 10, 8, 9),
    ],
    notStated:
        'He is drawn on the south bank looking north, with a few of the '
        'captives and their tents behind him.',
  ),
  WalkPart(
    id: 'cloud',
    name: 'A whirlwind out of the north',
    hebrew: 'רוּחַ סְעָרָה בָּאָה מִן־הַצָּפוֹן',
    transliteration: 'ruaḥ seʿarah baʾah min-hatsafon',
    text:
        '"And I looked, and, behold, a whirlwind came out of the north, a '
        'great cloud, and a fire infolding itself, and a brightness was about '
        'it, and out of the midst thereof as the colour of amber, out of the '
        'midst of the fire" (Ezekiel 1:4).',
    meaning:
        'Out of the north, the way Babylon came against Jerusalem: "Out of '
        'the north an evil shall break forth upon all the inhabitants of the '
        'land" (Jeremiah 1:14); "behold, he shall come up as clouds, and his '
        'chariots shall be as a whirlwind" (Jeremiah 4:13). The glory of '
        'Yahweh comes in judgment, and Nebuchadnezzar\'s armies are its '
        'instrument. Thomas: the spirit "in tempestuous and destructive '
        'operation", as it will be again when Christ and the saints come to '
        'judge the nations.',
    passages: [ScripturePassage(_ezk, 1, 4)],
    seeAlso: [
      ScripturePassage(ScripturePassage.jeremiah, 1, 13, 15),
      ScripturePassage(ScripturePassage.jeremiah, 4, 6, 13),
      ScripturePassage(ScripturePassage.psalms, 18, 8, 13),
      ScripturePassage(ScripturePassage.exodus, 13, 21, 22),
      ScripturePassage(_ezk, 10, 3, 4),
    ],
    notStated:
        'The cloud\'s size and shape are not given. It is drawn as a whirlwind '
        'looks from afar, a pillar of cloud turning about the chariot: '
        'Yahweh went before Israel in a pillar of cloud (Exodus 13:21), and '
        'the cloud filled the house in Ezekiel\'s own vision (10:4). It is open low '
        'toward Ezekiel, so the chariot shows out of its midst. It is first '
        'seen by night, the fire infolding itself glowing in it as in the '
        'pillar of fire, the brightness about it lighting the plain.',
  ),
  WalkPart(
    id: 'creatures',
    name: 'Four living creatures',
    hebrew: 'אַרְבַּע חַיּוֹת',
    transliteration: 'ʾarbaʿ ḥayyot',
    text:
        '"Also out of the midst thereof came the likeness of four living '
        'creatures. And this was their appearance; they had the likeness of '
        'a man. And every one had four faces, and every one had four wings. '
        'And their feet were straight feet; and the sole of their feet was '
        'like the sole of a calf\'s foot: and they sparkled like the colour of '
        'burnished brass. And they had the hands of a man under their wings '
        'on their four sides … they went every one straight forward" '
        '(Ezekiel 1:5–9). "And I knew that they were the cherubims" (10:20).',
    meaning:
        'The cherubim, the bearers of Yahweh\'s throne, "the chariot of the '
        'cherubims" (1 Chronicles 28:18). Thomas: "taken collectively", the '
        'vision is "the Messiah upon his throne, surrounded by his saints, '
        'and all energized and made glorious by the Spirit of God"; the '
        'living creatures are the saints raised and glorified, one body, '
        'spirit "multitudinously manifested", the four "living ones" about '
        'the throne who sing "thou hast redeemed us to God by thy blood" '
        '(Revelation 4:6–8; 5:8–10).',
    passages: [ScripturePassage(_ezk, 1, 5, 9), ScripturePassage(_ezk, 1, 12)],
    seeAlso: [
      ScripturePassage(_ezk, 10, 20, 22),
      ScripturePassage(_rev, 4, 6, 8),
      ScripturePassage(_rev, 5, 8, 10),
    ],
    sources: ['John Thomas, Elpis Israel ch. 5', 'Eureka vol. 2 ch. 4'],
    notStated:
        'Their height is not given. They "had the likeness of a man", and '
        'those seen in visions are of a man\'s size, as the angels who '
        'were taken for men: they are drawn four cubits high, each facing '
        'out, the man\'s face before.',
  ),
  WalkPart(
    id: 'faces',
    name: 'The faces of a man, a lion, an ox and an eagle',
    hebrew: 'פְּנֵי אָדָם וּפְנֵי אַרְיֵה … וּפְנֵי־שׁוֹר … וּפְנֵי־נָשֶׁר',
    transliteration: 'pene ʾadam ufene ʾaryeh … ufene-shor … ufene-nesher',
    text:
        '"As for the likeness of their faces, they four had the face of a '
        'man, and the face of a lion, on the right side: and they four had '
        'the face of an ox on the left side; they four also had the face of '
        'an eagle" (Ezekiel 1:10).',
    meaning:
        'Thomas: the standards of the four camps of Israel about the '
        'tabernacle, the lion for Judah on the east, the man for Reuben on '
        'the south, the ox for Ephraim on the west and the eagle for Dan on '
        'the north (Numbers 2): the saints encamped about the throne as '
        'Israel was about the tabernacle, a face toward every quarter, so '
        'they go every way without turning.',
    passages: [ScripturePassage(_ezk, 1, 10)],
    seeAlso: [
      ScripturePassage(_num, 2, 2, 31),
      ScripturePassage(_ezk, 10, 14),
      ScripturePassage(_rev, 4, 7),
    ],
    sources: ['John Thomas, Eureka vol. 2 ch. 4'],
    notStated:
        'Each face is carved in the round on one head, the man before, the '
        'lion on the right, the ox on the left and the eagle behind.',
  ),
  WalkPart(
    id: 'wings',
    name: 'Their wings joined one to another',
    hebrew: 'כַּנְפֵיהֶם',
    transliteration: 'kanfehem',
    text:
        '"Their wings were joined one to another … Thus were their faces: '
        'and their wings were stretched upward; two wings of every one were '
        'joined one to another, and two covered their bodies" (Ezekiel 1:9, '
        '11). "And when they went, I heard the noise of their wings, like the '
        'noise of great waters, as the voice of the Almighty … when they '
        'stood, they let down their wings" (1:24).',
    meaning:
        'One body under one spirit, every one joined to the next: "whither '
        'the spirit was to go, they went" (1:12). The noise of great waters '
        'is the voice of the glorified Christ and of the multitude with him '
        '(Revelation 1:15; 19:6).',
    passages: [
      ScripturePassage(_ezk, 1, 9),
      ScripturePassage(_ezk, 1, 11),
      ScripturePassage(_ezk, 1, 23, 25),
    ],
    seeAlso: [ScripturePassage(_rev, 1, 15), ScripturePassage(_rev, 19, 6)],
    notStated:
        'The wings are drawn feathered, two stretched up toward the next '
        'creature\'s and two folded down over the body.',
  ),
  WalkPart(
    id: 'fire',
    name: 'Coals of fire, lamps and lightning',
    hebrew: 'גַּחֲלֵי־אֵשׁ … כְּמַרְאֵה הַלַּפִּדִים',
    transliteration: 'gaḥale-ʾesh … kemarʾeh hallappidim',
    text:
        '"As for the likeness of the living creatures, their appearance was '
        'like burning coals of fire, and like the appearance of lamps: it '
        'went up and down among the living creatures; and the fire was '
        'bright, and out of the fire went forth lightning. And the living '
        'creatures ran and returned as the appearance of a flash of '
        'lightning" (Ezekiel 1:13–14).',
    meaning:
        'The coals of fire from between the cherubim were scattered over '
        'Jerusalem (10:2, 6–7): the city was burned by the Chaldeans. '
        'Thomas: the "seven lamps of fire" before the throne and the '
        'lightnings out of it are the same spirit (Revelation 4:5), the '
        'saints going forth in judgment.',
    passages: [ScripturePassage(_ezk, 1, 13, 14)],
    seeAlso: [
      ScripturePassage(_ezk, 10, 2, 7),
      ScripturePassage(_rev, 4, 5),
      ScripturePassage(ScripturePassage.kings2, 25, 9),
    ],
    notStated:
        'A bed of coals is drawn in the midst of the four, the fire leaping '
        'out of it, four lamps on stands about it, and lightning going out to '
        'each creature.',
  ),
  WalkPart(
    id: 'wheels',
    name: 'A wheel in the middle of a wheel',
    hebrew: 'הָאוֹפַן בְּתוֹךְ הָאוֹפָן',
    transliteration: 'haʾofan betokh haʾofan',
    text:
        '"Now as I beheld the living creatures, behold one wheel upon the '
        'earth by the living creatures, with his four faces. The appearance '
        'of the wheels and their work was like unto the colour of a beryl: '
        'and they four had one likeness: and their appearance and their work '
        'was as it were a wheel in the middle of a wheel. When they went, '
        'they went upon their four sides: and they turned not when they went" '
        '(Ezekiel 1:15–17). "For the spirit of the living creature was in '
        'the wheels" (1:20).',
    meaning:
        'Thomas: "these four living ones and the four wheels are THE CHARIOT '
        'OF THE CHERUBIM", the chariot in which God rides forth against the '
        'enemies of the house of David, moving only as the spirit moves: '
        '"when those went, these went; and when those stood, these stood" '
        '(1:21). They went with the glory from the threshold of the house '
        'to the mountain east of the city (10:18–19; 11:22–23).',
    passages: [
      ScripturePassage(_ezk, 1, 15, 17),
      ScripturePassage(_ezk, 1, 19, 21),
    ],
    seeAlso: [
      ScripturePassage(_ezk, 10, 9, 13),
      ScripturePassage(_ezk, 10, 18, 19),
      ScripturePassage(ScripturePassage.chronicles1, 28, 18),
    ],
    sources: ['John Thomas, Eureka vol. 2 ch. 4'],
    notStated:
        'Their size is not given beyond "so high that they were dreadful". '
        'They are drawn some four and a half cubits across, higher than '
        'the creatures, one between each two '
        'creatures, of a beryl\'s yellow-green, the second wheel set '
        'crosswise in the first so the pair can go every way.',
  ),
  WalkPart(
    id: 'eyes',
    name: 'Their rings full of eyes',
    hebrew: 'מְלֵאֹת עֵינַיִם סָבִיב',
    transliteration: 'meleʾot ʿenayim saviv',
    text:
        '"As for their rings, they were so high that they were dreadful; and '
        'their rings were full of eyes round about them four" (Ezekiel 1:18).',
    meaning:
        'Thomas: "each eye is symbolical of a saint. The eyes are \'a great '
        'multitude which no man can number\'" (Revelation 7:9): the eyes of '
        'Yahweh "which run to and fro through the whole earth" (Zechariah '
        '4:10), seeing all the earth through those who reign with Christ.',
    passages: [ScripturePassage(_ezk, 1, 18)],
    seeAlso: [
      ScripturePassage(_ezk, 10, 12),
      ScripturePassage(_rev, 4, 6, 8),
      ScripturePassage(ScripturePassage.zechariah, 4, 10),
    ],
    sources: ['John Thomas, Eureka vol. 2 ch. 4'],
    notStated:
        'The eyes are drawn in pairs all about both rings of every wheel, '
        'looking out.',
  ),
  WalkPart(
    id: 'firmament',
    name: 'The firmament as the terrible crystal',
    hebrew: 'רָקִיעַ כְּעֵין הַקֶּרַח הַנּוֹרָא',
    transliteration: 'raqiaʿ keʿen haqqeraḥ hannora',
    text:
        '"And the likeness of the firmament upon the heads of the living '
        'creature was as the colour of the terrible crystal, stretched forth '
        'over their heads above. And under the firmament were their wings '
        'straight, the one toward the other" (Ezekiel 1:22–23). "And there '
        'was a voice from the firmament that was over their heads" (1:25).',
    meaning:
        'Raqiaʿ is the word of the firmament of the second day (Genesis 1:6), '
        'a thing beaten out and spread. Above it is the throne; beneath it '
        'the living creatures: the heavens of a new order, in which "they '
        'that be wise shall shine as the brightness of the firmament" '
        '(Daniel 12:3), which Thomas joins to this glory clothing the saints.',
    passages: [
      ScripturePassage(_ezk, 1, 22, 23),
      ScripturePassage(_ezk, 1, 25),
    ],
    seeAlso: [
      ScripturePassage(ScripturePassage.genesis, 1, 6, 8),
      ScripturePassage(ScripturePassage.exodus, 24, 10),
      ScripturePassage(_dan, 12, 3),
    ],
    notStated:
        'Qeraḥ is ice or crystal. It is drawn as a pale clear floor, '
        'some ten cubits square, over the wings.',
  ),
  WalkPart(
    id: 'throne',
    name: 'The likeness of a throne, as a sapphire stone',
    hebrew: 'כְּמַרְאֵה אֶבֶן־סַפִּיר דְּמוּת כִּסֵּא',
    transliteration: 'kemarʾeh ʾeven-sappir demut kisse',
    text:
        '"And above the firmament that was over their heads was the likeness '
        'of a throne, as the appearance of a sapphire stone" (Ezekiel 1:26).',
    meaning:
        'The throne of Yahweh\'s kingdom over Israel, which David\'s sons sat '
        'upon (1 Chronicles 29:23) and which was overturned when Zedekiah '
        'fell, "until he come whose right it is; and I will give it him" '
        '(21:32). Under the God of Israel the elders saw "a paved work of a '
        'sapphire stone" (Exodus 24:10).',
    passages: [ScripturePassage(_ezk, 1, 26)],
    seeAlso: [
      ScripturePassage(ScripturePassage.exodus, 24, 10),
      ScripturePassage(ScripturePassage.chronicles1, 29, 23),
      ScripturePassage(_ezk, 21, 30, 32),
    ],
    notStated:
        'Its form is not described. It is drawn as a high-backed seat of '
        'deep blue on the firmament.',
  ),
  WalkPart(
    id: 'man',
    name: 'The likeness as the appearance of a man',
    hebrew: 'דְּמוּת כְּמַרְאֵה אָדָם',
    transliteration: 'demut kemarʾeh ʾadam',
    text:
        '"And upon the likeness of the throne was the likeness as the '
        'appearance of a man above upon it. And I saw as the colour of '
        'amber, as the appearance of fire round about within it, from the '
        'appearance of his loins even upward, and from the appearance of his '
        'loins even downward, I saw as it were the appearance of fire, and '
        'it had brightness round about" (Ezekiel 1:26–27).',
    meaning:
        '"This was the appearance of the likeness of the glory of Yahweh" '
        '(1:28). Thomas: a man, adam, the second Adam, the Lord Jesus, as he '
        'will sit on the throne of his glory: the fire is the spirit of God '
        'and the brightness of the Messiah, the same glory that will clothe '
        'the saints. John saw him so, "his feet like unto fine brass, as if '
        'they burned in a furnace" (Revelation 1:15).',
    passages: [ScripturePassage(_ezk, 1, 26, 28)],
    seeAlso: [
      ScripturePassage(_ezk, 8, 2),
      ScripturePassage(_rev, 1, 13, 16),
      ScripturePassage(_dan, 7, 13, 14),
    ],
    sources: ['John Thomas, Eureka vol. 2 ch. 4; Elpis Israel ch. 5'],
    notStated:
        'Ḥashmal, amber, is a glowing metal. He is drawn seated, life-size, '
        'as the Lord Jesus was a man of ordinary stature: glowing amber '
        'above, the legs as fire, the face as light with no features.',
  ),
  WalkPart(
    id: 'bow',
    name: 'As the bow in the cloud',
    hebrew: 'כְּמַרְאֵה הַקֶּשֶׁת אֲשֶׁר יִהְיֶה בֶעָנָן',
    transliteration: 'kemarʾeh haqqeshet ʾasher yihyeh veʿanan',
    text:
        '"As the appearance of the bow that is in the cloud in the day of '
        'rain, so was the appearance of the brightness round about. This was '
        'the appearance of the likeness of the glory of Yahweh" (Ezekiel '
        '1:28).',
    meaning:
        'Thomas: "the rainbow, then, is the token, or symbol of the '
        'Covenant" (Genesis 9:13), and the man under it is the subject of '
        'the covenant. Even in the judgment that was coming, Yahweh '
        'remembered his promises: "a rainbow round about the throne" '
        '(Revelation 4:3).',
    passages: [ScripturePassage(_ezk, 1, 28)],
    seeAlso: [
      ScripturePassage(ScripturePassage.genesis, 9, 12, 16),
      ScripturePassage(_rev, 4, 3),
      ScripturePassage(_rev, 10, 1),
    ],
    sources: ['John Thomas, Eureka vol. 2 ch. 4'],
    notStated:
        'It is drawn as a whole ring of the bow\'s colours behind the throne, '
        'round about the man.',
  ),
];
