// What every 3D walkthrough shares: the parts a model names, with their
// verses and what the sources leave open; the stations of its guided way;
// the layers the reader can lift away; and the model itself, which builds
// its mesh and decides what the eye can see from where it stands.

import 'dart:typed_data';

import 'scene.dart';

/// A royal cubit in metres: the measure chosen for drawing, for scale only.
const cubitMetres = .525;

/// Eye height of someone standing, in cubits.
const eyeHeight = 1.7 / cubitMetres;

/// A passage: 0-based book index as the reader counts, chapter, verse and
/// last verse.
class ScripturePassage {
  const ScripturePassage(this.book, this.chapter, this.verse, [int? last])
    : lastVerse = last ?? verse;
  final int book, chapter, verse, lastVerse;

  static const genesis = 0, exodus = 1, leviticus = 2, numbers = 3;
  // The reader's books are in the Tanakh's order (kEnglishBookNames).
  static const deuteronomy = 4, joshua = 5, judges = 6, samuel1 = 7;
  static const samuel2 = 8, kings1 = 9;
  static const kings2 = 10, isaiah = 11, jeremiah = 12, ezekiel = 13;
  static const joel = 15;
  static const haggai = 23, zechariah = 24, psalms = 26;
  static const daniel = 34, ezra = 35, nehemiah = 36;
  static const chronicles1 = 37, chronicles2 = 38;
  static const matthew = 39, mark = 40, luke = 41, john = 42, acts = 43;
  static const romans = 44, galatians = 47, ephesians = 48, hebrews = 57;
  static const revelation = 65;
}

/// What a reader can show and hide: a bit each in
/// [RenderOptions.hiddenLayers]. Each model's layers are an enum.
abstract interface class WalkLayer {
  String get label;

  /// Whether the reader can show and hide it from the layers menu.
  bool get menu;
  int get index;
  int get bit;
}

/// A part of a model as its sources give it.
class WalkPart {
  const WalkPart({
    required this.id,
    required this.name,
    required this.hebrew,
    required this.transliteration,
    required this.text,
    required this.passages,
    this.notStated,
    this.meaning,
    this.seeAlso = const [],
    this.sources = const [],
  });

  final String id;
  final String name;
  final String hebrew;
  final String transliteration;

  /// What the sources say of it, with references.
  final String text;
  final List<ScripturePassage> passages;

  /// What the sources do not give, and how the model fills it.
  final String? notStated;

  /// What it stands for, where the vision is a figure: the reading Haqor
  /// takes.
  final String? meaning;

  /// Other scripture that speaks of it.
  final List<ScripturePassage> seeAlso;

  /// Sources outside scripture, as "Josephus, War 5.5.4".
  final List<String> sources;
}

/// A stop on the guided way: where to stand, what to look at, and which
/// layers to lift away or bring back to see it.
class WalkStation {
  const WalkStation({
    required this.title,
    required this.parts,
    required this.eye,
    required this.target,
    this.hidden = const {},
    this.shown = const {},
    this.intro,
    this.night,
    this.hiddenParts = const [],
    this.outline,
  });

  final String title;

  /// Parts not drawn at this station, as the work not yet done when it
  /// shows a building being raised; walking on keeps them hidden until
  /// another station is chosen.
  final List<String> hiddenParts;

  /// Whether the station is seen by night, by day, or (null) at the time
  /// the reader has chosen.
  final bool? night;
  final List<String> parts;
  final V3 eye, target;
  final WalkOutline? outline;

  /// The layers lifted away on arriving.
  final Set<WalkLayer> hidden;

  /// Layers the model hides by default ([WalkModel.defaultHidden]) that
  /// this station shows.
  final Set<WalkLayer> shown;
  final String? intro;

  Camera get camera => Camera.looking(eye, target);
}

/// A way through some of a model's stations, as the raising of the
/// tabernacle or the camp round it: the stations by title, in order.
class WalkTour {
  const WalkTour(this.title, this.stations, {this.summary});
  final String title;
  final List<String> stations;
  final String? summary;
}

/// Something in a model that moves: the triangles built with
/// [MeshBuilder.motion] set to its number (its place in
/// [WalkModel.motions], from 1), carried by [pose] about [pivot].
///
/// It moves at the stations named in [plays] (title to a delay in
/// seconds) from the moment the eye arrives, once, or over again every
/// [period] seconds while the eye stays; anywhere else it rests where it
/// was built, which is where [pose] must bring it in the end. A motion
/// that [holds] instead stays where [pose] leaves it while the eye stays,
/// as an image broken and gone, and rests only when the eye leaves; its
/// last pose must be one object, so it is not laid again every frame.
class WalkMotion {
  const WalkMotion({
    required this.plays,
    required this.pivot,
    required this.pose,
    this.period,
    this.holds = false,
    this.ever,
  });

  /// How it moves at every moment, at a station or not, over where the
  /// station puts it: given that pose and the seconds since the walk
  /// opened. The whirlwind turns whether or not the eye is at a station.
  final Pose Function(Pose pose, double clock)? ever;

  final Map<String, double> plays;
  final bool holds;
  final V3 pivot;

  /// Where it is [t] seconds after it starts; [Pose.rest] once done.
  final Pose Function(double t) pose;
  final double? period;

  /// Where it is [t] seconds after the eye arrived at [station].
  Pose at(String station, double t) {
    final delay = plays[station];
    if (delay == null) return Pose.rest;
    var s = t - delay;
    if (s < 0) return pose(0);
    final p = period;
    if (p != null) s %= p;
    return pose(s);
  }

  /// Whether it is still to move after [t] seconds at [station].
  bool movingAt(String station, double t) {
    final delay = plays[station];
    if (delay == null) return false;
    if (period != null || t < delay) return true;
    if (holds) return !identical(pose(t - delay), pose(t - delay + 60));
    return !pose(t - delay).isRest;
  }
}

/// A model to walk through.
abstract class WalkModel {
  /// A short key, stable across releases.
  String get id;

  /// The page's title, as "The mishkan".
  String get title;

  /// The name in the index of models, as "The tabernacle".
  String get indexTitle;

  /// A line for the index.
  String get summary;

  /// The about dialog: the sources and the readings chosen.
  String get about;

  List<WalkPart> get parts;
  List<WalkStation> get stations;

  /// The ways through the stations; every station is on one at least. One
  /// way through them all unless a model divides them.
  List<WalkTour> get tours => [
    WalkTour('The guided way', [for (final s in stations) s.title]),
  ];

  /// The same work set on other ground, this model among them: the first is
  /// the one the index lists, and the reader can move between them.
  List<WalkModel> get sites => [this];

  /// The ground, as the sites menu names it.
  String get siteName => indexTitle;

  /// A name for the cubits this model is measured in, when its [sites] are
  /// one place at other times: moving between those that share it keeps
  /// the eye where it is.
  String? get frame => null;

  /// Parts the model names, as a site shares its list with the others, that
  /// are not at this one: not drawn and shown at no station.
  Set<String> get absentParts => const {};

  /// The stations of [tour], as indices into [stations].
  List<int> tourStations(WalkTour tour) => [
    for (final title in tour.stations) stationIndex(title),
  ];

  /// The first way that passes [station] (an index into [stations]).
  int tourOf(int station) {
    final title = stations[station].title;
    final i = tours.indexWhere((t) => t.stations.contains(title));
    return i < 0 ? 0 : i;
  }

  int stationIndex(String title) {
    final i = stations.indexWhere((s) => s.title == title);
    if (i < 0) throw ArgumentError('No station $title in $indexTitle');
    return i;
  }

  /// Every layer, in index order; those with [WalkLayer.menu] are listed
  /// for the reader.
  List<WalkLayer> get layers;

  /// Layers hidden unless a station or the reader shows them.
  int get defaultHidden => 0;

  /// How far from the middle, in cubits, the reader may walk.
  double get extent => 600;

  /// How high the reader may rise.
  double get ceiling => 400;

  /// Whether the walk is seen by night until the reader chooses the day.
  bool get night => false;

  /// The lowest the eye may go at ([x], [z]), less its least height: the
  /// ground there.
  double floorAt(double x, double z) => 0;

  /// Parts walked through as if not there, besides the doors, hangings,
  /// the veil and the figures at events, which are always passed
  /// (collision.dart).
  Set<String> get passableParts => const {};

  /// Builds the mesh; [mesh] keeps it.
  Mesh buildMesh();
  late final Mesh mesh = buildMesh();

  /// The layers the mesh draws in: those the layers menu offers, as the
  /// sites of one work share one list of layers.
  late final Set<int> drawnLayers = {...mesh.layers};

  /// What moves, numbered from 1 in the mesh ([MeshBuilder.motion]).
  List<WalkMotion> get motions => const [];

  /// What to draw from [eye], given the layers the reader has [hidden].
  RenderOptions view(
    V3 eye,
    int hidden, {
    int? highlightPart,
    bool night = false,
  });

  int partIndex(String id) {
    final i = parts.indexWhere((p) => p.id == id);
    if (i < 0) throw ArgumentError('No part $id in $indexTitle');
    return i;
  }

  /// The parts seen together when [part] is viewed on its own: those
  /// made of one piece with it or set upon it, as the kapporet and its
  /// cherubim on the ark.
  List<String> itemParts(String part) => [part];

  /// Parts drawn only at the stations that name them: those who stand at an
  /// event, who would crowd every other view.
  Set<String> get eventParts => const {};

  /// A flag for each part [s] leaves out (its work not yet done, and the
  /// events it does not name), or null when it shows them all.
  Uint8List? hiddenPartsMask(WalkStation s) => _partsMask([
    ...s.hiddenParts,
    for (final id in eventParts)
      if (!s.parts.contains(id)) id,
  ]);

  /// The parts hidden away from the stations: the events'.
  Uint8List? get restingPartsMask => _partsMask(eventParts);

  Uint8List? _partsMask(Iterable<String> ids) {
    if (ids.isEmpty) return null;
    final mask = Uint8List(parts.length);
    for (final id in ids) {
      mask[partIndex(id)] = 1;
    }
    return mask;
  }

  /// The layers lifted away on arriving at [s].
  int hiddenMask(WalkStation s) {
    var mask = defaultHidden;
    for (final l in s.shown) {
      mask &= ~l.bit;
    }
    for (final l in s.hidden) {
      mask |= l.bit;
    }
    return mask;
  }
}
