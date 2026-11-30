import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rinf/rinf.dart';

import '../bindings/bindings.dart';
import 'name_details.dart';
import 'places_page.dart' show placeSearchKey;

/// The order a generation's kin are shown in, and what each group is
/// called.
const _kinGroups = [
  ('partner', 'Married to'),
  ('child', 'Children'),
  ('sibling', 'Siblings'),
  ('father', 'Father'),
  ('mother', 'Mother'),
];

/// The line from Adam to Christ, a generation to a row, Adam at the top:
/// each with those linked to them, their partners, other children,
/// brothers and sisters and parents off the line. Tapping anyone opens
/// their page; a search narrows to the generations naming someone.
class LineOfChristPage extends StatefulWidget {
  const LineOfChristPage({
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
  final bool ntSyriac;
  final bool ntGreek;
  final ValueChanged<bool>? onNtGreekChanged;
  final void Function(int bookIndex, int chapter, int verse)?
  onNavigateToPassage;
  final NameBookmarks? bookmarks;

  /// Stands in for the signal to Rust, for tests.
  final void Function(GetLineOfChrist)? sendRequest;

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
      builder: (_) => LineOfChristPage(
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
  State<LineOfChristPage> createState() => _LineOfChristPageState();
}

class _LineOfChristPageState extends State<LineOfChristPage> {
  late bool _ntGreek = widget.ntGreek;

  void _ntGreekChanged(bool greek) {
    _ntGreek = greek;
    widget.onNtGreekChanged?.call(greek);
  }

  static int _nextRequestId = 1;
  StreamSubscription<RustSignalPack<LineOfChrist>>? _sub;
  int? _requestId;
  LineOfChrist? _line;

  /// Each generation's kin, by the index of the one on the line.
  final _kin = <int, List<LineKinEntry>>{};

  final _search = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _sub = LineOfChrist.rustSignalStream.listen((pack) {
      final line = pack.message;
      if (!mounted || line.requestId != _requestId) return;
      setState(() {
        _line = line;
        _kin.clear();
        for (final k in line.kin) {
          (_kin[k.generation] ??= []).add(k);
        }
      });
    });
    final request = GetLineOfChrist(requestId: _requestId = _nextRequestId++);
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

  /// The generations the search leaves: those whose one on the line or
  /// any of whose kin it names.
  List<int> _shown(LineOfChrist line) {
    final query = placeSearchKey(_query);
    bool matches(NameSummaryEntry p) =>
        query.isEmpty || placeSearchKey(p.name).contains(query);
    return [
      for (final (i, person) in line.line.indexed)
        if (matches(person) ||
            (_kin[i] ?? const []).any((k) => matches(k.person)))
          i,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final line = _line;
    return Scaffold(
      appBar: AppBar(title: const Text('Adam to Christ')),
      body: SafeArea(
        child: line == null
            ? const Center(child: CircularProgressIndicator())
            : line.line.isEmpty
            ? const Center(
                child: Text('This build cannot join Adam to Christ.'),
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 840),
                  child: _body(line),
                ),
              ),
      ),
    );
  }

  Widget _body(LineOfChrist line) {
    final theme = Theme.of(context);
    final shown = _shown(line);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: TextField(
            key: const ValueKey('line-search'),
            controller: _search,
            decoration: InputDecoration(
              hintText: 'Find someone on or beside the line',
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
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 4),
          child: Text(
            '${line.line.length} generations, Luke\'s line through Mary '
            '(Luke 3:23–38) · ${line.kin.length} people linked to it',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: shown.isEmpty
              ? Center(
                  child: Text(
                    'No one matches.',
                    style: theme.textTheme.bodyMedium,
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: shown.length,
                  itemBuilder: (context, i) => _generation(
                    line,
                    shown[i],
                    first: i == 0,
                    last: i == shown.length - 1,
                  ),
                ),
        ),
      ],
    );
  }

  /// One generation: a rail joining it to the next, the one on the line,
  /// and their kin grouped by how they are linked.
  Widget _generation(
    LineOfChrist line,
    int index, {
    required bool first,
    required bool last,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final person = line.line[index];
    final kin = _kin[index] ?? const <LineKinEntry>[];
    final query = placeSearchKey(_query);
    bool hit(NameSummaryEntry p) =>
        query.isNotEmpty && placeSearchKey(p.name).contains(query);
    // The search has broken the line: the rail shows only where it runs on.
    final joined = _query.isEmpty;
    return IntrinsicHeight(
      key: ValueKey('generation-$index'),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 56,
            child: Column(
              children: [
                Container(
                  width: 2,
                  height: 12,
                  color: first || !joined ? null : scheme.outlineVariant,
                ),
                CircleAvatar(
                  radius: 16,
                  backgroundColor: index == line.line.length - 1
                      ? scheme.primary
                      : scheme.primaryContainer,
                  foregroundColor: index == line.line.length - 1
                      ? scheme.onPrimary
                      : scheme.onPrimaryContainer,
                  child: Text(
                    '${index + 1}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: index == line.line.length - 1
                          ? scheme.onPrimary
                          : scheme.onPrimaryContainer,
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: last || !joined ? null : scheme.outlineVariant,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 6, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    key: ValueKey('line-person-${person.id}'),
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => _open(person),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            person.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: hit(person) ? scheme.primary : null,
                            ),
                          ),
                          if (person.description.isNotEmpty)
                            Text(
                              person.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  for (final (relation, label) in _kinGroups)
                    if (kin.where((k) => k.relation == relation).toList()
                        case final group when group.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '$label:',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            for (final k in group)
                              ActionChip(
                                key: ValueKey('line-kin-${k.person.id}'),
                                visualDensity: VisualDensity.compact,
                                label: Text(
                                  [
                                    k.person.name,
                                    if (nameFlagLabel(k.flag) case final flag?)
                                      '($flag)',
                                  ].join(' '),
                                ),
                                tooltip: k.person.description.isEmpty
                                    ? null
                                    : k.person.description,
                                backgroundColor: hit(k.person)
                                    ? scheme.secondaryContainer
                                    : null,
                                onPressed: () => _open(k.person),
                              ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
