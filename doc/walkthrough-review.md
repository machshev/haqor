# Walkthrough evidence and rendering checks

The index contains eleven walkthroughs. Including alternate sites gives
22 opening views. Review each opening at the index aspect ratio as well as
at walking height when changing a structure. A camera can hide the subject
even when the geometry passes the measurement tests.

## Evidence and limits

- **Eden and the ark.** The four branches in [Genesis 2](https://bible.usccb.org/bible/genesis/2)
  and the mountain region in [Genesis 8](https://bible.usccb.org/bible/genesis/8)
  do not establish a location on Aragats. The opening captions distinguish
  the proposed setting from the modern terrain. See [Eden and the ark](eden-and-ark.md)
  for the hull dimensions and assumptions about the covering.
- **The tabernacle and its five additional sites.** The court uses the
  [Exodus 27](https://bible.usccb.org/bible/exodus/27) pillar counts,
  bronze sockets and silver fittings. Each hook reaches over the inset linen.
  The bend and length are illustrative. The Sinai view keeps both the
  suggested mountain and the camp in frame. See [the site notes](tabernacle.md)
  for the other proposed locations.
- **David, Solomon, Hezekiah, Nehemiah and Herod.** The models share a
  geographical reference for the rock. That alignment does not decide the
  position of an ancient sanctuary. The tests cover the
  [1 Kings 7](https://bible.usccb.org/bible/1kings/7) oxen and pomegranates,
  the Nehemiah 3 gate order and the levels and approaches of Herod's courts.
  Hezekiah's Broad Wall uses the excavated width of about seven metres
  [reported by Yamauchi](https://biblicalstudies.org.uk/pdf/bsac/1980_291_yamauchi.pdf#page=14)
  divided by the model's cubit. Its identification and extended course
  remain interpretive. See [the temple notes](temples.md).
- **Jerusalem today.** Check the [mapped shrine centre](https://mapcarta.com/24884902/Map)
  through the rotated mount coordinates. The three-metre test tolerance
  allows for map rounding and the simplified plan.
  [Kenyon's north face photograph and description](https://baly.kenyon.edu/slides/1006)
  show seven bays per face with five central screens.
  [Enjoy Jerusalem](https://www.enjoyjerusalem.org/explore/paths-and-trails/stops/qubbat-al-sakhra-dome-rock)
  describes the sixteen drum windows. The outer arcade follows the
  [Archnet plan description](https://s3.amazonaws.com/media.archnet.org/system/publications/contents/8802/original/DTP101301.pdf#page=76)
  with eight piers and sixteen columns. The painted tilework approximates
  the colours and openings. It does not reproduce inscriptions.
- **Ezekiel.** The opening faces south in keeping with
  [the wording quoted at 40:2](https://www.biblegateway.com/passage/?search=Ezekiel+40%3A2&version=KJV).
  [Other readings](https://bible.usccb.org/bible/ezekiel/40) omit that
  direction. The gate dimensions, steps and water depths have separate
  tests. For the four faces, wheels and fire see [the vision notes](ezekiel-vision.md).
- **Daniel and its five additional scenes.** The image, Dura, sea, Ulai,
  road of years and Jerusalem in AD 70 have distinct settings. The
  [Daniel 7](https://bible.usccb.org/bible/daniel/7) horn sequence is
  checked at multiple stages. The road visualizes the chronology described
  in [the Daniel notes](daniel.md). Its contrast and raised year marks
  distinguish the intervals without changing their lengths.

## Repeating the checks

Run `flutter test test/bench/walk_paint_bench.dart -r expanded` for the
Canvas renderer. Each line reports the site, mesh triangles, emitted
triangles and median time in microseconds to record seven frames at 960 × 600.
Mesh and atlas construction, rasterization and presentation are excluded.
Compare on the same machine with the same build mode. Changes in camera
position affect visible triangle counts. This test does not measure the
native Linux GPU path or predict Android or browser frame rates.

Use `WALK_MODEL=herodToday WALK_STATIONS="The Dome of the Rock" flutter test tool/render_walk_stations_test.dart`
to inspect the tiled bays. The wall and drum carry their own screens so
they stay visible at oblique angles without extra coplanar polygons.
