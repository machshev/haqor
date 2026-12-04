# The temples

**Tabernacle and temples** in the reader's menu lists the 3D models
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
  court", Jeremiah 36:10). The great court is drawn 370 × 220 with three
  gates. Both have three courses of hewn stone and one of cedar beams (6:36;
  7:12), each course drawn a cubit and a half.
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
