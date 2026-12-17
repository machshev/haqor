import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'road_network.dart';
import 'jerusalem_map.dart';
import 'sea_network.dart';

/// The coastlines, lakes, rivers and wadis the place maps draw: Natural
/// Earth's (public domain), clipped to the lands of the Bible, and over Israel
/// and Transjordan OpenStreetMap's as OpenBible.info gathers them (ODbL),
/// bundled so the maps need no network. `tool/fetch-basemap.sh` builds the
/// asset.
Future<RoadNetwork>? _roadsLoading;

/// The bundled [RoadNetwork] with its trails, read once.
Future<RoadNetwork> _loadRoads() => _roadsLoading ??= () async {
  final roads = RoadNetwork.parse(
    await rootBundle.loadString(RoadNetwork.asset),
  );
  roads.addTrails(await rootBundle.loadString(RoadNetwork.trailsAsset));
  return roads;
}();

class Basemap {
  Basemap._(this.land, this.lakes, this.rivers, this.wadis);

  /// Each shape as longitude, latitude pairs.
  final List<Float64List> land;
  final List<Float64List> lakes;
  final List<Float64List> rivers;

  /// Streams that run only after rain, drawn only close in.
  final List<Float64List> wadis;

  static const asset = 'assets/map/basemap.json';
  static Future<Basemap>? _loading;

  /// The bundled basemap, read once.
  static Future<Basemap> load() =>
      _loading ??= rootBundle.loadString(asset).then(parse);

  static Basemap parse(String json) {
    final data = jsonDecode(json) as Map<String, dynamic>;
    List<Float64List> shapes(String key) => [
      for (final shape in (data[key] as List<dynamic>? ?? const []))
        Float64List.fromList([
          for (final v in shape as List<dynamic>) (v as num).toDouble(),
        ]),
    ];
    return Basemap._(
      shapes('land'),
      shapes('lakes'),
      shapes('rivers'),
      shapes('wadis'),
    );
  }
}

/// One layer of the hills and valleys shaded and tinted by height over the
/// [Basemap]'s land. The layers make a pyramid: a coarse one over all the
/// lands of the Bible, a finer one over the Levant, and finer ones still over
/// the key places, each read only when the map is zoomed in on it.
/// `tool/build_relief.dart` builds them from SRTM elevations: each pixel's
/// red is the light its slope catches from the north-west, 128 on level
/// ground, and its green its height between [lowest] and [highest] metres.
class Relief {
  Relief._({
    required this.file,
    required this.bounds,
    required this.lowest,
    required this.highest,
    required this.fade,
    required this.minScale,
  });

  final String file;

  /// [west, south, east, north] in degrees.
  final List<double> bounds;
  final double lowest, highest;

  /// The degrees over which it fades out at its edges, so it meets the layer
  /// or the plain land below without a seam.
  final double fade;

  /// The map scale, logical pixels to a degree of latitude, from which it is
  /// read and drawn.
  final double minScale;

  static const directory = 'assets/map/relief';
  static const manifestAsset = '$directory/relief.json';
  static Future<List<Relief>>? _loading;

  /// The bundled layers, coarsest first; their pixels are read as needed.
  static Future<List<Relief>> load() =>
      _loading ??= rootBundle.loadString(manifestAsset).then(parse);

  static List<Relief> parse(String json) {
    final data = jsonDecode(json) as Map<String, dynamic>;
    return [
      for (final layer in data['layers'] as List<dynamic>)
        if (layer case final Map<String, dynamic> l)
          Relief._(
            file: l['file'] as String,
            bounds: [
              for (final v in l['bounds'] as List<dynamic>)
                (v as num).toDouble(),
            ],
            lowest: (l['lowest'] as num).toDouble(),
            highest: (l['highest'] as num).toDouble(),
            fade: (l['fade'] as num).toDouble(),
            minScale: (l['minScale'] as num).toDouble(),
          ),
    ];
  }

  bool overlaps(Rect view) =>
      bounds[0] < view.right &&
      bounds[2] > view.left &&
      bounds[1] < view.bottom &&
      bounds[3] > view.top;

  /// Whether [view] lies wholly inside, clear of the faded edges.
  bool covers(Rect view) =>
      bounds[0] + fade <= view.left &&
      bounds[2] - fade >= view.right &&
      bounds[1] + fade <= view.top &&
      bounds[3] - fade >= view.bottom;

  /// Load the finest layers first. A layer's opaque interior hides every
  /// coarser layer, so avoid decoding those images on a close-up map.
  static Iterable<Relief> needed(
    List<Relief> layers,
    Rect view,
    double scale,
  ) sync* {
    for (final layer in layers.reversed) {
      if (scale < layer.minScale || !layer.overlaps(view)) continue;
      yield layer;
      if (layer.covers(view)) break;
    }
  }

  final _pending = <(int, bool), Future<ui.Image>>{};
  final _images = <(int, bool), WeakReference<ui.Image>>{};

  /// The layer coloured over [land], shadows deeper and lights fainter when
  /// [dark]. Share work across maps without keeping a finished image alive
  /// after the last map stops displaying it.
  Future<ui.Image> image(Color land, {required bool dark}) {
    final key = (land.toARGB32(), dark);
    final cached = _images[key]?.target;
    if (cached != null) return Future.value(cached);
    return _pending[key] ??= _decode(land, dark)
        .then((image) {
          _images[key] = WeakReference(image);
          return image;
        })
        .whenComplete(() {
          _pending.remove(key);
        });
  }

  Future<ui.Image> _decode(Color land, bool dark) async {
    final bytes = await rootBundle.load('$directory/$file');
    final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
    final source = (await codec.getNextFrame()).image;
    final data = await source.toByteData(format: ui.ImageByteFormat.rawRgba);
    final width = source.width, height = source.height;
    source.dispose();
    codec.dispose();
    final rgba = await compute(_colour, (
      pixels: data!.buffer.asUint8List(),
      width: width,
      height: height,
      bounds: bounds,
      lowest: lowest,
      highest: highest,
      fade: fade,
      land: land.toARGB32(),
      dark: dark,
    ));
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      rgba,
      width,
      height,
      ui.PixelFormat.rgba8888,
      done.complete,
    );
    return done.future;
  }
}

/// Heights in metres and the tints they take, low green to high brown, and
/// the snow of Hermon and higher.
const _hypsometric = <(double, int)>[
  (-450, 0xFF6E9F6A),
  (0, 0xFF93B57E),
  (250, 0xFFC2C08A),
  (700, 0xFFCDA772),
  (1200, 0xFFA8805A),
  (2000, 0xFF8E7462),
  (2800, 0xFFF2EFEA),
];

Uint8List _colour(
  ({
    Uint8List pixels,
    int width,
    int height,
    List<double> bounds,
    double lowest,
    double highest,
    double fade,
    int land,
    bool dark,
  })
  r,
) {
  final land = Color(r.land);
  final tint = r.dark ? .22 : .5;
  final shadow = r.dark ? .6 : .5;
  final light = r.dark ? .15 : .4;
  // The tint for each green value.
  final ramp = List.generate(256, (g) {
    final metres = r.lowest + (r.highest - r.lowest) * g / 255;
    var i = 1;
    while (i < _hypsometric.length - 1 && _hypsometric[i].$1 < metres) {
      i++;
    }
    final (m0, c0) = _hypsometric[i - 1];
    final (m1, c1) = _hypsometric[i];
    final t = ((metres - m0) / (m1 - m0)).clamp(0.0, 1.0);
    return Color.lerp(land, Color.lerp(Color(c0), Color(c1), t), tint)!;
  });
  final [west, south, east, north] = r.bounds;
  final perX = (east - west) / r.width, perY = (north - south) / r.height;
  double fade(double d) => (d / r.fade).clamp(0.0, 1.0);
  final out = Uint8List(r.width * r.height * 4);
  for (var y = 0; y < r.height; y++) {
    final edgeY = fade(math.min(y + .5, r.height - y - .5) * perY);
    for (var x = 0; x < r.width; x++) {
      final i = (y * r.width + x) * 4;
      final alpha = edgeY * fade(math.min(x + .5, r.width - x - .5) * perX);
      final s = (r.pixels[i] - 128) / 128;
      final base = ramp[r.pixels[i + 1]];
      final c = s < 0
          ? Color.lerp(base, const Color(0xFF000000), -s * shadow)!
          : Color.lerp(base, const Color(0xFFFFFFFF), s * light)!;
      // Premultiplied, as raw pixels are drawn.
      out[i] = (c.r * 255 * alpha).round();
      out[i + 1] = (c.g * 255 * alpha).round();
      out[i + 2] = (c.b * 255 * alpha).round();
      out[i + 3] = (alpha * 255).round();
    }
  }
  return out;
}

/// The kinds of place that are ground rather than a spot: drawn as their
/// [MapPin.area], tinted and named across it, without a pin.
const _areaKinds = {
  'region',
  'island',
  'natural area',
  'mountain range',
  'mountain ridge',
  'people group',
  'body of water',
  'valley',
  'garden',
  'forest',
};

/// A place on a [PlaceMap].
@immutable
class MapPin {
  const MapPin({
    required this.latitude,
    required this.longitude,
    required this.label,
    this.id,
    this.primary = true,
    this.confidence,
    this.estimated = false,
    this.kind = '',
    this.area = const [],
    this.line = const [],
    this.highlighted = false,
  });

  final double latitude;
  final double longitude;
  final String label;

  /// What a tap on the pin reports, for a caller with several places.
  final int? id;

  /// The likeliest location, drawn solid; other candidate locations of the
  /// same place are drawn hollow and fainter.
  final bool primary;

  /// 0 to 1000; candidates fade with it. Null draws at full strength.
  final int? confidence;

  /// Haqor's estimate of a site no one has found: drawn hollow and faint,
  /// as of low certainty.
  final bool estimated;

  /// `settlement`, `river`, `region`, …: a region is drawn as its [area]
  /// rather than as a pin.
  final String kind;

  /// The ground it covers, as rings of longitude, latitude pairs: a region's
  /// bounds, or for a spot, the area it lies somewhere within.
  final List<List<double>> area;

  /// The course it runs, for a river, a wadi or a road, as lines of
  /// longitude, latitude pairs.
  final List<List<double>> line;

  /// Picked out: ringed, and its label drawn before any other.
  final bool highlighted;

  /// Drawn as ground, named across its middle, rather than as a pin.
  bool get isArea => _areaKinds.contains(kind);

  /// The strength it is drawn at, by its [confidence]; an [estimated] site
  /// at the least.
  double get strength => estimated
      ? 0.35
      : confidence == null
      ? 1.0
      : (0.35 + 0.65 * confidence!.clamp(0, 1000) / 1000);
}

/// Longitude is drawn shrunk by the cosine of this latitude, the middle of
/// the lands the maps show, so the Levant keeps its shape.
const _referenceLatitude = 32.0;
final _xScale = math.cos(_referenceLatitude * math.pi / 180);

/// Wadis are drawn from this scale, logical pixels to a degree of latitude,
/// where the land of Israel fills the map.
const _wadiScale = 150.0;

/// One leg of a journey on a [PlaceMap], from one stop to the next.
@immutable
class MapLeg {
  const MapLeg(
    this.points, {
    this.bySea = false,
    this.highlighted = false,
    this.estimateSea = true,
    this.color,
    this.road,
  });

  /// Of each segment, from point i to point i + 1, whether it keeps to a road
  /// (1) or goes across country (0), drawn in the colours of each; null when
  /// not known, as for a leg not yet found [along] the roads.
  final Uint8List? road;

  /// Drawn in this colour, a person's on a map of several; the map's route
  /// colour when null.
  final Color? color;

  /// The same leg in [color].
  MapLeg withColor(Color? color) => MapLeg(
    points,
    bySea: bySea,
    highlighted: highlighted,
    estimateSea: estimateSea,
    color: color,
    road: road,
  );

  /// Longitude, latitude pairs: the stop it leaves, any points it passes, and
  /// the stop it reaches.
  final List<double> points;

  /// Drawn dashed, as a voyage.
  final bool bySea;

  /// False for storm drift and exceptional crossings; retain the given course.
  final bool estimateSea;

  MapLeg atSea(SeaNetwork sea) {
    if (!bySea || !estimateSea) return this;
    final way = sea.route(points);
    return way == null
        ? this
        : MapLeg(way, bySea: true, highlighted: highlighted, color: color);
  }

  /// Picked out: drawn bolder, over the others, which fade.
  final bool highlighted;

  /// The leg as drawn: by land, each stretch between its points along its
  /// way over the land and the highways of [roads] (see
  /// [RoadNetwork.route]), else straight; by sea, as it is.
  MapLeg along(RoadNetwork roads) {
    if (bySea) return this;
    final out = <double>[points[0], points[1]];
    final road = <int>[];
    var changed = false;
    for (var i = 0; i + 3 < points.length; i += 2) {
      final way = roads.route(
        points[i],
        points[i + 1],
        points[i + 2],
        points[i + 3],
      );
      if (way == null) {
        out.addAll([points[i + 2], points[i + 3]]);
        road.add(0);
      } else {
        out.addAll(way.points.skip(2));
        road.addAll(way.road);
        changed = true;
      }
    }
    return changed
        ? MapLeg(
            out,
            highlighted: highlighted,
            color: color,
            road: Uint8List.fromList(road),
          )
        : this;
  }
}

/// A map of [pins] over the bundled [Basemap], panned by dragging and zoomed
/// by pinching, the mouse wheel or its buttons. It opens fitted to the pins
/// and the [legs] of a journey drawn between them.
class PlaceMap extends StatefulWidget {
  const PlaceMap({
    super.key,
    required this.pins,
    this.legs = const [],
    this.onPinTap,
    this.onMapTap,
    this.fitPins = true,
    this.basemap,
    this.relief,
    this.roads,
    this.seaRoutes,
    this.minSpan = 1.6,
    this.focus,
    this.fitFocus = false,
    this.jerusalemDetail = false,
    this.onExpand,
  });

  final List<MapPin> pins;

  /// A journey's legs, in order, each drawn with an arrow along it.
  final List<MapLeg> legs;
  final ValueChanged<MapPin>? onPinTap;

  /// Reports a tap off the pins with its latitude and longitude: a guess
  /// of where a place is.
  final void Function(double latitude, double longitude)? onMapTap;

  /// Fit the view to the pins when they change; when false, the view stays
  /// where the reader has it and only [focus] moves it, from the start.
  final bool fitPins;

  /// The basemap to draw; the bundled one, with the bundled [relief], when
  /// null. A test passes its own.
  final Basemap? basemap;

  /// The relief layers shaded over the land, coarsest first; none when null
  /// and a [basemap] is given.
  final List<Relief>? relief;

  /// The highways the land legs are drawn along; the bundled ones when null
  /// and no [basemap] is given, else none, and the legs are drawn straight.
  final RoadNetwork? roads;

  final SeaNetwork? seaRoutes;

  /// The fewest degrees of latitude the opening view shows, so a single place
  /// is seen with its surroundings.
  final double minSpan;

  /// Longitude, latitude pairs to bring into view when they change: a place
  /// picked out, or the way to it. The view moves only as far as it must,
  /// and zooms out only if they do not fit.
  final List<double>? focus;

  /// Fit the view to [focus] when it changes, zooming in as well as out, so
  /// a place picked out and the way to it fill the map. A single place is
  /// shown across a quarter of [minSpan].
  final bool fitFocus;

  /// Opens the map larger, from a button under the zoom buttons; none
  /// without it.
  final VoidCallback? onExpand;

  /// Show the reconstruction of Jerusalem around AD 30 from the start, and
  /// keep it shown: for maps of Jesus' time. Otherwise it is offered, near
  /// Jerusalem, as an opt-in layer.
  final bool jerusalemDetail;

  @override
  State<PlaceMap> createState() => _PlaceMapState();
}

class _PlaceMapState extends State<PlaceMap> {
  Basemap? _basemap;
  List<Relief>? _relief;
  RoadNetwork? _roads;
  SeaNetwork? _seaRoutes;
  // The legs as drawn along the roads, and the legs and roads they are of.
  List<MapLeg>? _drawnLegs;
  (List<MapLeg>, RoadNetwork?, SeaNetwork?)? _drawnFor;
  // The relief layers coloured for the theme, the colours they were made
  // for, and those asked for.
  final _reliefImages = <Relief, ui.Image>{};
  (Color, bool)? _reliefFor;
  final _reliefAsked = <Relief>{};
  final _labels = _Labels();
  // The point at the middle of the view, in degrees, and degrees of latitude
  // to logical pixels.
  Offset _center = const Offset(35.2, 31.8);
  double _scale = 60;
  bool _fitted = false;
  // Whether the view is yet to be moved to show the [PlaceMap.focus].
  bool _focusPending = false;
  // At the start of a gesture.
  late Offset _startCenter;
  late double _startScale;
  late Offset _startFocal;

  static const _minScale = 6.0;
  static const _maxScale = 180000.0;
  bool _jerusalem = false;

  // The painted city under the Jerusalem outlines, read once for all maps.
  static Future<ui.Image>? _cityLoad;
  ui.Image? _cityImage;
  bool _cityAsked = false;

  @override
  void initState() {
    super.initState();
    _jerusalem = widget.jerusalemDetail;
    _basemap = widget.basemap;
    _relief = widget.relief;
    _roads = widget.roads;
    _seaRoutes = widget.seaRoutes;
    if (!widget.fitPins && widget.focus != null) _focusPending = true;
    if (_basemap == null && _seaRoutes == null) {
      SeaNetwork.load().then((sea) {
        if (mounted) {
          setState(() {
            _seaRoutes = sea;
            _fitted = false;
          });
        }
      });
    }
    if (_basemap == null && _roads == null) {
      _loadRoads().then((roads) {
        if (mounted) setState(() => _roads = roads);
      });
    }
    if (_basemap == null) {
      Basemap.load().then((map) {
        if (mounted) setState(() => _basemap = map);
      });
      if (_relief == null) {
        Relief.load().then((relief) {
          if (mounted) setState(() => _relief = relief);
        });
      }
    }
  }

  /// The legs as drawn, along the roads once they are read; found once for
  /// each list of legs.
  List<MapLeg> get _legs {
    final roads = _roads;
    final sea = _seaRoutes;
    if ((roads == null && sea == null) || widget.legs.isEmpty) {
      return widget.legs;
    }
    final drawnFor = _drawnFor;
    if (drawnFor == null ||
        !identical(drawnFor.$1, widget.legs) ||
        !identical(drawnFor.$2, roads) ||
        !identical(drawnFor.$3, sea)) {
      _drawnFor = (widget.legs, roads, sea);
      _drawnLegs = [
        for (final leg in widget.legs)
          if (leg.bySea && sea != null)
            leg.atSea(sea)
          else if (roads != null)
            leg.along(roads)
          else
            leg,
      ];
    }
    return _drawnLegs!;
  }

  /// The degrees the map shows at [size]: west to east, south to north.
  Rect _view(Size size) {
    final halfWidth = size.width / 2 / (_xScale * _scale);
    final halfHeight = size.height / 2 / _scale;
    return Rect.fromLTRB(
      _center.dx - halfWidth,
      _center.dy - halfHeight,
      _center.dx + halfWidth,
      _center.dy + halfHeight,
    );
  }

  /// Keep the previous layers visible until their replacements are ready.
  void _colourRelief(Size size, Color land, bool dark) {
    final relief = _relief;
    if (relief == null || size.isEmpty) return;
    if (_reliefFor != (land, dark)) {
      _reliefFor = (land, dark);
      _reliefImages.clear();
      _reliefAsked.clear();
    }
    final key = _reliefFor;
    final view = _view(size);
    final needed = Relief.needed(relief, view, _scale).toSet();
    if (needed.every(_reliefImages.containsKey)) {
      _reliefImages.removeWhere((layer, _) => !needed.contains(layer));
    }
    _reliefAsked.retainAll(needed);
    for (final layer in needed) {
      if (_reliefImages.containsKey(layer)) continue;
      if (!_reliefAsked.add(layer)) continue;
      layer.image(land, dark: dark).then((image) {
        if (mounted && _reliefFor == key && _reliefAsked.contains(layer)) {
          setState(() => _reliefImages[layer] = image);
        }
      });
    }
  }

  /// Read the painted city, once the Jerusalem layer is shown on the bundled
  /// basemap.
  void _paintCity() {
    if (!_jerusalem || _cityAsked || widget.basemap != null) return;
    _cityAsked = true;
    (_cityLoad ??= () async {
      final data = await rootBundle.load(jerusalemImageAsset);
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      return (await codec.getNextFrame()).image;
    }()).then(
      (image) {
        if (mounted) setState(() => _cityImage = image);
      },
      onError: (_) {
        _cityLoad = null;
      },
    );
  }

  @override
  void dispose() {
    _labels.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(PlaceMap old) {
    super.didUpdateWidget(old);
    if (widget.jerusalemDetail && !old.jerusalemDetail) _jerusalem = true;
    if (old.seaRoutes != widget.seaRoutes) {
      _seaRoutes = widget.seaRoutes;
      _fitted = false;
    }
    if (widget.fitPins &&
        (!_samePins(old.pins, widget.pins) ||
            !_sameLegs(old.legs, widget.legs))) {
      _fitted = false;
    }
    if (widget.focus != null && !listEquals(old.focus, widget.focus)) {
      _focusPending = true;
    }
  }

  /// The same legs, but for those picked out, which come and go with what
  /// is picked and are no reason to fit the view again.
  static bool _sameLegs(List<MapLeg> a, List<MapLeg> b) {
    final x = a.where((l) => !l.highlighted).toList();
    final y = b.where((l) => !l.highlighted).toList();
    if (x.length != y.length) return false;
    for (var i = 0; i < x.length; i++) {
      if (!listEquals(x[i].points, y[i].points)) return false;
    }
    return true;
  }

  /// Move the view, as little as it must, to show [focus], zoomed out if it
  /// does not fit.
  void _show(Size size) {
    _focusPending = false;
    final focus = widget.focus;
    if (focus == null || focus.length < 2 || size.isEmpty) return;
    var west = double.infinity, east = -double.infinity;
    var south = double.infinity, north = -double.infinity;
    for (var i = 0; i + 1 < focus.length; i += 2) {
      west = math.min(west, focus[i]);
      east = math.max(east, focus[i]);
      south = math.min(south, focus[i + 1]);
      north = math.max(north, focus[i + 1]);
    }
    if (widget.fitFocus) {
      // Keep individual Jerusalem events at city scale after opening the
      // reconstruction; the regional minimum would otherwise hide its detail.
      final cityFocus =
          _jerusalem &&
          jerusalemBounds.inflate(.02).contains(Offset(west, south)) &&
          jerusalemBounds.inflate(.02).contains(Offset(east, north));
      final minimum = cityFocus ? .008 : widget.minSpan / 4;
      final latSpan = math.max(north - south, minimum);
      final lonSpan = math.max((east - west) * _xScale, minimum);
      _scale = math
          .min(size.width * .8 / lonSpan, size.height * .8 / latSpan)
          .clamp(_minScale, _maxScale);
      _center = Offset((west + east) / 2, (south + north) / 2);
      return;
    }
    // A margin of a tenth of the view all round, clear of the zoom buttons.
    final fits =
        (east - west) * _xScale * _scale <= size.width * .8 &&
        (north - south) * _scale <= size.height * .8;
    if (!fits) {
      _scale = math
          .min(
            size.width * .8 / math.max((east - west) * _xScale, 1e-9),
            size.height * .8 / math.max(north - south, 1e-9),
          )
          .clamp(_minScale, _scale);
    }
    final view = _view(size);
    final marginX = view.width * .1, marginY = view.height * .1;
    var dx = 0.0, dy = 0.0;
    if (west < view.left + marginX) dx = west - (view.left + marginX);
    if (east > view.right - marginX) dx = east - (view.right - marginX);
    if (south < view.top + marginY) dy = south - (view.top + marginY);
    if (north > view.bottom - marginY) dy = north - (view.bottom - marginY);
    if (!fits) {
      _center = Offset((west + east) / 2, (south + north) / 2);
    } else {
      _center += Offset(dx, dy);
    }
  }

  static bool _samePins(List<MapPin> a, List<MapPin> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].latitude != b[i].latitude || a[i].longitude != b[i].longitude) {
        return false;
      }
    }
    return true;
  }

  /// Centre the pins, and the likeliest places' areas and courses, and zoom
  /// to show them all, with a margin.
  void _fit(Size size) {
    _fitted = true;
    if (!widget.fitPins) return;
    final pins = widget.pins;
    if (pins.isEmpty || size.isEmpty) return;
    var west = double.infinity, east = -double.infinity;
    var south = double.infinity, north = -double.infinity;
    void add(double longitude, double latitude) {
      west = math.min(west, longitude);
      east = math.max(east, longitude);
      south = math.min(south, latitude);
      north = math.max(north, latitude);
    }

    for (final p in pins) {
      add(p.longitude, p.latitude);
      if (!p.primary) continue;
      for (final part in [...p.area, ...p.line]) {
        for (var i = 0; i + 1 < part.length; i += 2) {
          add(part[i], part[i + 1]);
        }
      }
    }
    for (final leg in widget.legs) {
      for (var i = 0; i + 1 < leg.points.length; i += 2) {
        add(leg.points[i], leg.points[i + 1]);
      }
    }
    _center = Offset((west + east) / 2, (south + north) / 2);
    final latSpan = math.max(north - south, widget.minSpan);
    final lonSpan = math.max((east - west) * _xScale, widget.minSpan);
    _scale = math
        .min(size.width / (lonSpan * 1.3), size.height / (latSpan * 1.3))
        .clamp(_minScale, _maxScale);
  }

  Offset _toScreen(double longitude, double latitude, Size size) => Offset(
    size.width / 2 + (longitude - _center.dx) * _xScale * _scale,
    size.height / 2 - (latitude - _center.dy) * _scale,
  );

  /// Zoom by [factor], keeping the point under [focal] where it is.
  void _zoom(double factor, Offset focal, Size size) {
    final scale = (_scale * factor).clamp(_minScale, _maxScale);
    final dx = focal.dx - size.width / 2, dy = focal.dy - size.height / 2;
    final longitude = _center.dx + dx / (_xScale * _scale);
    final latitude = _center.dy - dy / _scale;
    setState(() {
      _scale = scale;
      _center = Offset(
        longitude - dx / (_xScale * scale),
        latitude + dy / scale,
      );
    });
  }

  /// The place tapped at [point]: the nearest pin or region label, then the
  /// nearest course, then the smallest area under it.
  MapPin? _pinAt(Offset point, Size size) {
    MapPin? best;
    var bestDistance = 24.0;
    for (final pin in widget.pins) {
      final at = pin.isArea && pin.area.isNotEmpty
          ? _ShapePaths.of(pin.area).labelPoint(pin)
          : (pin.longitude, pin.latitude);
      final d = (_toScreen(at.$1, at.$2, size) - point).distance;
      if (d < bestDistance) {
        best = pin;
        bestDistance = d;
      }
    }
    if (best != null) return best;
    bestDistance = 12;
    for (final pin in widget.pins) {
      for (final part in pin.line) {
        for (var i = 0; i + 3 < part.length; i += 2) {
          final d = _segmentDistance(
            point,
            _toScreen(part[i], part[i + 1], size),
            _toScreen(part[i + 2], part[i + 3], size),
          );
          if (d < bestDistance) {
            best = pin;
            bestDistance = d;
          }
        }
      }
    }
    if (best != null) return best;
    // In map units, as the area paths are.
    final at = Offset(
      (point.dx - size.width / 2) / _scale + _center.dx * _xScale,
      (point.dy - size.height / 2) / _scale - _center.dy,
    );
    var smallest = double.infinity;
    for (final pin in widget.pins) {
      if (pin.area.isEmpty) continue;
      final paths = _ShapePaths.of(pin.area);
      final extent = paths.area.getBounds().size;
      if (extent.width * extent.height < smallest && paths.area.contains(at)) {
        best = pin;
        smallest = extent.width * extent.height;
      }
    }
    return best;
  }

  static double _segmentDistance(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final length = ab.distanceSquared;
    if (length == 0) return (p - a).distance;
    final t = (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / length).clamp(
      0.0,
      1.0,
    );
    return (p - (a + ab * t)).distance;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final colors = _MapColors(
      sea: Color.lerp(
        scheme.surface,
        const Color(0xFF4A90C8),
        dark ? .34 : .18,
      )!,
      land: Color.lerp(
        scheme.surface,
        const Color(0xFFC9B27C),
        dark ? .10 : .22,
      )!,
      river: Color.lerp(
        scheme.surface,
        const Color(0xFF3A80C0),
        dark ? .55 : .45,
      )!,
      pin: scheme.primary,
      route: dark ? const Color(0xFFE58A6A) : const Color(0xFFB0432A),
      road: dark ? const Color(0xFFE2BC5C) : const Color(0xFF8C6200),
      region: scheme.tertiary,
      pinBorder: scheme.surface,
      label: scheme.onSurface,
      halo: scheme.surface,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        // Fitted once, on first layout or when the pins change; a later
        // resize keeps the reader's view.
        if (!_fitted) _fit(size);
        if (_focusPending) _show(size);
        _colourRelief(size, colors.land, dark);
        _paintCity();
        return ClipRect(
          child: Stack(
            children: [
              Positioned.fill(
                child: Listener(
                  onPointerSignal: (event) {
                    if (event is PointerScrollEvent) {
                      final factor = math.pow(0.998, event.scrollDelta.dy);
                      _zoom(factor.toDouble(), event.localPosition, size);
                    }
                  },
                  child: GestureDetector(
                    onScaleStart: (details) {
                      _startCenter = _center;
                      _startScale = _scale;
                      _startFocal = details.localFocalPoint;
                    },
                    onScaleUpdate: (details) {
                      final scale = (_startScale * details.scale).clamp(
                        _minScale,
                        _maxScale,
                      );
                      // The point under the start focus follows the fingers.
                      final dx0 = _startFocal.dx - size.width / 2;
                      final dy0 = _startFocal.dy - size.height / 2;
                      final longitude =
                          _startCenter.dx + dx0 / (_xScale * _startScale);
                      final latitude = _startCenter.dy - dy0 / _startScale;
                      final dx = details.localFocalPoint.dx - size.width / 2;
                      final dy = details.localFocalPoint.dy - size.height / 2;
                      setState(() {
                        _scale = scale;
                        _center = Offset(
                          longitude - dx / (_xScale * scale),
                          latitude + dy / scale,
                        );
                      });
                    },
                    onTapUp: widget.onPinTap == null && widget.onMapTap == null
                        ? null
                        : (details) {
                            final at = details.localPosition;
                            final pin = widget.onPinTap == null
                                ? null
                                : _pinAt(at, size);
                            if (pin != null) {
                              widget.onPinTap!(pin);
                            } else if (widget.onMapTap != null) {
                              final dx = at.dx - size.width / 2;
                              final dy = at.dy - size.height / 2;
                              widget.onMapTap!(
                                _center.dy - dy / _scale,
                                _center.dx + dx / (_xScale * _scale),
                              );
                            }
                          },
                    onDoubleTapDown: (details) =>
                        _zoom(2, details.localPosition, size),
                    onDoubleTap: () {},
                    child: CustomPaint(
                      size: size,
                      painter: _MapPainter(
                        basemap: _basemap,
                        jerusalem: _jerusalem,
                        city: _jerusalem ? _cityImage : null,
                        dark: dark,
                        relief: [
                          for (final layer in _relief ?? const <Relief>[])
                            if (_reliefImages[layer] case final image?)
                              (layer, image),
                        ],
                        pins: widget.pins,
                        legs: _legs,
                        center: _center,
                        scale: _scale,
                        colors: colors,
                        labels: _labels,
                        labelStyle:
                            theme.textTheme.labelSmall ??
                            const TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                ),
              ),
              if (_jerusalem ||
                  widget.pins.any(
                    (p) => jerusalemBounds
                        .inflate(.015)
                        .contains(Offset(p.longitude, p.latitude)),
                  ))
                Positioned(
                  left: 8,
                  right: 64,
                  top: 8,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Material(
                        color: scheme.surface.withValues(alpha: .95),
                        borderRadius: BorderRadius.circular(8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextButton.icon(
                              key: const ValueKey('jerusalem-detail'),
                              icon: const Icon(Icons.location_city, size: 18),
                              label: const Text('Jerusalem · AD 30'),
                              onPressed: () => setState(() {
                                _jerusalem = true;
                                _fitted = true;
                                _center = jerusalemBounds.center;
                                _scale = math
                                    .min(
                                      size.width /
                                          (jerusalemBounds.width * _xScale),
                                      (size.height - 100) /
                                          jerusalemBounds.height,
                                    )
                                    .clamp(_minScale, _maxScale);
                              }),
                            ),
                            if (_jerusalem) ...[
                              IconButton(
                                tooltip: 'About this reconstruction',
                                icon: const Icon(Icons.info_outline, size: 18),
                                onPressed: () => showJerusalemMapNotes(context),
                              ),
                            ],
                            if (_jerusalem && !widget.jerusalemDetail) ...[
                              IconButton(
                                tooltip: 'Hide Jerusalem reconstruction',
                                icon: const Icon(Icons.close, size: 18),
                                onPressed: () =>
                                    setState(() => _jerusalem = false),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                right: 8,
                top: 8,
                child: _ZoomButtons(
                  onZoomIn: () => _zoom(2, size.center(Offset.zero), size),
                  onZoomOut: () => _zoom(.5, size.center(Offset.zero), size),
                  onFit: widget.pins.isEmpty
                      ? null
                      : () => setState(() => _fit(size)),
                  onExpand: widget.onExpand,
                ),
              ),
              if (_legs.any((l) => l.road?.contains(1) ?? false))
                Positioned(
                  left: 8,
                  bottom: 20,
                  child: _RouteLegend(
                    colors: colors,
                    // On a map of several people's colours, the first's.
                    color: _legs
                        .firstWhere((l) => l.road?.contains(1) ?? false)
                        .color,
                  ),
                ),
              Positioned(
                left: 6,
                right: 6,
                bottom: 4,
                child: Text(
                  'Natural Earth · ESA WorldCover · SRTM · OpenBible.info · Itiner-e · '
                  '© OpenStreetMap contributors',
                  textAlign: TextAlign.right,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 9,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The colour of a leg where it keeps to a highway: the map's road colour,
/// or, for a person's own [color] on a map of several, a deeper shade of it.
Color _roadColor(Color? color, _MapColors colors) {
  if (color == null) return colors.road;
  final hsl = HSLColor.fromColor(color);
  return hsl.withLightness((hsl.lightness - .2).clamp(0, 1)).toColor();
}

/// What the colours of the legs mean: on a highway, and across country, in
/// [colors]' road and route colours, or in a person's [color] and its shade.
class _RouteLegend extends StatelessWidget {
  const _RouteLegend({required this.colors, this.color});

  final _MapColors colors;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.labelSmall?.copyWith(fontSize: 11);
    Widget entry(Color swatch, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18,
          height: 3,
          decoration: BoxDecoration(
            color: swatch,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: style),
      ],
    );
    return Material(
      key: const ValueKey('route-legend'),
      color: theme.colorScheme.surface.withValues(alpha: .9),
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            entry(_roadColor(color, colors), 'On a highway'),
            const SizedBox(height: 3),
            entry(color ?? colors.route, 'Across country'),
          ],
        ),
      ),
    );
  }
}

class _ZoomButtons extends StatelessWidget {
  const _ZoomButtons({
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onFit,
    this.onExpand,
  });

  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback? onFit;
  final VoidCallback? onExpand;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget button(IconData icon, String tooltip, VoidCallback? onPressed) =>
        IconButton(
          icon: Icon(icon, size: 18),
          tooltip: tooltip,
          onPressed: onPressed,
          visualDensity: VisualDensity.compact,
        );
    return Material(
      color: scheme.surfaceContainerHigh.withValues(alpha: .9),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(Icons.add, 'Zoom in', onZoomIn),
          button(Icons.remove, 'Zoom out', onZoomOut),
          if (onFit != null)
            button(Icons.center_focus_strong_outlined, 'Show all', onFit),
          if (onExpand != null)
            button(Icons.open_in_full, 'Open the full map', onExpand),
        ],
      ),
    );
  }
}

@immutable
class _MapColors {
  const _MapColors({
    required this.sea,
    required this.land,
    required this.river,
    required this.pin,
    required this.route,
    required this.road,
    required this.region,
    required this.pinBorder,
    required this.label,
    required this.halo,
  });

  /// [road] is a leg's colour where it keeps to a highway.
  final Color sea, land, river, pin, route, road, region, pinBorder, label;
  final Color halo;

  @override
  bool operator ==(Object other) =>
      other is _MapColors &&
      other.sea == sea &&
      other.land == land &&
      other.river == river &&
      other.pin == pin &&
      other.route == route &&
      other.road == road &&
      other.region == region &&
      other.pinBorder == pinBorder &&
      other.label == label &&
      other.halo == halo;

  @override
  int get hashCode => Object.hash(
    sea,
    land,
    river,
    pin,
    route,
    road,
    region,
    pinBorder,
    label,
    halo,
  );
}

/// Shapes as paths in map units (longitude shrunk by [_xScale], latitude
/// flipped).
Path _path(Iterable<List<double>> shapes, {required bool close}) {
  final path = Path();
  for (final shape in shapes) {
    if (shape.length < 4) continue;
    path.moveTo(shape[0] * _xScale, -shape[1]);
    for (var i = 2; i + 1 < shape.length; i += 2) {
      path.lineTo(shape[i] * _xScale, -shape[i + 1]);
    }
    if (close) path.close();
  }
  return path;
}

/// The basemap's shapes as paths, built once per basemap.
class _BasemapPaths {
  _BasemapPaths(Basemap map)
    : land = _path(map.land, close: true),
      lakes = _each(map.lakes, close: true),
      rivers = _each(map.rivers, close: false),
      wadis = _each(map.wadis, close: false);

  final Path land;

  /// The waters one by one, each with its bounds, so that only those in view
  /// are drawn: most of them lie off a map zoomed in on one land.
  final List<(Path, Rect)> lakes, rivers, wadis;

  static List<(Path, Rect)> _each(
    List<List<double>> shapes, {
    required bool close,
  }) => [
    for (final shape in shapes)
      if (_path([shape], close: close) case final path)
        (path, path.getBounds()),
  ];

  static final _cache = Expando<_BasemapPaths>();
  static _BasemapPaths of(Basemap map) => _cache[map] ??= _BasemapPaths(map);
}

/// A place's area as a path, and the point its name goes at, built once for
/// each shape a caller passes.
class _ShapePaths {
  _ShapePaths(List<List<double>> rings)
    : area = _path(rings, close: true),
      _middle = _centroid(rings);

  final Path area;
  final (double, double)? _middle;

  /// The middle of its largest ring, where that lies inside; otherwise the
  /// place's own position.
  (double, double) labelPoint(MapPin pin) {
    final middle = _middle;
    if (middle != null &&
        area.contains(Offset(middle.$1 * _xScale, -middle.$2))) {
      return middle;
    }
    return (pin.longitude, pin.latitude);
  }

  /// The centroid of the largest of [rings], by the shoelace formula.
  static (double, double)? _centroid(List<List<double>> rings) {
    (double, double)? best;
    var largest = 0.0;
    for (final ring in rings) {
      var area = 0.0, x = 0.0, y = 0.0;
      final n = ring.length ~/ 2;
      for (var i = 0; i < n; i++) {
        final j = (i + 1) % n;
        final x0 = ring[2 * i], y0 = ring[2 * i + 1];
        final x1 = ring[2 * j], y1 = ring[2 * j + 1];
        final cross = x0 * y1 - x1 * y0;
        area += cross;
        x += (x0 + x1) * cross;
        y += (y0 + y1) * cross;
      }
      if (area.abs() > largest) {
        largest = area.abs();
        best = (x / (3 * area), y / (3 * area));
      }
    }
    return best;
  }

  static final _cache = Expando<_ShapePaths>();
  static _ShapePaths of(List<List<double>> rings) =>
      _cache[rings] ??= _ShapePaths(rings);
}

class _CoursePaths {
  static final _cache = Expando<Path>();
  static Path of(List<List<double>> lines) =>
      _cache[lines] ??= _path(lines, close: false);
}

/// How a place's name is written.
enum _LabelKind { highlighted, primary, candidate, region, candidateRegion }

/// A place's name laid out: its letters, and the outline under them that
/// keeps it readable over the map.
class _Label {
  _Label(String text, TextStyle style, Color halo, double maxWidth)
    : _text = _lay(text, style, maxWidth),
      _halo = _lay(
        text,
        // The same letters, outlined: a style takes a colour or a paint,
        // not both.
        TextStyle(
          inherit: false,
          fontFamily: style.fontFamily,
          fontFamilyFallback: style.fontFamilyFallback,
          fontSize: style.fontSize,
          fontWeight: style.fontWeight,
          fontStyle: style.fontStyle,
          letterSpacing: style.letterSpacing,
          wordSpacing: style.wordSpacing,
          height: style.height,
          leadingDistribution: style.leadingDistribution,
          textBaseline: style.textBaseline,
          fontFeatures: style.fontFeatures,
          fontVariations: style.fontVariations,
          foreground: Paint()
            ..color = halo
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..strokeJoin = StrokeJoin.round,
        ),
        maxWidth,
      );

  final TextPainter _text, _halo;

  static TextPainter _lay(String text, TextStyle style, double maxWidth) =>
      TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: maxWidth);

  Size get size => _text.size;
  double get width => _text.width;
  double get height => _text.height;

  void paint(Canvas canvas, Offset origin) {
    _halo.paint(canvas, origin);
    _text.paint(canvas, origin);
  }

  void dispose() {
    _text.dispose();
    _halo.dispose();
  }
}

/// The names on a map, laid out once each and kept while the map is panned
/// and zoomed: laying out every name in view afresh for each frame is what
/// made a map of many places judder.
class _Labels {
  final _made = <(String, _LabelKind), _Label>{};
  TextStyle? _style;
  _MapColors? _colors;

  /// Lay the names out in [style] and [colors], dropping those laid out in
  /// any other.
  void styledBy(TextStyle style, _MapColors colors) {
    if (style == _style && colors == _colors) return;
    dispose();
    _style = style;
    _colors = colors;
  }

  _Label of(String label, _LabelKind kind) =>
      _made[(label, kind)] ??= _make(label, kind);

  _Label _make(String label, _LabelKind kind) {
    final style = _style!, colors = _colors!;
    final region = Color.lerp(colors.region, colors.label, .35)!;
    return switch (kind) {
      _LabelKind.highlighted => _Label(
        label,
        style.copyWith(color: colors.route, fontWeight: FontWeight.w800),
        colors.halo,
        160,
      ),
      _LabelKind.primary => _Label(
        label,
        style.copyWith(color: colors.label, fontWeight: FontWeight.w600),
        colors.halo,
        160,
      ),
      _LabelKind.candidate => _Label(
        label,
        style.copyWith(
          color: colors.label.withValues(alpha: .75),
          fontWeight: FontWeight.w400,
        ),
        colors.halo,
        160,
      ),
      _LabelKind.region || _LabelKind.candidateRegion => _Label(
        label.toUpperCase(),
        style.copyWith(
          color: region.withValues(alpha: kind == _LabelKind.region ? 1 : .75),
          fontWeight: FontWeight.w600,
          fontStyle: FontStyle.italic,
          letterSpacing: 1.6,
        ),
        colors.halo,
        200,
      ),
    };
  }

  void dispose() {
    for (final label in _made.values) {
      label.dispose();
    }
    _made.clear();
  }
}

/// The ground the names drawn so far take up, in cells, so a name is checked
/// against its neighbours alone rather than against every name on the map.
class _Drawn {
  _Drawn(Size size) : _columns = (size.width / _cell).ceil() + 1;

  static const _cell = 64.0;
  final int _columns;
  final _cells = <int, List<Rect>>{};

  /// Take [box] for a name, unless it would overlap one already drawn.
  bool take(Rect box) {
    final left = (box.left / _cell).floor(),
        right = (box.right / _cell).floor();
    final top = (box.top / _cell).floor(),
        bottom = (box.bottom / _cell).floor();
    for (var y = top; y <= bottom; y++) {
      for (var x = left; x <= right; x++) {
        final taken = _cells[y * _columns + x];
        if (taken != null && taken.any(box.overlaps)) return false;
      }
    }
    for (var y = top; y <= bottom; y++) {
      for (var x = left; x <= right; x++) {
        (_cells[y * _columns + x] ??= []).add(box);
      }
    }
    return true;
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.labels,
    required this.basemap,
    required this.jerusalem,
    required this.city,
    required this.dark,
    required this.relief,
    required this.pins,
    required this.legs,
    required this.center,
    required this.scale,
    required this.colors,
    required this.labelStyle,
  });

  final Basemap? basemap;
  final bool jerusalem;

  /// The painted city under the Jerusalem outlines, once read.
  final ui.Image? city;
  final bool dark;

  /// The relief layers coloured so far, coarsest first.
  final List<(Relief, ui.Image)> relief;
  final List<MapPin> pins;
  final List<MapLeg> legs;
  final Offset center;
  final double scale;
  final _MapColors colors;
  final TextStyle labelStyle;

  /// The names laid out, kept by the map from one frame to the next.
  final _Labels labels;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = colors.sea);
    final halfWidth = size.width / 2 / (_xScale * scale);
    final halfHeight = size.height / 2 / scale;
    final view = Rect.fromLTRB(
      center.dx - halfWidth,
      center.dy - halfHeight,
      center.dx + halfWidth,
      center.dy + halfHeight,
    );
    canvas.save();
    canvas.translate(
      size.width / 2 - center.dx * _xScale * scale,
      size.height / 2 + center.dy * scale,
    );
    canvas.scale(scale);
    // The view in the units the paths are in.
    final ground = Rect.fromLTRB(
      view.left * _xScale,
      -view.bottom,
      view.right * _xScale,
      -view.top,
    );
    void draw(List<(Path, Rect)> shapes, Paint paint) {
      for (final (path, bounds) in shapes) {
        // A level reach of river has bounds of no height, which overlap
        // nothing.
        if (bounds.inflate(1e-6).overlaps(ground)) canvas.drawPath(path, paint);
      }
    }

    final map = basemap;
    if (map != null) {
      final paths = _BasemapPaths.of(map);
      // Filled, not outlined: the detailed Levant is clipped out of a larger
      // shape, and an outline would draw the clip's edges as coast.
      canvas.drawPath(paths.land, Paint()..color = colors.land);
      // The layers in view, zoomed in far enough for, from the finest that
      // covers the whole view: the coarser ones under it would not show.
      final shown = [
        for (final (layer, image) in relief)
          if (scale >= layer.minScale / 2 && layer.overlaps(view))
            (layer, image),
      ];
      var from = 0;
      for (var i = shown.length - 1; i > 0; i--) {
        if (shown[i].$1.covers(view)) {
          from = i;
          break;
        }
      }
      if (shown.length > from) {
        // Over the land only: the elevations run out to sea, and the coast
        // stays crisp.
        canvas
          ..save()
          ..clipPath(paths.land);
        for (final (layer, image) in shown.skip(from)) {
          final [west, south, east, north] = layer.bounds;
          canvas.drawImageRect(
            image,
            Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
            Rect.fromLTRB(west * _xScale, -north, east * _xScale, -south),
            Paint()..filterQuality = FilterQuality.medium,
          );
        }
        canvas.restore();
      }
      if (scale >= _wadiScale) {
        draw(
          paths.wadis,
          Paint()
            ..color = colors.river.withValues(alpha: .55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = .8 / scale
            ..strokeJoin = StrokeJoin.round,
        );
      }
      draw(
        paths.rivers,
        Paint()
          ..color = colors.river
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2 / scale
          ..strokeJoin = StrokeJoin.round,
      );
      // Over the rivers, which run on through the lakes they feed.
      draw(paths.lakes, Paint()..color = colors.sea);
    }
    if (city case final city?) {
      paintJerusalemImage(
        canvas,
        city,
        Rect.fromLTRB(
          jerusalemBounds.left * _xScale,
          -jerusalemBounds.bottom,
          jerusalemBounds.right * _xScale,
          -jerusalemBounds.top,
        ),
        scale: scale,
        dark: dark,
      );
    }

    // The places' ground and courses under every pin: candidates under the
    // likeliest, larger areas under smaller.
    final shaped = [
      ...pins.where((p) => !p.primary),
      ...pins.where((p) => p.primary),
    ];
    for (final pin in shaped) {
      if (pin.area.isEmpty) continue;
      final path = _ShapePaths.of(pin.area).area;
      if (!path.getBounds().overlaps(ground)) {
        continue;
      }
      final strength = pin.strength * (pin.primary ? 1 : .6);
      // A region is the place; a spot's area is only where it may lie.
      final color = pin.isArea ? colors.region : colors.pin;
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(
            alpha: (pin.isArea ? .14 : .07) * strength,
          ),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: (pin.isArea ? .6 : .3) * strength)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (pin.isArea ? 1.5 : 1) / scale
          ..strokeJoin = StrokeJoin.round,
      );
    }
    for (final pin in shaped) {
      if (pin.line.isEmpty) continue;
      canvas.drawPath(
        _CoursePaths.of(pin.line),
        Paint()
          ..color = colors.pin.withValues(
            alpha: .85 * pin.strength * (pin.primary ? 1 : .6),
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = (pin.primary ? 3 : 2) / scale
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    canvas.restore();

    Offset screen(double longitude, double latitude) => Offset(
      size.width / 2 + (longitude - center.dx) * _xScale * scale,
      size.height / 2 - (latitude - center.dy) * scale,
    );
    Offset at(MapPin p) => screen(p.longitude, p.latitude);
    if (jerusalem) {
      paintJerusalem(
        canvas,
        size,
        screen,
        colors.label,
        colors.land,
        scale: scale,
        labelStyle: labelStyle,
        reserved: [
          for (final pin in pins.where((p) => p.label.isNotEmpty))
            Rect.fromLTWH(
              screen(pin.longitude, pin.latitude).dx + 8,
              screen(pin.longitude, pin.latitude).dy - 12,
              180,
              30,
            ),
        ],
      );
    }
    _paintLegs(canvas, size, screen);
    // Candidates under the likeliest locations, so a solid pin is never
    // hidden by a hollow one. A region is named across its ground instead.
    for (final pin in shaped) {
      final point = at(pin);
      if (!(Offset.zero & size).inflate(20).contains(point)) continue;
      final strength = pin.strength;
      if (pin.isArea) {
        // A region with no bounds known: a haze about its position.
        if (pin.area.isEmpty) {
          canvas.drawCircle(
            point,
            14,
            Paint()
              ..color = colors.region.withValues(
                alpha: .22 * strength * (pin.primary ? 1 : .6),
              )
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
          );
        }
        continue;
      }
      if (pin.highlighted) {
        canvas
          ..drawCircle(
            point,
            12,
            Paint()
              ..color = colors.halo.withValues(alpha: .8)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5,
          )
          ..drawCircle(
            point,
            12,
            Paint()
              ..color = colors.route
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5,
          );
      }
      if (pin.primary && !pin.estimated) {
        canvas.drawCircle(point, 7, Paint()..color = colors.pinBorder);
        canvas.drawCircle(
          point,
          5.5,
          Paint()..color = colors.pin.withValues(alpha: strength),
        );
      } else {
        canvas.drawCircle(
          point,
          5,
          Paint()
            ..color = colors.pin.withValues(alpha: strength * .8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }
    // Labels last, over every pin: the likeliest locations' first, then the
    // regions'; one that would overlap a label already drawn is left for
    // zooming in to show.
    labels.styledBy(labelStyle, colors);
    final drawn = _Drawn(size);
    for (final pin in [
      ...pins.where((p) => p.highlighted && !p.isArea),
      ...pins.where((p) => !p.highlighted && p.primary && !p.isArea),
      ...pins.where((p) => !p.highlighted && !p.primary && !p.isArea),
    ]) {
      if (pin.label.isEmpty) continue;
      final point = at(pin);
      if (!(Offset.zero & size).contains(point)) continue;
      final text = labels.of(
        pin.label,
        pin.highlighted
            ? _LabelKind.highlighted
            : pin.primary
            ? _LabelKind.primary
            : _LabelKind.candidate,
      );
      final origin = point + Offset(pin.highlighted ? 15 : 9, -text.height / 2);
      if (!drawn.take((origin & text.size).inflate(1))) continue;
      text.paint(canvas, origin);
    }
    for (final pin in pins.where((p) => p.isArea)) {
      if (pin.label.isEmpty) continue;
      final (longitude, latitude) = pin.area.isEmpty
          ? (pin.longitude, pin.latitude)
          : _ShapePaths.of(pin.area).labelPoint(pin);
      final point = screen(longitude, latitude);
      if (!(Offset.zero & size).contains(point)) continue;
      final text = labels.of(
        pin.label,
        pin.primary ? _LabelKind.region : _LabelKind.candidateRegion,
      );
      final origin = point - Offset(text.width / 2, text.height / 2);
      if (!drawn.take((origin & text.size).inflate(1))) continue;
      text.paint(canvas, origin);
    }
  }

  /// The journey's legs under the pins, in screen space so a line keeps its
  /// width at every zoom: solid over land, dashed over sea, with an arrow
  /// halfway along each pointing the way it goes.
  void _paintLegs(
    Canvas canvas,
    Size size,
    Offset Function(double, double) screen,
  ) {
    if (legs.isEmpty) return;
    final view = (Offset.zero & size).inflate(20);
    final halo = Paint()
      ..color = colors.halo.withValues(alpha: .7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final line = Paint()
      ..color = colors.route
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // With one picked out, the rest fade under it.
    final picking = legs.any((l) => l.highlighted);
    for (final leg in [
      ...legs.where((l) => !l.highlighted),
      ...legs.where((l) => l.highlighted),
    ]) {
      halo
        ..color = colors.halo.withValues(
          alpha: picking && !leg.highlighted ? .35 : .7,
        )
        ..strokeWidth = leg.highlighted ? 7 : 5;
      line
        ..color = (leg.color ?? colors.route).withValues(
          alpha: picking && !leg.highlighted ? .35 : 1,
        )
        ..strokeWidth = leg.highlighted ? 4 : 2.5;
      final roadColor = _roadColor(leg.color, colors);
      final onRoad = Paint()
        ..color = roadColor.withValues(
          alpha: picking && !leg.highlighted ? .35 : 1,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = line.strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final points = [
        for (var i = 0; i + 1 < leg.points.length; i += 2)
          screen(leg.points[i], leg.points[i + 1]),
      ];
      if (points.length < 2) continue;
      final path = Path();
      if (leg.bySea) {
        // Dashes of 7, gaps of 5, carried on from one segment to the next.
        var along = 0.0;
        for (var i = 0; i + 1 < points.length; i++) {
          final a = points[i], b = points[i + 1];
          final length = (b - a).distance;
          if (!view.overlaps(Rect.fromPoints(a, b))) {
            along += length;
            continue;
          }
          var t = 0.0;
          while (t < length) {
            final phase = along % 12;
            final run = phase < 7 ? 7 - phase : 12 - phase;
            final end = math.min(length, t + run);
            if (phase < 7) {
              path
                ..moveTo(
                  a.dx + (b.dx - a.dx) * t / length,
                  a.dy + (b.dy - a.dy) * t / length,
                )
                ..lineTo(
                  a.dx + (b.dx - a.dx) * end / length,
                  a.dy + (b.dy - a.dy) * end / length,
                );
            }
            along += end - t;
            t = end;
          }
        }
      } else {
        path.addPolygon(points, false);
      }
      canvas.drawPath(path, halo);
      final road = leg.road;
      if (leg.bySea ||
          road == null ||
          road.length != points.length - 1 ||
          !road.contains(1)) {
        canvas.drawPath(path, line);
      } else {
        // Across country and on the road, each run in its own colour.
        final across = Path(), along = Path();
        var start = 0;
        for (var i = 1; i <= road.length; i++) {
          if (i < road.length && road[i] == road[start]) continue;
          (road[start] == 1 ? along : across).addPolygon(
            points.sublist(start, i + 1),
            false,
          );
          start = i;
        }
        canvas
          ..drawPath(across, line)
          ..drawPath(along, onRoad);
      }
      // The arrow, at the point halfway along the leg.
      var total = 0.0;
      for (var i = 0; i + 1 < points.length; i++) {
        total += (points[i + 1] - points[i]).distance;
      }
      if (total < 24) continue;
      var rest = total / 2;
      for (var i = 0; i + 1 < points.length; i++) {
        final a = points[i], b = points[i + 1];
        final length = (b - a).distance;
        if (rest > length) {
          rest -= length;
          continue;
        }
        final direction = (b - a) / length;
        final tip = a + direction * rest + direction * 5;
        final normal = Offset(-direction.dy, direction.dx);
        final arrow = Path()
          ..moveTo(tip.dx, tip.dy)
          ..lineTo(
            (tip - direction * 10 + normal * 5.5).dx,
            (tip - direction * 10 + normal * 5.5).dy,
          )
          ..lineTo(
            (tip - direction * 10 - normal * 5.5).dx,
            (tip - direction * 10 - normal * 5.5).dy,
          )
          ..close();
        canvas
          ..drawPath(
            arrow,
            Paint()
              ..color = colors.halo
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..strokeJoin = StrokeJoin.round,
          )
          ..drawPath(
            arrow,
            Paint()
              ..color = line.color
              ..style = PaintingStyle.fill,
          );
        break;
      }
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.basemap != basemap ||
      old.jerusalem != jerusalem ||
      old.city != city ||
      old.dark != dark ||
      !listEquals(old.relief, relief) ||
      old.pins != pins ||
      old.legs != legs ||
      old.center != center ||
      old.scale != scale ||
      old.colors != colors ||
      old.labelStyle != labelStyle;
}
