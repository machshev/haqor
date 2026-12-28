import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rinf/rinf.dart';

import '../bible_data.dart';
import '../bindings/bindings.dart';
import 'line_of_christ_page.dart';
import 'multi_select_chip.dart';
import 'name_details.dart';
import 'places_page.dart' show placeSearchKey;

/// The sorts of person the directory narrows to, as TIPNR files them
/// ([PersonListEntry.sort]).
enum PersonSortFilter {
  men('Men', 'man'),
  women('Women', 'woman'),
  peoples('Peoples and clans', 'people'),
  other('Other', 'other');

  const PersonSortFilter(this.label, this.sort);

  final String label;

  /// [PersonListEntry.sort] as Rust sends it.
  final String sort;

  static PersonSortFilter of(String sort) =>
      values.firstWhere((s) => s.sort == sort, orElse: () => other);
}

/// Which testament first names the people shown.
enum PeopleTestament {
  all('Both testaments'),
  old('First named in the Old Testament'),
  newer('First named in the New Testament');

  const PeopleTestament(this.label);

  final String label;
}

/// How the directory orders its people.
enum PeopleOrder { name, mentions, appearance }

/// A person's tribe or nation as the filter groups it: without TIPNR's
/// "(?)" of an uncertain one.
String personOrigin(String origin) => origin.endsWith('(?)')
    ? origin.substring(0, origin.length - 3).trimRight()
    : origin;

/// The people a passage names, to narrow [PeoplePage] to them.
@immutable
class PeoplePassage {
  const PeoplePassage(this.label, this.personIds);

  /// The passage, as the filter chip names it: "Genesis 5".
  final String label;
  final Set<int> personIds;
}

/// Every person of the Bible, to search by name in English or Hebrew and
/// narrow by sort, testament and tribe or nation. Tapping a person opens
/// their page, with their family tree.
class PeoplePage extends StatefulWidget {
  const PeoplePage({
    super.key,
    this.useEnglishBookNames = false,
    this.ntSyriac = false,
    this.ntGreek = false,
    this.onNtGreekChanged,
    this.onNavigateToPassage,
    this.bookmarks,
    this.sendRequest,
    this.initialPassage,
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
  final void Function(GetPeople)? sendRequest;

  /// The passage whose people are shown first, the others filtered out
  /// until its chip is cleared.
  final PeoplePassage? initialPassage;

  static Future<void> open(
    BuildContext context, {
    bool useEnglishBookNames = false,
    bool ntSyriac = false,
    bool ntGreek = false,
    ValueChanged<bool>? onNtGreekChanged,
    void Function(int bookIndex, int chapter, int verse)? onNavigateToPassage,
    NameBookmarks? bookmarks,
    PeoplePassage? initialPassage,
    void Function(GetPeople)? sendRequest,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PeoplePage(
        useEnglishBookNames: useEnglishBookNames,
        ntSyriac: ntSyriac,
        ntGreek: ntGreek,
        onNtGreekChanged: onNtGreekChanged,
        onNavigateToPassage: onNavigateToPassage,
        bookmarks: bookmarks,
        initialPassage: initialPassage,
        sendRequest: sendRequest,
      ),
    ),
  );

  @override
  State<PeoplePage> createState() => _PeoplePageState();
}

class _PeoplePageState extends State<PeoplePage> {
  /// The NT text a name page was last switched to, for the next one opened.
  late bool _ntGreek = widget.ntGreek;

  void _ntGreekChanged(bool greek) {
    _ntGreek = greek;
    widget.onNtGreekChanged?.call(greek);
  }

  static int _nextRequestId = 1;
  StreamSubscription<RustSignalPack<People>>? _sub;
  int? _requestId;
  List<PersonListEntry>? _people;

  /// Each person's search keys, their name's first.
  final _keys = <int, List<String>>{};

  /// The tribes and nations people come from, each with how many.
  final _origins = <String, int>{};

  final _search = TextEditingController();
  String _query = '';

  /// The sorts of person shown, none for all.
  Set<PersonSortFilter> _sorts = {};
  PeopleTestament _testament = PeopleTestament.all;

  /// The tribe or nation alone shown, if any.
  String? _origin;
  PeopleOrder _order = PeopleOrder.name;

  /// The passage whose people alone are shown, if any.
  late PeoplePassage? _passage = widget.initialPassage;

  @override
  void initState() {
    super.initState();
    _sub = People.rustSignalStream.listen((pack) {
      final people = pack.message;
      if (!mounted || people.requestId != _requestId) return;
      setState(() {
        _people = people.people;
        _keys
          ..clear()
          ..addAll({
            for (final p in people.people)
              p.person.id: [
                placeSearchKey(p.person.name),
                for (final name in p.otherNames) placeSearchKey(name),
              ],
          });
        _origins.clear();
        for (final p in people.people) {
          final origin = personOrigin(p.person.origin);
          if (origin.isNotEmpty) _origins[origin] = (_origins[origin] ?? 0) + 1;
        }
      });
    });
    final request = GetPeople(requestId: _requestId = _nextRequestId++);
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

  /// The people the search and filters leave, in the chosen order; while
  /// searching, those whose name begins with the search first.
  List<PersonListEntry> _shown(List<PersonListEntry> people) {
    final query = placeSearchKey(_query);
    final shown = [
      for (final p in people)
        if ((_sorts.isEmpty || _sorts.contains(PersonSortFilter.of(p.sort))) &&
            switch (_testament) {
              PeopleTestament.all => true,
              PeopleTestament.old => p.firstBook > 0 && p.firstBook < 40,
              PeopleTestament.newer => p.firstBook >= 40,
            } &&
            (_origin == null || personOrigin(p.person.origin) == _origin) &&
            (_passage == null || _passage!.personIds.contains(p.person.id)) &&
            (query.isEmpty ||
                _keys[p.person.id]!.any((k) => k.contains(query))))
          p,
    ];
    int rank(PersonListEntry p) {
      if (query.isEmpty) return 0;
      final keys = _keys[p.person.id]!;
      if (keys.first.startsWith(query)) return 0;
      return keys.any((k) => k.startsWith(query)) ? 1 : 2;
    }

    /// Where a person is first named, in the Bible's order; the unknown last.
    int appearance(PersonListEntry p) => p.firstBook == 0
        ? 1 << 30
        : (p.firstBook << 16) | (p.firstChapter << 8) | p.firstVerse;

    /// How often a person is named: the Hebrew's words and the New
    /// Testament's verses, not all of which are tagged word by word.
    int mentions(PersonListEntry p) =>
        p.person.occurrences + p.newTestamentVerses;

    final ordered = [for (final (i, p) in shown.indexed) (i, rank(p), p)];
    ordered.sort((a, b) {
      final byRank = a.$2.compareTo(b.$2);
      if (byRank != 0) return byRank;
      final byOrder = switch (_order) {
        PeopleOrder.name => 0,
        PeopleOrder.mentions => mentions(b.$3).compareTo(mentions(a.$3)),
        PeopleOrder.appearance => appearance(a.$3).compareTo(appearance(b.$3)),
      };
      if (byOrder != 0) return byOrder;
      return a.$1.compareTo(b.$1);
    });
    return [for (final (_, _, p) in ordered) p];
  }

  void _open(NameSummaryEntry person) => NameDetailsPage.open(
    context,
    id: person.id,
    title: person.name,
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

  /// The verse first naming a person: "Ruth 1:4".
  String? _firstLabel(PersonListEntry p) => p.firstBook == 0
      ? null
      : '${bookDisplayName(p.firstBook - 1, useEnglish: widget.useEnglishBookNames)} '
            '${p.firstChapter}:${p.firstVerse}';

  String _subtitle(PersonListEntry p) {
    final description = p.person.description;
    final facts = [
      if (p.person.origin.isNotEmpty) p.person.origin,
      if (_firstLabel(p) case final first?) 'First named in $first',
      if (p.person.occurrences > 0) mentionsLabel(p.person.occurrences),
      if (p.newTestamentVerses > 0)
        newTestamentLabel(
          p.newTestamentVerses,
          alone: p.person.occurrences == 0,
        ),
    ].join(' · ');
    return [if (description.isNotEmpty) description, facts].join('\n');
  }

  static IconData _icon(PersonSortFilter sort) => switch (sort) {
    PersonSortFilter.men => Icons.man_outlined,
    PersonSortFilter.women => Icons.woman_outlined,
    PersonSortFilter.peoples => Icons.groups_outlined,
    PersonSortFilter.other => Icons.person_outline,
  };

  @override
  Widget build(BuildContext context) {
    final people = _people;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bible people'),
        actions: [
          IconButton(
            key: const ValueKey('people-line-of-christ'),
            icon: const Icon(Icons.account_tree_outlined),
            tooltip: 'Adam to Christ',
            onPressed: () => LineOfChristPage.open(
              context,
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
            ),
          ),
          PopupMenuButton<PeopleOrder>(
            key: const ValueKey('people-order'),
            icon: const Icon(Icons.sort),
            tooltip: 'Order',
            onSelected: (order) => setState(() => _order = order),
            itemBuilder: (_) => [
              for (final (order, label) in [
                (PeopleOrder.name, 'By name'),
                (PeopleOrder.mentions, 'Most named first'),
                (PeopleOrder.appearance, 'In the order the Bible names them'),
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
        child: people == null
            ? const Center(child: CircularProgressIndicator())
            : people.isEmpty
            ? const Center(child: Text('No people are known to this build.'))
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 840),
                  child: _body(people),
                ),
              ),
      ),
    );
  }

  Widget _body(List<PersonListEntry> people) {
    final theme = Theme.of(context);
    final shown = _shown(people);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: TextField(
            key: const ValueKey('people-search'),
            controller: _search,
            decoration: InputDecoration(
              hintText: 'Search people, in English or Hebrew',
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
              if (_passage case final passage?)
                InputChip(
                  key: const ValueKey('people-passage'),
                  avatar: const Icon(Icons.menu_book_outlined),
                  label: Text('In ${passage.label}'),
                  tooltip: 'The people named in ${passage.label}',
                  selected: true,
                  showCheckmark: false,
                  onPressed: () {},
                  onDeleted: () => setState(() => _passage = null),
                  deleteButtonTooltipMessage: 'All people',
                ),
              MultiSelectChip<PersonSortFilter>(
                key: const ValueKey('people-sorts'),
                icon: Icons.people_outline,
                options: [
                  for (final sort in PersonSortFilter.values)
                    MultiSelectOption(sort, sort.label),
                ],
                selected: _sorts,
                onChanged: (sorts) => setState(() => _sorts = sorts),
                allLabel: 'Everyone',
                plural: (n) => '$n sorts',
              ),
              _testamentButton(),
              _originButton(),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 8, 4),
          child: Text(
            '${shown.length} ${shown.length == 1 ? 'person' : 'people'}',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: shown.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'No one matches.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: shown.length,
                  itemBuilder: (context, i) {
                    final p = shown[i];
                    return ListTile(
                      key: ValueKey('person-${p.person.id}'),
                      leading: Icon(_icon(PersonSortFilter.of(p.sort))),
                      title: Text(p.person.name),
                      subtitle: Text(
                        _subtitle(p),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      isThreeLine: p.person.description.isNotEmpty,
                      trailing: p.family > 0
                          ? Tooltip(
                              message: 'Has a family tree',
                              child: Icon(
                                Icons.account_tree_outlined,
                                size: 18,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            )
                          : const Icon(Icons.chevron_right),
                      onTap: () => _open(p.person),
                    );
                  },
                ),
        ),
      ],
    );
  }

  /// A chip opening a menu of choices, showing the one chosen.
  Widget _menuChip<T>({
    required Key key,
    required String tooltip,
    required IconData icon,
    required String label,
    required bool chosen,
    required List<PopupMenuEntry<T>> Function() items,
    required ValueChanged<T> onSelected,
    required VoidCallback onCleared,
    required String clearTooltip,
  }) {
    final theme = Theme.of(context);
    return PopupMenuButton<T>(
      key: key,
      tooltip: tooltip,
      onSelected: onSelected,
      itemBuilder: (_) => items(),
      // The menu opens on a tap; the chip only shows the choice.
      child: Chip(
        avatar: Icon(icon, size: 18),
        label: Text(label),
        backgroundColor: chosen ? theme.colorScheme.secondaryContainer : null,
        onDeleted: chosen ? onCleared : null,
        deleteButtonTooltipMessage: clearTooltip,
      ),
    );
  }

  Widget _testamentButton() => _menuChip<PeopleTestament>(
    key: const ValueKey('people-testament'),
    tooltip: 'Testament',
    icon: Icons.menu_book_outlined,
    label: switch (_testament) {
      PeopleTestament.all => 'Both testaments',
      PeopleTestament.old => 'Old Testament',
      PeopleTestament.newer => 'New Testament',
    },
    chosen: _testament != PeopleTestament.all,
    items: () => [
      for (final t in PeopleTestament.values)
        CheckedPopupMenuItem(
          value: t,
          checked: _testament == t,
          child: Text(t.label),
        ),
    ],
    onSelected: (t) => setState(() => _testament = t),
    onCleared: () => setState(() => _testament = PeopleTestament.all),
    clearTooltip: 'Both testaments',
  );

  /// The tribe or nation filter: the tribes of Israel, then the other
  /// peoples and lands, each by name.
  Widget _originButton() {
    final theme = Theme.of(context);
    final origins = _origins.keys.toList()..sort();
    final tribes = [
      for (final o in origins)
        if (o.startsWith('Tribe of ')) o,
    ];
    final others = [
      for (final o in origins)
        if (!o.startsWith('Tribe of ')) o,
    ];
    return _menuChip<String>(
      key: const ValueKey('people-origin'),
      tooltip: 'Tribe or nation',
      icon: Icons.flag_outlined,
      label: _origin ?? 'All tribes and nations',
      chosen: _origin != null,
      items: () => [
        CheckedPopupMenuItem(
          value: '',
          checked: _origin == null,
          child: const Text('All tribes and nations'),
        ),
        for (final (title, group) in [
          ('Tribes of Israel', tribes),
          ('Peoples and lands', others),
        ])
          if (group.isNotEmpty) ...[
            const PopupMenuDivider(),
            PopupMenuItem(
              enabled: false,
              height: 32,
              child: Text(
                title,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            for (final o in group)
              CheckedPopupMenuItem(
                value: o,
                checked: _origin == o,
                child: Text('$o (${_origins[o]})'),
              ),
          ],
      ],
      onSelected: (o) => setState(() => _origin = o.isEmpty ? null : o),
      onCleared: () => setState(() => _origin = null),
      clearTooltip: 'All tribes and nations',
    );
  }
}
