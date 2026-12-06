# The visions of Daniel

`lib/src/walkthrough/daniel.dart` (geometry and stations) and
`daniel_parts.dart` (the parts and their readings) draw the visions of
Daniel 2, 7, 8 and 9 as one walkthrough, listed last under **Bible
walkthroughs**. Unlike the other models it is not a place but a vision, so
the four visions are set out together on one plain, in cubits:

- **Daniel 2**, at the middle: the great image facing east, sixty cubits
  high (the height of the image of 3:1), its metals each a part; the stone
  at its feet and the rocky hill to the north it was cut from; the image
  broken like chaff (layer hidden until its station); and the great mountain
  that fills the plain (hidden until its station, which hides the other
  visions).
- **Daniel 7**, to the west: the great sea beyond `shoreX`, the four winds
  as whirls over it, and the four beasts on the shore. The throne of the
  Ancient of days faces them, with its wheels, the ministering ranks, the
  open book, the thrones of the horns cast down, the fiery stream running
  to the fourth beast, and the son of man on the clouds before the throne.
- **Daniel 8**, to the south: the river Ulai, the ram on its bank, the
  he-goat charging from the west above the ground, and the goat grown great
  with four horns and the little horn.
- **Daniel 9**, to the north: the seventy sevens as a road of years, three
  cubits to a year (`roadX`), with the commandment, the wall built again,
  Messiah the Prince after 483 years, the stake in the midst of the last
  seven, the end of the 490, and a fainter way on to the ruin of AD 70.

The throne of the Ancient of days comes from `glory.dart` in
`GloryStyle.daniel`. It is the same throne upon wheels that Ezekiel saw
(`doc/ezekiel-vision.md`), but drawn only as Daniel describes it: a
throne like the fiery flame on four wheels of burning fire, with the
Ancient of days in white. There are no living creatures, firmament, eyes
or bow, which are Ezekiel's. Figures drawn at a man's size and scaled up
(the Ancient of days, the son of man, both two and a half times) go
through `scaledInto`; beasts are built at their natural size with
`_Sc`, which scales and can roll them (the bear raised on one side).

## What each stands for

`WalkPart.meaning` (shown as **Its meaning** in the part card and the item
preview) holds the reading Haqor takes. These follow John Thomas (Elpis
Israel ch. 12–16, Exposition of Daniel, Eureka), stated plainly:

- Image and beasts: Babylon, Media and Persia, Greece, Rome. The legs are
  the eastern and western empires; the feet and toes the kingdoms of Rome's
  lands in the latter days, the iron the west (the Holy Roman Empire and the
  papal kingdoms), the clay the Russian power with the Greek lands. The image
  stands whole again under Gog, and the stone, Christ at his return, strikes
  it then; the mountain is the kingdom of God.
- The bear's three ribs: the three presidents of Daniel 6:2–3. The
  leopard's heads: the four kingdoms toward the four winds from the land.
- The little horn of Daniel 7: twofold, the horn the Holy Roman emperor (from
  AD 800), its eyes and mouth the Papacy; the three horns the Vandals, the
  Lombards and the Huns; the 1,260 years from AD 604–608 to 1864–1870.
- Daniel 7:9–14 is the judgment at Christ's return: the thrones of the
  horns cast down (drawn tipped over), the Ancient of days the Father,
  manifest in the Son when he comes; the thousand thousands and the clouds
  the saints; the one like a son of man Christ with his saints receiving the
  kingdom he went up to receive (Luke 19:12). Thomas's earlier Eureka made
  the Ancient of days Christ himself; his later Exposition is followed.
- The little horn of Daniel 8: Rome, grown in the northern (Seleucid) horn,
  which crucified Christ and cast down the sanctuary in AD 70; in "the
  latter time of their kingdom" the Russian power in the same lands, broken
  without hand at the return. The 2300 evening-mornings are not drawn
  (Thomas read 2,400 with the Septuagint).
- The seventy sevens: from Artaxerxes' commandment to Nehemiah in his
  twentieth year (Thomas's 456 BC; Ptolemy's canon gives 445 BC). The 483
  years reach John's proclamation of Messiah the Prince; the last seven's
  latter half is Christ's ministry, and the cross ends the 490. AD 70 falls
  after them (`decreeBC`, `cutOffYear`, `desolationYear`).

Verse numbers follow the Hebrew text, as the reader does: Daniel 4:30–31
and 6:1–3 where English Bibles have 4:33–34 and 5:31–6:2, and Nehemiah 4:11
for English 4:17.

## What moves

At **The stone cut out without hands** the stone flies from its hollow in
the hill and strikes the feet, every six seconds while the eye stays. Each
beast rises out of the sea and comes up the shore at its own station, and
all four come up one after another at **The four winds upon the great
sea** (`DanielModel.motions`).
