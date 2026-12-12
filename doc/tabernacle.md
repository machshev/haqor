# The tabernacle walkthrough

**Tabernacle and temples** in the reader's menu lists the 3D models (see
`doc/temples.md`). The tabernacle opens a walk through the mishkan and its
court (`lib/src/widgets/walkthrough_page.dart`). A guided way goes
from the gate to the ark, with free walking at any point:

- **Look:** drag.
- **Walk:** W A S D, the on-screen stick, or the mouse wheel.
- **Turn:** the arrow keys, or Q and E.
- **Rise and descend:** R and F, or the round buttons.
- **Go faster:** hold Shift.
- **Day and night:** the sun/moon button. The cloud covers the tent by day;
  by night there is fire in it, which lights the camp (Exodus 40:34–38;
  Numbers 9:15–16). They show at their own two stations, and from the layers
  menu ("Cloud and fire"), but are lifted elsewhere so the tent can be seen.

Tapping any part shows what the text says of it, what the text leaves open
and its verses; a verse opens the reader.

## The raising, the priests and the wagons

- **The raising.** After the most holy place, nine "Raising" stations follow
  Exodus 40:17–33 in its order. Each draws only what Moses had set up by
  then:
    1. the sockets, frames, bars and pillars (40:18);
    2. the tent spread over and its covering (40:19);
    3. the testimony put in the ark (40:20), with the kapporet not yet on;
    4. the kapporet and the veil (40:20–21);
    5. the table, the lampstand and the golden altar (40:22–27);
    6. the screen of the door (40:28);
    7. the altar of burnt offering (40:29);
    8. the laver, where Moses, Aaron and his sons washed (40:30–32);
    9. the court and its gate (40:33).

  A station's `hiddenParts` lists the parts not yet set up. Walking on keeps
  them hidden until another station is chosen. "Show the finished work" in
  the layers menu brings them all back.
- **The testimony.** The two tablets lie in the ark. Their layer is hidden
  except at step 3, since the kapporet covers them. The ark has an inside
  lining, so it shows open at that step. Their size is not given.
- **Aaron and his sons** stand before the door, facing east (40:12–15), on
  their own layer, "Aaron and his sons". Each of Aaron's garments is a part
  of its own: tunic, robe, ephod, breastplate, turban and plate, and sash
  (Exodus 28; 39:1–31). Viewing any one of them shows him whole. A man is
  drawn about 1.75 m tall, which gives the scale.
    - The robe has sixteen bells and sixteen pomegranates on its hem. Its
      length and the number of bells are not given.
    - The breastplate's stones are in their four rows. Their colours are the
      model's choice, since several stones are not known.
    - The Urim and Thummim and the linen breeches are not drawn.
    - The sons' caps (מִגְבָּעֹת) are drawn as round linen caps.
- **The wagons** (Numbers 7:1–9) are six covered carts, each with two oxen,
  east of the gate facing the mishkan: Merari's four on the north, Gershon's
  two on the south. They are drawn with two wheels and a cloth hood, reading
  צָב as "covered"; the text gives no form. Kohath had none, for they carried
  on their shoulders.
- **Drawing.** Only what shows is built: the tunic below the robe, the robe
  below the ephod. This keeps near layers from sorting wrongly. From within
  the most holy place, the veil's pillars, which stand on the holy place's
  side, are left out for the same reason.

## How it is drawn

`lib/src/walkthrough/scene.dart` is a small renderer in plain Dart over
`dart:ui`. The mesh, about 34,000 triangles, is built once. Each frame it is
transformed, clipped at the near plane, sorted far to near (the painter's
algorithm) and drawn in a single `Canvas.drawVertices`. There is no GPU API
or new dependency, so it runs the same on Android, desktop and the web build.
Textures come from one atlas painted at run time (`textures.dart`): the woven
cherubim, the embroidered screens, the goats' hair weave, the skins and the
sand.

The painter's algorithm cannot order near-flat layers that lie close
together, such as the four coverings. `tabernacleView` therefore leaves out
whatever the eye cannot see:

- Inside the tent, the coverings outside the linen are left out, and the
  linen is drawn behind everything else.
- Outside a tent covered with goats' hair, its inside is left out.
- Where the skins cover the roof, the goats' hair roof is left out.

The layers menu lifts coverings away by hand. The stations for the
coverings, and the one for the frames, lift them for you.

## Measures and readings

Everything is in cubits, from Exodus 25–27 and 35–40. A cubit is drawn as a
royal cubit of about 52.5 cm, which matters only for the eye height.

Where the text leaves room, the model takes these readings. Each is also
shown on the part in the app.

- **Frames, not boards.** Each קֶרֶשׁ has two hands (יָדוֹת) joined one to
  another (מְשֻׁלָּבֹת, 26:17), each standing in its own socket (26:19). They
  are drawn as two gilded uprights joined by rungs.
    - Solid boards even a quarter cubit thick come to about 20 tonnes for
      the 48. With the 100 talents of silver sockets (38:27), about 3.4
      tonnes, that is far beyond the four wagons Merari was given (Numbers
      7:8).
    - The number of rungs and the corner frames' form (26:24) are not
      given.
- **The linen over the frames.** The linen curtains are "the mishkan" (26:1,
  6), and the goats' hair is a "tent over the mishkan" (26:7). Laid over a
  frame ten cubits wide:
    - The 28-cubit width falls nine cubits down each side, to a cubit from
      the ground. The goats' hair, longer by a cubit on each side, covers
      that cubit (26:13).
    - The 40-cubit length covers the 30-cubit roof and falls ten cubits
      down the back.
    - The gold clasps come 20 cubits in. The veil hangs under them (26:33),
      which makes the holy place 20 × 10 × 10 and the most holy place a
      cube of 10.
    - The cherubim are seen from inside, through the open frames.
- **The goats' hair.** The sixth curtain is doubled two cubits down over the
  front (26:9). The six-curtain set then reaches 20 cubits in, to the bronze
  clasps, and the five-curtain set covers the last ten and falls ten down the
  back: 42 cubits of its 44.
- **The skins.** The rams' skins dyed red and the tachash skins (26:14) have
  no measures, so they are drawn over the roof only.
- **Placement.** The text does not say where things stand, so these are the
  model's choices:
    - The tent is in the western half of the court, with the ark at the
      middle of the western square.
    - The altar is in the middle of the eastern square, and the laver
      halfway between it and the door (30:18; 40:7).
    - The table stands north and the lampstand south (26:35). The incense
      altar stands before the veil (30:6).
- **The ark's poles** run east to west, their ends seen from the holy place
  (1 Kings 8:8).
- **The bronze altar's grating** is drawn on the outside, from the ground to
  the ledge, because the poles go through its rings (27:4–7; 38:5–7).
- **Not given at all**, and drawn as simply as possible:
    - the court pillars' thickness, and whether "bronze" in 27:10 covers
      them (drawn as wood);
    - the fillets (drawn as rods);
    - the lampstand's height and the shape of its branches (drawn as arcs);
    - the laver's size;
    - the cherubim's form (drawn as kneeling winged figures);
    - the cloud's shape: drawn lying over the tent and rising as a
      pillar (Numbers 12:5), with the fire inside it by night ("fire was in
      it", 40:38).
- **Sockets** are drawn at the volume of a talent of silver: 3,000 shekels
  (38:25–26), taking a shekel as about 11.4 g, a figure the text does not
  give.

## The camp of Israel

`lib/src/walkthrough/camp.dart` adds the camp round the tent of meeting
(Numbers 2–3), on its own layer ("The camp of Israel"). The last six stations
visit it: the whole camp, the Levites, then the four camps in their order of
march. Every tribe, each Levite family, and Moses and Aaron can be tapped.

- **The tribes** are placed as Numbers 2 places them, with each prince and
  host:
    - Judah, Issachar and Zebulun on the east;
    - Reuben, Simeon and Gad on the south;
    - Ephraim, Manasseh and Benjamin on the west;
    - Dan, Asher and Naphtali on the north.
- **The Levites** are placed as Numbers 3 places them:
    - Gershon on the west;
    - Kohath on the south;
    - Merari on the north;
    - Moses, Aaron and his sons on the east, before the door (3:38).
- **Tents:** one is drawn for every 500 men numbered: 1,207 for the tribes.
  For the Levites it is one for every 500 males, counted from a month old
  (3:15).
- **Standards and signs.** Each camp's standard (דֶּגֶל) is drawn taller, in
  front of the tribe it is named for. Each tribe has its own sign (אוֹת,
  2:2), with its Hebrew name.

What the text leaves open, and the model's choices:

- **The devices** on the standards and signs are not given. Each sign is
  drawn with what Jacob's or Moses' blessing likens the tribe to:
    - Judah, a lion (Genesis 49:9);
    - Issachar, an ass between two burdens (49:14);
    - Zebulun, a ship (49:13);
    - Reuben, waters (49:4);
    - Simeon, a sword (49:5, where the word is uncertain);
    - Gad, a lioness (Deuteronomy 33:20);
    - Ephraim, a young bull (33:17);
    - Manasseh, the horns of a wild ox (33:17);
    - Benjamin, a wolf (Genesis 49:27);
    - Dan, a serpent (49:17);
    - Asher, an olive branch (Deuteronomy 33:24);
    - Naphtali, a hind (Genesis 49:21).
- **The colours** are not given either. Each tribe has a colour of the
  model's choosing, so the tribes can be told apart.
- **Distance.** "Far off" (מִנֶּגֶד, 2:2) is not measured. The tribes are drawn
  200 cubits from the court's middle. Joshua 3:4's 2,000 cubits applies to
  the march, so it is not used for the camp.
- **Arrangement.** Each camp's first tribe is drawn in the middle of its
  side. Which side of it the other two camped is not given. The tents are
  drawn in blocks, their doors toward the tent of meeting.
- **The four faces.** Nothing was laid on the ground. The faces of the
  living creatures (Ezekiel 1:10; cherubim, 10:20) are drawn as a picture
  of Yahweh, enthroned between the cherubim, looking out on every camp.
  Each is a roundel 120 cubits out, upright to the people looking toward
  the tent. Which face looks to which camp is not given. The lion
  (אַרְיֵה) is Judah's likeness (Genesis 49:9), on the east. The ox (שׁוֹר)
  is Joseph's (Deuteronomy 33:17), whose Ephraim is on the west. The two
  are opposite, as the lion's face and the ox's are in Ezekiel 1:10. The
  man and the eagle follow from the creatures as Ezekiel saw them come out
  of the north toward him (1:4): the man toward him (south, Reuben), the
  lion on his right (east), the ox on his left (west), the eagle beyond
  (north, Dan). Beyond each face, the camp's standard is laid on the ground
  the other way, upright to one looking out from the tent, so the faces of
  Yahweh and the "faces" of the tribes meet.

## Sites and ways

The index lists one tabernacle. Its other grounds are `WalkModel.sites`:
the page's terrain menu moves the same mishkan from the plain sand
(`tabernacle`) to Sinai (`tabernacle-sinai`), at the same station and way
where the other site has them, else where the eye stands. Each site keeps
its own id, so links to either still open. The stations are divided into
ways (`WalkModel.tours`): the finished work, the raising (Exodus 40), the
camp (Numbers 2–3; 7), and at Sinai the site's own stations. The station
menu lists each way under its title, and the arrows walk within a way.

## At Sinai

The Sinai site (`lib/src/walkthrough/sinai.dart`) is the same
mishkan and camp pitched "before the mount" (Exodus 19:2) on real ground:
the land about Jabal al-Lawz in the north-west of Arabia, old Midian
(Exodus 3:1), which some take for Horeb, with its blackened peak Jabal Maqla
as the mount. Paul sets "mount Sinai in Arabia" (Galatians 4:25); Scripture
gives no place on a map, so the identification is labelled as not stated.

- The heights are SRTM's, through the Terrain Tiles (public domain), baked
  by `tool/build-site-land.sh sinai` into `sinai_land_data.dart`: a raster every
  100 cubits (52.5 m) over about 15 km each way, each point the mean of the
  ground about it. The tiles are cached with the journey trails'.
- The camp stands about the rock with cattle carved on it that proponents
  take for the altar of the calf (Exodus 32:5; 28.58147 N, 35.39611 E). The
  ground right at the rock varies some 28 m over 215 m, so the camp's middle
  is the flattest ground within half a kilometre of it (13 m of relief), at
  28.58038 N, 35.39392 E, about 1,522 m, some 250 m south-west: the rock
  lies at the camp's north-east edge, drawn as a heap of boulders (part
  `calfRock`, station "The rock by the camp"; form not measured, carvings
  not drawn). Maqla's summit is about 6 km west (2,392 m); al-Lawz, the
  range's highest (2,533 m), about 12 km north-west. From the plain the nearer foothills hide all but Maqla's
  dark top, as the ground has it.
- The ground is held level over the sand square (400 cubits each way about
  the court) and eased into the land over the next 600 cubits.
- The raster is meshed as a quadtree: squares as large as roughness and
  distance from the camp allow, kept within twice their neighbours' size and
  fanned to their corners, so no seams open. `floorAt` walks the same
  triangles (checked in `test/walk_models_test.dart`). About 40k triangles.
- Near the camp the land's triangles are cut in their own plane into
  smaller ones, so the sand's grain matches the sand square's and no edge
  shows; the land's texture coordinates are inset from the tile's edge, as
  the atlas neighbours bled in as red specks at glancing angles.
- Maqla's cap is drawn dark (hornfels over granite), the slopes reddish
  granite, the plain sand. Large far squares are drawn untextured in the
  texture's colour, as the texture's grains would show there as specks.
- `RenderOptions` gained `fogStart`, `fogRange` and `fogMost` so the haze
  can reach across kilometres here and stay short in the other models.

## Checks

The counts of the text are checked in `test/tabernacle_test.dart`:

- 60 court pillars, 20 + 20 + 10 + 3 + 4 + 3;
- 48 frames;
- 100 silver sockets;
- the camps' hosts: 186,400, 151,450, 108,100 and 157,600, which make
  603,550 (Numbers 2:9, 16, 24, 31, 32).

## Kadesh, the plains of Moab, Shiloh and Gibeon

`lib/src/walkthrough/tabernacle_sites.dart` sets the same tabernacle where
scripture records the tent of meeting standing: each a `TabernacleSite` on
heights baked by `tool/build-site-land.sh <site>` (`<site>_land_data.dart`),
with its land's own parts and its events as a way of its own.

- **Kadesh** (Numbers 13:26; 14:10; 20:1–16). One Kadesh: the spies' Kadesh
  and Kadesh-barnea are named of the same sending (13:26; 32:8), and both
  lie in the wilderness of Zin at Edom's border (20:16; 34:3–4). Taken as
  Ein el-Qudeirat (30.648 N, 34.422 E); Petra, the Targums' "Reqam", lies
  within Edom (20:17) and is not used. The camp is on the flattest ground
  within 3 km of the spring, on the wadi plain below it. Stations: the
  fruit of Eshcol at the gate, the glory in the tent, the spring with
  palms and a rock (the rock of 20:8 is not located), Edom to the east.
- **The plains of Moab** (Numbers 22:1; 25:6; 27:2; 31:54; 33:48–49;
  Deuteronomy 31:14–15; 34:1). Camp on the flattest ground between Tell
  el-Azeimeh (Beth-jeshimoth) and Tall el-Hammam (Abel-shittim). The raster
  is every 260 cubits out to Jericho. The river follows selected low points
  with a reconstructed downhill grade and modelled meanders. It widens at
  the mouth where the terrain is clipped at −408 m for Yam haMelach.
  The shoreline approximates the raster era. Water depth controls colour
  and transparency and does not represent measured bathymetry.
- **Shiloh** (Joshua 18:1; 19:51; 1 Samuel 1:9; 3:3; Jeremiah 7:12). The
  court alone, no camp, no cloud or fire, on the level court north of the
  tell (Wilson 1873, Kaufman 1988): the held ground is a rectangle 160 × 80
  cubits, as the platform is some 25 m wide. The city is a cluster of
  houses on the tell.
- **Gibeon** (1 Kings 3:4; 1 Chronicles 16:39–40; 21:29; 2 Chronicles
  1:3–6). The court alone on Nebi Samwil's summit, the ark, kapporet,
  cherubim and testimony left out (2 Chronicles 1:4; `absentParts`), so
  stations that show them are left out too. El-Jib is a cluster of houses
  1.6 km north.

The held ground is a rectangle on the raster's lines (`LandData.sand`,
`sandZ`). Parts a site leaves out stay in its part list, so indices match
the tabernacle's, and are listed in `WalkModel.absentParts`.

## Events at places not known

`lib/src/walkthrough/wilderness_events.dart`: the way "In the wilderness" on
the plain model shows events at the tent whose places are not known, with
figures (`figures.dart`: robe, head-cloth, beard; staff or censer; their
dress the model's choice): the seventy elders round the tent at
Kibroth-hattaavah (Numbers 11:24–25), Miriam, Aaron and Moses at the door
at Hazeroth and Miriam white as snow (12:5, 10), Korah's 250 with censers
in rows in the court (16:18–19), and the twelve rods before the ark with
Aaron's budded, blossomed and bearing almonds (17:22–23, Hebrew numbering).
The figures are `WalkModel.eventParts` (layer `people`): drawn only at the
stations that name them, and hidden when the eye is not at a station.

### Places

Moab, Gibeon and Shiloh have a second way of their places
(`TabernacleSite.moreWays`): the Jordan (traced along the lowest ground,
its windings the model's, with a thicket on its banks), walled Jericho on
Tell es-Sultan with Rahab's house and the scarlet line on the east wall
north of the gate, the acacias of Abel-shittim, Pisgah; Gibeon's town and
the great pool (Pritchard's shaft, drawn as its rim, dark shaft and the
stair's first turns); Shiloh's city and vineyards. Land sites pass
`landHides` to `tabernacleView`, so nothing shows through a rise.

### Jericho on the Moab tour

The rampart with its mudbrick crown and the palace on the spring side
draw on the Middle Bronze remains described in [Lorenzo Nigro’s report on
Tell es-Sultan](https://www.lasapienzatojericho.it/files/biblioteca/jericho/nigro%202020_jericho%20ucl_diggin%20up%20jerichor.pdf#page=24).
The report (pp. 196–198) places the gate between Tower A1 in the south
and the East Tower below Spring Hill. The lower town extends east and
south of the two summits, enclosing part of the oasis. The wall follows
an illustrative outline based on those relationships. Its bends, terrace
heights, house plots, Rahab’s window and the procession route are estimates.
The comparison leaves the date of Joshua’s account open.

Revisit **The house upon the wall** for the two descents (Joshua 2:15).
**Around Jericho** compresses six daily circuits and seven more on the
seventh day into 39 seconds. A small company carries the ark.
**The wall falls** shows the collapse and entry (Joshua 6:20).
Leaving each station restores the city and hides its event figures.

## The making and the journey (at Sinai)

`lib/src/walkthrough/sinai_journey.dart` adds two ways to the Sinai site.

- **The making** (Exodus 35–39): the people bringing the offering from the
  camp (moving), the heaps of gold, silver, brass, yarns, linen, goats'
  hair, skins, acacia, oil and stones; "much more than enough" (36:5–7);
  Bezalel and Oholiab with a loom, a smith beating gold (his hammer moves,
  39:3) and planks; the work brought to Moses laid out (39:33–43). The whole
  sanctuary is left out (`sanctuaryPartIds`), and the wagons (Num 7:1–3).
- **Taking down and journeying** (Numbers 4; 10): the cloud taken up; the
  ark covered with the veil, tachash and blue (4:5–6); the vessels covered
  (4:7–14); Gershon's charge (curtains rolled by their two wagons) and
  Merari's (frames, bars, pillars, sockets by their four), each step
  leaving out what is taken down; the Kohathites carrying on their
  shoulders (7:9; they walk out, once); and the march in Numbers 10's
  order, the ark before them under the cloud, about thirty figures to a
  tribe, which moves off northward once on arriving.

Readings that are the model's: how things were laid out, folded and
laden, the number of bearers, and the ark's place at the head (10:33)
rather than with the Kohathites (10:21).
