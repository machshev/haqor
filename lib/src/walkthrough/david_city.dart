// Jerusalem in David's day: the stronghold of Zion that he took from the
// Jebusites (2 Samuel 5:6–9), his house of cedar, the tent he pitched for
// the ark, Gihon below the city, and on the hill to the north the threshing
// floor of Araunah, where he built an altar and where the house would stand
// (2 Samuel 24:18–25; 2 Chronicles 3:1).
//
// It stands on the land of Solomon's and Herod's temples (jerusalem.dart),
// placed as Solomon's is: x east and z south in cubits, 0 at the middle of
// Solomon's later great court, the threshing floor at x −50, z 0.

import 'dart:math' as math;

import 'jerusalem.dart';
import 'scene.dart';
import 'temple_common.dart';
import 'walk_model.dart';

enum DavidLayer implements WalkLayer {
  ground('Ground'),
  city('Walls and houses'),
  palace('David’s house and the tent'),
  threshing('The threshing floor'),
  waters('Springs'),
  trees('Olive trees');

  const DavidLayer(this.label);
  @override
  final String label;
  @override
  bool get menu => true;
  @override
  int get bit => 1 << index;
}

const _s2 = ScripturePassage.samuel2, _k1 = ScripturePassage.kings1;
const _c1 = ScripturePassage.chronicles1, _c2 = ScripturePassage.chronicles2;
const _josh = ScripturePassage.joshua, _ps = ScripturePassage.psalms;

const davidParts = <WalkPart>[
  WalkPart(
    id: 'stronghold',
    name: 'The stronghold of Zion',
    hebrew: 'מְצֻדַת צִיּוֹן',
    transliteration: 'metsudat tsiyyon',
    text:
        'The Jebusites held it after Joshua (Joshua 15:63; Judges 1:21), and '
        'mocked David: "Except thou take away the blind and the lame, thou '
        'shalt not come in hither." "Nevertheless David took the strong hold '
        'of Zion: the same is the city of David" (2 Samuel 5:6–7). Joab went '
        'up first and was made chief (1 Chronicles 11:6). David dwelt in the '
        'fort and called it the city of David (2 Samuel 5:9; 1 Chronicles '
        '11:7).',
    passages: [
      ScripturePassage(_s2, 5, 6, 9),
      ScripturePassage(_c1, 11, 4, 8),
      ScripturePassage(_josh, 15, 63),
    ],
    seeAlso: [ScripturePassage(6, 1, 21), ScripturePassage(6, 19, 10, 12)],
    notStated:
        'The wall’s line. It is drawn round the narrow ridge south of the '
        'later temple hill, down its slopes, as the city of the Jebusites is '
        'found in the ground: the city of David is that ridge (2 Samuel 5:7; '
        '1 Kings 8:1). The height and thickness are the model’s.',
  ),
  WalkPart(
    id: 'cityOfDavid',
    name: 'The city of David',
    hebrew: 'עִיר דָּוִד',
    transliteration: 'ʿir david',
    text:
        '"So David dwelt in the fort, and called it the city of David. And '
        'David built round about from Millo and inward" (2 Samuel 5:9); "Joab '
        'repaired the rest of the city" (1 Chronicles 11:8). "Beautiful for '
        'situation, the joy of the whole earth, is mount Zion" (Psalm 48:2).',
    passages: [
      ScripturePassage(_s2, 5, 9),
      ScripturePassage(_c1, 11, 7, 8),
      ScripturePassage(_ps, 48, 3),
    ],
    seeAlso: [ScripturePassage(_ps, 122, 3)],
    notStated:
        'The houses are a scatter, not a plan. The land is drawn from the '
        'ground as it is today, smoothed; the valleys lay deeper then.',
  ),
  WalkPart(
    id: 'millo',
    name: 'Millo',
    hebrew: 'הַמִּלּוֹא',
    transliteration: 'hammillo',
    text:
        'David "built round about from Millo and inward" (2 Samuel 5:9). '
        'Solomon built Millo again with the levy (1 Kings 9:15, 24; 11:27), '
        'and Hezekiah repaired it (2 Chronicles 32:5). The word is "the '
        'filling".',
    passages: [
      ScripturePassage(_s2, 5, 9),
      ScripturePassage(_k1, 9, 15),
      ScripturePassage(_k1, 11, 27),
    ],
    seeAlso: [ScripturePassage(_c2, 32, 5)],
    notStated:
        'What and where it was is not given. Drawn as the stepped stone '
        'mantle found on the ridge’s eastern slope, which holds up the '
        'building above it; some take that mantle for the Millo, others for '
        'part of the stronghold.',
    sources: ['Kenyon and Shiloh, excavations of the stepped stone structure'],
  ),
  WalkPart(
    id: 'davidsHouse',
    name: 'David’s house of cedar',
    hebrew: 'בֵּית אֲרָזִים',
    transliteration: 'beit ʾarazim',
    text:
        'Hiram king of Tyre "sent messengers to David, and cedar trees, and '
        'carpenters, and masons: and they built David an house" (2 Samuel '
        '5:11). "I dwell in an house of cedar, but the ark of God dwelleth '
        'within curtains" (7:2). From its roof David saw Bathsheba washing '
        '(11:2).',
    passages: [
      ScripturePassage(_s2, 5, 11, 12),
      ScripturePassage(_s2, 7, 1, 2),
      ScripturePassage(_s2, 11, 2),
    ],
    seeAlso: [ScripturePassage(_c1, 14, 1)],
    notStated:
        'Its size and place are not given. Drawn on the ridge’s top above '
        'the stepped mantle, where a large stone building of about the time '
        'was found (its being David’s house is disputed), with a cedar course '
        'and a battlement round the roof (Deuteronomy 22:8).',
    sources: ['E. Mazar, the large stone structure'],
  ),
  WalkPart(
    id: 'tent',
    name: 'The tent for the ark',
    hebrew: 'הָאֹהֶל אֲשֶׁר נָטָה־לוֹ דָוִד',
    transliteration: 'haʾohel ʾasher natah-lo david',
    text:
        'David "prepared a place for the ark of God, and pitched for it a '
        'tent" (1 Chronicles 15:1). "They brought in the ark of Yahweh, and '
        'set it in his place, in the midst of the tabernacle that David had '
        'pitched for it" (2 Samuel 6:17), and Asaph and his brethren '
        'ministered before it continually, while the tabernacle of Moses '
        'stood at Gibeon (1 Chronicles 16:37–39).',
    passages: [
      ScripturePassage(_s2, 6, 12, 17),
      ScripturePassage(_c1, 15, 1),
      ScripturePassage(_c1, 16, 1),
      ScripturePassage(_c1, 16, 37, 39),
    ],
    seeAlso: [ScripturePassage(_s2, 7, 2), ScripturePassage(_k1, 8, 1)],
    notStated:
        'Its size, its stuff and its place in the city are not given. Drawn '
        'as a tent of twenty cubits by ten near the king’s house.',
  ),
  WalkPart(
    id: 'tsinnor',
    name: 'The watercourse',
    hebrew: 'הַצִּנּוֹר',
    transliteration: 'hatstsinnor',
    text:
        '"Whosoever getteth up to the gutter, and smiteth the Jebusites... he '
        'shall be chief and captain" (2 Samuel 5:8). The word is used again '
        'only of the "waterspouts" of Psalm 42:7.',
    passages: [ScripturePassage(_s2, 5, 8)],
    seeAlso: [ScripturePassage(_ps, 42, 8)],
    notStated:
        'What the tsinnor was is not given. Drawn as the mouth of the rock-cut '
        'way down from within the walls to the spring, found by Warren in '
        '1867; the shaft he found is now thought never to have been used to '
        'draw water, and some read the word as a channel or a hook instead.',
    sources: ['Warren 1867; Reich and Shukron'],
  ),
  WalkPart(
    id: 'gihon',
    name: 'Gihon',
    hebrew: 'גִּיחוֹן',
    transliteration: 'giḥon',
    text:
        'The spring below the city of David. There, at David’s word, Zadok '
        'and Nathan anointed Solomon king on the king’s mule, and the people '
        'piped and rejoiced "so that the earth rent with the sound of them" '
        '(1 Kings 1:33–40, 45).',
    passages: [ScripturePassage(_k1, 1, 33, 40), ScripturePassage(_k1, 1, 45)],
    seeAlso: [ScripturePassage(_c2, 32, 30)],
    notStated:
        'Drawn as the spring at the foot of the ridge’s eastern slope, a pool '
        'before it and a great tower of stone guarding it, as the Middle '
        'Bronze tower found over it.',
    sources: ['Reich and Shukron, the spring tower'],
  ),
  WalkPart(
    id: 'threshingFloor',
    name: 'The threshing floor of Araunah',
    hebrew: 'גֹּרֶן אֲרַוְנָה הַיְבֻסִי',
    transliteration: 'goren ʾaravnah haybusi',
    text:
        'When David numbered the people the angel of Yahweh stretched out his '
        'hand on Jerusalem, and stayed "by the threshingplace of Araunah the '
        'Jebusite" (2 Samuel 24:16). Ornan was threshing wheat; David saw the '
        'angel "stand between the earth and the heaven, having a drawn sword '
        'in his hand stretched out over Jerusalem" (1 Chronicles 21:16, 20). '
        'Araunah offered the floor, the oxen, and the threshing instruments '
        'for wood, but David would not offer what cost him nothing, and '
        'bought it (2 Samuel 24:22–24; 1 Chronicles 21:25). There Solomon '
        'built the house, "in mount Moriah... in the threshingfloor of Ornan '
        'the Jebusite" (2 Chronicles 3:1).',
    passages: [
      ScripturePassage(_s2, 24, 15, 24),
      ScripturePassage(_c1, 21, 15, 25),
      ScripturePassage(_c2, 3, 1),
    ],
    notStated:
        'Its size is not given. Drawn as a round floor of beaten ground some '
        'twenty-five cubits across, ringed with stones, on the hill’s top '
        'where the oracle of the house would stand; the oxen yoked to a '
        'threshing sledge, and heaps of wheat. The angel is not drawn.',
  ),
  WalkPart(
    id: 'altar',
    name: 'David’s altar',
    hebrew: 'מִזְבֵּחַ',
    transliteration: 'mizbeaḥ',
    text:
        '"David built there an altar unto Yahweh, and offered burnt offerings '
        'and peace offerings. So Yahweh was intreated for the land, and the '
        'plague was stayed from Israel" (2 Samuel 24:25). He answered from '
        'heaven by fire upon the altar (1 Chronicles 21:26), and David said, '
        '"This is the house of Yahweh God, and this is the altar of the burnt '
        'offering for Israel" (22:1).',
    passages: [
      ScripturePassage(_s2, 24, 25),
      ScripturePassage(_c1, 21, 26, 30),
      ScripturePassage(_c1, 22, 1),
    ],
    seeAlso: [ScripturePassage(1, 20, 24, 26)],
    notStated:
        'Its size is not given. Drawn of unhewn stones without steps, as the '
        'law has an altar of stone (Exodus 20:25–26), five cubits square and '
        'three high, with fire on it.',
  ),
  WalkPart(
    id: 'moriah',
    name: 'Mount Moriah',
    hebrew: 'הַר הַמּוֹרִיָּה',
    transliteration: 'har hammoriyyah',
    text:
        'The hill above the city on the north. Abraham was sent to offer '
        'Isaac "upon one of the mountains" in the land of Moriah, and called '
        'the place Yahweh-yireh: "In the mount of Yahweh it shall be seen" '
        '(Genesis 22:2, 14). Chronicles names the hill of the house mount '
        'Moriah, "where Yahweh appeared unto David his father" (2 Chronicles '
        '3:1).',
    passages: [
      ScripturePassage(0, 22, 2),
      ScripturePassage(0, 22, 14),
      ScripturePassage(_c2, 3, 1),
    ],
    seeAlso: [ScripturePassage(0, 14, 18), ScripturePassage(_ps, 76, 3)],
    notStated:
        'That Abraham’s mountain is this hill is not said in Genesis; the '
        'name is the link. Drawn from the ground as it is today, smoothed.',
  ),
  WalkPart(
    id: 'kidron',
    name: 'The brook Kidron',
    hebrew: 'נַחַל קִדְרוֹן',
    transliteration: 'naḥal qidron',
    text:
        'The valley east of the city. Fleeing Absalom, "the king also himself '
        'passed over the brook Kidron, and all the people passed over, toward '
        'the way of the wilderness" (2 Samuel 15:23).',
    passages: [ScripturePassage(_s2, 15, 23)],
    seeAlso: [ScripturePassage(_k1, 2, 37)],
    notStated:
        'Drawn from the ground as it is today, smoothed; the valley then lay '
        'deeper.',
  ),
  WalkPart(
    id: 'olives',
    name: 'The mount of Olives',
    hebrew: 'הַר הַזֵּיתִים',
    transliteration: 'har hazzeitim',
    text:
        '"David went up by the ascent of mount Olivet, and wept as he went '
        'up, and had his head covered, and he went barefoot", and at the top '
        '"where he worshipped God" Hushai met him (2 Samuel 15:30, 32).',
    passages: [ScripturePassage(_s2, 15, 30, 32)],
    seeAlso: [ScripturePassage(_s2, 16, 1)],
    notStated: 'Drawn from the ground as it is today, smoothed.',
  ),
  WalkPart(
    id: 'hinnom',
    name: 'The valley of the son of Hinnom',
    hebrew: 'גֵּי בֶן־הִנֹּם',
    transliteration: 'gei ven-hinnom',
    text:
        'Judah’s border "went up by the valley of the son of Hinnom unto the '
        'south side of the Jebusite; the same is Jerusalem" (Joshua 15:8), '
        'Benjamin’s coming down it the other way (18:16).',
    passages: [ScripturePassage(_josh, 15, 8), ScripturePassage(_josh, 18, 16)],
    notStated: 'Drawn from the ground as it is today, smoothed.',
  ),
  WalkPart(
    id: 'enRogel',
    name: 'En-rogel',
    hebrew: 'עֵין רֹגֵל',
    transliteration: 'ʿein rogel',
    text:
        'A spring on Judah’s border (Joshua 15:7). Jonathan and Ahimaaz '
        'waited there for word from the city when Absalom held it (2 Samuel '
        '17:17). There Adonijah "slew sheep and oxen and fat cattle by the '
        'stone of Zoheleth" and made himself king, while Solomon was anointed '
        'at Gihon (1 Kings 1:9, 41).',
    passages: [
      ScripturePassage(_josh, 15, 7),
      ScripturePassage(_s2, 17, 17),
      ScripturePassage(_k1, 1, 9),
      ScripturePassage(_k1, 1, 41),
    ],
    seeAlso: [ScripturePassage(_josh, 18, 16)],
    notStated:
        'Drawn at the well below the meeting of the Kidron and the Hinnom '
        '(Bir Ayyub), the usual placing; the stone of Zoheleth is drawn as a '
        'boulder beside it.',
  ),
];

/// A place [above] cubits over the ground at [mx], [mz] metres east and
/// south of the middle of Herod's later mount.
V3 _on(double mx, double mz, double above) {
  final (x, z) = davidSite.model(mx, mz);
  return V3(x, davidSite.height(x, z) + above, z);
}

final davidStations = <WalkStation>[
  WalkStation(
    title: 'The stronghold of Zion',
    parts: ['stronghold', 'cityOfDavid'],
    eye: _on(237, 830, 70),
    target: _on(-98, 567, 0),
    intro:
        '"David took the strong hold of Zion: the same is the city of David" '
        '(2 Samuel 5:7). From the south-east, over the Kidron: the narrow '
        'ridge walled, and the bare hill above it on the north. Measures are '
        'in cubits, drawn as royal cubits of about 52.5 cm.',
  ),
  WalkStation(
    title: 'Gihon and the watercourse',
    parts: ['gihon', 'tsinnor'],
    eye: _on(106, 559, 10),
    target: _on(13, 540, 4),
  ),
  WalkStation(
    title: 'Millo',
    parts: ['millo'],
    eye: _on(100, 302, 14),
    target: _on(-29, 359, 0),
  ),
  WalkStation(
    title: 'David’s house of cedar',
    parts: ['davidsHouse'],
    eye: _on(-13, 277, 6),
    target: _on(-48, 353, 8),
  ),
  WalkStation(
    title: 'From the roof',
    parts: ['davidsHouse', 'cityOfDavid'],
    eye: V3(_houseX - 6, _houseRoof + eyeHeight, _houseZ + 14),
    target: _on(-116, 592, -10),
    intro:
        '"David arose from off his bed, and walked upon the roof of the '
        'king’s house: and from the roof he saw a woman washing herself" (2 '
        'Samuel 11:2).',
  ),
  WalkStation(
    title: 'The tent for the ark',
    parts: ['tent'],
    eye: _on(-67, 266, 5),
    target: _on(-51, 292, 2),
  ),
  WalkStation(
    title: 'The threshing floor of Araunah',
    parts: ['threshingFloor', 'moriah'],
    eye: _on(-25, 15, 8),
    target: _on(-41, -1, 0),
  ),
  WalkStation(
    title: 'David’s altar',
    parts: ['altar'],
    eye: _on(-31, 5, 4),
    target: _on(-37, 1, 2),
  ),
  WalkStation(
    title: 'From the threshing floor',
    parts: ['moriah', 'cityOfDavid'],
    eye: _on(-36, 31, 6),
    target: _on(-103, 616, -20),
    intro:
        'From the hill’s top south over the city of David: "where Yahweh '
        'appeared unto David his father" (2 Chronicles 3:1).',
  ),
  WalkStation(
    title: 'En-rogel',
    parts: ['enRogel', 'hinnom'],
    eye: _on(-48, 1184, 5),
    target: _on(-32, 1167, 0),
  ),
  WalkStation(
    title: 'Over the Kidron',
    parts: ['kidron', 'olives'],
    eye: _on(619, 260, 4),
    target: _on(-49, 315, 0),
    intro:
        '"And David went up by the ascent of mount Olivet, and wept as he '
        'went up" (2 Samuel 15:30).',
  ),
];

final davidModel = DavidCityModel._();

class DavidCityModel extends WalkModel {
  DavidCityModel._();

  @override
  String get id => 'david';
  @override
  String get title => 'The city of David';
  @override
  String get indexTitle => 'Jerusalem in David’s day';
  @override
  String get summary =>
      'The stronghold of Zion taken from the Jebusites, David’s house of '
      'cedar, the tent for the ark, Gihon, and the threshing floor of Araunah '
      'on the hill above (2 Samuel 5–6, 24).';
  @override
  List<WalkPart> get parts => davidParts;
  @override
  List<WalkStation> get stations => davidStations;
  @override
  List<WalkLayer> get layers => DavidLayer.values;
  @override
  double get extent => 2800;
  @override
  double get ceiling => 900;
  @override
  double floorAt(double x, double z) =>
      (x - _houseX).abs() <= _houseHX && (z - _houseZ).abs() <= _houseHZ
      ? _houseRoof
      : davidSite.surface(x, z);
  @override
  Mesh buildMesh() => _build(this);

  @override
  RenderOptions view(
    V3 eye,
    int hidden, {
    int? highlightPart,
    bool night = false,
  }) => RenderOptions(
    hiddenLayers: hidden,
    highlightPart: highlightPart,
    dark: night,
    landHides: hidden & DavidLayer.ground.bit == 0,
  );

  @override
  String get about =>
      'Jerusalem from the taking of Zion to the end of David’s reign, from 2 '
      'Samuel 5–6 and 24 and 1 Chronicles 11–21, in cubits, drawn as royal '
      'cubits of about 52.5 cm.\n\n'
      'Scripture gives no measures for the city. Where it is silent the '
      'model follows what has been found in the ground, and each part says '
      'so:\n'
      '• The city is the narrow ridge south of the later temple hill, walled '
      'down its slopes.\n'
      '• Millo is drawn as the stepped stone mantle on the eastern slope, '
      'and David’s house on the ridge’s top above it.\n'
      '• The watercourse is drawn as the rock-cut way down to Gihon.\n'
      '• The threshing floor is on the hill’s top to the north, where the '
      'house would stand (2 Chronicles 3:1).\n\n'
      'Tap a part to see what the text says and what it leaves open.';
}

// --- Building ---------------------------------------------------------------

/// Placed as Solomon's temple is, the threshing floor kept level.
final davidSite = JerusalemSite(
  dx: solomonDx,
  dz: solomonDz,
  gridX: solomonGridX,
  gridZ: solomonGridZ,
  level: 740,
  flats: [Flat(_floorX - 16, _floorZ - 16, _floorX + 16, _floorZ + 16)],
);

/// The threshing floor's middle, in cubits: over the rock.
const _floorX = -50.0, _floorZ = 0.0;

/// The wall round the ridge, in metres.
const _wall = [
  (-102.0, 257.0),
  (61.0, 257.0),
  (46.0, 416.0),
  (6.0, 543.0),
  (-24.0, 628.0),
  (-63.0, 726.0),
  (-97.0, 808.0),
  (-116.0, 870.0),
  (-142.0, 844.0),
  (-160.0, 738.0),
  (-140.0, 628.0),
  (-124.0, 480.0),
  (-102.0, 257.0),
];

/// David's house, its middle and half-sizes in cubits.
const _houseX = -63.0, _houseZ = 674.0, _houseHX = 24.0, _houseHZ = 18.0;
const _tentX = -69.0, _tentZ = 552.0;

Mesh _build(WalkModel model) {
  final b = MeshBuilder();
  void part(String id, DavidLayer layer, void Function() build) {
    b.scoped(() {
      b.part = model.partIndex(id);
      b.layer = layer.index;
      build();
    });
  }

  b.scoped(() {
    b.layer = DavidLayer.ground.index;
    davidSite.land(
      b,
      (land) => switch (land) {
        Land.olives => model.partIndex('olives'),
        Land.kidron => model.partIndex('kidron'),
        Land.hinnom => model.partIndex('hinnom'),
        Land.cityOfDavid => model.partIndex('cityOfDavid'),
        Land.north => model.partIndex('moriah'),
        _ => null,
      },
    );
  });
  part('olives', DavidLayer.trees, () {
    davidSite.olives(b, const (
      380,
      -1500,
      1150,
      1400,
    ), where: (l) => l == Land.olives);
  });
  part('cityOfDavid', DavidLayer.city, () => _houses(b));
  part('stronghold', DavidLayer.city, () {
    b
      ..tex = Tex.ashlar
      ..color = 0xFFDCCDAE;
    davidSite.wall(b, _wall, height: 14, thickness: 6);
  });
  part('millo', DavidLayer.city, () => _millo(b));
  part('davidsHouse', DavidLayer.palace, () => _house(b));
  part('tent', DavidLayer.palace, () => _tent(b));
  part('gihon', DavidLayer.waters, () => _gihon(b));
  part('tsinnor', DavidLayer.waters, () => _tsinnor(b));
  part('enRogel', DavidLayer.waters, () => _enRogel(b));
  part('threshingFloor', DavidLayer.threshing, () => _threshingFloor(b));
  part('altar', DavidLayer.threshing, () => _altar(b));
  return b.build();
}

bool _nearFeature(double x, double z) {
  bool near(double cx, double cz, double r) =>
      (x - cx) * (x - cx) + (z - cz) * (z - cz) < r * r;
  return near(_houseX, _houseZ, 45) ||
      near(_tentX, _tentZ, 26) ||
      near(138, 631, 70) ||
      near(237, 907, 20) ||
      // Inside the north wall, kept open before the tent and house.
      z < 582;
}

void _houses(MeshBuilder b) {
  b.tex = Tex.ashlar;
  for (final h in davidSite.houses(_wall, seed: 5, skip: _nearFeature)) {
    davidSite.groundedHouse(b, h);
  }
}

/// The lowest and highest ground under a rectangle.
(double, double) _span(double x0, double z0, double x1, double z1) {
  var lo = 1e9, hi = -1e9;
  for (var i = 0; i <= 4; i++) {
    for (var j = 0; j <= 4; j++) {
      final y = davidSite.surface(
        x0 + (x1 - x0) * i / 4,
        z0 + (z1 - z0) * j / 4,
      );
      lo = math.min(lo, y);
      hi = math.max(hi, y);
    }
  }
  return (lo, hi);
}

/// The floor of David's house: on the ridge's highest ground under it.
double get _houseFloor {
  final (_, hi) = _span(
    _houseX - _houseHX,
    _houseZ - _houseHZ,
    _houseX + _houseHX,
    _houseZ + _houseHZ,
  );
  return hi + 1;
}

/// The flat roof of David's house, walked on (2 Samuel 11:2).
double get _houseRoof => _houseFloor + 22;

void _house(MeshBuilder b) {
  const x0 = _houseX - _houseHX, x1 = _houseX + _houseHX;
  const z0 = _houseZ - _houseHZ, z1 = _houseZ + _houseHZ;
  final floor = _houseFloor, top = _houseRoof;
  List<(V3, V3)> windows(double z) => [
    for (var i = 0; i < 6; i++)
      (
        V3(x0 + 5 + i * 7.5, floor + 13, z),
        V3(x0 + 7.5 + i * 7.5, floor + 16, z),
      ),
  ];
  void dark(V3 a, V3 du, V3 dv) => b.scoped(() {
    b
      ..tex = Tex.solid
      ..color = 0xFF2A241C;
    final out = V3(0, 0, a.z > _houseZ ? 1 : -1);
    b.quad(a, a + du, a + du + dv, a + dv, normal: out);
  });
  b
    ..tex = Tex.ashlar
    ..color = TempleColor.stone;
  // Each wall rises from the highest ground along it, and below that a
  // skirt follows the ground down the slope: nothing is laid under the
  // land, which is drawn first and would not hide it.
  final from = <String, double>{};
  for (final (name, a, c, out) in [
    ('+x', const V3(x1, 0, z0), const V3(x1, 0, z1), const V3(1, 0, 0)),
    ('-x', const V3(x0, 0, z1), const V3(x0, 0, z0), const V3(-1, 0, 0)),
    ('+z', const V3(x1, 0, z1), const V3(x0, 0, z1), const V3(0, 0, 1)),
    ('-z', const V3(x0, 0, z0), const V3(x1, 0, z0), const V3(0, 0, -1)),
  ]) {
    const steps = 24;
    final ground = [
      for (var i = 0; i <= steps; i++)
        () {
          final p = a + (c - a) * (i / steps);
          return V3(p.x, davidSite.surface(p.x, p.z), p.z);
        }(),
    ];
    final y0 = math.min(ground.map((p) => p.y).reduce(math.max), floor);
    from[name] = y0;
    for (var i = 0; i < steps; i++) {
      final p = ground[i], q = ground[i + 1];
      if (p.y >= y0 && q.y >= y0) continue;
      b.quad(p, q, V3(q.x, y0, q.z), V3(p.x, y0, p.z), normal: out);
    }
  }
  block(
    b,
    V3(x0, floor, z0),
    V3(x1, top, z1),
    from: from,
    holes: {
      '+z': [
        (V3(_houseX - 3, floor, z1), V3(_houseX + 3, floor + 8, z1)),
        ...windows(z1),
      ],
      '-z': windows(z0),
    },
    back: dark,
    cell: 10,
  );
  // A course of cedar beams under the roof (compare 1 Kings 7:12), and the
  // battlement round the roof (Deuteronomy 22:8).
  b
    ..tex = Tex.wood
    ..color = TempleColor.cedar;
  for (final (a, c) in [
    (V3(x0 - .3, top - 4, z0 - .3), V3(x1 + .3, top - 2.5, z0)),
    (V3(x0 - .3, top - 4, z1), V3(x1 + .3, top - 2.5, z1 + .3)),
    (V3(x0 - .3, top - 4, z0), V3(x0, top - 2.5, z1)),
    (V3(x1, top - 4, z0), V3(x1 + .3, top - 2.5, z1)),
  ]) {
    b.box(a, c, cell: 10, open: const {'top', 'bottom'});
  }
  b
    ..tex = Tex.ashlar
    ..color = TempleColor.stone;
  const t = .8;
  for (final (a, c) in [
    (V3(x0, top, z0), V3(x1, top + 2, z0 + t)),
    (V3(x0, top, z1 - t), V3(x1, top + 2, z1)),
    (V3(x0, top, z0 + t), V3(x0 + t, top + 2, z1 - t)),
    (V3(x1 - t, top, z0 + t), V3(x1, top + 2, z1 - t)),
  ]) {
    b.box(a, c, cell: 10, open: const {'bottom'});
  }
}

/// The stepped mantle down the eastern slope below the house.
void _millo(MeshBuilder b) {
  const z0 = _houseZ - 22, z1 = _houseZ + 22, run = 6.0, rise = 3.5;
  final top = _houseFloor;
  b
    ..tex = Tex.ashlar
    ..color = 0xFFD8CBB0;
  for (var k = 0; k < 30; k++) {
    final x0 = _houseX + _houseHX + k * run, x1 = x0 + run;
    final y = top - k * rise;
    final (lo, hi) = _span(x0, z0, x1, z1);
    if (y < lo + 1) break;
    b.box(V3(x0, lo - 4, z0), V3(x1, y, z1), cell: 10, open: const {'bottom'});
  }
}

void _tent(MeshBuilder b) {
  const hx = 10.0, hz = 5.0, h = 8.0, eave = 3.5;
  final y = davidSite.surface(_tentX, _tentZ);
  final c = V3(_tentX, y, _tentZ);
  b
    ..tex = Tex.goatHair
    ..color = 0xFFFFFFFF;
  V3 at(double x, double yy, double z) => c + V3(x, yy, z);
  // The low walls, then the roof's two slopes and the two ends.
  b
    ..quad(
      at(-hx, -1, hz),
      at(hx, -1, hz),
      at(hx, eave, hz),
      at(-hx, eave, hz),
      normal: const V3(0, 0, 1),
    )
    ..quad(
      at(hx, -1, -hz),
      at(-hx, -1, -hz),
      at(-hx, eave, -hz),
      at(hx, eave, -hz),
      normal: const V3(0, 0, -1),
    )
    ..quad(
      at(-hx, eave, hz),
      at(hx, eave, hz),
      at(hx, h, 0),
      at(-hx, h, 0),
      normal: V3(0, hz, h - eave).unit,
    )
    ..quad(
      at(hx, eave, -hz),
      at(-hx, eave, -hz),
      at(-hx, h, 0),
      at(hx, h, 0),
      normal: V3(0, hz, eave - h).unit,
    );
  for (final s in [-1.0, 1.0]) {
    final n = V3(s, 0, 0);
    b.quad(
      at(s * hx, -1, -s * hz),
      at(s * hx, -1, s * hz),
      at(s * hx, eave, s * hz),
      at(s * hx, eave, -s * hz),
      normal: n,
    );
    b.tri(
      at(s * hx, eave, -s * hz),
      at(s * hx, eave, s * hz),
      at(s * hx, h, 0),
      normal: n,
    );
  }
  // Its door on the east, and the poles at the ends.
  b
    ..tex = Tex.solid
    ..color = 0xFF2A241C;
  b.quad(
    at(hx + .05, 0, -1.5),
    at(hx + .05, 0, 1.5),
    at(hx + .05, 4.5, 1.5),
    at(hx + .05, 4.5, -1.5),
    normal: const V3(1, 0, 0),
  );
  b.color = TempleColor.cedar;
  for (final s in [-1.0, 1.0]) {
    b.cylinder(
      at(s * (hx + .4), -1, 0),
      at(s * (hx + .4), h + 1, 0),
      .18,
      segments: 5,
      caps: false,
    );
  }
}

void _gihon(MeshBuilder b) {
  final (gx, gz) = davidSite.model(27, 543);
  final y = davidSite.surface(gx, gz);
  // The pool before the spring, eastward.
  b
    ..tex = Tex.ashlar
    ..color = TempleColor.stone;
  JerusalemSite.steppedPool(
    b,
    gx + 6,
    gz - 8,
    gx + 24,
    gz + 8,
    y,
    steps: 3,
    run: 1.5,
    rise: .6,
    water: TempleColor.water,
  );
  // The tower over the spring, its walls of great stones, a door on the
  // east to the water.
  final (lo, hi) = _span(gx - 22, gz - 13, gx + 4, gz + 13);
  b
    ..tex = Tex.rock
    ..color = 0xFFDCCBA8;
  block(
    b,
    V3(gx - 22, lo - 2, gz - 13),
    V3(gx + 4, hi + 16, gz + 13),
    holes: {
      '+x': [(V3(gx + 4, y, gz - 3), V3(gx + 4, y + 7, gz + 3))],
    },
    back: (a, du, dv) => b.scoped(() {
      b
        ..tex = Tex.solid
        ..color = 0xFF2A241C;
      b.quad(a, a + du, a + du + dv, a + dv, normal: const V3(1, 0, 0));
    }),
    cell: 10,
  );
}

void _tsinnor(MeshBuilder b) {
  const x = 237.0, z = 907.0;
  final y = davidSite.surface(x, z);
  b
    ..tex = Tex.rock
    ..color = 0xFFC2AE88;
  // A low rock-cut lip round the way down, and its dark mouth.
  for (final (a, c) in [
    (V3(x - 5, y - 1, z - 4), V3(x + 5, y + 1.2, z - 3)),
    (V3(x - 5, y - 1, z + 3), V3(x + 5, y + 1.2, z + 4)),
    (V3(x - 5, y - 1, z - 3), V3(x - 4, y + 1.2, z + 3)),
    (V3(x + 4, y - 1, z - 3), V3(x + 5, y + 1.2, z + 3)),
  ]) {
    b.box(a, c, cell: 6, open: const {'bottom'});
  }
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..color = 0xFF1E1A15;
    b.rect(V3.up, V3(x - 4, y + .4, z - 3), V3(x + 4, y + .4, z + 3), cell: 8);
  });
}

void _enRogel(MeshBuilder b) {
  final (x, z) = davidSite.model(-37, 1170);
  final y = davidSite.surface(x, z);
  b
    ..tex = Tex.ashlar
    ..color = 0xFFD9CCB0;
  // A well-head of stone, open over the water: the rim a ring round it,
  // the water lower within, so neither lies over the other.
  const rim = 1.6, water = .9, outer = 3.0, inner = 2.2;
  // Its outer face rises from the ground as it is drawn.
  const sides = 12;
  V3 foot(int i) {
    final a = 2 * math.pi * i / sides;
    final px = x + math.cos(a) * outer, pz = z + math.sin(a) * outer;
    return V3(px, davidSite.surface(px, pz), pz);
  }

  V3 top(int i) => V3(foot(i).x, y + rim, foot(i).z);
  for (var i = 0; i < sides; i++) {
    final a = (i + .5) * 2 * math.pi / sides;
    b.quad(
      foot(i + 1),
      foot(i),
      top(i),
      top(i + 1),
      normal: V3(math.cos(a), 0, math.sin(a)),
    );
  }
  b.annulus(V3(x, y + rim, z), inner, outer, segments: 12);
  b.cylinder(
    V3(x, y + water, z),
    V3(x, y + rim, z),
    inner,
    segments: 12,
    caps: false,
    inward: true,
  );
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..color = 0xFF2D3A44;
    b.annulus(V3(x, y + water, z), 0, inner, segments: 12);
  });
  // The stone of Zoheleth.
  b
    ..tex = Tex.rock
    ..color = 0xFFB8A27E;
  davidSite.groundedBox(
    b,
    V3(x + 14, 0, z - 6.5),
    const V3(4, 0, 0),
    const V3(0, 0, 2.5),
    y + 4,
  );
}

void _threshingFloor(MeshBuilder b) {
  const r = 12.5;
  final y = davidSite.surface(_floorX, _floorZ);
  final c = V3(_floorX, y + .05, _floorZ);
  b.scoped(() {
    b
      ..ground = true
      ..tex = Tex.earth
      ..color = 0xFFE2CFA4;
    const n = 20;
    for (var i = 0; i < n; i++) {
      final a0 = 2 * math.pi * i / n, a1 = 2 * math.pi * (i + 1) / n;
      b.tri(
        c,
        c + V3(math.cos(a1) * r, 0, math.sin(a1) * r),
        c + V3(math.cos(a0) * r, 0, math.sin(a0) * r),
        normal: V3.up,
      );
    }
  });
  // The ring of stones round it.
  b
    ..tex = Tex.rock
    ..color = 0xFFBBA984;
  for (var i = 0; i < 28; i++) {
    final a = 2 * math.pi * i / 28;
    final p = c + V3(math.cos(a) * (r + .6), 0, math.sin(a) * (r + .6));
    davidSite.groundedBox(
      b,
      p,
      const V3(.55, 0, 0),
      const V3(0, 0, .55),
      p.y + .5,
    );
  }
  // The wheat, in heaps.
  b
    ..tex = Tex.solid
    ..color = 0xFFD9BC6A;
  b.cylinder(
    c + const V3(-6, -.2, 4),
    c + const V3(-6, 2.2, 4),
    3.2,
    r2: .4,
    segments: 9,
  );
  b.cylinder(
    c + const V3(-3, -.2, 7.5),
    c + const V3(-3, 1.4, 7.5),
    2.2,
    r2: .3,
    segments: 8,
  );
  // The oxen yoked to the threshing sledge (2 Samuel 24:22).
  b
    ..tex = Tex.solid
    ..color = 0xFF8A6A4C;
  const facing = V3(0, 0, 1);
  for (final dx in [-1.1, 1.1]) {
    ox(b, c + V3(dx, 0, -5), facing, length: 4);
  }
  b.color = TempleColor.cedar;
  b.cylinder(
    c + const V3(-2.2, 2.25, -3.8),
    c + const V3(2.2, 2.25, -3.8),
    .14,
    segments: 5,
  );
  b.box(c + const V3(-1.6, 0, -11), c + const V3(1.6, .45, -8.5), cell: 4);
  b.cylinder(
    c + const V3(0, .4, -8.5),
    c + const V3(0, 2.1, -4),
    .1,
    segments: 4,
  );
}

void _altar(MeshBuilder b) {
  final y = davidSite.surface(_floorX, _floorZ);
  final c = V3(_floorX + 7, y, _floorZ + 3);
  b
    ..tex = Tex.rock
    ..color = 0xFFC8B795;
  // Unhewn stones, laid in rough courses.
  for (var k = 0; k < 3; k++) {
    final w = 2.5 - k * .15;
    b.box(
      c + V3(-w, k.toDouble(), -w),
      c + V3(w, k + 1.0, w),
      cell: 2,
      open: const {'bottom'},
    );
  }
  b.scoped(() {
    b
      ..emissive = true
      ..tex = Tex.solid
      ..color = TempleColor.ember;
    b.cylinder(
      c + const V3(0, 3, 0),
      c + const V3(0, 4.6, 0),
      1.3,
      r2: .1,
      segments: 7,
    );
  });
}

/// The threshing floor's middle, in the cubits Solomon's temple is drawn
/// in (the two models are placed alike).
const threshingFloorAt = V3(_floorX, 0, _floorZ);
