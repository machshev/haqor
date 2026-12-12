part of 'walkthrough_page.dart';

class WalkthroughIndexPage extends StatefulWidget {
  const WalkthroughIndexPage({
    super.key,
    this.useEnglishBookNames = false,
    this.onNavigateToPassage,
    this.models,
    this.collection,
    this.textured = true,
  });

  final bool useEnglishBookNames;
  final NavigateToPassage? onNavigateToPassage;

  /// The models listed; [allWalkModels] when null.
  final List<WalkModel>? models;
  final WalkCollection? collection;

  /// Whether to paint the textures; off in some tests.
  final bool textured;

  static Future<void> open(
    BuildContext context, {
    bool useEnglishBookNames = false,
    NavigateToPassage? onNavigateToPassage,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => WalkthroughIndexPage(
        useEnglishBookNames: useEnglishBookNames,
        onNavigateToPassage: onNavigateToPassage,
      ),
    ),
  );

  @override
  State<WalkthroughIndexPage> createState() => _IndexState();
}

final _recentWalks = <String>[];
final _catalogue = walkCatalogue(allWalkModels);

String _fold(String value) => value.toLowerCase().replaceAll(
  RegExp('[\u0591-\u05bd\u05bf\u05c1\u05c2\u05c7’\x27]'),
  '',
);

class _IndexState extends State<WalkthroughIndexPage> {
  late final entries = widget.models == null
      ? _catalogue
      : walkCatalogue(widget.models!);
  final search = TextEditingController();
  int tab = 0;
  int? book, chapter, verse;
  WalkCollection? origin;
  String query = '';
  final _reference = RegExp(r'^(.+?) (\d+)(?::(\d+))?$');
  RegExpMatch? reference;
  void updateQuery(String text) => setState(() {
    query = _fold(text.trim());
    reference = _reference.firstMatch(query);
    final name = reference?[1];
    if (name != null &&
        !kEnglishBookNames.asMap().entries.any(
          (e) => _fold(e.value) == name || _fold(bookName(e.key)) == name,
        )) {
      reference = null;
    }
  });
  WalkCollection? get category => widget.collection;
  String label(ScripturePassage p) =>
      scripturePassageLabel(p, useEnglish: widget.useEnglishBookNames);
  String bookName(int i) =>
      bookDisplayName(i, useEnglish: widget.useEnglishBookNames);

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  NavigateToPassage? get navigate {
    final go = widget.onNavigateToPassage;
    if (go == null) return null;
    return (b, c, v) {
      Navigator.pop(context);
      go(b, c, v);
    };
  }

  Future<void> push(Widget page) async {
    FocusScope.of(context).unfocus();
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
    if (mounted) setState(() {});
  }

  void open(WalkEntry e) {
    _recentWalks.remove(e.id);
    _recentWalks.insert(0, e.id);
    if (_recentWalks.length > 6) _recentWalks.removeLast();
    push(
      e.part == null
          ? WalkthroughPage(
              model: e.model,
              initialStation: e.station,
              textured: widget.textured,
              useEnglishBookNames: widget.useEnglishBookNames,
              onNavigateToPassage: navigate,
            )
          : WalkItemPage(
              model: e.model,
              part: e.part!.id,
              textured: widget.textured,
              useEnglishBookNames: widget.useEnglishBookNames,
              onNavigateToPassage: navigate,
            ),
    );
  }

  bool accepts(ScripturePassage p) =>
      (book == null || p.book == book) &&
      (chapter == null || p.chapter == chapter) &&
      (verse == null || (p.verse <= verse! && p.lastVerse >= verse!));

  bool matches(WalkEntry e) {
    if (query.isEmpty) return true;
    if (reference != null) {
      return e.passages.any(
        (p) => (tab != 2 || accepts(p)) && matchesReference(p),
      );
    }
    final words = _fold(
      [
        e.title,
        e.scene,
        e.model.siteName,
        if (e.part != null) ...[e.part!.hebrew, e.part!.transliteration],
        if (e.stop != null) e.stop!.intro ?? '',
        if (e.part == null && e.stop == null)
          ...e.model.stations.map((s) => s.title),
      ].join(' '),
    );
    return words.contains(query) || e.passages.any(matchesReference);
  }

  bool matchesReference(ScripturePassage p) {
    final match = reference;
    if (match == null) {
      return _fold(label(p)).contains(query) ||
          _fold(scripturePassageLabel(p, useEnglish: true)).contains(query);
    }
    final name = match[1];
    final v = int.tryParse(match[3] ?? '');
    return p.chapter == int.tryParse(match[2]!) &&
        (name == _fold(bookName(p.book)) ||
            name == _fold(bookDisplayName(p.book, useEnglish: true))) &&
        (v == null || (v >= p.verse && v <= p.lastVerse));
  }

  @override
  Widget build(BuildContext context) {
    final home = category == null;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(category?.label ?? 'Bible walkthroughs'),
          bottom: home
              ? TabBar(
                  onTap: (i) => setState(() => tab = i),
                  tabs: const [
                    Tab(text: 'Explore'),
                    Tab(text: 'Timeline'),
                    Tab(text: 'Scripture'),
                  ],
                )
              : null,
        ),
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: TextField(
                    controller: search,
                    onChanged: updateQuery,
                    decoration: InputDecoration(
                      isDense: true,
                      prefixIcon: const Icon(Icons.search),
                      hintText: home
                          ? 'Search places, objects, passages…'
                          : 'Search this collection',
                      border: const OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(24)),
                      ),
                      suffixIcon: search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                search.clear();
                                updateQuery("");
                              },
                            ),
                    ),
                  ),
                ),
                Expanded(
                  child: home && tab == 0 && query.isEmpty
                      ? collections()
                      : results(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget collections() {
    final groups = {
      for (final c in WalkCollection.values)
        c: entries.where((e) => e.inCollection(c)).toList(),
    }..removeWhere((_, v) => v.isEmpty);
    final recent = [
      for (final id in _recentWalks) ...entries.where((e) => e.id == id),
    ];
    return CustomScrollView(
      key: const PageStorageKey('walk-index'),
      slivers: [
        grid(groups.length, (i) {
          final c = groups.keys.elementAt(i);
          final list = groups[c]!;
          final cover = switch (c) {
            WalkCollection.city => 'herod',
            WalkCollection.events => 'daniel-dura',
            WalkCollection.objects => 'tabernacle-item-lampstand',
            WalkCollection.visions => 'daniel',
            _ => list.first.id,
          };
          final e = list.where((e) => e.id == cover).firstOrNull ?? list.first;
          return tile(
            e,
            c.label,
            '${list.length} ${switch (c) {
              WalkCollection.events => 'events',
              WalkCollection.objects => 'items',
              WalkCollection.visions => 'visions',
              _ => 'settings',
            }}',
            () => push(
              WalkthroughIndexPage(
                collection: c,
                models: widget.models,
                textured: widget.textured,
                useEnglishBookNames: widget.useEnglishBookNames,
                onNavigateToPassage: navigate,
              ),
            ),
          );
        }),
        if (recent.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Recently viewed',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  for (final e in recent)
                    ActionChip(label: Text(e.title), onPressed: () => open(e)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget grid(int count, Widget Function(int) build, {bool objects = false}) {
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return SliverPadding(
      padding: const EdgeInsets.all(12),
      sliver: SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: objects
              ? 255
              : MediaQuery.sizeOf(context).width < 600 && scale <= 1.15
              ? 300
              : 380,
          mainAxisExtent: (objects ? 140 : 134) + 86 * scale,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
        ),
        itemCount: count,
        itemBuilder: (_, i) => build(i),
      ),
    );
  }

  Widget tile(
    WalkEntry e,
    String title,
    String detail,
    VoidCallback tap, {
    Key? key,
  }) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: key,
        onTap: tap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: picture(e)),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    detail,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget picture(WalkEntry e) => ColoredBox(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    child: Image.asset(
      e.asset,
      fit: e.part == null ? BoxFit.cover : BoxFit.contain,
      errorBuilder: (_, _, _) => const Icon(Icons.view_in_ar),
    ),
  );

  Widget filters() {
    final refs = entries.expand((e) => e.passages);
    final chapters = refs.where((p) => p.book == book);
    Widget choose(
      String name,
      int? value,
      Iterable<int> options,
      ValueChanged<int?> change,
    ) {
      final sorted = options.toSet().toList()..sort();
      return DropdownButton<int>(
        value: value,
        hint: Text(name),
        items: [
          DropdownMenuItem<int>(child: Text('All ${name.toLowerCase()}s')),
          for (final n in sorted)
            DropdownMenuItem(
              value: n,
              child: Text(name == 'Book' ? bookName(n) : '$name $n'),
            ),
        ],
        onChanged: (n) => setState(() => change(n)),
      );
    }

    return Wrap(
      spacing: 12,
      children: [
        choose('Book', book, refs.map((p) => p.book), (n) {
          book = n;
          chapter = verse = null;
        }),
        if (book != null)
          choose('Chapter', chapter, chapters.map((p) => p.chapter), (n) {
            chapter = n;
            verse = null;
          }),
        if (chapter != null)
          choose('Verse', verse, [
            for (final p in chapters.where((p) => p.chapter == chapter))
              for (int i = p.verse; i <= p.lastVerse; i++) i,
          ], (n) => verse = n),
      ],
    );
  }

  Widget results() {
    final objects = category == WalkCollection.objects;
    final items = entries.where((e) {
      if (category != null && !e.inCollection(category!)) return false;
      if (origin != null && e.origin != origin) return false;
      if (tab == 1 && e.part != null) return false;
      if (tab == 2 && !e.passages.any(accepts)) return false;
      return matches(e);
    }).toList();
    if (tab == 1 || category == WalkCollection.events) {
      items.sort(WalkEntry.chronological);
    }
    if (objects) items.sort((a, b) => a.title.compareTo(b.title));
    return CustomScrollView(
      key: ValueKey((tab, query, book, chapter, verse, origin)),
      slivers: [
        if (tab == 2 || objects)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: objects
                  ? Wrap(
                      spacing: 6,
                      children: [
                        for (final c in [
                          null,
                          ...entries
                              .where((e) => e.part != null)
                              .map((e) => e.origin)
                              .toSet(),
                        ])
                          ChoiceChip(
                            label: Text(c?.label ?? 'All'),
                            selected: origin == c,
                            onSelected: (_) => setState(() => origin = c),
                          ),
                      ],
                    )
                  : filters(),
            ),
          ),
        if (items.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: Text('No matching walkthroughs or objects.')),
          )
        else if (objects)
          grid(items.length, (i) {
            final e = items[i];
            final p = e.part!;
            return tile(
              e,
              p.name,
              [if (p.hebrew.isNotEmpty) p.hebrew, e.scene].join(' · '),
              () => open(e),
              key: Key('walk-model-${e.id}'),
            );
          }, objects: true)
        else
          SliverPadding(
            padding: const EdgeInsets.all(12),
            sliver: SliverList.builder(
              itemCount: items.length,
              itemBuilder: (_, i) => row(items[i]),
            ),
          ),
      ],
    );
  }

  Widget row(WalkEntry e) {
    final theme = Theme.of(context);
    final refs = e.passages.where((p) => tab != 2 || accepts(p));
    final p = query.isEmpty
        ? refs.firstOrNull
        : refs.where(matchesReference).firstOrNull ?? refs.firstOrNull;
    final go = navigate;
    final subtitle = e.part != null
        ? [
            e.scene,
            e.part!.hebrew,
            e.part!.transliteration,
          ].where((s) => s.isNotEmpty).join(' · ')
        : e.stop != null
        ? [e.scene, if (e.stop!.intro != null) e.stop!.intro!].join(' · ')
        : e.model.summary;
    final card = Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('walk-model-${e.id}'),
        onTap: () => open(e),
        child: LayoutBuilder(
          builder: (_, box) {
            final wide = box.maxWidth >= 540;
            final image = SizedBox(
              width: wide ? 210 : double.infinity,
              height: 138,
              child: picture(e),
            );
            final words = Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (tab == 1)
                    Text(
                      e.stop != null ? 'Event' : e.origin.label,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  Text(e.title, style: theme.textTheme.titleMedium),
                  Text(
                    subtitle,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                  if (p != null)
                    TextButton(
                      onPressed: go == null
                          ? null
                          : () => go(
                              p.book,
                              p.chapter,
                              (tab == 2 ? verse : null) ??
                                  int.tryParse(reference?[3] ?? "") ??
                                  p.verse,
                            ),
                      child: Text(label(p)),
                    ),
                ],
              ),
            );
            return wide
                ? Row(
                    children: [
                      image,
                      Expanded(child: words),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [image, words],
                  );
          },
        ),
      ),
    );
    if (tab != 1 &&
        category != WalkCollection.city &&
        category != WalkCollection.camp) {
      return card;
    }
    return Stack(
      alignment: Alignment.centerLeft,
      children: [
        Positioned(
          top: 0,
          bottom: 0,
          width: 24,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const VerticalDivider(),
              Icon(Icons.circle, size: 12, color: theme.colorScheme.primary),
            ],
          ),
        ),
        Padding(padding: const EdgeInsets.only(left: 24), child: card),
      ],
    );
  }
}
