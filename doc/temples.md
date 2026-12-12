# The temples

**Bible walkthroughs** in the reader's menu lists the 3D models
(`lib/src/walkthrough/models.dart`); each opens in the same walkthrough page
as the tabernacle (`doc/tabernacle.md` describes the controls and the
renderer). Every model is a `WalkModel` (`walk_model.dart`): its parts,
with their Hebrew, verses and what the sources leave open; its stations;
its layers; its mesh; and `view`, which leaves out what the eye cannot see
from where it stands.

Walls are built with `MeshBuilder.rect`, whose doors and windows are real
openings lined to a depth. What fills an opening never has to sort against
the wall round it, so the painter's algorithm cannot show a wall through a
window.

## The temple of Solomon

`solomon_temple.dart`, from 1 Kings 6–7 and 2 Chronicles 3–4, in cubits.
The house's inside runs 60 × 20: the holy place 40, the oracle a cube of 20
(6:16–20). The porch is 20 × 10 within (6:3). The side chambers are three
storeys of five cubits (6:10), five, six and seven broad as the wall steps
in (6:6).

What is counted is checked in `test/walk_models_test.dart`:

- 400 pomegranates, two rows of 100 on each capital (7:20, 42);
- 12 oxen under the sea, three looking each way, their hinder parts
  inward (7:25);
- 10 stands, 10 lampstands and 10 tables, five on each side (7:39, 49;
  2 Chronicles 4:7–8).

Readings chosen where the text leaves room:

- **The porch** is drawn 120 cubits high, as 2 Chronicles 3:4 gives it.
  1 Kings gives no height, and some Greek and Syriac copies of Chronicles
  read 20. The way in is drawn 14 wide (Ezekiel 40:48) and 30 high.
- **Walls.** No thickness is given. The house wall is drawn 6 cubits at the
  foot and the chambers' outer wall 5, as Ezekiel measures his (41:5, 9).
  The wall steps in a cubit at each storey, so the chambers' outer face is
  straight.
- **The courts.** Their sizes are not given. The house doubles the
  mishkan: 60 × 20 × 30 for 30 × 10 × 10, and the oracle 20 for 10. So the
  inner court is drawn as the tabernacle's court doubled, 200 × 100, with
  the house in its western half. It is raised three cubits ("the higher
  court", Jeremiah 36:10). The great court is drawn 370 × 220 with a gate
  on each side. Both have three courses of hewn stone and one of cedar
  beams (6:36; 7:12), each course drawn a cubit and a half.
- **The porters' posts** (1 Chronicles 26:12–19) put a gate on the west,
  Shallecheth, "by the causeway of the going up". It is drawn on the
  house's axis. The causeway is drawn twelve cubits broad, running straight
  down the slope toward the Tyropoeon. Its deck lies on the ground by the
  gate and a cubit and a half above it lower down, never above the court.
  Parbar (26:18; the parvarim of 2 Kings 23:11) is taken as a colonnade
  inside the west wall. The house of Asuppim (26:15, 17) is drawn as
  storehouses either side of the south gate. The chambers and treasuries
  of David's pattern (28:12) are drawn as a row along the north wall. Where
  any of these stood is not given.
- **The side chambers within.** The house wall steps in a cubit at each
  storey. The floor beams of the middle and third storeys lie on those
  rests, not in the wall (6:6), and are boarded over. A partition is drawn
  about every ten cubits, each with a door through it. The winding stair
  (לוּלִים, 6:8) is drawn as a stair turning about a post: eleven steps of
  half a cubit to a storey, from the chamber inside the south door up to
  the third storey. The Mishnah uses the word for openings in a floor
  (Middot 4:5). This layer is seen only when the walls are lifted away
  ("The plan of the house", "The winding stairs").
- **The vessels.** The bronze pots, shovels, basins and fleshhooks (7:40,
  45; 2 Chronicles 4:16) are drawn as three sets by the altar's south
  side. The gold firepans, spoons, bowls, basins and snuffers (7:50) are
  drawn as one set beside the altar of gold.
- **The altar** (2 Chronicles 4:1) is drawn 24 cubits before the porch.
  It has horns, a ledge, and steps on the east as Ezekiel's altar has them
  (43:17).
- **Jachin and Boaz** stand free before the porch. Right is taken as south,
  for one in the house looking out. Each capital is drawn as a bowl (7:41)
  under its network, with seven chain wreaths and the two rows of
  pomegranates, and four cubits of lily work above (7:19). 2 Kings 25:17's
  three-cubit capital and 2 Chronicles 3:15's 35 cubits are noted, not
  drawn.
- **The sea's** thirty cubits (7:23) are taken round the body below the
  flared brim. The knops under the brim are drawn as two bands.
- **Doorways.** "A fourth" (6:33) and "a fifth" (6:31) are taken as parts
  of the 20-cubit wall: openings 5 and 4 cubits wide, 10 and 8 high. Some
  read "a fifth" as a five-sided frame.
- **Within,** the carving is drawn as a cherub on each side of a palm
  (Ezekiel 41:18), between rows of open flowers. The veil (2 Chronicles
  3:14) hangs in the oracle's doorway with the olive doors open. The ten
  lampstands and tables follow the tabernacle's pattern, the lampstands
  without their cups.
- **The cherubim** of the oracle stand on their feet facing the house (2
  Chronicles 3:13), wing to wing over the ark, whose poles run east to
  west (1 Kings 8:8).

The view leaves out the outside from within the house, and leaves out the
other room past the veil. The station "The plan of the house" lifts the
walls and roof away.

**The cloud and the fire** of the dedication (1 Kings 8:10–11; 2
Chronicles 5:13–14; 7:1–3) are a layer that is hidden unless the layers
menu or one of two stations ("The glory fills the house", "Within the
cloud") shows it. The fire falls as a column onto the altar. The cloud
lies on the roofs and fills the holy place and the oracle. The cloud
inside each room is its own layer (`gloryWithin`, `gloryOracle`), so
neither shows through the walls from the other room. Hezekiah's model
draws neither.

## The temple of Herod

`herod_temple.dart` is the temple of the gospels and Acts. Scripture names
its parts but gives few measures. The measures come from Josephus, a priest
who served in it (Jewish War 5.5; Antiquities 15.11). Josephus can be relied
on for things in his own day. Where he is silent, a measure comes from one
of two places, and each part says which:

- the Mishnah (Middot), written down later;
- the walls of the mount that still stand.

Each part lists its verses, then its sources outside scripture ("Other
sources" in the panel). Scripture ties in at these stations:

- the pinnacle (Matthew 4:5);
- Solomon's porch (John 10:23; Acts 3:11);
- the court without (Revelation 11:2);
- the middle wall of partition (Ephesians 2:14; Acts 21:28);
- the treasury in the women's court (Mark 12:41);
- the gate Beautiful (Acts 3:2);
- the altar (Matthew 23:35);
- the altar of incense (Luke 1:11);
- the veil rent (Matthew 27:51; Hebrews 10:20);
- the stairs of the castle (Acts 21:35, 40).

The levels are Leen Ritmeyer's (*The Quest*, 2006), which put the house
floor on the top of the rock, three fingers under it (Yoma 5:2), so that
the two scenes of the mount agree:

- the women's court on the mount's level, 0;
- the terrace (חֵיל) on the south, west and north of the inner court, up
  12 steps half a cubit high and deep (Middot 2:3), at 6;
- the inner court at 6, up 15 semicircular steps from the women's court
  (War 5.5.3; Middot 2:5), with the doors of the music chambers under it
  either side (2:6);
- 12 up to the house, at 12 (5.5.4), the stone of foundation showing in
  the holy of holies with the flat cut Ritmeyer takes for the ark's place.

Josephus's fourteen steps and five more (War 5.5.2) are named in the
terrace's part.

The tests check these and the 162 pillars of the royal cloister
(Antiquities 15.11.5).

Readings chosen:

- **The mount** is a rectangle of 570 × 910 cubits, near the size of the
  walls that remain: about 535 on the south, 600 on the north, 930 on the
  west and 888 on the east. Josephus gives a furlong a side (Antiquities
  15.11.3). The outer faces are drawn with the drafted margins those walls
  show, standing 45 cubits above the ground about. What remains in and
  against them is placed from OpenStreetMap's outline of the Haram, each
  at its fraction along its wall.
  The pinnacle ("the little wing") is no turret but the south-west corner
  of the wall's top over the royal cloister's roof, with its parapet: the
  place of trumpeting (War 4.9.12), which Ritmeyer, and Mazar as he tells,
  thought the likelier, over the busiest crossing of the streets; about
  15 m above the court by Ritmeyer. The trumpeting stone is its own part:
  the parapet's corner stone, about 2.4 m long and 1 m high, a niche in
  its inner side on the south with the writing over it (Ritmeyer 2018),
  the priest before it with his trumpet. The niche's size is not
  published (drawn a metre wide). The same corner is drawn at the
  south-east, where later tradition (the Bordeaux pilgrim, AD 333) puts
  the pinnacle. The four towers of War 4.9.12 were the Zealots', of AD
  68–69, and are not drawn.
  How the priest went up no source says. The roofs of the other
  cloisters do not lead there, the royal cloister's middle walk standing
  twice the height of its side walks between; so a stair is drawn within
  the cloister (`_trumpetStair`, its own part): in the west end of the
  south walk, between the mount's wall and the first pillar, five flights
  of twelve steps about a spine wall, its door on the walk, up through
  the roof to the wall's top at the corner. The holy house had such a
  winding stair to its chambers' roofs (Middot 4:5; 1 Kings 6:8).

- **The south gates.** The double gate (two doorways of 11 cubits) and
  the triple (three of 4 m), 70 m apart, their sills 6 m over the street
  below (11 cubits; the ground at the walls' foot is drawn level at −45).
  Before the double gate, thirty steps 64 m broad, treads of 30 and 90 cm
  by turns, as they remain; before the triple, 30 cubits broad (mostly
  gone). A street runs along the wall at the sills.
- **The passages** within them (`_Passage`): a hall vaulted in cells over
  columns (the double gate's four domes on one column, under al-Aqsa),
  then steps of half a cubit up under the royal cloister to the court,
  about 80 m in all, two aisles or three. Where the roof meets the paving
  the passage opens as a stairwell, walled round, north of the royal
  cloister; the paving is cut there and `floorAt` follows the steps.
- **The west wall** has Josephus's four gates (Antiquities 15.11.5): the
  bridge (Wilson's arch, 13 m, drawn 7.5 m broad as first built, one arch
  and then a solid causeway on to the upper city; see below), two at the street to the suburbs (Barclay's, under
  the Mughrabi gate, with a stair up from the street; Warren's, about 40 m
  north of the bridge), each with a passage up to the court, and the
  stair at the corner: Robinson's arch, 15 m across, 12 m from the corner,
  on a pier with four shops, its stair of ninety steps going down south
  on vaults. The paved street runs along the west and south walls, a row
  of shops on its far side.
- **The stair at the south-east** follows Ritmeyer: the spring of an arch
  in the east wall just south of the straight joint (z 386–396), drawn 13
  cubits across to a pier, its deck at the vaults' floor (12.5 m under the
  court) before a double doorway into them, its stair of 42 steps going
  down south along the wall to the road. Today the spring's stones and the
  walled-up doorway remain (`eastArchRemains`, `eastArchDoorways`).
- **The cloisters** are double, 30 broad, with pillars of 25 cubits (War
  5.5.2) drawn 14 apart. Josephus ties the east cloister to the old kings
  (Antiquities 15.11.3), so it is drawn as Solomon's porch; John and Luke
  give the name but not the place.
- **The royal cloister's** 162 pillars are drawn in rows of 41, 40, 41 and
  40. Its aisles of 30, 45 and 30 feet, 50 and 100 high, are converted at
  the drawing's cubit.
- **The partition** runs at the foot of the terrace's steps and round
  the women's court, open before each gate. Its pillars carry the words of the Greek warning stone found in
  1871.
- **The place.** The holy of holies stands on the rock under the Dome of
  the Rock, its western part. The rock's place comes from the Haram's
  outline in OpenStreetMap, set on the drawn mount by its fraction along
  each wall (the mount is drawn square-cornered; the walls that remain are
  not quite). The sanctuary's front is at x 0, z −2.
- **The courts** are the Mishnah's size: the women's court 135 square, the
  inner court 187 by 135 (Middot 2:5; 5:1). The altar is the Mishnah's, 32
  square in three stages with horns, 9 high to its top, and a slope 32 by 16
  on the south (Middot 3:1, 3). Josephus's altar of 50 square and 15 high
  (War 5.5.6) is named in its part: with it the courts do not fit between
  the rock and the east cloister.
- **The gates.** War counts four on the north, four on the south and two
  on the east. Antiquities counts three on each side of the inner court.
  Both hold if the women's court has one of its own on each side. The gate
  houses are drawn 20 deep, not 30, to fit the courts. The Corinthian gate
  is 50 high with doors of 40 (War 5.5.3); it may be Luke's gate Beautiful,
  but Luke does not say.
- **The holy house.** Its front is 100 broad and 100 high; behind, 60
  broad, the upper part 32 (War 5.5.4–5). It is 100 long (Antiquities
  15.11.3). The porch is 90 high, 50 long and 20 through, with a doorless
  gate of 70 × 25 and the golden vine over the doors. The doors are 55 ×
  16, behind the Babylonian curtain worked with the heavens. Within, the
  holy place is 40 and the holy of holies 20, both 60 high. One veil parts
  them, as Josephus has it; the Mishnah has two. The holy of holies is
  empty.
- **Antonia** sits at the north-west on its rock, with four towers (the
  south-east one 70), and stairs down from the north cloister's roof
  (War 5.5.8; Acts 21:35).
- **The east gate** (Middot 1:3) is drawn where the golden gate stands,
  on the older arched gate seen beneath it in 1969: a tower before the
  wall, the way through ten broad and twenty high (Middot 2:3), into
  Solomon's porch. Middot 2:4 has the east wall low so the priest on the
  mount of Olives could see the house's doorway; it is drawn at the
  cloister's height.
- **The causeway of the heifer** (unconfirmed; on its own layer, which the
  layers menu can hide). The Mishnah alone gives it: "arches upon
  arches" from the mount to the mount of Olives, each arch over against a
  pier below, so no grave in the deep could defile the priest leading out
  the red heifer (Parah 3:6; Shekalim 4:2). Josephus does not mention it
  and no remains are known. It goes straight out from the east gate, by
  which the priest went out (Middot 1:3): ten cubits broad, its deck level
  with the court from the gate's tower to where the slope of Olives rises
  to it, in two tiers of 20-cubit bays, the lower staggered half a bay
  where the Kidron falls below the walls' foot.

`onMount` leaves out what stands below the mount's top outside it (the
south steps, the corner stair, Antonia's rock) whenever the eye is on the
mount. Ground is drawn before everything else, so that geometry would
otherwise show through the paving. Whenever the eye is on the mount or
above the court's level, the paving also hides by depth what lies under
it (`groundHides`): the passages, and the streets and bridge beyond the
walls.

### The mount today

`herod_today.dart` is the same place now, a second site of Herod's temple
([WalkModel.sites]) in the same cubits. Both name their frame
`herodMount` ([WalkModel.frame]), and moving between them by "Where it
stands" keeps the eye where it is, at the station nearest it. The two
share `HerodLayer`, the today scene's layers appended to it.

Places are taken from OpenStreetMap's outlines and set on the drawn
mount by the bilinear map from the Haram's four corners to the
rectangle, as the rock is:

- **The walls** are Herod's great drafted stones up to 14 cubits below
  the platform, later building above, to a parapet 6 over it. The south
  gates and Barclay's gate are drawn walled up.
- **The Dome of the Rock** is centred over the rock (x −78, z −2) on the
  raised platform (x −188…88, z −192…120, 4 m up): eight sides of 20.6 m,
  the drum and dome about 20 m across, 35 m high; four doors; within, the
  two rings of supports and the rock. The Dome of the Chain is east of it.
- **Al-Aqsa** runs from its porch at z 297 to the south wall, x −135…−25:
  seven aisles of equal breadth but the nave, twice the others, on six
  arcades of columns (one per 11 cubits), the nave's stopping at the
  dome's square bay before the mihrab. Its carpet is ground
  (`TriFlag.ground`) in place of the paving, so it hides the passage
  beneath; its windows and mihrab fill openings left in the walls, so
  they never sort against them (`mihrab`, `mihrabHole`).
- **Al-Aqsa al-Qadima** is the double gate's `_Passage` built `walled`
  and `roofed` to a `top` of −6: the doorways filled (a mihrab in the
  eastern), the hall carpeted, the steps going on in the eastern aisle
  to z 309, the western walled off at their foot. A stair of 18 steps
  (x −34…−28) comes up from its end before the mosque, east of the porch.
- **The golden gate** (x 239–288, z −174…−142, from OpenStreetMap) is
  walled up without but open within: a broad stair (x 194–215) goes down
  into a sunken court and two doors into its hall, 7 cubits below the
  mount, two aisles east to the walled doorways under six shallow domes on
  two columns, the two monolithic gateposts Ritmeyer measured in its east
  corners. `_goldenFloorAt` gives its floors to the walker.
- **Solomon's Stables** (the Marwani mosque) are under the south-east
  corner, x 117–280, z 357–460, their floor 12.5 m down: thirteen
  galleries under barrel vaults between twelve rows of piers, entered by
  the great stair of 1999–2000 (x 246–264) from OpenStreetMap.
  `_stablesFloorAt` gives its floors to the walker.
- **Beside al-Aqsa**, from OpenStreetMap: the women's mosque west of it
  along the south wall, the Islamic museum in the south-west corner, the
  mosque of Omar on its south-east, the fountain al-Kas before it and the
  Dome of Yusuf. Al-Aqsa's arcades are indoor (`insideAqsa`), drawn only
  from within, so they never sort against its walls from without.
- **The Western Wall's** plaza is at −30, eight metres over Herod's street,
  from Wilson's arch (z 144…196) to the Mughrabi bridge; the excavations
  at the corner are dug to the street, with Robinson's springing and pier,
  the stones thrown down in AD 70, and the Davidson centre.
- **The old city** (`today_city.dart`) is in Suleiman's walls, from
  OpenStreetMap's own outline of them, set in the mount's frame
  (`mountMetres`, below). Its houses are `JerusalemSite.blocks`, built close as Herod's
  city's are, some with a small dome, with lamps by night; four great
  streets are left between them (`todayStreets`). Silwan is built the
  same way; graves on the mount of Olives.
- **The gates** (`today_gates.dart`) are the seven open ones, each a
  tower with its doorway set on the drawn wall where it passes nearest
  the gate's place in OpenStreetMap: Jaffa, the new gate, Damascus
  (between two towers), Herod's, the Lions', the dung gate and Zion.
- **The ground** (`todaySite`) is Herod's on the east and south, where
  his walls stand clear to their foot. On the north it lies against the
  wall as high as the court, and on the west above the plaza at −22, the
  street eleven metres below the court, so the houses stand against the
  walls. It is level about each dig, and cut away for it
  (`JerusalemSite.holes`); `todayDugFloor` gives the pits' floors to the
  walker.
- **What is dug** is drawn where Herod's model has it, from the same
  constants: the pool of Siloam laid bare and dry, its steps on the
  north; the narrow pool at the tunnel's mouth with the stumps of the
  church's columns; at Bethesda a pit over the east of both pools and
  the ground east of them (x 100…172, z −770…−646), with the dam, the
  piers of the Byzantine church, the
  Crusaders' chapel on the dam and a stair down, and St Anne's
  south-east of it; the burnt house and the great house of the Herodian
  quarter in pits nine cubits under the Jewish quarter, drawn open
  though they lie under buildings; the tombs in the Kidron as they
  stand.
- **The citadel** is by the breach at the Jaffa gate, within the bounds
  OpenStreetMap gives it, the city wall its west side: Herod's tower (22 m
  by 18, his stones 20 m high) at its north-east, where Herod's model
  draws Phasael; a gate tower and bridge over the moat on the east, the
  minaret at the south.

## The land about them

Both temples stand on one model of Jerusalem's land (`jerusalem.dart`):
the mount of Olives, the Kidron, the Tyropoeon and Hinnom valleys, the
western hill and the ridge of the city of David. It is drawn from the ground
as it is today, smoothed: each hill a ridge line falling away on either
side, each valley a bed rising on either side, in metres from the middle of
Herod's mount. The valleys lay deeper before the city's ruins filled them;
that is not modelled.

The mount as it stands is turned 7.68° west of north, and the models draw
it square, its walls along x and z. So the land's metres run along the
drawn mount's sides, not the map's north, and a place taken from the map
is turned with the mount about its middle: `mountMetres(lat, lon)` in
`jerusalem.dart`, the rigid turn that best lays the four corners of the
Haram (OpenStreetMap) on the drawn mount's, within nine metres. What lies
off the mount is placed by it, in every model that stands on this land:

- the land's lines south of the mount: the Kidron past the tombs and
  below Gihon (31.77324 N, 35.23683 E), the city of David's crest a
  hundred metres west of the spring, the Tyropoeon under the west wall
  and down to the pools, Hinnom by the Sultan's pool;
- the pools at Siloam (the pool laid bare, 31.7704 N, 35.2351 E, and the
  tunnel's mouth north-west of it), with the streets up from them;
- the tombs in the Kidron, Bethesda and St Anne's, the Struthion pool,
  the two houses dug in the upper city;
- the citadel, with Herod's three towers on its north (Phasael on the
  tower that stands) and his palace south of them along the west wall,
  over the Kishle and the Armenian garden; the first wall from the bridge
  to the towers and round by the west, the second from Gennath east of
  the Holy Sepulchre to Antonia;
- Suleiman's walls and the old city's great streets.

The cities of David, Hezekiah and Nehemiah, and Solomon's, were first
drawn on a land whose south was sketched: the ridge twice too broad and
Siloam a hundred metres off. Their walls, tunnel, pools and gates south
of the mount were moved with the land, each kept in its place between
the Tyropoeon, the crest and the Kidron. Hezekiah's tunnel keeps its 533
metres, and Nehemiah's valley gate its thousand cubits from the dung
gate.

- Solomon's oracle stands over the rock, the great court kept level on the
  hill's top at 740 m. The rock is placed where it is, under the Dome of the
  Rock: OpenStreetMap's outline of the Haram mapped onto Herod's mount puts
  it 41 m west of the mount's middle and 1 m north, and the ridge's top is
  drawn there (`solomonDx`, `solomonDz` in `jerusalem.dart`). Their land's
  cells are laid from Herod's x −75, z −100 (`solomonGridX`), where the
  corners meet the ground their courts and streets keep level. The city of
  David is walled with the house's hill inside it; the line is not given.
  Solomon's palace buildings (1 Kings 7:1–12) are not drawn.
- Herod's court is at 737 m, the ground kept level at the walls' foot. The
  city's first and second walls follow Josephus (War 5.4.2) as the ground
  allows; the third, begun by Agrippa after the crucifixion, and Herod's
  palace are not drawn. Siloam is at the Tyropoeon's mouth; Gethsemane is an
  olive grove across the Kidron from the mount.
- The houses are set out by rule (`JerusalemSite.blocks`), not from a
  plan: rows a lane apart, wall to wall with an alley here and there. On
  the western hill they are great houses of two storeys about an open
  court, as Avigad dug in the Herodian quarter; elsewhere small houses of
  one storey or two, and small again on the western hill where the ground
  is too steep for a great one. Each has a flat plastered roof within a
  parapet (Deuteronomy 22:8), small windows high in the wall (in the
  texture, `Tex.houseWall`), and some a room on the roof. Each stands on
  a terrace of plain stone built up level with the ground on its higher
  side, so its walls and windows are whole whatever the slope. None stands on a
  street, under the bridge, about a pool or on the walls (`_noHouse`).
- **Lamps by night.** In about half the houses a window or two is lit
  (`Tex.lamplight`, on `herodLampLayer`, shown by night with the city).
  The GPU renderer lays the glow over the wall as light, fading from the
  window; it is no light to what is about it, as a flame is. The Dart
  renderer draws the lit window alone.
- **Fires by night.** No standing light is told of, in the courts or the
  city; they are drawn by night only, to see the guided way by
  (`herodLights`, the `torches` part). Bowls of fire on posts stand in
  the courts, before the cloisters, along the royal cloister's middle
  walk, on the streets and by the pools; torches in brackets on the walls
  of the double gate's passage, the east gate and the stair to the place
  of trumpeting (John 18:3); braziers of coals on the pinnacles, on
  Antonia's towers, before the palace, at the tombs and in the garden
  (John 18:18); oil lamps on stands in the Sanhedrin's apse. Each stands
  on the layer of fires that goes with what it stands by
  (`herodFireLayers`), so it goes out by day and when that layer is
  lifted away; all are below layer 32, for the web's bit masks. They are
  walked through (`passableParts`), being there by night only. The GPU
  renderer lights the scene from the sixteen nearest and greatest; the
  Dart renderer draws the flames alone.

The land is laid in cells of 90 cubits, and within `JerusalemSite.fine`
(Herod's city and its pools) in cells a quarter of that, the coarse cells
beside them cut as fans so the two meet with no gap. Three things shape
it besides the hills and valleys:

- `flats`: ground a model keeps level. Where two meet, the first listed is
  kept whole and the ground eases between them.
- `ways`: a street's bed, level across and following the land along, so a
  street lies on the ground and the houses beside it stand at its level.
  The paving steps up as soon as the ground ahead comes above it, and its
  edges go down as kerbs, so it is neither buried nor hangs over a slope.
- `holes`: where the land is cut away for a pool, whose rim a flat keeps
  level. `skirt` walls up what a hole leaves open where the ground is not
  at the rim (the tunnel pool stands above the great pool's plaza on such
  a wall). `surface` is the ground as drawn, which everything stands on.

The land is drawn first, sorted far to near among itself ([TriFlag.terrain]),
then the ground, then everything else: what is built always stands on it.

Features set on the land:

- Solomon: the king's house on a terrace below the great court's south side
  (1 Kings 7:1–12), its buildings in the order the text names them from the
  south, with the house of the forest of Lebanon at its measures and the
  ascent (10:5) as a stair to the south gate; Gihon as a spring within a tower
  at the foot of the city of David. The city's layer is hidden from within
  the great court, where it would show through the paving (the court has no
  retaining wall to hide it, as Herod's mount does).
- Herod: two pools at the Tyropoeon's mouth, from their remains. The great
  stepped pool (Birkat el-Ḥamra; Reich and Shukron 2004): a soft trapezoid,
  its north side about 70 m, corners a little over square, three flights of
  five steps with landings along the north, a paved plaza north of it. The
  digging of 2023–2024 (Szanton, Vukosavović and Berko 2024) found the
  steps do not go on down the east side, and below them a plastered wall
  dropping to a basin not yet bottomed, so the other three sides are drawn
  as walls; its full size is not known, and it is drawn ~55 m north to
  south with half-cubit steps. The pool at the
  outlet of Hezekiah's tunnel (Bliss and Dickie 1898): 22.8 × 21.6 m, a
  colonnade of arches carrying covering stones, stepped streets west and
  east. Which is John's Siloam is disputed: Reich and Shukron say the great
  pool; Szanton (2023, after Elitzur) the tunnel pool, the great pool being
  Josephus's Solomon's pool (War 5.4.2). The part named "The pool of
  Siloam" is the great pool; its note gives both. The stepped street, about
  600 m long and 6.5 to 8 m broad, in low steps with long landings, more
  than a hundred coins under it running to AD 30–31 (Szanton and others
  2019), opened along its whole length in 2025, from the plaza up the
  Tyropoeon to the mount's south-west corner. It leaves the plaza square
  to its north edge at the plaza's level and comes square onto the street
  under the west wall, which is the same street carried on (`road`'s
  `from` and `to`); the narrower street leaves the plaza by its west side
  and ends on the great street at its level. The branch to the south
  gates, which was not attested, is gone: the street along the south
  wall's foot leads from the corner to the plaza below the broad steps
  (Ritmeyer), paved as far as the ground is kept level. It and the narrower street pass one on each
  side of the tunnel pool, clear of its building (Szanton 2023), the
  tunnel pool drawn three metres above the great pool's plaza. Along it: a row of small shops on each side,
  each a room of about three metres open to the paving (fronts of hewn
  stone lined both sides where it was dug; how far they ran is not known);
  the stepped podium against the east kerb 220 m up from the pool (Szanton
  and Uziel 2016); and the covers of the drain beneath it, where the last
  of the city hid in AD 70 (War 6.9.4).
  Herod's palace: only its podium is left (a fill held by walls, about
  330 m by 130, in the Citadel, the Armenian garden and under the Kishle)
  and one tower's solid base in the Citadel, so the plan is Josephus's
  (War 5.4.3–4): the three towers solid below with their rooms set in
  above, the wall with towers, the two great houses each about a court
  with a cloister, and the garden between with walks, canals, a basin,
  cloisters and dovecotes. Where each stood is not given.
  Two houses dug in the upper city (Avigad) stand where they were found,
  where OpenStreetMap has their museums (`mountMetres`): the great house
  of the Herodian quarter (about 600 m² about a court of 8 m; 372 m west
  and 268 m south of the mount's middle) and the burnt house north-east
  of it (322 m west, 233 south). Only their ground floors remain, so above that they are drawn as
  the other houses are; the smoothed land puts them lower than they
  stand. The upper market place (War 5.4.1; 2.14.9) is drawn east of the
  palace as a paved square with a cloister and shops round it: nothing of
  it has been found, and its part says so.
  Antonia has, besides its rock and towers, the rock's facing of smooth
  slabs, a breastwork round its roof, battlements, and a court with a
  cloister within (War 5.5.8); the Struthion pool (52 m by 14, open then)
  lies north-west of it, drawn north to south.
  The bridge at Wilson's arch is drawn as it stood about AD 30: mortar
  from the arch dates the first bridge, 7.5 m broad, to 20 BC–AD 20 and
  its widening to AD 30–60 (Regev, Uziel and others, PLOS ONE 2020); the
  vaults west of the arch are later than AD 70, the way before them on a
  massive wall across the valley (Onn, Weksler-Bdolah and Bar-Nathan
  2011), so past the one arch it is solid. The pool of Israel is kept,
  though some date it after AD 70; the paving of the street under the west
  wall may be later than AD 30 (its latest coin beneath is Pilate's).
  Not drawn: the lower aqueduct's channel over the bridge, the upper aqueduct and the
  Mamilla pool (both later). Herod's palace and its three towers
  (War 5.4.3–4).
- **Bethesda.** [Gibson's excavation report, pp. 23–26](https://www.academia.edu/22894959/The_Excavations_at_the_Bethesda_Pool_in_Jerusalem_Preliminary_Report_on_a_Project_of_Stratigraphic_and_Structural_Analysis_Text)
  describes plastered trapezoidal basins (approximately 53 × 40 m and
  47 × 52 m), the dividing wall F295 (6.5 m wide, 13.5 m deep), its
  shaft and sluice, and steps F306–309 along the **west** side of the
  southern basin. [Williams Reed, PDF p. 283](https://warwick.ac.uk/fac/arts/classics/intranets/staffrefresh/reed/e_williams_reed_2018_water_and_religious_life_in_the_roman_near_east.pdf#page=283)
  also places the steps on the west. The northern basin collected water.
  Gibson interprets the southern one as an immersion pool.
  [Von Wahlde's plan and description, PDF pp. 4 and 7](https://www.biblosfoundation.org/wp-content/uploads/2018/01/6BAR.Article.Bethesda-1.pdf#page=4)
  guide the southward widening and the four, three and two steps separated
  by landings. The precise north-west corner is unknown. The drawing
  interpolates widths of 47, 50 and 53 m from north to south and uses
  40 and 52 m along the north–south axis. These are approximate choices
  for the two trapezoids. Individual wall lengths remain uncertain.
  The east end of the dam stays registered to the modern dig. Only the
  lining above the assumed water levels is modelled. The underground
  sluice is omitted. The five porches of John 5:2 follow Gibson's proposed
  arrangement, four around the perimeter and one across the dam.

  **Comparing the two periods.** Open *The pool of Bethesda* and switch
  to *Today* under *Where it stands*. The overview *Bethesda and St Anne’s*
  uses the same camera. The gold outlines trace both reconstructed rims
  at their ancient elevation, including the portions under buildings.
  The exposed end of the dam sits between the two outlines. The modern
  excavation extends beyond the eastern wall to the baths. Toggle
  *Ancient pool outlines* under *Show and hide* for an unobstructed view.

  ![Bethesda from the same camera in Herod’s day (left) and today (right)](bethesda-comparison.jpg)

- The immersion pools south of the mount (more than
  forty were dug): the bathhouse Ritmeyer puts between the two stairways,
  with one bath in its court whose steps a low wall parts, and at the
  foot of the triple gate's stair the house of three vaulted baths of
  about AD 10 with its open pool of 12 × 10 m stepped on four sides
  (Leibner and Peleg-Barkat), drawn square and a little nearer than its
  50 m. The sepulchres of David (Acts 2:29) where Weill found the great
  tunnels on the ridge, about 125 m up from the tunnel pool: the rock
  face and the two mouths (T1 2.4 m broad, 3.7 high), with Herod's
  memorial of white stone (Antiquities 16.7.1) as a doorway; whether
  they are the kings' tombs is disputed, the place is within some 40 m,
  and the tunnels within are not drawn. Helena's tomb (about AD 50) is
  not drawn. The tombs in the Kidron's east bank: Absalom's pillar (19.7 m:
  base, rock cube of 6 m, attic, drum and hollow-sided cone), the tomb of
  the sons of Hezir (a porch of two 3 m columns six metres up a cliff of
  about fifteen; second century BC) and Zechariah's (a monolith about
  5.5 m square and 12 high, with a pyramid). They are set from their
  bearings from the mount's south-east corner (OpenStreetMap) and moved a
  little east to the foot of the bank, since the model's smoothed valley
  bed lies where they stand. Absalom's is dated early first century AD
  (Avigad) or 31 BC–AD 68 (Kloner and Zissu), so it may not yet have
  stood in AD 30; the names of Absalom and Zechariah are later tradition.
  Their half-columns, mouldings and chambers are not drawn.

## Jerusalem at other times

Three more models stand on the same land, placed as Solomon's temple is
(x east and z south in cubits from the middle of its great court), so a
place is at the same spot in each. What is tied to the land rather than
to the house (Gihon, the pools, the tunnel, the walls, David's house) is
given in metres or set where the ground has it. Scripture names their works but seldom
places or measures them; where it is silent each part says what was
found in the ground or which source is followed.

### In David's day

`david_city.dart`, from 2 Samuel 5–6 and 24 and 1 Chronicles 11–21.

- **The stronghold of Zion** is walled round the narrow ridge south of the
  later temple hill, down its slopes.
- **Millo** (2 Samuel 5:9) is drawn as the stepped stone mantle on the
  eastern slope; some take that mantle for part of the stronghold.
- **David's house of cedar** (5:11) stands on the ridge's top above it,
  where a large stone building was found (its being David's is disputed),
  with a cedar course and a battlement round the roof (Deuteronomy 22:8).
- **The tent for the ark** (6:17) is near the house; its size is not
  given.
- **The watercourse** (5:8) is drawn as the mouth of the rock-cut way down
  to Gihon. David and Solomon share the spring position and assume the
  earlier date for the tower. [Regev et al.](https://doi.org/10.1017/RDC.2017.37)
  discuss both Middle Bronze and Iron Age construction. The passage is
  shown in ruins by Hezekiah’s day, following the [2025 excavation report](https://hadashot.iaa.org.il/report_detail_eng.aspx?id=27736).
- **The threshing floor of Araunah** (24:18–25) is on the hill's top to
  the north, where the oracle would stand (2 Chronicles 3:1; a test checks
  this): a round floor, the oxen and sledge, wheat, and David's altar of
  unhewn stones (Exodus 20:25–26). The angel is not drawn.
- **En-rogel** is the well below the meeting of the valleys, the stone of
  Zoheleth beside it.

### In Hezekiah's day

`hezekiah_city.dart` reuses Solomon's model (`buildSolomonTemple`, the
palace and Gihon), the house drawn as one part. Ahaz's changes to the
house (2 Kings 16:10–17) are not drawn.

- **The wall** takes in the western hill (the mishneh, 2 Kings 22:14)
  where Josephus's first wall later ran; the city of David keeps its old
  west wall inside it.
- **The broad wall** (Nehemiah 3:8) is drawn thirteen cubits thick where
  Avigad found it.
- **The conduit** (2 Kings 20:20) is the tunnel from Gihon, traced over
  its course as a line on the ground (layer `SolomonLayer.tunnel`, hidden
  except at its station); a test keeps it near 533 m, the inscription's
  1,200 cubits. The pool is at its outlet, the lower pool "between the two
  walls" (Isaiah 22:11) below it.
- **The conduit of the upper pool** (Isaiah 36:2) and **the camp of the
  Assyrians** (layer `SolomonLayer.assyrians`) are placed on the
  north-west, the ground Josephus calls the camp of the Assyrians (War
  5.7.3). The text does not place them. The camp is a token scatter of
  tents with no siege works (2 Kings 19:32), seen by night.

The two layers are appended to `SolomonLayer` so no bit moves; Solomon's
own model lists only those before them.

### In Nehemiah's day

`nehemiah_city.dart`, from Ezra 3–6 and Nehemiah 2–13.

- **The house of God** is sixty broad and sixty high (Ezra 6:3), on the
  first house's foundations and of its length, with a course of timber
  over every three of stone (6:4). Within, one lampstand, the table, the
  golden altar and a plain veil; the most holy place is empty. Hecataeus
  (quoted by Josephus, Against Apion 1.22) and 1 Maccabees are given as
  sources outside scripture.
- **The altar** has Hecataeus's measures, twenty square and ten high,
  unhewn, with a slope up on the south.
- **The wall** goes round the temple hill and the city of David only, its
  east side on the crest in this reconstruction. The dating of the
  excavated walls is [disputed](https://cris.tau.ac.il/en/publications/jerusalem-in-the-persian-and-early-hellenistic-period-and-the-wal/).
  The western hill is left outside. The gates and towers go round in Nehemiah 3's order from the
  sheep gate (a test checks the order) and the valley gate is a thousand
  cubits by the wall from the dung gate (3:13; tested). Each gate is two
  towers with the wall carried over the way through and its doors open.
- **The pool of Siloah** sits inside the southern circuit, between the
  dung and fountain gates. The [Siloam dam](https://doi.org/10.1073/pnas.2510396122)
  dates to about 800 BC. The Persian-period shoreline is uncertain.
  An illustrative ascent runs north inside the eastern wall (Nehemiah
  3:15, 12:37).
- **The street before the water gate** has the pulpit of wood (8:4) and
  booths of branches (8:16), as do the courts.
- **The old walls** lie in broken stubs and heaps over the western hill
  and low on the eastern slope, and the houses within are few (7:4).

## The temple of Ezekiel's vision

`ezekiel_temple.dart`, from Ezekiel 40–48, in cubits "of a cubit and an
handbreadth" (40:5): the long cubit, drawn as the same 52.5 cm. The altar
stands at the middle of the inner court; x runs east and z south from it.
Nothing is borrowed from Solomon's or Herod's house: what Ezekiel does not
measure is drawn plainly and its part says so.

What is counted or summed is checked in `test/walk_models_test.dart`:

- the measures fill 500 cubits from wall to wall: gate 50, court 100,
  gate 50 and half the inner court each way from the altar (40:15, 19,
  23, 27, 47), and on the west the house 100 and the separate place with
  the building 100 (41:13);
- a gate is 50 long (threshold 6, three chambers of 6 with 5 between,
  threshold 6, porch 8, posts 2; 40:6–9) and 25 broad (13 between
  chambers of 6; 40:11–13);
- seven steps to the outer court, eight more to the inner (40:22, 26, 31,
  34, 37), and the house on its "full reed of six great cubits" (41:8);
- thirty chambers on the pavement (40:17);
- eight tables and four of hewn stone (40:39–42);
- the waters widen at each thousand cubits (47:3–5);
- the eastern river ends in the salt sea and the western at the great sea,
  and neither's water ever rises (Zechariah 14:8);
- the mount of Olives is lower on the house's axis than either half
  (Zechariah 14:4);
- the frame is five hundred reeds, and the house's ground is level.

Readings chosen where the text leaves room:

- **The house's wall and the frame of a city.** The house's own wall
  (40:5) is 500 cubits square, the size chapter 40's measures fill, with
  45:2's fifty cubits of open land round it (a paler band). The wall of
  42:15–20 is taken as the Hebrew reads it, 500 reeds (3,000 cubits, about
  1.6 km) a side, and drawn as "the frame of a city on the south" (40:2):
  Jerusalem as it was, round the house, a reed thick and a reed high on the
  ground, open where the waters pass. The Greek reads cubits; Henry
  Sulley's 1887 model also keeps the reeds, for a far greater house.
  Ezekiel's city of 48:15–35 (4,500 measures, twelve gates) is not drawn.
  The city's houses are a scatter within the frame west of the Kidron, not
  a plan.
- **The gates.** Six, three outer and three inner, each opposite its
  fellow a hundred cubits apart; none on the west. The inner gates are the
  outer turned end for end, their porches toward the outer court (40:31).
  Heights are not given: each gate is drawn 20 high with its passage open
  above between the chambers' roofs (40:13), the little chambers ten high
  behind a cubit's border, narrow windows as slits. **The posts of sixty
  cubits** (40:14) are drawn as the height of the posts at each porch, a
  palm tree cut on each face (40:16); some read the sixty as a sum or amend
  it. The east outer gate is shut (44:1–2); the inner east gate is open, as
  on a sabbath (46:1).
- **The pavement** is fifty broad along the wall, as long as the gates
  (40:18), with the thirty chambers drawn ten to each side with a gate.
  **The kitchens** fill the four corners, 40 by 30 (46:21–24).
- **The inner court** is raised four cubits and edged with a parapet;
  its wall is not described. It takes in the house and the separate place
  on its north and south. The chambers of 40:44–46 stand by the north gate
  facing south and by the east gate facing north, as the Hebrew has it.
  The eight tables, the hewn tables and the washing chamber (40:38–43) are
  at the north inner gate.
- **The altar** (43:13–17): a bottom of a cubit eighteen square with its
  half-cubit border, the lower settle two cubits up and sixteen square,
  the greater four more and fourteen square, the hearth four more and
  twelve square, four horns of a cubit, the stairs on the east.
- **The house.** The porch's front wall is 5 and its length the Hebrew's
  11 (the Greek's 12 would make 41:13's hundred; as drawn the house is 99),
  up the Greek's ten steps over the six-cubit foundation; two pillars by
  the posts (40:49); thick planks on its face (41:25). The temple 40 × 20
  and the most holy place 20 × 20, both drawn 30 high (not given), the
  partition 2 with a door of 6 (41:3). The walls within are wood carved
  from the floor to above the door with cherubim of two faces, a man's
  toward the palm on one side and a young lion's toward the palm on the
  other (41:18–20), with covered windows above. The table before Yahweh,
  an altar of wood three high and two long (41:22), stands before the most
  holy place; nothing else is drawn within, and no ark. Each door is two
  leaves folded back (41:24).
- **The side chambers** are four broad within a wall of six, under an
  outer wall of five, three storeys of six, the house wall stepping in a
  cubit at each storey (41:5–9); doors north and south onto the place
  left (41:11). The winding stair (41:7) is not drawn.
- **The holy chambers** (42:1–14) are drawn on each side as a row of a
  hundred by the separate place and a row of fifty beyond the ten-cubit
  walk, with the wall of fifty beside it, the upper storeys stepped back
  for the galleries. **The priests' boiling places** (46:19–20) are walled
  yards at their west end. **The building** on the west (41:12) is 70 by
  90 within walls of five, drawn shut, its back on the outer wall.
- **The land** (`ezekiel_land.dart`, data from
  `tool/build-ezekiel-land.sh`) is the SRTM survey's (Terrain Tiles,
  public domain), every 100 cubits over Jerusalem and Olives and every
  1,600 beyond, from the coast past Joppa to beyond the salt sea, lowered
  for the earth's curve. The house stands on the temple hill, its most
  holy place over the rock, its ground held level 300 cubits each way. The
  sea is held at 0 m and the salt sea at its surface (−412 m).
- **The mount of Olives cleft** (Zechariah 14:4–5) on the house's axis,
  east from the Kidron: each half moved 600 cubits away from the axis (less
  beyond 1,600 cubits, none past 3,800), a valley 1,200 broad between with
  cut sides, its floor falling east. Azal is not placed.
- **The waters** (47:1–12; Zechariah 14:8) trickle from under the
  threshold on the south side. The eastern pass south of the altar, under
  the inner court's parapet and down, across the outer court and out under
  the wall south of the shut gate; then down the cleft, widening (as a
  stand-in for the depths) at each thousand cubits from the gate, where
  stones mark the measure, and on by the way water finds to the salt sea
  (about 30 km). The western part from them before the altar, run along
  the south side of the house and out under the west wall, then west
  through the city and the Hinnom over the watershed to the head of the
  valley of Rephaim, and on down the valley of Sorek to the great sea
  (about 70 km). Each river's way past the city is found by flooding the
  land from its sea; its water never rises, and where today's ground is
  higher its bed is cut (at most 17 m on the east, 38 m on the west). Fruit
  trees line both banks near the city (47:7, 12) and green banks beyond.
  The salt sea is coloured as healed, its shallow edges white with salt
  (47:11), and nets lie on the shore below En-gedi (47:10).
- **The glory** (43:1–5) is its own layer, hidden except at its station on
  the mount of Olives: light over the house and along the way from the
  east.

Layers: `EzekielLayer`. Inside the temple or the most holy place,
everything outside is lifted; from the porch the temple shows through its
door. Over the land the haze reaches the seas. Budget about 110k
triangles, half of them the land and the trees.

## Items and references

Any part can be seen on its own (`widgets/walk_item_page.dart`): the
model's mesh cut to that part's triangles (`Mesh.subset`), with what
`WalkModel.itemParts` says goes with it (the ark with its kapporet and
cherubim, the table with its bread, the altar with its vessels), the eye
held on its middle; drag turns it, pinch or the wheel brings it near. It
opens from "See it on its own" on a part card, from the 3D marker on a
verse where one of the part's passages or "see also" passages begins
(`walkItemsAt`), and from any reference to it.

Walkthroughs, stations, views of the reader's own and items are elements
(`walkthrough/walk_refs.dart`, kinds `walkthrough` and `walkItem`), so
studies and commentary hold them and links share them. "Reference this
view" names the station while the eye is where it put it, else the eye as
it stands, with its layers and the time of day. Station ids are their
titles as slugs: renaming a station breaks links to it.

## Index thumbnails

The explorer uses `lib/src/walkthrough/catalogue.dart` for the six collections,
timeline and Scripture browser. Register a new site's narrative order and
collection there. Link events by station title and passage so a shared
furnishing does not supply the event's verse. The gallery lists shared parts
once and opens the existing item viewer.

The index loads pre-rendered images from `assets/walkthroughs/` as readers
scroll. After changing a model, station or part run
`tool/build-walk-thumbnails.sh [id]` with the site ID or omit it for all
sites. The catalogue test checks that every entry has a thumbnail.

### Ritmeyer's reconstruction

Herod's mount and today's follow Leen Ritmeyer (*The Quest*, 2006; BAR
1989, 1992, 1996; his blog) where the sources leave room:

- **The square of 500 cubits** (Middot 2:1), cubits of 52.5 cm: its
  south-east corner at the bend in the east wall, 73 m north of the
  mount's (`squareS`), its north side 500 cubits on (`squareN`), its west
  side at the step at the raised platform's north-west (`squareW`), where
  OpenStreetMap has its stones. Today's scene traces it on the paving, with
  the step, the column at the bend and the Hasmonean seam 32 m north of
  the south-east corner (`eastSeamZ`), drawn on the east wall in both.
- **Solomon's porch** is the older, lower colonnade (columns 6 m) along
  the square's east side only; Herod's cloister runs on north and south
  of it, its roof ends standing over the porch's.
- **The levels** put the house floor on the rock's top (above).
- **Antonia** fills the scarp at the mount's north-west, 120 m by 45.
- **The royal cloister** has an apse at the east end of its middle walk,
  with the Sanhedrin's three rows of seats.
- **The pool of Israel** lies against the north wall's east end.
- **The pinnacle** is the south-west corner's top, the place of
  trumpeting, as he prefers.

His placing of the house, the porch under the Dome of the Chain and the
altar between it and the platform's east steps already matched the model.
