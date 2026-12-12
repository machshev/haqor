import 'models.dart';
import 'walk_refs.dart';

enum WalkCollection {
  camp('Tabernacle and camp'),
  city('Jerusalem and temple'),
  places('Places and landscapes'),
  events('Biblical events'),
  visions('Prophetic visions'),
  objects('Objects and furnishings');

  const WalkCollection(this.label);
  final String label;
}

// Narrative order, without assigning historical dates to visions.
const _order = [
  'eden',
  'ark',
  'tabernacle',
  'tabernacle-sinai',
  'tabernacle-kadesh',
  'tabernacle-moab',
  'tabernacle-shiloh',
  'david',
  'tabernacle-gibeon',
  'solomon',
  'hezekiah',
  'daniel',
  'daniel-dura',
  'ezekielVision',
  'ezekiel',
  'daniel-sea',
  'daniel-ulai',
  'daniel-weeks',
  'nehemiah',
  'herod',
  'daniel-jerusalem',
  'herodToday',
];

WalkCollection _collection(String id) {
  if (id.startsWith('tabernacle')) return WalkCollection.camp;
  if (id == 'daniel-dura') return WalkCollection.events;
  if (id.startsWith('ezekiel') ||
      (id.startsWith('daniel') && id != 'daniel-jerusalem')) {
    return WalkCollection.visions;
  }
  if (const {
    'david',
    'solomon',
    'hezekiah',
    'nehemiah',
    'herod',
    'herodToday',
    'daniel-jerusalem',
  }.contains(id)) {
    return WalkCollection.city;
  }
  return WalkCollection.places;
}

// Link to the narrative quoted at each stop. A shared prop (the door of
// the tent, for example) often has an entirely different source passage.
const _stories = {
  'ark': {"Noah's altar": ScripturePassage(ScripturePassage.genesis, 8, 20)},
  'tabernacle': {
    'The seventy elders round the tent': ScripturePassage(
      ScripturePassage.numbers,
      11,
      24,
    ),
    'Miriam, Aaron and Moses at the door': ScripturePassage(
      ScripturePassage.numbers,
      12,
      5,
    ),
    'Miriam white as snow': ScripturePassage(ScripturePassage.numbers, 12, 10),
    'Korah’s company with their censers': ScripturePassage(
      ScripturePassage.numbers,
      16,
      18,
      19,
    ),
    'The twelve rods before the testimony': ScripturePassage(
      ScripturePassage.numbers,
      17,
      22,
    ),
    'Aaron’s rod that budded': ScripturePassage(
      ScripturePassage.numbers,
      17,
      23,
    ),
  },
  'tabernacle-sinai': {
    'Willing hearts bring the offering': ScripturePassage(
      ScripturePassage.exodus,
      35,
      22,
    ),
    'Much more than enough': ScripturePassage(
      ScripturePassage.exodus,
      36,
      5,
      6,
    ),
    'Bezalel and Oholiab at the work': ScripturePassage(
      ScripturePassage.exodus,
      36,
      1,
    ),
    'The work brought to Moses': ScripturePassage(
      ScripturePassage.exodus,
      39,
      43,
    ),
    'The cloud taken up': ScripturePassage(ScripturePassage.numbers, 10, 11),
    'The ark covered with the veil': ScripturePassage(
      ScripturePassage.numbers,
      4,
      5,
    ),
    'The holy vessels covered': ScripturePassage(
      ScripturePassage.numbers,
      4,
      7,
      8,
    ),
    'Gershon’s charge': ScripturePassage(ScripturePassage.numbers, 4, 24, 25),
    'Merari’s charge': ScripturePassage(ScripturePassage.numbers, 4, 31),
    'The sons of Kohath bear the holy things': ScripturePassage(
      ScripturePassage.numbers,
      7,
      9,
    ),
    'The camps set forward': ScripturePassage(
      ScripturePassage.numbers,
      10,
      14,
      25,
    ),
    'Rise up, Yahweh': ScripturePassage(ScripturePassage.numbers, 10, 35),
  },
  'tabernacle-kadesh': {
    'The spies return': ScripturePassage(ScripturePassage.numbers, 13, 26),
    'The glory in the tent of meeting': ScripturePassage(
      ScripturePassage.numbers,
      14,
      10,
    ),
    'The waters of Meribah': ScripturePassage(
      ScripturePassage.numbers,
      20,
      8,
      13,
    ),
    'Messengers to the king of Edom': ScripturePassage(
      ScripturePassage.numbers,
      20,
      16,
      17,
    ),
  },
  'tabernacle-moab': {
    'Weeping at the door of the tent': ScripturePassage(
      ScripturePassage.numbers,
      25,
      6,
    ),
    'The daughters of Zelophehad': ScripturePassage(
      ScripturePassage.numbers,
      27,
      2,
    ),
    'A memorial before Yahweh': ScripturePassage(
      ScripturePassage.numbers,
      31,
      54,
    ),
    'The pillar of cloud over the door': ScripturePassage(
      ScripturePassage.deuteronomy,
      31,
      14,
      15,
    ),
    'The house upon the wall': ScripturePassage(
      ScripturePassage.joshua,
      2,
      15,
      18,
    ),
    'Around Jericho': ScripturePassage(ScripturePassage.joshua, 6, 3, 16),
    'The wall falls': ScripturePassage(ScripturePassage.joshua, 6, 20),
  },
  'tabernacle-shiloh': {
    'The lots before Yahweh': ScripturePassage(ScripturePassage.joshua, 19, 51),
    'Hannah at the house of Yahweh': ScripturePassage(
      ScripturePassage.samuel1,
      1,
      9,
      10,
    ),
    'Ere the lamp of God went out': ScripturePassage(
      ScripturePassage.samuel1,
      3,
      3,
      4,
    ),
  },
  'david': {
    'David’s altar': ScripturePassage(ScripturePassage.samuel2, 24, 25),
  },
  'tabernacle-gibeon': {
    'A thousand burnt offerings': ScripturePassage(
      ScripturePassage.chronicles2,
      1,
      6,
    ),
  },
  'solomon': {
    'The glory fills the house': ScripturePassage(
      ScripturePassage.chronicles2,
      7,
      1,
    ),
  },
  'hezekiah': {
    'The camp of the Assyrians': ScripturePassage(
      ScripturePassage.kings2,
      19,
      35,
    ),
  },
  'daniel-dura': {
    'The rulers of the provinces gathered': ScripturePassage(
      ScripturePassage.daniel,
      3,
      3,
    ),
    'Fall down and worship': ScripturePassage(ScripturePassage.daniel, 3, 5, 7),
    'Heated seven times more': ScripturePassage(
      ScripturePassage.daniel,
      3,
      19,
      23,
    ),
    'Four men loose in the fire': ScripturePassage(
      ScripturePassage.daniel,
      3,
      24,
      25,
    ),
    'Come forth, and come hither': ScripturePassage(
      ScripturePassage.daniel,
      3,
      26,
      27,
    ),
  },
  'nehemiah': {
    'The valley gate by night': ScripturePassage(
      ScripturePassage.nehemiah,
      2,
      13,
    ),
  },
};

class WalkEntry {
  WalkEntry(this.model, {this.station, this.part, this.story});
  final WalkModel model;
  final int? station;
  final ScripturePassage? story;
  final WalkPart? part;
  WalkStation? get stop => station == null ? null : model.stations[station!];
  String get id => part != null
      ? '${model.id}-item-${part!.id}'
      : stop != null
      ? '${model.id}-event-${walkStationSlug(stop!)}'
      : model.id;
  String get asset => 'assets/walkthroughs/$id.png';
  String get scene => switch (model.id) {
    'daniel' || 'daniel-dura' || 'daniel-jerusalem' => model.siteName,
    _ => model.indexTitle,
  };
  String get title => part?.name ?? stop?.title ?? scene;
  // The generic camp contains wilderness episodes both before and
  // after the spies return. Interleave them with the site-specific stops.
  int get _phase {
    final p = story;
    var phase = _order.indexOf(model.id) * 2;
    if (model.id == 'tabernacle' && p != null) {
      phase =
          _order.indexOf('tabernacle-kadesh') * 2 + (p.chapter < 13 ? -1 : 1);
    }
    if (model.id == 'tabernacle-kadesh' && p != null && p.chapter >= 20) {
      phase += 1;
    }
    return phase;
  }

  static int chronological(WalkEntry a, WalkEntry b) {
    final phase = a._phase.compareTo(b._phase);
    if (phase != 0) return phase;
    final left = a.story, right = b.story;
    if (left == null) return right == null ? 0 : -1;
    if (right == null) return 1;
    final book = left.book.compareTo(right.book);
    if (book != 0) return book;
    final chapter = left.chapter.compareTo(right.chapter);
    return chapter == 0 ? left.verse.compareTo(right.verse) : chapter;
  }

  WalkCollection get origin => _collection(model.id);
  bool inCollection(WalkCollection c) {
    if (part != null) return c == WalkCollection.objects;
    if (stop != null) return c == WalkCollection.events;
    return origin == c ||
        (c == WalkCollection.places && origin != WalkCollection.visions) ||
        (c == WalkCollection.events && model.id == 'daniel-jerusalem');
  }

  late final List<WalkPart> parts = part != null
      ? [part!]
      : stop != null
      ? [for (final id in stop!.parts) model.parts[model.partIndex(id)]]
      : model.parts.where((p) => !model.absentParts.contains(p.id)).toList();
  late final passages = story != null
      ? [story!]
      : [
          for (final p in parts) ...p.passages,
          for (final p in parts) ...p.seeAlso,
        ];
}

List<WalkEntry> walkCatalogue(Iterable<WalkModel> models) {
  final sites = models.toList()
    ..sort((a, b) => _order.indexOf(a.id).compareTo(_order.indexOf(b.id)));
  final seen = <String>{};
  final entries = <WalkEntry>[];
  for (final m in sites) {
    final scene = WalkEntry(m);
    entries.add(scene);
    final stories = _stories[m.id];
    if (stories != null) {
      for (final story in stories.entries) {
        entries.add(
          WalkEntry(m, station: m.stationIndex(story.key), story: story.value),
        );
      }
    }
    for (final p in scene.parts) {
      if (seen.add(
        '${p.id}|${p.name}|${p.passages.map((r) => "${r.book}.${r.chapter}.${r.verse}.${r.lastVerse}").join(",")}',
      )) {
        entries.add(WalkEntry(m, part: p));
      }
    }
  }
  return entries;
}
