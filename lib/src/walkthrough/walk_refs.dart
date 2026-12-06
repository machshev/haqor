// The walkthroughs as elements, to be kept in studies, written on in
// commentary and shared: a model; a station on its guided way, or a view of
// the reader's own; one thing of a model seen on its own (an item); and a
// view of an item.
//
// Ids (`ElementRef.id`), which links carry whole:
//   walkthrough  `tabernacle`               the model, from its first station
//                `tabernacle@the-ark`       a station, by its title
//                `tabernacle@x,y,z,yaw,pitch,hidden,n`
//                                           a view: the eye in cubits, its
//                                           turn and tilt in degrees, the
//                                           layers lifted away, and n (night)
//                                           or d (day)
//   walkItem     `tabernacle:ark`           an item, by its part
//                `tabernacle:ark@yaw,pitch,distance`
//                                           an item seen from a side: degrees
//                                           round and above, cubits away

import 'dart:math' as math;

import '../element_ref.dart';
import 'models.dart';
import 'scene.dart';

WalkModel? walkModelById(String id) =>
    allWalkModels.where((m) => m.id == id).firstOrNull;

/// A station's id within its model: its title as a slug.
String walkStationSlug(WalkStation s) => elementSlug(s.title);

/// Where an item is seen from: [yaw] round it and [pitch] above it (radians,
/// as [Camera] turns), [distance] cubits from its middle.
class WalkOrbit {
  const WalkOrbit(this.yaw, this.pitch, this.distance);
  final double yaw, pitch, distance;
}

/// What a walkthrough element opens: [model] at a [station], at a [camera]
/// of the reader's own (with the layers [hidden] and the time of day,
/// [night]), or at its first station.
class WalkView {
  const WalkView(
    this.model, {
    this.station,
    this.camera,
    this.hidden,
    this.night,
  });
  final WalkModel model;
  final int? station;
  final Camera? camera;
  final int? hidden;
  final bool? night;
}

/// What an item element opens: [part] of [model], with what is seen with it
/// ([WalkModel.itemParts]), from [orbit] or the side it is first shown from.
class WalkItemView {
  const WalkItemView(this.model, this.part, {this.orbit});
  final WalkModel model;
  final String part;
  final WalkOrbit? orbit;

  WalkPart get walkPart => model.parts[model.partIndex(part)];
}

// --- making them --------------------------------------------------------------

ElementRef walkthroughElement(WalkModel m) => ElementRef(
  kind: ElementKind.walkthrough.name,
  id: m.id,
  label: m.indexTitle,
  detail: 'Walkthrough',
);

ElementRef walkStationElement(WalkModel m, int station) {
  final s = m.stations[station];
  return ElementRef(
    kind: ElementKind.walkthrough.name,
    id: '${m.id}@${walkStationSlug(s)}',
    label: s.title,
    detail: m.indexTitle,
  );
}

/// A view of the reader's own, as [label] (by default "A view of …").
ElementRef walkViewElement(
  WalkModel m,
  Camera camera, {
  required int hidden,
  required bool night,
  String? label,
}) {
  final p = camera.position;
  final id = [
    _n(p.x),
    _n(p.y),
    _n(p.z),
    _n(_degrees(camera.yaw)),
    _n(_degrees(camera.pitch)),
    '$hidden',
    night ? 'n' : 'd',
  ].join(',');
  return ElementRef(
    kind: ElementKind.walkthrough.name,
    id: '${m.id}@$id',
    label: label ?? 'A view of ${_lower(m.indexTitle)}',
    detail: m.indexTitle,
  );
}

/// [part] of [m] seen on its own, from [orbit] when given.
ElementRef walkItemElement(
  WalkModel m,
  String part, {
  WalkOrbit? orbit,
  String? label,
}) {
  final p = m.parts[m.partIndex(part)];
  final view = orbit == null
      ? ''
      : '@${[_n(_degrees(orbit.yaw)), _n(_degrees(orbit.pitch)), _n(orbit.distance)].join(',')}';
  return ElementRef(
    kind: ElementKind.walkItem.name,
    id: '${m.id}:$part$view',
    label: label ?? p.name,
    detail: m.indexTitle,
  );
}

// --- reading them -------------------------------------------------------------

/// The walkthrough view [element] opens, or null when it is no walkthrough or
/// names a model or station this version does not have.
WalkView? walkViewOf(ElementRef element) {
  if (element.kind != ElementKind.walkthrough.name) return null;
  final at = element.id.indexOf('@');
  final model = walkModelById(
    at < 0 ? element.id : element.id.substring(0, at),
  );
  if (model == null) return null;
  if (at < 0) return WalkView(model);
  final rest = element.id.substring(at + 1);
  if (!rest.contains(',')) {
    final i = model.stations.indexWhere((s) => walkStationSlug(s) == rest);
    return i < 0 ? null : WalkView(model, station: i);
  }
  final f = rest.split(',');
  if (f.length != 7) return null;
  final n = f.take(5).map(double.tryParse).toList();
  final hidden = int.tryParse(f[5]);
  if (n.any((v) => v == null || !v.isFinite) || hidden == null) return null;
  if (f[6] != 'n' && f[6] != 'd') return null;
  return WalkView(
    model,
    camera: Camera(
      position: V3(n[0]!, n[1]!, n[2]!),
      yaw: _radians(n[3]!),
      pitch: _radians(n[4]!).clamp(-1.45, 1.45),
    ),
    hidden: hidden,
    night: f[6] == 'n',
  );
}

/// The item [element] opens, or null when it is no item or names a model or
/// part this version does not have.
WalkItemView? walkItemOf(ElementRef element) {
  if (element.kind != ElementKind.walkItem.name) return null;
  final colon = element.id.indexOf(':');
  if (colon <= 0) return null;
  final model = walkModelById(element.id.substring(0, colon));
  if (model == null) return null;
  final rest = element.id.substring(colon + 1);
  final at = rest.indexOf('@');
  final part = at < 0 ? rest : rest.substring(0, at);
  if (!model.parts.any((p) => p.id == part)) return null;
  if (at < 0) return WalkItemView(model, part);
  final f = rest.substring(at + 1).split(',').map(double.tryParse).toList();
  if (f.length != 3 || f.any((v) => v == null || !v.isFinite) || f[2]! <= 0) {
    return null;
  }
  return WalkItemView(
    model,
    part,
    orbit: WalkOrbit(_radians(f[0]!), _radians(f[1]!), f[2]!),
  );
}

// --- where scripture speaks of them -------------------------------------------

/// An item to be seen at a verse: [part] of [model], spoken of in [passage].
typedef WalkItemAt = ({
  WalkModel model,
  WalkPart part,
  ScripturePassage passage,
});

/// The items whose passages begin at a verse ([book] counted as the reader
/// counts), the passages that tell of them first, then those that speak of
/// them besides. A part drawn alike in two models (the tabernacle and the
/// tabernacle at Sinai) is listed once, from the first.
List<WalkItemAt> walkItemsAt(int book, int chapter, int verse) =>
    _walkItemIndex[(book, chapter, verse)] ?? const [];

final Map<(int, int, int), List<WalkItemAt>> _walkItemIndex = () {
  final index = <(int, int, int), List<WalkItemAt>>{};
  final seen = <String>{};
  for (final model in allWalkModels) {
    for (final part in model.parts) {
      if (model.absentParts.contains(part.id)) continue;
      String key(ScripturePassage p) => '${p.book}:${p.chapter}:${p.verse}';
      final same = '${part.id}|${part.name}|${part.passages.map(key).join()}';
      if (!seen.add(same)) continue;
      for (final p in [...part.passages, ...part.seeAlso]) {
        final list = index.putIfAbsent((p.book, p.chapter, p.verse), () => []);
        if (list.any((i) => i.model == model && i.part.id == part.id)) {
          continue;
        }
        list.add((model: model, part: part, passage: p));
      }
    }
  }
  return index;
}();

// --- helpers --------------------------------------------------------------------

double _degrees(double radians) => radians * 180 / math.pi;
double _radians(double degrees) => degrees * math.pi / 180;

/// [v] to a tenth, without a needless ".0".
String _n(double v) {
  final s = v.toStringAsFixed(1);
  final t = s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  return t == '-0' ? '0' : t;
}

/// "The tabernacle" → "the tabernacle"; names stay as they are.
String _lower(String title) =>
    title.startsWith('The ') ? 'the ${title.substring(4)}' : title;
