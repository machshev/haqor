# Eden and the ark

Two walkthroughs stand on the land of Mount Aragats, where Haqor places
Eden, the garden on its eastern slope, and the resting place of the ark on
its southern slope (haqor-core's `data/place_overrides.json`, after Kevin
McFarland and Augustin Calmet). They are listed first under **Bible
walkthroughs**.

## The land

`aragats.dart` (`AragatsLand`) meshes `aragats_land_data.dart`, which
`tool/build-aragats-land.sh` bakes from the Terrain Tiles (SRTM) and
place_overrides.json:

- a fine raster every 200 cubits (105 m), 320 × 352 cells, from Agarak and
  the ark's slope in the south to the caldera's northern rim, meshed as a
  quadtree like the land at Sinai: finer near the model's middle, on level
  pads, along the rivers and wherever a model asks for detail (the garden and the caldera in Eden);
- a far raster every 3,200 cubits (1.7 km), its lines on the fine raster's
  edges, south to Masis. Each far height is the highest ground within half
  a cell, so the peaks keep their height on the skyline; a wall joins it to
  the fine raster's edge so no seam opens;
- every height is lowered for the curve of the earth (radius 7/6 of the
  earth's, for refraction): about 450 m at Masis, 80 km off.

The one river and its four heads are read from the place_overrides.json
courses, smoothed, and cut into the fine raster: the water runs down from
its source, the ground along it lowered to it, never more than 10 m, so
where a head climbs over today's land it is drawn climbing. Each model sets
the land about its own middle (a marked place) with y 0 at its ground.

Rivers, trees, vines and mounds are laid with `MeshBuilder.overlay`: drawn
in the terrain pass, sorted as if `TriFlag.overlayLead` (220 cubits) nearer
than they are, so they show over the ground beneath them but not through a
ridge well before them. `MeshBuilder.yaw` turns a shape by any angle (the
ark).

## The garden of Eden

`eden.dart`. The one river rises on the caldera floor, flows out by the
east ravine and down the eastern slope. The garden is
its last 8.8 km above the parting at the east foot, reaching 600 cubits
either side of the river (the model's choice); fruit trees through it, the
tree of life on the north bank in its midst and the tree of knowledge
across from it. The four heads part at the garden's lower edge.
On the plain, meadow colour fades over 3,000 cubits from the river and
its four heads. The model gives trees near the ground-level tour stops
branching trunks and layered crowns.

The cherubim stand at the garden’s east entrance, ten cubits high, with
the four faces and wings described in Ezekiel 1. The tour first shows
them up close in daylight. At night, fire circles their feet and leaves
the path between them clear.

## The ark

`noah_ark.dart`. A box 300 × 50 × 30 cubits (Genesis 6:15): walls to 29,
the light a cubit high round the top under a covering of skins on a low
ridge; three storeys of ten; stalls along both sides of each storey; the
door in the eastern side of the lowest storey. It is turned
`aragatsArkTurn` (82°) from east toward south, the way its ground at the
mark is most nearly level, and the ground under it is held level. Each
storey's inside is its own layer, shown only while the eye is in it (or,
for the third, from above with the covering lifted, Genesis 8:13). Noah's
altar is on Kizil Ziyaret beside it; the vineyard's candidate at Agarak
and the Naver mounds lie below.

Readings not yet confirmed by the user: the ark's turn (the mark's own
lie is not known to the model), the door's side and storey, the tsohar as a
band under the covering, the garden's breadth, the two trees on opposite
banks, and where at the east the cherubim stand.
