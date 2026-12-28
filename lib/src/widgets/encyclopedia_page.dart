import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rinf/rinf.dart';

import '../bible_data.dart';
import '../bindings/bindings.dart';
import 'multi_select_chip.dart';
import 'name_details.dart';
import 'places_page.dart' show placeSearchKey;

/// The sections of the encyclopedia, in the order they show, each a category
/// the records are filed under ([EncyclopediaEntry.category]).
enum EncyclopediaSection {
  god('God', 'God', Icons.light_mode_outlined),
  falseGods('False gods', 'False god', Icons.not_interested_outlined),
  angels('Angels', 'Angel', Icons.flare_outlined),
  animals('Animals', 'Animal', Icons.pets_outlined),
  groups('Groups and parties', 'Group', Icons.groups_outlined),
  times('Months and feasts', 'Time', Icons.calendar_month_outlined),
  music('Music and song', 'Musical', Icons.music_note_outlined),
  stars('Stars', 'Star', Icons.star_outline),
  titles('Titles', 'Title', Icons.badge_outlined),
  other('Other things', 'Other', Icons.category_outlined);

  const EncyclopediaSection(this.label, this.category, this.icon);

  final String label;

  /// [EncyclopediaEntry.category] as Rust sends it.
  final String category;
  final IconData icon;

  static EncyclopediaSection of(String category) =>
      values.firstWhere((s) => s.category == category, orElse: () => other);
}

/// How the encyclopedia orders its entries: under a heading for each section,
/// or in one list.
enum EncyclopediaOrder { section, name, mentions, appearance }

/// Everything the Bible names that is neither a person nor a place: God, the
/// false gods, angels, animals, feasts and months, musical terms, stars, parties and the rest,
/// to search by name in English or Hebrew and narrow by section. Tapping an
/// entry opens its page.
class EncyclopediaPage extends StatefulWidget {
  const EncyclopediaPage({
    super.key,
    this.useEnglishBookNames = false,
    this.ntSyriac = false,
    this.ntGreek = false,
    this.onNtGreekChanged,
    this.onNavigateToPassage,
    this.bookmarks,
    this.sendRequest,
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

  /// Stands in for the signal to Rust, for tests.
  final void Function(GetEncyclopedia)? sendRequest;

  static Future<void> open(
    BuildContext context, {
    bool useEnglishBookNames = false,
    bool ntSyriac = false,
    bool ntGreek = false,
    ValueChanged<bool>? onNtGreekChanged,
    void Function(int bookIndex, int chapter, int verse)? onNavigateToPassage,
    NameBookmarks? bookmarks,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => EncyclopediaPage(
        useEnglishBookNames: useEnglishBookNames,
        ntSyriac: ntSyriac,
        ntGreek: ntGreek,
        onNtGreekChanged: onNtGreekChanged,
        onNavigateToPassage: onNavigateToPassage,
        bookmarks: bookmarks,
      ),
    ),
  );

  @override
  State<EncyclopediaPage> createState() => _EncyclopediaPageState();
}

class _EncyclopediaPageState extends State<EncyclopediaPage> {
  /// The NT text a name page was last switched to, for the next one opened.
  late bool _ntGreek = widget.ntGreek;

  void _ntGreekChanged(bool greek) {
    _ntGreek = greek;
    widget.onNtGreekChanged?.call(greek);
  }

  static int _nextRequestId = 1;
  StreamSubscription<RustSignalPack<Encyclopedia>>? _sub;
  int? _requestId;
  List<EncyclopediaEntry>? _entries;

  /// Each entry's search keys, its name's first.
  final _keys = <int, List<String>>{};

  final _search = TextEditingController();
  String _query = '';

  /// The sections shown, none for all.
  Set<EncyclopediaSection> _sections = {};
  EncyclopediaOrder _order = EncyclopediaOrder.section;

  @override
  void initState() {
    super.initState();
    _sub = Encyclopedia.rustSignalStream.listen((pack) {
      final reply = pack.message;
      if (!mounted || reply.requestId != _requestId) return;
      setState(() {
        _entries = reply.entries;
        _keys
          ..clear()
          ..addAll({
            for (final e in reply.entries)
              e.name.id: [
                placeSearchKey(e.name.name),
                for (final name in e.otherNames) placeSearchKey(name),
              ],
          });
      });
    });
    final request = GetEncyclopedia(requestId: _requestId = _nextRequestId++);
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
    _search.dispose();
    super.dispose();
  }

  /// The entries the search and filter leave, in the chosen order; while
  /// searching, those whose name begins with the search first.
  List<EncyclopediaEntry> _shown(List<EncyclopediaEntry> entries) {
    final query = placeSearchKey(_query);
    int rank(EncyclopediaEntry e) {
      if (query.isEmpty) return 0;
      final keys = _keys[e.name.id]!;
      if (keys.first.startsWith(query)) return 0;
      return keys.any((k) => k.startsWith(query)) ? 1 : 2;
    }

    /// Where it is first named, in the Bible's order; the unknown last.
    int appearance(EncyclopediaEntry e) => e.firstBook == 0
        ? 1 << 30
        : (e.firstBook << 16) | (e.firstChapter << 8) | e.firstVerse;
    int mentions(EncyclopediaEntry e) =>
        e.name.occurrences + e.name.newTestamentVerses;
    int section(EncyclopediaEntry e) =>
        EncyclopediaSection.of(e.category).index;

    final ordered = [
      for (final (i, e) in entries.indexed)
        if ((_sections.isEmpty ||
                _sections.contains(EncyclopediaSection.of(e.category))) &&
            (query.isEmpty || _keys[e.name.id]!.any((k) => k.contains(query))))
          (i, rank(e), e),
    ];
    ordered.sort((a, b) {
      // Sections stay whole, the best matches first within each.
      if (_order == EncyclopediaOrder.section) {
        final bySection = section(a.$3).compareTo(section(b.$3));
        if (bySection != 0) return bySection;
      }
      final byRank = a.$2.compareTo(b.$2);
      if (byRank != 0) return byRank;
      final byOrder = switch (_order) {
        EncyclopediaOrder.section || EncyclopediaOrder.name => 0,
        EncyclopediaOrder.mentions => mentions(b.$3).compareTo(mentions(a.$3)),
        EncyclopediaOrder.appearance => appearance(
          a.$3,
        ).compareTo(appearance(b.$3)),
      };
      // Rust sends them by name.
      return byOrder != 0 ? byOrder : a.$1.compareTo(b.$1);
    });
    return [for (final (_, _, e) in ordered) e];
  }

  void _open(NameSummaryEntry name) => NameDetailsPage.open(
    context,
    id: name.id,
    title: name.name,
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

  String _subtitle(EncyclopediaEntry e) {
    final facts = [
      if (e.firstBook > 0)
        'First named in '
            '${bookDisplayName(e.firstBook - 1, useEnglish: widget.useEnglishBookNames)} '
            '${e.firstChapter}:${e.firstVerse}',
      if (e.name.occurrences > 0 || e.name.newTestamentVerses > 0)
        namedLabel(e.name.occurrences, e.name.newTestamentVerses),
    ].join(' · ');
    return [
      if (e.name.description.isNotEmpty) e.name.description,
      if (facts.isNotEmpty) facts,
    ].join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final entries = _entries;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bible encyclopedia'),
        actions: [
          PopupMenuButton<EncyclopediaOrder>(
            key: const ValueKey('encyclopedia-order'),
            icon: const Icon(Icons.sort),
            tooltip: 'Order',
            onSelected: (order) => setState(() => _order = order),
            itemBuilder: (_) => [
              for (final (order, label) in [
                (EncyclopediaOrder.section, 'By section'),
                (EncyclopediaOrder.name, 'By name'),
                (EncyclopediaOrder.mentions, 'Most named first'),
                (
                  EncyclopediaOrder.appearance,
                  'In the order the Bible names them',
                ),
              ])
                CheckedPopupMenuItem(
                  value: order,
                  checked: _order == order,
                  child: Text(label),
                ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: entries == null
            ? const Center(child: CircularProgressIndicator())
            : entries.isEmpty
            ? const Center(child: Text('No entries are known to this build.'))
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 840),
                  child: _body(entries),
                ),
              ),
      ),
    );
  }

  Widget _body(List<EncyclopediaEntry> entries) {
    final theme = Theme.of(context);
    final shown = _shown(entries);
    // The rows of the list: a section's heading, then its entries.
    final rows = <Object>[];
    EncyclopediaSection? last;
    for (final e in shown) {
      final section = EncyclopediaSection.of(e.category);
      if (_order == EncyclopediaOrder.section && section != last) {
        rows.add(section);
        last = section;
      }
      rows.add(e);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: TextField(
            key: const ValueKey('encyclopedia-search'),
            controller: _search,
            decoration: InputDecoration(
              hintText: 'Search, in English or Hebrew',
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
              MultiSelectChip<EncyclopediaSection>(
                key: const ValueKey('encyclopedia-sections'),
                icon: Icons.category_outlined,
                options: [
                  for (final section in EncyclopediaSection.values)
                    MultiSelectOption(section, section.label),
                ],
                selected: _sections,
                onChanged: (sections) => setState(() => _sections = sections),
                allLabel: 'All sections',
                plural: (n) => '$n sections',
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 8, 4),
          child: Text(
            '${shown.length} ${shown.length == 1 ? 'entry' : 'entries'}',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: rows.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Nothing matches.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: rows.length,
                  itemBuilder: (context, i) => switch (rows[i]) {
                    final EncyclopediaSection section => Padding(
                      key: ValueKey('encyclopedia-${section.name}'),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                      child: Text(
                        section.label,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    final EncyclopediaEntry e => ListTile(
                      key: ValueKey('entry-${e.name.id}'),
                      leading: Icon(EncyclopediaSection.of(e.category).icon),
                      title: Text(e.name.name),
                      subtitle: Text(
                        _subtitle(e),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      isThreeLine: e.name.description.isNotEmpty,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _open(e.name),
                    ),
                    _ => const SizedBox.shrink(),
                  },
                ),
        ),
      ],
    );
  }
}
