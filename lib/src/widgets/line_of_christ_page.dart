import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rinf/rinf.dart';

import '../bindings/bindings.dart';
import 'name_details.dart';
import 'places_page.dart' show placeSearchKey;
import 'family_tree.dart';

/// The line from Adam to Christ drawn as a family tree ([LineOfChristTree]),
/// with everyone linked to it. Tapping anyone opens their page; a search
/// brings the first person it names into view.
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

  final _search = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _sub = LineOfChrist.rustSignalStream.listen((pack) {
      final line = pack.message;
      if (!mounted || line.requestId != _requestId) return;
      setState(() => _line = line);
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

  /// The first person the search names, on the line before beside it.
  NameSummaryEntry? _found(LineOfChrist line) {
    final query = placeSearchKey(_query);
    if (query.isEmpty) return null;
    bool matches(NameSummaryEntry p) => placeSearchKey(p.name).contains(query);
    return [
      for (final p in line.line) p.person,
      for (final k in line.kin) k.person,
    ].where(matches).firstOrNull;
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
            : _body(line),
      ),
    );
  }

  Widget _body(LineOfChrist line) {
    final theme = Theme.of(context);
    final found = _found(line);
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
            _query.isNotEmpty && found == null
                ? 'No one matches.'
                : '${line.line.length} generations, Luke\'s line through Mary '
                      '(Luke 3:23–38) · ${line.kin.length} people linked to it',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: ClipRect(
            child: LineOfChristTree(
              line: line,
              focus: found?.id,
              flagLabel: nameFlagLabel,
              onOpen: _open,
            ),
          ),
        ),
      ],
    );
  }
}
