// The ark resting on the mountains of Ararat (Genesis 8:4), at the place
// Haqor gives it on the south slope of Mount Aragats: the ark-shaped mark at
// Tirinkatar (Kizil Ziyaret), about 2,850 m up (haqor-core's
// data/place_overrides.json), with Noah's altar on the hill beside it, the
// vineyard's candidate at Agarak below, and Masis on the southern skyline.
//
// The ark is drawn from Genesis 6:14–16: 300 cubits long, 50 broad and 30
// high, of three storeys, with rooms, a door in its side, a light finished
// to a cubit above, and pitch within and without. It is built along its own
// x (its length), y up and z across, and turned to lie as the ground there
// is most nearly level along its length.

import 'dart:math' as math;

import 'aragats.dart';
import 'aragats_land_data.dart';
import 'fire.dart';
import 'scene.dart';
import 'walk_model.dart';

enum ArkLayer implements WalkLayer {
  ground('Ground'),
  ark('The ark'),
  covering('The covering'),
  coveringInside('The covering within', menu: false),
  storey1('The lowest storey', menu: false),
  storey2('The second storey', menu: false),
  storey3('The third storey', menu: false),
  altar('The altar'),
  places('The vineyard and the mounds');

  const ArkLayer(this.label, {this.menu = true});
  @override
  final String label;
  @override
  final bool menu;
  @override
  int get bit => 1 << index;

  static ArkLayer storey(int k) => [storey1, storey2, storey3][k - 1];
}

const _gen = ScripturePassage.genesis;

/// The ark's measures: 300 cubits by 50 by 30 (Genesis 6:15).
const arkLength = 300.0, arkBreadth = 50.0, arkHeight = 30.0;

/// The walls stand to a cubit below the height, and the light runs round
/// the last cubit (6:16).
const arkWall = arkHeight - 1;

/// The storeys' floors, the lowest first (6:16).
const storeyFloors = [.3, 10.0, 20.0];

/// The walls' and decks' thickness, in cubits: not stated.
const arkPlank = 1.0;

/// The ark's turn, from east toward south.
const arkTurn = aragatsArkTurn * math.pi / 180;

/// A point on the ark: [along] its length (toward its south end), [up],
/// and [across] (toward its west side), in the model's cubits.
V3 arkPoint(double along, double up, double across) {
  final c = math.cos(arkTurn), s = math.sin(arkTurn);
  return V3(along * c - across * s, up, along * s + across * c);
}

/// [p] in the ark's own frame: along, up, across.
V3 arkLocal(V3 p) {
  final c = math.cos(arkTurn), s = math.sin(arkTurn);
  return V3(p.x * c + p.z * s, p.y, -p.x * s + p.z * c);
}

/// The storey the eye at [p] stands in, 1 to 3, or 0 outside the ark.
int storeyAt(V3 p) {
  final l = arkLocal(p);
  final inside =
      l.x.abs() < arkLength / 2 - arkPlank &&
      l.z.abs() < arkBreadth / 2 - arkPlank &&
      l.y > 0 &&
      l.y < arkHeight;
  if (!inside) return 0;
  return l.y < storeyFloors[1] ? 1 : (l.y < storeyFloors[2] ? 2 : 3);
}

const arkParts = <WalkPart>[
  WalkPart(
    id: 'ark',
    name: 'The ark',
    hebrew: 'תֵּבָה',
    transliteration: 'tevah',
    text:
        '"Make thee an ark of gopher wood … and shalt pitch it within and '
        'without with pitch. And this is the fashion which thou shalt make it '
        'of: The length of the ark shall be three hundred cubits, the breadth '
        'of it fifty cubits, and the height of it thirty cubits" (Genesis '
        '6:14–15). "Thus did Noah; according to all that God commanded him, '
        'so did he" (6:22). Noah "prepared an ark to the saving of his house" '
        '(Hebrews 11:7); "eight souls were saved by water" (1 Peter 3:20).',
    passages: [
      ScripturePassage(_gen, 6, 14, 15),
      ScripturePassage(_gen, 6, 22),
      ScripturePassage(ScripturePassage.hebrews, 11, 7),
    ],
    seeAlso: [
      ScripturePassage(_gen, 7, 17, 18),
      ScripturePassage(ScripturePassage.exodus, 2, 3),
    ],
    notStated:
        'Its shape is not stated, only its measures. Tevah is the word for '
        'the ark of bulrushes Moses was laid in (Exodus 2:3), a chest; it is '
        'drawn as a box, flat-bottomed and square-ended. Gopher wood is not '
        'known; the walls are drawn as planks a cubit thick, black with '
        'pitch. The cubit is drawn as a royal cubit of about 52.5 cm, for '
        'scale only, so the ark is some 157 m long.',
  ),
  WalkPart(
    id: 'storeys',
    name: 'The three storeys',
    hebrew: 'תַּחְתִּיִּם שְׁנִיִּם וּשְׁלִשִׁים',
    transliteration: 'taḥtiyyim sheniyyim ushelishim',
    text:
        '"With lower, second, and third stories shalt thou make it" (Genesis '
        '6:16).',
    passages: [ScripturePassage(_gen, 6, 16)],
    notStated:
        'Their heights are not stated: the thirty cubits are shared out '
        'evenly, ten to a storey. How the storeys were reached from one '
        'another is not stated and not drawn.',
  ),
  WalkPart(
    id: 'rooms',
    name: 'The rooms',
    hebrew: 'קִנִּים',
    transliteration: 'qinnim',
    text:
        '"Rooms shalt thou make in the ark" (Genesis 6:14), literally nests. '
        'Into it came two of every sort, "of fowls after their kind, and of '
        'cattle after their kind, of every creeping thing of the earth after '
        'his kind", and food "for thee, and for them" (6:19–21); of every '
        'clean beast by sevens (7:2).',
    passages: [
      ScripturePassage(_gen, 6, 14),
      ScripturePassage(_gen, 6, 19, 21),
      ScripturePassage(_gen, 7, 2, 3),
    ],
    notStated:
        'Their number, size and order are not stated. They are drawn as '
        'stalls along both sides of every storey, twelve cubits wide and '
        'sixteen deep, with a walk down the middle.',
  ),
  WalkPart(
    id: 'door',
    name: 'The door in the side',
    hebrew: 'פֶּתַח הַתֵּבָה',
    transliteration: 'petaḥ hattevah',
    text:
        '"And the door of the ark shalt thou set in the side thereof" '
        '(Genesis 6:16). They went in, "and Yahweh shut him in" (7:16). "Go '
        'forth of the ark, thou, and thy wife, and thy sons, and thy sons\' '
        'wives with thee" (8:16).',
    passages: [
      ScripturePassage(_gen, 6, 16),
      ScripturePassage(_gen, 7, 16),
      ScripturePassage(_gen, 8, 16, 19),
    ],
    seeAlso: [ScripturePassage(ScripturePassage.luke, 17, 26, 27)],
    notStated:
        'Its size, its storey and which side are not stated. It is drawn '
        'twelve cubits wide and nine high in the lowest storey, midway along '
        'the eastern side, standing open as when they went forth.',
  ),
  WalkPart(
    id: 'window',
    name: 'The light, finished to a cubit above',
    hebrew: 'צֹהַר',
    transliteration: 'tsohar',
    text:
        '"A light shalt thou make to the ark, and in a cubit shalt thou '
        'finish it above" (Genesis 6:16). After forty days "Noah opened the '
        'window of the ark which he had made", and sent forth a raven, and '
        'then the dove (8:6–9).',
    passages: [ScripturePassage(_gen, 6, 16), ScripturePassage(_gen, 8, 6, 9)],
    notStated:
        'What the tsohar was is not stated plainly. It is drawn as an '
        'opening a cubit high running round the top of the walls under the '
        'covering, with posts carrying the covering: one reading of "in a '
        'cubit shalt thou finish it above". Whether the window (ḥallon) of '
        '8:6 is the same or another is not stated.',
  ),
  WalkPart(
    id: 'covering',
    name: 'The covering',
    hebrew: 'מִכְסֵה הַתֵּבָה',
    transliteration: 'mikhseh hattevah',
    text:
        '"Noah removed the covering of the ark, and looked, and, behold, the '
        'face of the ground was dry" (Genesis 8:13).',
    passages: [ScripturePassage(_gen, 8, 13)],
    seeAlso: [ScripturePassage(ScripturePassage.exodus, 26, 14)],
    notStated:
        'Its make and shape are not stated. Mikhseh is the word for the '
        'covering of rams\' skins over the tabernacle (Exodus 26:14), so it '
        'is drawn as skins over a low ridge, two cubits high. Lift it away '
        'in the layers menu to look in from above, as Noah looked out.',
  ),
  WalkPart(
    id: 'restingPlace',
    name: 'Where the ark rested',
    hebrew: 'וַתָּנַח הַתֵּבָה',
    transliteration: 'wattanaḥ hattevah',
    text:
        '"And the ark rested in the seventh month, on the seventeenth day of '
        'the month, upon the mountains of Ararat" (Genesis 8:4). "In the '
        'tenth month, on the first day of the month, were the tops of the '
        'mountains seen" (8:5). "In the second month, on the seven and '
        'twentieth day of the month, was the earth dried" (8:14).',
    passages: [ScripturePassage(_gen, 8, 4, 5), ScripturePassage(_gen, 8, 14)],
    notStated:
        'Where on the mountains is not stated. Haqor places it at the '
        'ark-shaped mark at Tirinkatar (Kizil Ziyaret, "the place of '
        'pilgrimage"), a hill and meadow about 2,850 m up on the south slope '
        'of Aragats, after Kevin McFarland. Which way the ark lay is not '
        'stated: it is turned to lie along the ground there that is most '
        'nearly level, almost north and south, and the ground under it is '
        'held level.',
    sources: [
      'Kevin McFarland, "Eden and the Ark" (intofarlands.com, 2026)',
      'Position 40°24′52.45″N 44°09′08.24″E, as Haqor identifies the mark',
    ],
  ),
  WalkPart(
    id: 'mountains',
    name: 'The mountains of Ararat',
    hebrew: 'הָרֵי אֲרָרָט',
    transliteration: 'hare ʾararat',
    text:
        '"Upon the mountains of Ararat" (Genesis 8:4): the land of Ararat, '
        'to which Sennacherib\'s sons escaped (2 Kings 19:37), and whose '
        'kingdom Jeremiah called against Babylon (Jeremiah 51:27).',
    passages: [
      ScripturePassage(_gen, 8, 4, 5),
      ScripturePassage(ScripturePassage.kings2, 19, 37),
      ScripturePassage(ScripturePassage.jeremiah, 51, 27),
    ],
    notStated:
        'The text names a land of mountains (Urartu), not one peak. Haqor '
        'places the resting place on Aragats; Masis, the peak now called '
        'Mount Ararat, stands some 80 km to the south, across the plain of '
        'the Araxes. The ground is drawn from satellite heights, smoothed '
        'and lowered for the curve of the earth.',
    sources: ['SRTM heights, through the Terrain Tiles (public domain)'],
  ),
  WalkPart(
    id: 'altar',
    name: 'Noah\'s altar',
    hebrew: 'מִזְבֵּחַ',
    transliteration: 'mizbeaḥ',
    text:
        '"And Noah builded an altar unto Yahweh; and took of every clean '
        'beast, and of every clean fowl, and offered burnt offerings on the '
        'altar. And Yahweh smelled a sweet savour" (Genesis 8:20–21). "While '
        'the earth remaineth, seedtime and harvest, and cold and heat, and '
        'summer and winter, and day and night shall not cease" (8:22).',
    passages: [ScripturePassage(_gen, 8, 20, 22)],
    seeAlso: [ScripturePassage(_gen, 9, 12, 17)],
    notStated:
        'Where, and of what, is not stated. It is drawn as a heap of '
        'unhewn stones with its fire, on the hill of Kizil Ziyaret beside '
        'the resting place, which Haqor takes as a candidate for its long '
        'tradition of worship.',
  ),
  WalkPart(
    id: 'vineyard',
    name: 'Noah\'s vineyard',
    hebrew: 'כָּרֶם',
    transliteration: 'kerem',
    text:
        '"And Noah began to be an husbandman, and he planted a vineyard" '
        '(Genesis 9:20).',
    passages: [ScripturePassage(_gen, 9, 20, 21)],
    notStated:
        'Where is not stated. Haqor follows McFarland\'s candidate, Agarak '
        '("landed property"), the first level plateau below the resting '
        'place, an ancient site of the early third millennium BC, some 17 km '
        'to the south-east. The rows and winepress layout are illustrative. '
        'The excavated wineries are much later than the early settlement.',
    sources: [
      'Ruzan Palanjyan, Classical Period Rock-Cut Wineries of Agarak (2022)',
      'Kevin McFarland, "Eden and the Ark" (intofarlands.com, 2026)',
    ],
  ),
  WalkPart(
    id: 'eightMounds',
    name: 'Eight princely mounds at Nerkin Naver',
    hebrew: 'קֶבֶר',
    transliteration: 'qever',
    text:
        'Genesis 8:18 describes Noah leaving the ark with his family. '
        'Genesis 9:29 records his death without naming a burial place.',
    passages: [
      ScripturePassage(_gen, 8, 18, 18),
      ScripturePassage(_gen, 9, 29, 29),
    ],
    notStated:
        'An early report counted eight excavated princely mounds at '
        'Nerkin Naver. McFarland compares that count with the eight people '
        'on the ark. Later surveys show more mounds. The eight shown here '
        'illustrate the proposal. Their identities and layout are unverified, '
        'and no burial has been identified as Noah’s.',
    sources: [
      'PAN.am, Armenia, cradle of Indo-European civilization (2010)',
      'Kevin McFarland, The Land Noah Lived',
      'ISPRS Archives XLVIII-2/W5 (2024), p. 124, fig. 2',
    ],
  ),
  WalkPart(
    id: 'tomb',
    name: 'The Naver mounds',
    hebrew: 'קֶבֶר',
    transliteration: 'qever',
    text:
        '"And Noah lived after the flood three hundred and fifty years. And '
        'all the days of Noah were nine hundred and fifty years: and he died" '
        '(Genesis 9:28–29).',
    passages: [ScripturePassage(_gen, 9, 28, 29)],
    notStated:
        'No burial place is given. McFarland names as a candidate the Nerkin '
        'and Verin Naver cemeteries. Over 500 mounds have been recorded '
        'across both sites. Here about 500 are distributed by site area. '
        'The centres are approximate and individual locations and sizes '
        'are illustrative.',
    sources: [
      'Kevin McFarland, "Eden and the Ark" (2026)',
      'Symbols of Power, Verin Naver (2021), fig. 3',
      'Ashtarak–Talin road EIA (2011), map 1, and OpenStreetMap contributors',
    ],
  ),
];

/// The ark on the mountains of Ararat.
final arkModel = ArkModel._();

class ArkModel extends WalkModel {
  ArkModel._();

  late final land = AragatsLand(
    centre: 'ark',
    snow: true,
    pads: const [
      LevelPad(
        x: 0,
        z: 0,
        halfLength: arkLength / 2 + 200,
        halfBreadth: arkBreadth / 2 + 200,
        turn: arkTurn,
      ),
    ],
  );

  @override
  String get id => 'ark';
  @override
  String get title => 'The ark on the mountains of Ararat';
  @override
  String get indexTitle => 'Noah\'s ark';
  @override
  String get summary =>
      'The ark of Genesis 6, 300 cubits long, resting on the south slope of '
      'Mount Aragats, with Noah\'s altar and Masis on the skyline.';
  @override
  List<WalkPart> get parts => arkParts;
  @override
  List<WalkLayer> get layers => ArkLayer.values;
  @override
  double get extent => 52000;
  @override
  double get ceiling => 7500;
  @override
  double floorAt(double x, double z) {
    final ground = land.surface(x, z);
    // Within the ark the eye stands on the storey below it.
    final l = arkLocal(V3(x, 0, z));
    if (l.x.abs() < arkLength / 2 && l.z.abs() < arkBreadth / 2) {
      return math.max(ground, storeyFloors.first);
    }
    return ground;
  }

  @override
  late final List<WalkStation> stations = _stations();

  List<WalkStation> _stations() {
    final altar = land.place('altar');
    final summit = land.place('summit');
    final masis = land.place('masis');
    final vineyard = land.place('vineyard');

    return [
      WalkStation(
        title: 'Upon the mountains of Ararat',
        parts: ['restingPlace', 'mountains', 'ark'],
        eye: land.over(-355, 310, 128),
        target: const V3(0, 8, 0),
        intro:
            '"And the ark rested in the seventh month, on the seventeenth day '
            'of the month, upon the mountains of Ararat" (Genesis 8:4). The '
            'south slope of Aragats is one proposed location. Genesis names '
            'the mountain region without identifying a peak.',
      ),
      WalkStation(
        title: 'The ark',
        parts: ['ark'],
        eye: arkPoint(250, 48, -170),
        target: arkPoint(0, 13, 0),
        intro:
            '"The length of the ark shall be three hundred cubits, the breadth '
            'of it fifty cubits, and the height of it thirty cubits" (Genesis '
            '6:15).',
      ),
      WalkStation(
        title: 'The door in the side',
        parts: ['door'],
        eye: arkPoint(-8, eyeHeight + .3, -48),
        target: arkPoint(0, 5, -25),
        intro:
            '"And the door of the ark shalt thou set in the side thereof" '
            '(Genesis 6:16). "And Yahweh shut him in" (7:16).',
      ),
      WalkStation(
        title: 'The lowest storey',
        parts: ['storeys', 'rooms'],
        eye: arkPoint(-4, storeyFloors[0] + eyeHeight, 0),
        target: arkPoint(16, 6, 0),
        intro:
            '"With lower, second, and third stories shalt thou make it" '
            '(Genesis 6:16). "Rooms shalt thou make in the ark" (6:14).',
      ),
      WalkStation(
        title: 'The second storey',
        parts: ['storeys', 'rooms'],
        eye: arkPoint(-120, storeyFloors[1] + eyeHeight, 0),
        target: arkPoint(140, storeyFloors[1] + 3, 0),
        intro:
            '"Of fowls after their kind, and of cattle after their kind … two '
            'of every sort shall come unto thee, to keep them alive" (Genesis '
            '6:20).',
      ),
      WalkStation(
        title: 'The third storey',
        parts: ['storeys', 'window'],
        eye: arkPoint(120, storeyFloors[2] + eyeHeight, 6),
        target: arkPoint(-140, storeyFloors[2] + 6, -4),
        intro:
            '"A light shalt thou make to the ark, and in a cubit shalt thou '
            'finish it above" (Genesis 6:16): the light along the top of the '
            'walls.',
      ),
      WalkStation(
        title: 'The window',
        parts: ['window'],
        eye: arkPoint(-190, 26, -60),
        target: arkPoint(-60, 29.5, -25),
        intro:
            '"Noah opened the window of the ark which he had made: and he sent '
            'forth a raven" (Genesis 8:6–7).',
      ),
      WalkStation(
        title: 'The covering removed',
        parts: ['covering', 'mountains'],
        hidden: {ArkLayer.covering},
        eye: arkPoint(-60, 38, 0),
        target: masis,
        intro:
            '"Noah removed the covering of the ark, and looked, and, behold, '
            'the face of the ground was dry" (Genesis 8:13). South over the '
            'plain of the Araxes to Masis.',
      ),
      WalkStation(
        title: 'Noah\'s altar',
        parts: ['altar'],
        eye: altar + const V3(30, 9, 28),
        target: altar + const V3(0, 2, 0),
        intro:
            '"And Noah builded an altar unto Yahweh … and offered burnt '
            'offerings on the altar" (Genesis 8:20).',
      ),
      WalkStation(
        title: 'Toward the summit',
        parts: ['mountains'],
        eye: land.over(600, 900, 140),
        target: summit,
        intro:
            '"In the tenth month, on the first day of the month, were the tops '
            'of the mountains seen" (Genesis 8:5). North to the summit of '
            'Aragats, where Haqor places Eden.',
      ),
      WalkStation(
        title: 'Noah\'s vineyard',
        parts: ['vineyard'],
        eye: vineyard + const V3(-260, 110, 240),
        target: vineyard,
        intro:
            '"And Noah began to be an husbandman, and he planted a vineyard" '
            '(Genesis 9:20). Agarak, the first plateau below the mountain.',
      ),
      WalkStation(
        title: 'The rock-cut winepress at Agarak',
        parts: ['vineyard'],
        eye: _press + const V3(6, 10, 9),
        target: _press + const V3(0, 2, 0),
        intro:
            'Agarak has rock-cut wineries from the second half of the '
            'first millennium BC. This example shows a shallow pressing floor '
            'and a drain leading to a collecting basin. Its shape is illustrative.',
      ),
      WalkStation(
        title: 'Eight princely mounds at Nerkin Naver',
        parts: ['eightMounds'],
        eye: _cemeteries.first.at + const V3(0, 340, 190),
        target: _cemeteries.first.at,
        intro:
            'An early report describes eight excavated princely mounds. '
            'McFarland compares this with the eight aboard the ark. The layout '
            'is illustrative. No tomb has been identified as Noah’s.',
      ),
      for (final site in _cemeteries)
        WalkStation(
          title: 'The Naver mounds at ${site.name}',
          parts: ['tomb', if (site == _cemeteries.first) 'eightMounds'],
          eye: site.at + V3(0, site.radius * .95, site.radius * 1.15),
          target: site.at,
          intro:
              'Genesis 9:29 gives no burial location. ${site.name} and its '
              'neighbour together contain over 500 recorded mounds. The model '
              'approximates their distribution.',
        ),
    ];
  }

  @override
  Mesh buildMesh() {
    final b = MeshBuilder();
    final resting = partIndex('restingPlace');
    final mountains = partIndex('mountains');
    final pad = land.pads.first;
    land.build(
      b,
      layer: ArkLayer.ground.index,
      farPart: mountains,
      partAt: (c, m) => pad.hold(c.x, c.z) > .3 ? resting : mountains,
    );

    b.scoped(() {
      b.yaw = arkTurn;
      _hull(b);
      _interior(b);
      _covering(b);
    });

    b.scoped(() {
      b
        ..layer = ArkLayer.altar.index
        ..part = partIndex('altar');
      _altar(b, land.place('altar'));
    });

    b.scoped(() {
      b
        ..overlay = true
        ..layer = ArkLayer.places.index
        ..part = partIndex('vineyard');
      _vineyard(b, land.place('vineyard'));
      b.scoped(() {
        b
          ..overlay = false
          ..origin = _press;
        _winepress(b);
      });
      b.part = partIndex('tomb');
      _mounds(b);
    });
    return b.build();
  }

  static const _pitch = 0xFF4E4036, _wood = 0xFF9A7652;

  /// The outer walls, black with pitch: the door in the eastern side
  /// (across −), the light round the top under the covering.
  void _hull(MeshBuilder b) {
    const hx = arkLength / 2, hz = arkBreadth / 2, t = arkPlank;
    b.scoped(() {
      b
        ..layer = ArkLayer.ark.index
        ..part = partIndex('ark')
        ..tex = Tex.wood
        ..color = _pitch;
      void dark(V3 corner, V3 du, V3 dv, V3 n) {
        b.scoped(() {
          b
            ..tex = Tex.solid
            ..color = 0xFF14100D;
          b.quad(corner + dv, corner + du + dv, corner + du, corner, normal: n);
        });
      }

      // The door: a real opening, dark within when seen from outside.
      final door = (const V3(-6, 0, -hz), const V3(6, 9, -hz));
      b
        ..rect(
          const V3(0, 0, -1),
          const V3(-hx, 0, -hz),
          const V3(hx, arkWall, -hz),
          cell: 6,
          holes: [door],
          depth: t,
          back: (c, du, dv) => b.scoped(() {
            b.part = partIndex('door');
            dark(c, du, dv, const V3(0, 0, -1));
          }),
        )
        ..rect(
          const V3(0, 0, 1),
          const V3(-hx, 0, hz),
          const V3(hx, arkWall, hz),
          cell: 6,
        )
        ..rect(
          const V3(1, 0, 0),
          const V3(hx, 0, -hz),
          const V3(hx, arkWall, hz),
          cell: 6,
        )
        ..rect(
          const V3(-1, 0, 0),
          const V3(-hx, 0, -hz),
          const V3(-hx, arkWall, hz),
          cell: 6,
        );
      // The lining of the door is the door's.
      // The walls' tops.
      b
        ..tex = Tex.solid
        ..color = 0xFF2A231E;
      for (final s in [-1.0, 1.0]) {
        b
          ..quad(
            V3(-hx, arkWall, s * hz),
            V3(hx, arkWall, s * hz),
            V3(hx, arkWall, s * (hz - t)),
            V3(-hx, arkWall, s * (hz - t)),
            normal: V3.up,
          )
          ..quad(
            V3(s * hx, arkWall, -hz),
            V3(s * hx, arkWall, hz),
            V3(s * (hx - t), arkWall, hz),
            V3(s * (hx - t), arkWall, -hz),
            normal: V3.up,
          );
      }

      // The light: dark behind it from outside; posts carry the covering.
      b.part = partIndex('window');
      const band = (arkWall, arkHeight);
      dark(
        const V3(-hx + t, arkWall, -hz + t),
        const V3(arkLength - 2 * t, 0, 0),
        const V3(0, 1, 0),
        const V3(0, 0, -1),
      );
      dark(
        const V3(hx - t, arkWall, hz - t),
        const V3(-(arkLength - 2 * t), 0, 0),
        const V3(0, 1, 0),
        const V3(0, 0, 1),
      );
      dark(
        const V3(hx - t, arkWall, -hz + t),
        const V3(0, 0, arkBreadth - 2 * t),
        const V3(0, 1, 0),
        const V3(1, 0, 0),
      );
      dark(
        const V3(-hx + t, arkWall, hz - t),
        const V3(0, 0, -(arkBreadth - 2 * t)),
        const V3(0, 1, 0),
        const V3(-1, 0, 0),
      );
      b
        ..tex = Tex.wood
        ..color = _pitch;
      for (var x = -hx; x <= hx + 1e-6; x += 10) {
        final px = x.clamp(-hx + .3, hx - .3);
        for (final s in [-1.0, 1.0]) {
          final pz = s * (hz - .3);
          b.box(
            V3(px - .3, band.$1, pz - .3),
            V3(px + .3, band.$2, pz + .3),
            cell: 4,
            open: const {'top', 'bottom'},
          );
        }
      }
      for (var z = -hz + 10; z < hz - 1; z += 10) {
        for (final s in [-1.0, 1.0]) {
          b.box(
            V3(s * (hx - .3) - .3, band.$1, z - .3),
            V3(s * (hx - .3) + .3, band.$2, z + .3),
            cell: 4,
            open: const {'top', 'bottom'},
          );
        }
      }
    });
  }

  // Two straight flights with a level landing between them.
  static const _starts = [6.0, 34.0];
  static const _steps = 20;
  static const _width = 2.5; // Either side of the centre line.

  (V3, V3) _opening(int flight, double y) {
    final end = _starts[flight] + _steps;
    return (V3(end - 12, y, -_width), V3(end, y, _width));
  }

  void _stairs(MeshBuilder b, int flight) {
    final x = _starts[flight], floor = storeyFloors[flight];
    final rise = (storeyFloors[flight + 1] - floor) / _steps;
    b.scoped(() {
      for (var i = 0; i < _steps; i++) {
        b
          ..color = i.isEven ? 0xFFB68A59 : 0xFFA77A50
          ..box(
            V3(x + i, floor, -_width),
            V3(x + i + 1, floor + (i + 1) * rise, _width),
            cell: 5,
          );
      }
      b.color = _wood;
      for (final z in [-_width, _width]) {
        V3 rail(int i) => V3(x + i, floor + i * rise + 2.1, z);
        for (var i = 0; i <= _steps; i += 4) {
          b.cylinder(rail(i) - const V3(0, 2.1, 0), rail(i), .12, segments: 6);
        }
        b.cylinder(rail(0), rail(_steps), .13, segments: 6);
      }
    });
  }

  void _lamps(MeshBuilder b, double floor) {
    b.scoped(() {
      for (var x = -138.0; x < 150; x += 24) {
        final base = V3(x, floor, 6.5);
        final rim = base + const V3(0, 4, 0);
        b
          ..tex = Tex.wood
          ..color = _wood
          ..cylinder(base, rim, .18, segments: 6)
          ..tex = Tex.solid
          ..color = 0xFFB36239
          ..cylinder(rim - const V3(0, .3, 0), rim, .22, r2: .52, segments: 8);
        flameTongue(
          b,
          rim,
          height: .85,
          width: .34,
          sway: .06,
          phase: x,
          detail: 3,
        );
      }
    });
  }

  /// Within: each storey's floor, its walls' inner faces and ceiling, and
  /// its rooms, in the storey's own layer.
  void _interior(MeshBuilder b) {
    const hx = arkLength / 2 - arkPlank, hz = arkBreadth / 2 - arkPlank;
    for (var k = 1; k <= 3; k++) {
      final floor = storeyFloors[k - 1];
      final top = k < 3 ? storeyFloors[k] - .8 : arkWall;
      b.scoped(() {
        b
          ..layer = ArkLayer.storey(k).index
          ..part = partIndex('storeys')
          ..indoor = true
          ..tex = Tex.wood
          ..color = 0xFF94724F;
        // The floor.
        b.rect(
          V3.up,
          V3(-hx, floor, -hz),
          V3(hx, floor, hz),
          cell: 10,
          holes: [if (k > 1) _opening(k - 2, floor)],
          depth: .8,
          through: true,
        );
        _lamps(b, floor);
        // The ceiling: the underside of the storey above.
        if (k < 3) {
          _stairs(b, k - 1);
          b
            ..color = 0xFF765A42
            ..rect(
              const V3(0, -1, 0),
              V3(-hx, top, -hz),
              V3(hx, top, hz),
              holes: [_opening(k - 1, top)],
              depth: 0,
              cell: 10,
            );
        }
        // The walls' inner faces, dark with pitch.
        b.color = 0xFF5E4C3E;
        b
          ..rect(
            const V3(0, 0, 1),
            V3(-hx, floor, -hz),
            V3(hx, top, -hz),
            cell: 6,
            holes: k == 1
                ? [(V3(-6, floor, -hz), const V3(6, 9, -hz))]
                : const [],
            depth: 0,
          )
          ..rect(
            const V3(0, 0, -1),
            V3(-hx, floor, hz),
            V3(hx, top, hz),
            cell: 6,
          )
          ..rect(
            const V3(-1, 0, 0),
            V3(hx, floor, -hz),
            V3(hx, top, hz),
            cell: 6,
          )
          ..rect(
            const V3(1, 0, 0),
            V3(-hx, floor, -hz),
            V3(-hx, top, hz),
            cell: 6,
          );
        // The rooms: stalls along both sides, a walk down the middle.
        b
          ..part = partIndex('rooms')
          ..doubleSided = true
          ..color = _wood;
        const deep = 16.0, wide = 12.0;
        final high = math.min(7.0, top - floor - .5);
        final rooms = ((2 * hx) / wide).floor();
        final x0 = -rooms * wide / 2;
        for (final s in [-1.0, 1.0]) {
          final front = s * (hz - deep);
          for (var i = 0; i <= rooms; i++) {
            final x = x0 + i * wide;
            // Leave the doorway clear in the lowest storey.
            if (k == 1 && s < 0 && x.abs() < 7) continue;
            b.quad(
              V3(x, floor + high, s * hz),
              V3(x, floor + high, front),
              V3(x, floor, front),
              V3(x, floor, s * hz),
            );
          }
          for (var i = 0; i < rooms; i++) {
            final xa = x0 + i * wide, xb = xa + wide;
            if (k == 1 && s < 0 && xb > -7 && xa < 7) continue;
            // A rail across the front, open in its middle.
            for (final (a, c) in [(xa, xa + 4.0), (xb - 4.0, xb)]) {
              b.quad(
                V3(a, floor + 3, front),
                V3(c, floor + 3, front),
                V3(c, floor, front),
                V3(a, floor, front),
              );
            }
          }
        }
      });
    }
  }

  /// The covering: skins over a low ridge along the ark, and its underside
  /// over the third storey.
  void _covering(MeshBuilder b) {
    const hx = arkLength / 2 + 1, hz = arkBreadth / 2 + 1, ridge = 2.0;
    b.scoped(() {
      b
        ..layer = ArkLayer.covering.index
        ..part = partIndex('covering')
        ..tex = Tex.ramSkin
        ..color = 0xFF9A5A3E;
      for (final s in [-1.0, 1.0]) {
        final eave = V3(0, arkHeight, s * hz);
        const top = V3(0, arkHeight + ridge, 0);
        final n = V3(0, hz, s * ridge).unit;
        // Cut along its length, so it sorts with what is near it.
        for (var x = -hx; x < hx - 1e-6; x += 10) {
          final x1 = math.min(x + 10, hx);
          final a = V3(x, eave.y, eave.z), d = V3(x1, eave.y, eave.z);
          final bb = V3(x, top.y, 0), c = V3(x1, top.y, 0);
          if (s < 0) {
            b.quad(a, d, c, bb, normal: n);
          } else {
            b.quad(d, a, bb, c, normal: n);
          }
        }
      }
      for (final s in [-1.0, 1.0]) {
        b.tri(
          V3(s * hx, arkHeight, -hz),
          V3(s * hx, arkHeight, hz),
          V3(s * hx, arkHeight + ridge, 0),
          normal: V3(s, 0, 0),
        );
      }
      // The eaves' edges, seen from below.
      b
        ..tex = Tex.solid
        ..color = 0xFF6E3F2B
        ..quad(
          const V3(-hx, arkHeight, -hz),
          const V3(hx, arkHeight, -hz),
          const V3(hx, arkHeight, -hz + 1.6),
          const V3(-hx, arkHeight, -hz + 1.6),
          normal: const V3(0, -1, 0),
        )
        ..quad(
          const V3(hx, arkHeight, hz),
          const V3(-hx, arkHeight, hz),
          const V3(-hx, arkHeight, hz - 1.6),
          const V3(hx, arkHeight, hz - 1.6),
          normal: const V3(0, -1, 0),
        );
    });
    b.scoped(() {
      b
        ..layer = ArkLayer.coveringInside.index
        ..part = partIndex('covering')
        ..indoor = true
        ..tex = Tex.ramSkin
        ..color = 0xFF6B3E2B;
      const ix = arkLength / 2 - arkPlank, iz = arkBreadth / 2 - arkPlank;
      for (final s in [-1.0, 1.0]) {
        final n = V3(0, -iz, -s * ridge).unit;
        for (var x = -ix; x < ix - 1e-6; x += 10) {
          final x1 = math.min(x + 10, ix);
          final y0 = arkHeight - .05, y1 = arkHeight + ridge * (1 - iz / hz);
          final a = V3(x, y0, s * iz), d = V3(x1, y0, s * iz);
          final bb = V3(x, y1 + ridge * iz / hz - .05, 0);
          final c = V3(x1, bb.y, 0);
          if (s < 0) {
            b.quad(a, bb, c, d, normal: n);
          } else {
            b.quad(d, c, bb, a, normal: n);
          }
        }
      }
    });
  }

  void _altar(MeshBuilder b, V3 at) {
    final rnd = math.Random(8);
    b
      ..tex = Tex.rock
      ..color = 0xFF8D8478;
    // Unhewn stones heaped, about six cubits across and three high.
    for (var k = 0; k < 22; k++) {
      final a = rnd.nextDouble() * math.pi * 2;
      final ring = k < 12 ? 2.2 : (k < 19 ? 1.2 : 0);
      final y = k < 12 ? .6 : (k < 19 ? 1.6 : 2.4);
      final r = .7 + rnd.nextDouble() * .4;
      final p = at + V3(math.cos(a) * ring, 0, math.sin(a) * ring);
      b.sphere(
        V3(p.x, land.surface(p.x, p.z) + y, p.z),
        r,
        segments: 6,
        squash: .75,
      );
    }
    // The fire of the burnt offering.
    b.scoped(() {
      b
        ..emissive = true
        ..tex = Tex.solid;
      final top = at + V3(0, 3.1, 0);
      for (var k = 0; k < 5; k++) {
        final a = k / 5 * math.pi * 2;
        final p = top + V3(math.cos(a) * .6, 0, math.sin(a) * .6);
        b
          ..color = k.isEven ? 0xFFFF9A2E : 0xFFFFD25A
          ..cylinder(
            p,
            p + V3(0, 2.2 + (k % 3) * .5, 0),
            .55,
            r2: 0,
            segments: 5,
            caps: false,
          );
      }
    });
  }

  /// Rows of vines on the plateau, east and west, following the ground.
  void _vineyard(MeshBuilder b, V3 at) {
    b
      ..tex = Tex.solid
      ..color = 0xFF5E7E35;
    for (var row = -20; row <= 20; row++) {
      final z = at.z + row * 6.0;
      for (var x = at.x - 120; x < at.x + 120; x += 20) {
        if ((z - _press.z).abs() < 12 && (x + 10 - _press.x).abs() < 20) {
          continue;
        }
        final a = land.over(x, z), c = land.over(x + 20, z);
        const h = 2.4, w = .7;
        b
          ..quad(
            a + const V3(0, 0, -w),
            c + const V3(0, 0, -w),
            c + const V3(0, h, 0),
            a + const V3(0, h, 0),
            normal: const V3(0, .5, -1),
          )
          ..quad(
            c + const V3(0, 0, w),
            a + const V3(0, 0, w),
            a + const V3(0, h, 0),
            c + const V3(0, h, 0),
            normal: const V3(0, .5, 1),
          );
      }
    }
  }

  // Site reference points projected with tool/build_aragats_land.dart.
  // Agarak reserve (40.29529 N, 44.27787 E), not a surveyed press.
  late final _press = land.over(382 - land.cx, 30794 - land.cz);

  void _winepress(MeshBuilder b) {
    // The carved surface is continuous across the floor, spout and vat.
    const xs = [-5.0, -4.0, .6, 2.0, 4.0, 5.0];
    const zs = [-4.0, -2.5, -1.2, -.25, .25, 1.2, 2.5, 4.0];
    double height(int i, int j) {
      if (i == 1 && j >= 1 && j <= 5) return 1.95;
      if (i == 2 && j == 3) return 1.85;
      if (i == 3 && j >= 2 && j <= 4) return 1.15;
      return 2.3;
    }

    b
      ..tex = Tex.rock
      ..doubleSided = true;
    for (var i = 0; i < xs.length - 1; i++) {
      for (var j = 0; j < zs.length - 1; j++) {
        final y = height(i, j);
        final a = V3(xs[i], y, zs[j]), c = V3(xs[i + 1], y, zs[j + 1]);
        b
          ..color = y == 2.3 ? 0xFFB48369 : 0xFF905E49
          ..rect(V3.up, a, c);
        void edge(V3 p, V3 q, double h) {
          if (h == y) return;
          final d = V3(0, h - y, 0);
          b.quad(p, q, q + d, p + d);
        }

        final right = V3(c.x, y, a.z), far = V3(a.x, y, c.z);
        if (i == 0) edge(a, far, -1);
        if (j == 0) edge(a, right, -1);
        edge(right, c, i == xs.length - 2 ? -1 : height(i + 1, j));
        edge(far, c, j == zs.length - 2 ? -1 : height(i, j + 1));
      }
    }
    // Weathered edges of the outcrop.
    for (var i = 0; i < 16; i++) {
      final a = i * math.pi / 8;
      b.sphere(
        V3(5 * math.cos(a), 0, 4 * math.sin(a)),
        2.3 + .4 * math.sin(i * 3),
        segments: 7,
        squash: .67,
      );
    }
  }

  // Equivalent circular areas of 40 and 100 ha. Split the illustrative
  // sample by area, since the published total covers both cemeteries.
  late final _cemeteries = [
    // Road EIA map 1, 40°17′40.8″ N, 44°18′32″ E.
    (
      name: 'Nerkin Naver',
      at: land.over(5388 - land.cx, 30926 - land.cz),
      radius: 680.0,
      count: 143,
    ),
    // OpenStreetMap, 40.31110 N, 44.31671 E.
    (
      name: 'Verin Naver',
      at: land.over(6650 - land.cx, 27464 - land.cz),
      radius: 1075.0,
      count: 357,
    ),
  ];

  // Illustrative group only. No assignment to numbered excavations.
  static const _eight = <(double, double, double)>[
    (-82, -115, 38),
    (34, -99, 45),
    (-52, -30, 42),
    (86, -18, 34),
    (-112, 43, 35),
    (8, 48, 44),
    (-53, 123, 36),
    (87, 103, 40),
  ];

  void _mounds(MeshBuilder b) {
    final rnd = math.Random(29);
    b.tex = Tex.solid;
    for (final site in _cemeteries) {
      final placed = <(double, double, double)>[];
      for (
        var attempt = 0;
        placed.length < site.count && attempt < site.count * 20;
        attempt++
      ) {
        if (site == _cemeteries.first && placed.length < _eight.length) {
          final (dx, dz, r) = _eight[placed.length];
          placed.add((site.at.x + dx, site.at.z + dz, r));
          continue;
        }
        final r = placed.isEmpty ? 47.6 : 10 + 20 * rnd.nextDouble();
        final angle = rnd.nextDouble() * 2 * math.pi;
        final d = placed.isEmpty
            ? 0.0
            : math.sqrt(rnd.nextDouble()) * (site.radius - r);
        final x = site.at.x + d * math.cos(angle),
            z = site.at.z + d * math.sin(angle);
        if (site == _cemeteries.first && d < 215 + r) continue;
        if (placed.any(
          (p) =>
              (x - p.$1) * (x - p.$1) + (z - p.$2) * (z - p.$2) <
              (r + p.$3) * (r + p.$3),
        )) {
          continue;
        }
        placed.add((x, z, r));
      }
      for (final (i, (x, z, r)) in placed.indexed) {
        final princely = site == _cemeteries.first && i < _eight.length;
        b.part = partIndex(princely ? 'eightMounds' : 'tomb');
        b.color = princely
            ? 0xFF593526
            : rnd.nextBool()
            ? 0xFF8E8F5E
            : 0xFF999264;
        // Follow the slope with a low stone and earth cap.
        final peak = land.over(x, z, r * .08);
        V3 rim(int i) => land.over(
          x + r * math.cos(i * math.pi / 4),
          z + r * math.sin(i * math.pi / 4),
          -.1,
        );
        for (var i = 0; i < 8; i++) {
          b.tri(peak, rim(i + 1), rim(i));
        }
      }
    }
  }

  @override
  RenderOptions view(
    V3 eye,
    int hidden, {
    int? highlightPart,
    bool night = false,
  }) {
    var mask =
        hidden |
        ArkLayer.storey1.bit |
        ArkLayer.storey2.bit |
        ArkLayer.storey3.bit |
        ArkLayer.coveringInside.bit;
    final storey = storeyAt(eye);
    final covered = hidden & ArkLayer.covering.bit == 0;
    if (storey > 0) {
      // Keep adjacent decks visible through the stairwells.
      for (var k = 1; k <= 3; k++) {
        mask &= ~ArkLayer.storey(k).bit;
      }
      if (covered) mask &= ~ArkLayer.coveringInside.bit;
    } else if (!covered && arkLocal(eye).y > arkWall) {
      // The covering lifted: the third storey seen from above.
      mask &= ~ArkLayer.storey3.bit;
    }
    // The hull is part of the view from within: keep it unless the reader
    // lifted it.
    return RenderOptions(
      hiddenLayers: mask,
      highlightPart: highlightPart,
      dark: night,
      fogStart: 600,
      fogRange: 90000,
      fogMost: .5,
      // The land hides the ark and the altar from beyond a ridge.
      landHides: hidden & ArkLayer.ground.bit == 0,
    );
  }

  @override
  String get about =>
      'The ark of Genesis 6–8 resting on the mountains of Ararat, at the '
      'place Haqor gives it on the south slope of Mount Aragats in Armenia: '
      'the ark-shaped mark at Tirinkatar (Kizil Ziyaret), after Kevin '
      'McFarland ("Eden and the Ark", 2026).\n\n'
      'The ark follows the text: 300 cubits long, 50 broad and 30 high '
      '(6:15), three storeys (6:16), rooms (6:14), a door in the side '
      '(6:16), a light finished to a cubit above (6:16), pitch within and '
      'without (6:14), and a covering that Noah removed (8:13). Where the '
      'text is silent the model chooses, and each part says so:\n'
      '• The ark is a box, as the word tevah, a chest, suggests.\n'
      '• The storeys are ten cubits each; the rooms are stalls along both '
      'sides with a walk between.\n'
      '• The stairs and lamps along the central aisle are conjectural.\n'
      '• The light is an opening a cubit high round the top of the walls, '
      'under a covering of skins.\n'
      '• The door is in the eastern side, in the lowest storey.\n'
      '• The ark lies along the most nearly level ground at the mark, almost '
      'north and south.\n\n'
      'The ground is drawn from SRTM satellite heights (public domain), a '
      'point every 105 m over the mountain and every 1.7 km beyond, out to '
      'Masis on the southern skyline, lowered for the curve of the earth. '
      'Royal cubits of about 52.5 cm give the scale.\n\n'
      'Tap a part to see what the text says and what it leaves open.';
}
