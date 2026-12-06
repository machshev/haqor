# The vision of the glory (Ezekiel 1)

`lib/src/walkthrough/ezekiel_vision.dart` (the river, the captives, the
cloud and the stations) and `ezekiel_vision_parts.dart` (the parts and
their readings) draw what Ezekiel saw by the river Chebar. It is listed
after Ezekiel's temple under **Bible walkthroughs**.

The chariot of the cherubim itself is in `glory.dart`, which also draws
Daniel's throne. Each prophet's description rules in his own walkthrough,
since the two visions show the same throne with different focuses and
symbols. Ezekiel's (`GloryStyle.ezekiel`) has:

- the four living creatures, Eden's `cherub()` (four faces, four wings,
  calf's feet), at `gloryCreatureAt` from the middle, facing out;
- the fire among them: coals, four lamps, and lightning to each creature;
- a wheel by each, between two creatures, `gloryWheelRadius` 5.5, a
  second wheel crosswise in it, the rings full of eyes;
- the firmament at `gloryFirmament`, the throne on it, the likeness of a
  man at `gloryManScale`, and the bow round about.

Everything is built at `gloryManScale` and laid in at `gloryScale` (0.4).
That makes the man life-size and the creatures four cubits high: those
seen in visions are of a man's size, as Jesus was, and as the angels
were who were taken for men. Daniel's throne and its figure are laid in
the same way.

The throne is sapphire and the man amber above and fire below (Ezekiel
1:26–27). `GloryStyle.daniel` draws only what Daniel names: the throne as
fiery flame on four wheels as burning fire (no eyes, no second wheel), and
the Ancient of days with his garment white as snow and his hair like wool
(Daniel 7:9).

## What moves

At **A whirlwind out of the north** the chariot comes down out of the
north and stands before Ezekiel. Its wheels turn as it comes and stop
when it stands: "when those went, these went; and when those stood, these
stood" (1:21). The motion system is `WalkMotion` (walk_model.dart) and
`MovingPiece` (scene.dart). Triangles built with `MeshBuilder.motion` set
are posed in place for some seconds after the eye arrives at a station.
They rest where they were built everywhere else, so tests and the depth
check see them standing.

## Readings

The vision is read on two levels, given together in each part's
**Its meaning**:

- In Ezekiel's day the glory of Yahweh comes out of the north, the way
  Babylon came, to judge Jerusalem. It leaves the temple and the city
  before they fall (10:18–19; 11:22–23), as haqor-core's
  `data/prophecies.json` has it.
- In the age to come, after John Thomas (Elpis Israel ch. 5; Eureka vol. 2
  ch. 4), it is "the Messiah upon his throne, surrounded by his saints":
  - the creatures and wheels are the saints glorified, the chariot of the
    cherubim;
  - the faces are the standards of the four camps (Numbers 2);
  - the eyes are the multitude of the saints;
  - the man is the Lord Jesus;
  - the bow is the covenant.

Verse numbers follow the Hebrew text: Ezekiel 21:30–32 is English
21:25–27.
