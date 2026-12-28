import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rinf/rinf.dart';

import '../bible_data.dart';
import '../bindings/bindings.dart';
import '../element_ref.dart';
import 'element_actions.dart';
import 'multi_select_chip.dart';
import 'name_details.dart';
import 'place_map.dart';
import 'journey_map_legs.dart';

/// The kinds of place the gazetteer narrows to, each gathering OpenBible.info's
/// finer kinds.
enum PlaceKindFilter {
  settlements('Settlements'),
  regions('Regions'),
  water('Water'),
  mountains('Mountains'),
  valleys('Valleys'),
  other('Other');

  const PlaceKindFilter(this.label);

  final String label;

  static PlaceKindFilter of(String kind) => switch (kind) {
    'settlement' ||
    'district in settlement' ||
    'fortification' ||
    'campsite' ||
    'structure' ||
    'gate' ||
    'hall' ||
    'room' => settlements,
    'region' ||
    'island' ||
    'natural area' ||
    'people group' ||
    'field' ||
    'garden' ||
    'forest' => regions,
    'river' ||
    'body of water' ||
    'spring' ||
    'well' ||
    'wadi' ||
    'pool' ||
    'canal' => water,
    'mountain' ||
    'hill' ||
    'mountain range' ||
    'mountain ridge' ||
    'mountain pass' ||
    'cliff' ||
    'promontory' => mountains,
    'valley' => valleys,
    _ => other,
  };
}

/// How the gazetteer orders its places.
enum PlaceOrder { name, mentions }

/// Eden and the ark as Haqor places them (haqor-core's PLACE_OVERRIDES.md,
/// "Eden and the ark"), by TIPNR id or Haqor's own: Eden on Mount Aragats, the
/// garden on its eastern slope, the one river into it and the four heads out of
/// it before the flood, the lands they go around, Assyria, which the Hiddekel
/// goes east of (Genesis 2:14), the mountains of Ararat,
/// where the ark came to rest on the same mountain, and what followed: Noah's
/// altar, vineyard and tomb.
const preFloodPlaces = {
  3429, // Eden
  11030, // the garden of Eden
  3903, // Pishon
  3582, // Havilah, in Colchis
  3531, // Gihon
  10003, // Cush of Eden, on the Araxes
  4069, // Tigris (Hiddekel)
  3486, // Euphrates
  3226, // Assyria, east of which the Hiddekel goes
  3206, // Ararat
  11031, // the resting place of the ark
  11032, // Noah's altar
  11033, // Noah's vineyard
  11034, // Noah's tomb
  11039, // the Sakdrisi gold mine, for Havilah's gold
};

/// The Armenian highlands, where the map shows Eden and the ark, with Cush
/// down the Araxes to the Caspian and Assyria below them: their south-west and
/// north-east corners, each longitude then latitude.
const preFloodFocus = [38.8, 34.8, 49.5, 43.3];

/// The table of the nations (Genesis 10) on the map: the lands of the peoples
/// descended from Noah's sons, each tied to its people in haqor-core's
/// PLACE_OVERRIDES.md ("The table of the nations") or by TIPNR, with the
/// cities of Nimrod's kingdom and the borders the chapter names. By TIPNR id
/// or Haqor's own.
const tableOfNationsPlaces = <int>{
  11053, // Arpachshad
  3216, // Arvad: Arvadites
  3220, // Ashkenaz
  3226, // Assyria: Asshur
  3329, // Beth-togarmah: Togarmah
  3356, // Canaan
  3358, // Caphtor: Caphtorim
  3389, // Cush
  3392, // Cyprus: Elishah, Kittim
  3403, // Dedan
  11058, // Dwelling of Joktan's sons
  3436, // Egypt
  3440, // Elam
  3529, // Gibeon: Hivites
  11035, // Gomer
  3549, // Greece: Javan
  3568, // Hamath: Hamathites
  3583, // Havilah
  11057, // Hadoram
  11045, // Hazarmaveth
  11055, // Hul
  3676, // Jerusalem: Jebusites
  11038, // Land of the Amorites: Amorites
  11042, // Land of the Arkites: Arkites
  11036, // Land of the Hittites: Heth
  11052, // Land of the Casluhim: Casluhim
  11049, // Land of the Girgashites: Girgashites
  11037, // Land of the Hivites: Hivites
  11050, // Land of the Lehabim: Lehabim
  11051, // Land of the Naphtuhim: Naphtuhim
  11044, // Land of the Sinites: Sinites
  11043, // Land of the Zemarites: Zemarites
  3745, // Libya: Put
  11046, // Lud
  3764, // Magog
  11054, // Mash
  3784, // Media: Madai
  3795, // Meshech
  3865, // Ophir
  3870, // Paddan: Aram
  3879, // Pathros: Pathrusim
  3895, // Philistia: Philistine
  3910, // Raamah
  3934, // Rhodes: Dodanim
  11048, // Sabtah
  3957, // Seba
  3986, // Sheba
  11056, // Sheleph
  4011, // Sidon
  4036, // Syria: Aram
  4051, // Tarshish
  11047, // Tiras
  4090, // Tubal
  4097, // Uzal
  3141, // Accad, named in the chapter
  3155, // Admah, named in the chapter
  3255, // Babylon, named in the chapter
  3353, // Calah, named in the chapter
  3355, // Calneh, named in the chapter
  3473, // Erech, named in the chapter
  3506, // Gaza, named in the chapter
  3517, // Gerar, named in the chapter
  3544, // Gomorrah, named in the chapter
  3735, // Lasha, named in the chapter
  3794, // Mesha, named in the chapter
  3857, // Nineveh, named in the chapter
  3931, // Resen, named in the chapter
  3970, // Sephar, named in the chapter
  4000, // Shinar, named in the chapter
  4022, // Sodom, named in the chapter
  4117, // Zeboiim, named in the chapter
};

/// Text as a search compares it: lower case, without Hebrew points and
/// accents, hyphens, spaces or apostrophes, so "beth lehem" finds Beth-lehem
/// and בית לחם finds בֵּית לֶ֫חֶם.
String placeSearchKey(String text) => text.toLowerCase().replaceAll(
  RegExp('[\u0591-\u05C7\u05F3\u05F4\\-\u2010\u2011 \'\u2019]'),
  '',
);

/// The places a passage names, to narrow [PlacesPage] to them.
@immutable
class PlacesPassage {
  const PlacesPassage(this.label, this.placeIds);

  /// The passage, as the filter chip names it: "Genesis 2".
  final String label;
  final Set<int> placeIds;
}

/// Every place with a known position, to search by name in English or
/// Hebrew and narrow by region and kind, on a map and in a list. Tapping a
/// place opens its page.
class PlacesPage extends StatefulWidget {
  const PlacesPage({
    super.key,
    this.useEnglishBookNames = false,
    this.ntSyriac = false,
    this.ntGreek = false,
    this.onNtGreekChanged,
    this.onNavigateToPassage,
    this.bookmarks,
    this.sendRequest,
    this.sendJourneysRequest,
    this.initialJourneyId,
    this.initialJourneyElementId,
    this.initialPassage,
    this.basemap,
  });

  final bool useEnglishBookNames;

  /// Show New Testament verses in Syriac script, as the reader is set to.
  final bool ntSyriac;

  /// Show New Testament verses in Greek, as the reader is set to, and where
  /// a name page's switch between the Greek and the Peshitta is reported.
  final bool ntGreek;
  final ValueChanged<bool>? onNtGreekChanged;
  final void Function(int bookIndex, int chapter, int verse)?
  onNavigateToPassage;
  final NameBookmarks? bookmarks;

  /// Stand in for the signals to Rust, for tests.
  final void Function(GetPlaces)? sendRequest;
  final void Function(GetJourneys)? sendJourneysRequest;

  /// The journey shown first, by id, in place of the list of places.
  final int? initialJourneyId;

  /// The journey to open on, by its element id ([ElementRef.journey]).
  final String? initialJourneyElementId;

  /// The passage whose places are shown first, the others filtered out
  /// until its chip is cleared.
  final PlacesPassage? initialPassage;
  final Basemap? basemap;

  static Future<void> open(
    BuildContext context, {
    bool useEnglishBookNames = false,
    bool ntSyriac = false,
    bool ntGreek = false,
    ValueChanged<bool>? onNtGreekChanged,
    void Function(int bookIndex, int chapter, int verse)? onNavigateToPassage,
    NameBookmarks? bookmarks,
    int? initialJourneyId,
    String? initialJourneyElementId,
    PlacesPassage? initialPassage,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PlacesPage(
        useEnglishBookNames: useEnglishBookNames,
        ntSyriac: ntSyriac,
        ntGreek: ntGreek,
        onNtGreekChanged: onNtGreekChanged,
        onNavigateToPassage: onNavigateToPassage,
        bookmarks: bookmarks,
        initialJourneyId: initialJourneyId,
        initialJourneyElementId: initialJourneyElementId,
        initialPassage: initialPassage,
      ),
    ),
  );

  @override
  State<PlacesPage> createState() => _PlacesPageState();
}

class _PlacesPageState extends State<PlacesPage> {
  /// The NT text a name page was last switched to, for the next one opened.
  late bool _ntGreek = widget.ntGreek;

  void _ntGreekChanged(bool greek) {
    _ntGreek = greek;
    widget.onNtGreekChanged?.call(greek);
  }

  static int _nextRequestId = 1;
  StreamSubscription<RustSignalPack<Places>>? _sub;
  int? _requestId;
  Places? _places;
  StreamSubscription<RustSignalPack<Journeys>>? _journeysSub;
  int? _journeysRequestId;
  List<JourneyEntry> _journeys = const [];

  /// Each place's search keys, its name's first.
  final _keys = <int, List<String>>{};
  final _regionNames = <int, String>{};

  /// The journeys passing each place, in order.
  final _journeysOf = <int, List<JourneyEntry>>{};

  final _search = TextEditingController();
  String _query = '';
  int? _region;

  /// The kinds of place shown, none for all.
  Set<PlaceKindFilter> _kinds = {};
  PlaceOrder _order = PlaceOrder.name;

  /// Whether only Eden and the ark are shown, [preFloodPlaces].
  bool _preFlood = false;

  /// Whether only the table of the nations is shown,
  /// [tableOfNationsPlaces].
  bool _nations = false;

  /// The passage whose places alone are shown, if any.
  late PlacesPassage? _passage = widget.initialPassage;

  /// The journey shown in place of the list of places, if any.
  JourneyEntry? _journey;

  /// The index of the journey's stop picked out, if any.
  int? _stop;

  /// Whether the journey's list scrolls to the picked stop.
  final _stopKeys = <int, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    _journeysSub = Journeys.rustSignalStream.listen((pack) {
      final journeys = pack.message;
      if (!mounted || journeys.requestId != _journeysRequestId) return;
      setState(() {
        _journeys = journeys.journeys;
        _journey ??= _journeys
            .where(
              (j) =>
                  j.id == widget.initialJourneyId ||
                  elementSlug(j.name) == widget.initialJourneyElementId,
            )
            .firstOrNull;
        _journeysOf.clear();
        for (final journey in _journeys) {
          for (final id in {for (final s in journey.stops) s.place.id}) {
            (_journeysOf[id] ??= []).add(journey);
          }
        }
      });
    });
    final journeysRequest = GetJourneys(
      requestId: _journeysRequestId = _nextRequestId++,
    );
    final sendJourneys = widget.sendJourneysRequest;
    if (sendJourneys != null) {
      sendJourneys(journeysRequest);
    } else {
      journeysRequest.sendSignalToRust();
    }
    _sub = Places.rustSignalStream.listen((pack) {
      final places = pack.message;
      if (!mounted || places.requestId != _requestId) return;
      setState(() {
        _places = places;
        _keys
          ..clear()
          ..addAll({
            for (final p in places.places)
              p.place.id: [
                placeSearchKey(p.place.name),
                for (final name in p.otherNames) placeSearchKey(name),
              ],
          });
        _regionNames
          ..clear()
          ..addAll({for (final r in places.regions) r.id: r.name});
      });
    });
    final request = GetPlaces(requestId: _requestId = _nextRequestId++);
    final send = widget.sendRequest;
    if (send != null) {
      send(request);
    } else {
      request.sendSignalToRust();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _journeysSub?.cancel();
    _search.dispose();
    super.dispose();
  }

  /// The places the search and filters leave, in the chosen order; while
  /// searching, those whose name begins with the search first.
  List<PlaceListEntry> _shown(Places places) {
    final query = placeSearchKey(_query);
    final shown = [
      for (final p in places.places)
        if ((_kinds.isEmpty ||
                _kinds.contains(PlaceKindFilter.of(p.location.kind))) &&
            (_region == null || p.regions.contains(_region)) &&
            (!_preFlood || preFloodPlaces.contains(p.place.id)) &&
            (!_nations || tableOfNationsPlaces.contains(p.place.id)) &&
            (_passage == null || _passage!.placeIds.contains(p.place.id)) &&
            (query.isEmpty || _keys[p.place.id]!.any((k) => k.contains(query))))
          p,
    ];
    int rank(PlaceListEntry p) {
      if (query.isEmpty) return 0;
      final keys = _keys[p.place.id]!;
      if (keys.first.startsWith(query)) return 0;
      return keys.any((k) => k.startsWith(query)) ? 1 : 2;
    }

    int mentions(PlaceListEntry p) =>
        p.place.occurrences + p.place.newTestamentVerses;

    final ordered = [for (final (i, p) in shown.indexed) (i, rank(p), p)];
    ordered.sort((a, b) {
      final byRank = a.$2.compareTo(b.$2);
      if (byRank != 0) return byRank;
      if (_order == PlaceOrder.mentions) {
        final byMentions = mentions(b.$3).compareTo(mentions(a.$3));
        if (byMentions != 0) return byMentions;
      }
      return a.$1.compareTo(b.$1);
    });
    return [for (final (_, _, p) in ordered) p];
  }

  void _open(NameSummaryEntry place) => NameDetailsPage.open(
    context,
    id: place.id,
    title: place.name,
    useEnglishBookNames: widget.useEnglishBookNames,
    ntSyriac: widget.ntSyriac,
    ntGreek: _ntGreek,
    onNtGreekChanged: _ntGreekChanged,
    bookmarks: widget.bookmarks,
    onNavigateToPassage: widget.onNavigateToPassage == null
        ? null
        : (book, chapter, verse) {
            Navigator.of(context).maybePop();
            widget.onNavigateToPassage!(book, chapter, verse);
          },
  );

  /// The places on the map: regions drawn as ground only when regions are
  /// asked for or one is chosen, or the map would be all tint.
  List<MapPin> _pins(Places places, List<PlaceListEntry> shown) {
    final region = _region;
    return [
      if (region != null && !_kinds.contains(PlaceKindFilter.regions))
        for (final p in places.places)
          if (p.place.id == region)
            placePin(p.location, label: p.place.name, id: p.place.id),
      for (final p in shown)
        if (
        // A passage's regions are among its places, and so are Eden's and
        // the nations'.
        _passage != null ||
            _preFlood ||
            _nations ||
            _kinds.contains(PlaceKindFilter.regions) ||
            PlaceKindFilter.of(p.location.kind) != PlaceKindFilter.regions)
          // Among all kinds, the seas' outlines would cover the map: a
          // place's ground is drawn once its kind is chosen. Eden's few
          // places have no seas, so their lands are drawn as ground; the
          // nations' lands are many and overlap, so each is a pin.
          _kinds.isEmpty && !_preFlood
              ? placePin(
                  PlaceLocationEntry(
                    latitude: p.location.latitude,
                    longitude: p.location.longitude,
                    confidence: p.location.confidence,
                    kind: p.location.kind,
                    label: p.location.label,
                    area: const [],
                    line: p.location.line,
                    estimated: p.location.estimated,
                  ),
                  label: p.place.name,
                  id: p.place.id,
                )
              : placePin(p.location, label: p.place.name, id: p.place.id),
    ];
  }

  String _subtitle(PlaceListEntry p) {
    final kind = p.location.kind;
    final label = p.location.label;
    return [
      if (kind.isNotEmpty) kind,
      for (final id in p.regions) ?_regionNames[id],
      if (label.isNotEmpty && label != p.place.name) label,
      if (p.location.estimated) 'low certainty',
      if (p.place.occurrences > 0 || p.place.newTestamentVerses > 0)
        namedLabel(p.place.occurrences, p.place.newTestamentVerses),
      ?_onJourneys(p.place.id),
    ].join(' · ');
  }

  /// The journeys passing a place, by name while there are two at most.
  String? _onJourneys(int id) {
    final journeys = _journeysOf[id] ?? const [];
    return switch (journeys.length) {
      0 => null,
      1 || 2 => 'On ${journeys.map((j) => j.name).join(' and ')}',
      final n => 'On $n journeys',
    };
  }

  /// A stop's verse: "Acts 13:4".
  String _verseLabel(JourneyStopEntry stop) =>
      '${bookDisplayName(stop.book - 1, useEnglish: widget.useEnglishBookNames)} '
      '${stop.chapter}:${stop.verse}';

  void _read(JourneyStopEntry stop) {
    Navigator.of(context).maybePop();
    widget.onNavigateToPassage!(stop.book - 1, stop.chapter, stop.verse);
  }

  /// A journey's places on the map, each once, and its legs between the
  /// stops it draws: a stop with no site is passed over.
  (List<MapPin>, List<MapLeg>) _journeyMap(JourneyEntry journey) {
    final drawn = [
      for (final s in journey.stops)
        if (s.drawn) s,
    ];
    final picked = _stop == null ? null : journey.stops[_stop!];
    final at = picked == null ? -1 : drawn.indexOf(picked);
    final seen = <int>{};
    final pins = [
      for (final s in drawn)
        if (seen.add(s.place.id))
          placePin(
            s.location,
            label: s.label,
            id: s.place.id,
            highlighted: picked?.place.id == s.place.id,
          ),
    ];
    final legs = [
      for (final (i, leg) in journeyMapLegs(drawn).indexed)
        i + 1 == at
            ? MapLeg(
                leg.points,
                bySea: leg.bySea,
                estimateSea: leg.estimateSea,
                highlighted: true,
              )
            : leg,
    ];
    return (pins, legs);
  }

  /// The indices of [journey]'s stops drawn on the map.
  List<int> _drawnStops(JourneyEntry journey) => [
    for (final (i, s) in journey.stops.indexed)
      if (s.drawn) i,
  ];

  /// The drawn stop before (or after) the picked one; from none, the first.
  int? _neighbour(JourneyEntry journey, {required bool back}) {
    final drawn = _drawnStops(journey);
    final now = _stop;
    if (now == null) return back ? null : drawn.firstOrNull;
    return back
        ? drawn.lastWhere((i) => i < now, orElse: () => -1).nullIfNegative
        : drawn.firstWhere((i) => i > now, orElse: () => -1).nullIfNegative;
  }

  /// Picks [to], keeping its tile in view.
  void _pickStop(int to) {
    setState(() => _stop = to);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final tile = _stopKeys[to]?.currentContext;
      if (tile != null && tile.mounted) {
        Scrollable.ensureVisible(
          tile,
          alignment: .5,
          duration: const Duration(milliseconds: 200),
        );
      }
    });
  }

  /// The picked stop and the drawn stop before it: what the map fits.
  List<double>? _journeyFocus(JourneyEntry journey) {
    final at = _stop;
    if (at == null || !journey.stops[at].drawn) return null;
    final before = _drawnStops(
      journey,
    ).lastWhere((i) => i < at, orElse: () => -1);
    return [
      for (final s in [
        if (before >= 0) journey.stops[before],
        journey.stops[at],
      ]) ...[s.location.longitude, s.location.latitude],
    ];
  }

  /// A journey's stops in order, under what it is.
  Widget _journeyList(JourneyEntry journey) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final query = placeSearchKey(_query);
    final stops = [
      for (final (i, s) in journey.stops.indexed)
        if (query.isEmpty ||
            placeSearchKey(s.label).contains(query) ||
            (_keys[s.place.id] ?? const []).any((k) => k.contains(query)))
          (i, s),
    ];
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: Text(journey.summary, style: theme.textTheme.bodyMedium),
        ),
        ElementActions(
          element: ElementRef.journey(name: journey.name, detail: 'Journey'),
          compact: true,
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        ),
        for (final (i, s) in stops)
          KeyedSubtree(
            key: _stopKeys.putIfAbsent(i, GlobalKey.new),
            child: ListTile(
              key: ValueKey('stop-$i'),
              selected: _stop == i,
              leading: CircleAvatar(
                radius: 14,
                backgroundColor: s.drawn
                    ? scheme.primaryContainer
                    : scheme.surfaceContainerHighest,
                foregroundColor: s.drawn
                    ? scheme.onPrimaryContainer
                    : scheme.onSurfaceVariant,
                child: Text('${i + 1}', style: theme.textTheme.labelMedium),
              ),
              title: Text(s.label),
              subtitle: Text(
                [
                  [
                    if (s.label != s.place.name) s.place.name,
                    _verseLabel(s),
                    if (s.bySea) 'by sea · estimated course',
                    if (!s.drawn) 'not on the map',
                    if (s.drawn && s.location.estimated) 'low certainty',
                  ].join(' · '),
                  if (s.note.isNotEmpty) s.note,
                ].join('\n'),
              ),
              isThreeLine: s.note.isNotEmpty,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    key: ValueKey('stop-details-$i'),
                    icon: const Icon(Icons.info_outline),
                    tooltip: 'About ${s.label}',
                    onPressed: () => _open(s.place),
                  ),
                  if (widget.onNavigateToPassage != null)
                    IconButton(
                      icon: const Icon(Icons.menu_book_outlined),
                      tooltip: 'Read ${_verseLabel(s)}',
                      onPressed: () => _read(s),
                    ),
                ],
              ),
              onTap: () =>
                  _stop == i ? setState(() => _stop = null) : _pickStop(i),
            ),
          ),
      ],
    );
  }

  /// The journey filter: none, or one journey, the Old Testament's before
  /// the New's.
  Widget _journeyButton() {
    final journey = _journey;
    final theme = Theme.of(context);
    Widget heading(String text) => Text(
      text,
      style: theme.textTheme.labelMedium?.copyWith(
        color: theme.colorScheme.primary,
      ),
    );
    final old = [
      for (final j in _journeys)
        if (j.stops.first.book < 40) j,
    ];
    final newer = [
      for (final j in _journeys)
        if (j.stops.first.book >= 40) j,
    ];
    return PopupMenuButton<int>(
      key: const ValueKey('places-journey'),
      tooltip: 'Journeys',
      enabled: _journeys.isNotEmpty,
      onSelected: (id) => setState(() {
        _journey = id < 0 ? null : _journeys.firstWhere((j) => j.id == id);
        _stop = null;
      }),
      itemBuilder: (_) => [
        CheckedPopupMenuItem(
          value: -1,
          checked: journey == null,
          child: const Text('No journey'),
        ),
        for (final (title, journeys) in [
          ('Old Testament', old),
          ('New Testament', newer),
        ])
          if (journeys.isNotEmpty) ...[
            const PopupMenuDivider(),
            PopupMenuItem(enabled: false, height: 32, child: heading(title)),
            for (final j in journeys)
              CheckedPopupMenuItem(
                value: j.id,
                checked: journey?.id == j.id,
                child: Text(j.name),
              ),
          ],
      ],
      child: Chip(
        avatar: const Icon(Icons.route, size: 18),
        label: Text(journey?.name ?? 'Journeys'),
        backgroundColor: journey == null
            ? null
            : theme.colorScheme.secondaryContainer,
        onDeleted: journey == null
            ? null
            : () => setState(() {
                _journey = null;
                _stop = null;
              }),
        deleteButtonTooltipMessage: 'No journey',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final places = _places;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bible places'),
        actions: [
          PopupMenuButton<PlaceOrder>(
            key: const ValueKey('places-order'),
            icon: const Icon(Icons.sort),
            tooltip: 'Order',
            onSelected: (order) => setState(() => _order = order),
            itemBuilder: (_) => [
              CheckedPopupMenuItem(
                value: PlaceOrder.name,
                checked: _order == PlaceOrder.name,
                child: const Text('By name'),
              ),
              CheckedPopupMenuItem(
                value: PlaceOrder.mentions,
                checked: _order == PlaceOrder.mentions,
                child: const Text('Most named first'),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: places == null
            ? const Center(child: CircularProgressIndicator())
            : places.places.isEmpty
            ? const Center(child: Text('No places are known to this build.'))
            : _body(places),
      ),
    );
  }

  Widget _body(Places places) {
    final theme = Theme.of(context);
    final journey = _journey;
    final shown = _shown(places);
    final (pins, legs) = journey == null
        ? (_pins(places, shown), const <MapLeg>[])
        : _journeyMap(journey);
    final map = PlaceMap(
      basemap: widget.basemap,
      pins: pins,
      legs: legs,
      focus: journey != null
          ? _journeyFocus(journey)
          : _preFlood
          ? preFloodFocus
          : null,
      fitFocus: journey != null || _preFlood,
      onPinTap: (pin) => _open(
        journey == null
            ? places.places.firstWhere((p) => p.place.id == pin.id).place
            : journey.stops.firstWhere((s) => s.place.id == pin.id).place,
      ),
    );
    final list = journey != null
        ? _journeyList(journey)
        : shown.isEmpty
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'No place matches.',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          )
        : ListView.builder(
            itemCount: shown.length,
            itemBuilder: (context, i) {
              final p = shown[i];
              return ListTile(
                key: ValueKey('place-${p.place.id}'),
                leading: Icon(
                  PlaceKindFilter.of(p.location.kind) == PlaceKindFilter.regions
                      ? Icons.terrain_outlined
                      : Icons.place_outlined,
                ),
                title: Text(p.place.name),
                subtitle: Text(_subtitle(p)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(p.place),
              );
            },
          );
    final controls = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: TextField(
            key: const ValueKey('places-search'),
            controller: _search,
            decoration: InputDecoration(
              hintText: 'Search places, in English or Hebrew',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      tooltip: 'Clear',
                      onPressed: () => setState(() {
                        _search.clear();
                        _query = '';
                      }),
                    ),
              isDense: true,
              border: const OutlineInputBorder(),
            ),
            onChanged: (text) => setState(() => _query = text),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              _journeyButton(),
              // A journey's stops are its own; the filters are for places.
              if (journey == null) ...[
                if (_passage case final passage?)
                  InputChip(
                    key: const ValueKey('places-passage'),
                    avatar: const Icon(Icons.menu_book_outlined),
                    label: Text('In ${passage.label}'),
                    tooltip: 'The places named in ${passage.label}',
                    selected: true,
                    showCheckmark: false,
                    onPressed: () {},
                    onDeleted: () => setState(() => _passage = null),
                    deleteButtonTooltipMessage: 'All places',
                  ),
                _regionButton(places),
                MultiSelectChip<PlaceKindFilter>(
                  key: const ValueKey('places-kinds'),
                  icon: Icons.category_outlined,
                  options: [
                    for (final kind in PlaceKindFilter.values)
                      MultiSelectOption(kind, kind.label),
                  ],
                  selected: _kinds,
                  onChanged: (kinds) => setState(() => _kinds = kinds),
                  allLabel: 'All kinds',
                  plural: (n) => '$n kinds',
                ),
                FilterChip(
                  key: const ValueKey('places-pre-flood'),
                  avatar: const Icon(Icons.water_outlined),
                  label: const Text('Eden and the ark'),
                  tooltip:
                      'Eden on Mount Aragats, its four rivers before the '
                      'flood, and where the ark came to rest',
                  selected: _preFlood,
                  onSelected: (on) => setState(() {
                    _preFlood = on;
                    if (on) _nations = false;
                  }),
                ),
                FilterChip(
                  key: const ValueKey('places-nations'),
                  avatar: const Icon(Icons.public_outlined),
                  label: const Text('Table of the nations'),
                  tooltip:
                      'The lands of the peoples descended from Noah\'s sons '
                      '(Genesis 10)',
                  selected: _nations,
                  onSelected: (on) => setState(() {
                    _nations = on;
                    if (on) _preFlood = false;
                  }),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 8, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  journey != null
                      ? '${journey.stops.length} stops'
                      : '${shown.length} place${shown.length == 1 ? '' : 's'}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (journey != null) ...[
                for (final back in [true, false])
                  IconButton(
                    key: ValueKey(back ? 'journey-back' : 'journey-next'),
                    visualDensity: VisualDensity.compact,
                    icon: Icon(back ? Icons.chevron_left : Icons.chevron_right),
                    tooltip: back ? 'Previous stop' : 'Next stop',
                    onPressed: switch (_neighbour(journey, back: back)) {
                      final int to => () => _pickStop(to),
                      null => null,
                    },
                  ),
              ],
            ],
          ),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 840) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: map),
              const VerticalDivider(width: 1),
              SizedBox(
                width: 400,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    controls,
                    Expanded(child: list),
                  ],
                ),
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            controls,
            Expanded(flex: 2, child: map),
            const Divider(height: 1),
            Expanded(flex: 3, child: list),
          ],
        );
      },
    );
  }

  /// The region filter: all, or one region of a group, the groups in the
  /// order Rust gives them.
  Widget _regionButton(Places places) {
    final region = _region;
    final groups = <String, List<PlaceRegionEntry>>{};
    for (final r in places.regions) {
      (groups[r.group] ??= []).add(r);
    }
    final theme = Theme.of(context);
    return PopupMenuButton<int>(
      key: const ValueKey('places-region'),
      tooltip: 'Region',
      onSelected: (id) => setState(() => _region = id < 0 ? null : id),
      itemBuilder: (_) => [
        CheckedPopupMenuItem(
          value: -1,
          checked: region == null,
          child: const Text('All regions'),
        ),
        for (final MapEntry(key: group, value: regions) in groups.entries) ...[
          const PopupMenuDivider(),
          PopupMenuItem(
            enabled: false,
            height: 32,
            child: Text(
              group,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          for (final r in regions)
            CheckedPopupMenuItem(
              value: r.id,
              checked: region == r.id,
              child: Text(r.name),
            ),
        ],
      ],
      // The menu opens on a tap; the chip only shows the choice.
      child: Chip(
        avatar: const Icon(Icons.public, size: 18),
        label: Text(
          region == null ? 'All regions' : _regionNames[region] ?? 'Region',
        ),
        backgroundColor: region == null
            ? null
            : theme.colorScheme.secondaryContainer,
        onDeleted: region == null ? null : () => setState(() => _region = null),
        deleteButtonTooltipMessage: 'All regions',
      ),
    );
  }
}

extension on int {
  /// This, or null where it is negative: a search that found nothing.
  int? get nullIfNegative => this < 0 ? null : this;
}
