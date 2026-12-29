import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../app_settings.dart';
import '../bible_data.dart';
import '../bindings/bindings.dart' show HaqorLexiconNameRoot;
import '../commentary_links.dart' show linkProseReferences, linkProseRoots;
import '../element_ref.dart';
import '../tutor/pronunciation_data.dart' show semiticSoundFor;
import '../tutor/sound_popout.dart';
import '../widgets/element_actions.dart';
import '../widgets/markdown_note.dart';
import 'haqor_lexicon_review_page.dart';
import 'haqor_lexicon_store.dart';

/// Edit the string at [node]`[key]`; [label] names it in the editor.
typedef LexiconEdit =
    void Function(
      Map<String, dynamic> node,
      String key, {
      required String label,
      bool multiline,
    });

/// Go to a passage: Haqor's 0-based book index, chapter and verse.
typedef LexiconNavigate = void Function(int bookIndex, int chapter, int verse);
typedef LexiconReviewNote = void Function(String targetKind, String targetKey);

const _hebrewFont = 'Noto Serif Hebrew';

String _str(Map<String, dynamic> node, String key) {
  final value = node[key];
  return value is String ? value : '';
}

/// A word's languages besides Hebrew alone, by their names: `lang` is one
/// code, or a list where scripture's languages write the word alike.
String _wordLanguage(Map<String, dynamic> word) {
  final value = word['lang'];
  final codes = value is String
      ? [value]
      : value is List
      ? value.whereType<String>().toList()
      : const <String>[];
  return codes.map((c) => wordLanguages[c] ?? c).join(' and ');
}

List<Map<String, dynamic>> _list(Map<String, dynamic> node, String key) {
  final value = node[key];
  if (value is! List) return const [];
  return value.whereType<Map<String, dynamic>>().toList();
}

List<String> _strings(Map<String, dynamic> node, String key) {
  final value = node[key];
  if (value is! List) return const [];
  return value.whereType<String>().toList();
}

/// Locate an unnamed sense in the exact JSON version being reviewed.
String? _nodePointer(dynamic root, Object target, [String path = '']) {
  if (identical(root, target)) return path;
  if (root is Map<String, dynamic>) {
    for (final entry in root.entries) {
      final key = entry.key.replaceAll('~', '~0').replaceAll('/', '~1');
      final found = _nodePointer(entry.value, target, '$path/$key');
      if (found != null) return found;
    }
  } else if (root is List) {
    for (final (index, item) in root.indexed) {
      final found = _nodePointer(item, target, '$path/$index');
      if (found != null) return found;
    }
  }
  return null;
}

/// The direction of a string's first strong character: Hebrew, Arabic,
/// Syriac and Phoenician run right to left.
TextDirection directionOf(String text) {
  for (final rune in text.runes) {
    if ((rune >= 0x0590 && rune <= 0x08FF) ||
        (rune >= 0xFB1D && rune <= 0xFDFF) ||
        (rune >= 0xFE70 && rune <= 0xFEFF) ||
        (rune >= 0x10900 && rune <= 0x1091F)) {
      return TextDirection.rtl;
    }
    if ((rune >= 0x41 && rune <= 0x5A) ||
        (rune >= 0x61 && rune <= 0x7A) ||
        (rune >= 0x00C0 && rune <= 0x024F) ||
        (rune >= 0x0370 && rune <= 0x03FF) ||
        (rune >= 0x1F00 && rune <= 0x1FFF) ||
        (rune >= 0x1200 && rune <= 0x139F) ||
        (rune >= 0x10380 && rune <= 0x1039F) ||
        (rune >= 0x12000 && rune <= 0x1254F)) {
      return TextDirection.ltr;
    }
  }
  return TextDirection.ltr;
}

/// The style for a word in a Semitic or ancient script.
/// The fonts for the cognates' scripts. The app bundles none of them, so
/// they come from the system where it has them (the Noto families name them).
const cognateFontFallback = [
  'Noto Naskh Arabic',
  'Noto Sans Syriac',
  'Noto Sans Mandaic',
  'Noto Sans Phoenician',
  'Noto Sans Ugaritic',
  'Noto Serif Ethiopic',
  'Noto Sans Cuneiform',
];

TextStyle foreignStyle(String text, {double size = 20}) =>
    directionOf(text) == TextDirection.rtl
    ? TextStyle(
        fontFamily: _hebrewFont,
        fontFamilyFallback: const ['Cardo', ...cognateFontFallback],
        fontSize: size,
      )
    : TextStyle(
        fontFamily: 'Cardo',
        fontFamilyFallback: const [_hebrewFont, ...cognateFontFallback],
        fontSize: size,
      );

/// The cognate languages, by the schema's codes.
const Map<String, String> cognateLanguages = {
  'akk': 'Akkadian',
  'uga': 'Ugaritic',
  'phn': 'Phoenician',
  'arc': 'Aramaic',
  'syc': 'Syriac',
  'ar': 'Arabic',
  'gez': "Ge'ez",
  'sem': 'Semitic',
  'grc': 'Greek',
  'egy': 'Egyptian',
};

const Map<String, String> _stemNames = {
  'qal': 'Qal',
  'niphal': 'Niphal',
  'piel': 'Piel',
  'pual': 'Pual',
  'hiphil': 'Hiphil',
  'hophal': 'Hophal',
  'hithpael': 'Hithpael',
  'polel': 'Polel',
  'polal': 'Polal',
  'hithpolel': 'Hithpolel',
  'poel': 'Poel',
  'poal': 'Poal',
  'hithpoel': 'Hithpoel',
  'pilpel': 'Pilpel',
  'pilpal': 'Pilpal',
  'hithpalpel': 'Hithpalpel',
  'pealal': 'Pealal',
  'piel-passive': 'Piel passive',
  'hishtaphel': 'Hishtaphel',
  'tiphil': 'Tiphil',
  'nithpael': 'Nithpael',
  'hothpaal': 'Hothpaal',
  // Aramaic: Biblical Aramaic's and the Peshitta's.
  'peal': 'Peal',
  'peil': 'Peil',
  'pael': 'Pael',
  'aphel': 'Aphel',
  'haphel': 'Haphel',
  'shaphel': 'Shaphel',
  'hithpeel': 'Hithpeel',
  'hithpaal': 'Hithpaal',
  'ithpeel': 'Ithpeel',
  'ithpaal': 'Ithpaal',
  'ethpeel': 'Ethpeel',
  'ethpaal': 'Ethpaal',
  'ethpaual': 'Ethpaual',
  'ettaphal': 'Ettaphal',
  'eshtaphal': 'Eshtaphal',
  'palpel': 'Palpel',
  'ethpalpal': 'Ethpalpal',
  'paiel': 'Paiel',
  'pamel': 'Pamel',
  'parel': 'Parel',
  'ethpali': 'Ethpali',
  'taphel': 'Taphel',
  'ethaphal': 'Ethaphal',
  'ithpolel': 'Ithpolel',
};

/// The languages of scripture's words, by the schema's codes: Hebrew's `he`
/// appears only in a list beside an Aramaic, for a word both write alike.
const Map<String, String> wordLanguages = {
  'he': 'Hebrew',
  'arc': 'Biblical Aramaic',
  'syc': 'Peshitta Syriac',
};

/// `kingdom-of-god` as a heading: "Kingdom of god".
String _topicTitle(String topic) {
  const names = {'god', 'yahweh', 'christ', 'jesus', 'israel'};
  String capital(String w) => '${w[0].toUpperCase()}${w.substring(1)}';
  final words = topic.split('-').where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return topic;
  return [
    for (final (i, w) in words.indexed)
      i == 0 || names.contains(w) ? capital(w) : w,
  ].join(' ');
}

/// A Haqor lexicon entry as the reader sees it, from the outline down to the
/// evidence: the root and its gloss stay on top; below them an Overview tab
/// gives the summary and lists what the entry holds, and the Words, Cognates
/// and Doctrine tabs hold the detail. Each word opens on a click to its
/// stems, senses and verses. In [editing] mode every text can be tapped to
/// change it.
class HaqorLexiconEntryView extends StatefulWidget {
  const HaqorLexiconEntryView({
    super.key,
    required this.entry,
    this.editing = false,
    this.onEdit,
    this.onReviewNote,
    this.showSignOff = false,
    this.onNavigateToPassage,
    this.leading,
    this.embedded = false,
    this.bottomInset = 0,
    this.occurrences,
    this.initialOccurrences = false,
    this.onOccurrencesChanged,
    this.initialWord,
    this.onOpenRoot,
    this.rootBehind,
    this.onOpenRootEntry,
    this.onOpenName,
    this.currentName,
  });

  final LexiconEntryDraft entry;
  final bool editing;
  final LexiconEdit? onEdit;
  final LexiconReviewNote? onReviewNote;

  /// Show where the entry stands in review (signed off, changed since, or
  /// draft), as the review page does; otherwise only a draft is marked.
  final bool showSignOff;
  final LexiconNavigate? onNavigateToPassage;

  /// Shown above the entry: in the word sheet, who or what the word names.
  final Widget? leading;

  /// For a name entry, lay it out in full without a scroll or padding of its
  /// own, to stand in another page's list.
  final bool embedded;

  /// Room left below each tab's list, for a sheet's bottom inset.
  final double bottomInset;

  /// The word sheet shares this tab bar with the entry.
  final Widget? occurrences;
  final bool initialOccurrences;
  final ValueChanged<bool>? onOccurrencesChanged;

  /// Open on this word of the entry (its index in `words`), expanded in the
  /// Words tab: in the word sheet, the lexeme the review assigned the word.
  final int? initialWord;

  /// For a name entry, return to the root entry [rootBehind] it was opened
  /// from (pop the page, or reselect it in review). Only the name's root that
  /// leads to that entry takes it: a compound name opened from its second
  /// root's entry still links its first root to that root's own entry.
  final VoidCallback? onOpenRoot;

  /// The id of the root entry [onOpenRoot] returns to.
  final String? rootBehind;

  /// For a name entry, open the root entry (by id) one of its roots leads to:
  /// a compound name links each element's root. The review page selects
  /// that entry; when null, the entry opens on a page of its own. [onOpenRoot]
  /// still takes the name's own root, where given.
  final ValueChanged<String>? onOpenRootEntry;

  /// For a root entry, open one of the names formed from it: the review page
  /// selects the name's own entry, to review it in full. When null, the name
  /// opens on a page of its own.
  final ValueChanged<LexiconEntryDraft>? onOpenName;

  /// For a root entry, the latest copy of one of its names: the review page
  /// gives its own, so a name signed off there is marked so on its root.
  final LexiconEntryDraft Function(LexiconEntryDraft name)? currentName;

  @override
  State<HaqorLexiconEntryView> createState() => _HaqorLexiconEntryViewState();
}

enum _Tab { overview, words, cognates, doctrine, occurrences }

/// The entry's tabs' height, which its pinned bar is sized to.
const _tabHeight = 28.0;

class _HaqorLexiconEntryViewState extends State<HaqorLexiconEntryView>
    with TickerProviderStateMixin {
  late List<_Tab> _tabs = _tabsFor(widget);
  late TabController _controller;
  bool _showingOccurrences = false;
  final _scrollKey = GlobalKey<NestedScrollViewState>();

  /// The words opened to their detail, by index.
  final Set<int> _expanded = {};
  final Map<int, GlobalKey> _wordKeys = {};

  static List<_Tab> _tabsFor(HaqorLexiconEntryView view) => [
    _Tab.overview,
    _Tab.words,
    if (_list(view.entry.data, 'cognates').isNotEmpty) _Tab.cognates,
    if (_list(view.entry.data, 'doctrine').isNotEmpty) _Tab.doctrine,
    if (view.occurrences != null) _Tab.occurrences,
  ];

  void _reportOccurrences() {
    final visible = _tabs[_controller.index] == _Tab.occurrences;
    if (visible == _showingOccurrences) return;
    _showingOccurrences = visible;
    widget.onOccurrencesChanged?.call(visible);
    if (visible) _scrollHeaderAway();
  }

  /// Give the Occurrences tab the header's room as it opens: its filters stay
  /// put above its list, and under the header a phone has no height left for
  /// the verses.
  void _scrollHeaderAway() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _showingOccurrences) _scrollHeaderBy(double.infinity);
    });
  }

  void _scrollHeaderBy(double delta) {
    final outer = _scrollKey.currentState?.outerController;
    if (outer == null || !outer.hasClients) return;
    final position = outer.position;
    final target = (position.pixels + delta).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (target != position.pixels) outer.jumpTo(target);
  }

  /// The occurrence list has a scroll of its own, apart from the entry's, so
  /// the header is moved for it: away as the list scrolls down, and back as
  /// it is pulled past its top.
  bool _onOccurrencesScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    if (n is OverscrollNotification && n.overscroll < 0) {
      _scrollHeaderBy(n.overscroll);
    } else if (n is ScrollUpdateNotification && n.dragDetails != null) {
      final delta = n.scrollDelta ?? 0;
      final pastTop = n.metrics.pixels < n.metrics.minScrollExtent;
      if (delta > 0 ? !pastTop : pastTop) _scrollHeaderBy(delta);
    }
    return false;
  }

  TabController _makeController(_Tab selected) => TabController(
    length: _tabs.length,
    vsync: this,
    initialIndex: _tabs.contains(selected) ? _tabs.indexOf(selected) : 0,
  )..addListener(_reportOccurrences);

  @override
  void initState() {
    super.initState();
    _showingOccurrences =
        widget.initialOccurrences && widget.occurrences != null;
    _controller = _makeController(
      _showingOccurrences ? _Tab.occurrences : _Tab.overview,
    );
    if (_showingOccurrences) _scrollHeaderAway();
    // A lone word needs no click to open.
    final words = _list(widget.entry.data, 'words').length;
    if (words == 1) _expanded.add(0);
    final initial = widget.initialWord;
    if (initial != null && initial < words) {
      _expanded.add(initial);
      if (!_showingOccurrences) _controller.index = _tabs.indexOf(_Tab.words);
      _reveal(initial, 30);
    }
  }

  @override
  void didUpdateWidget(HaqorLexiconEntryView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final tabs = _tabsFor(widget);
    if (listEquals(tabs, _tabs)) return;
    final current = _tabs[_controller.index];
    _controller.dispose();
    _tabs = tabs;
    _controller = _makeController(current);
    _reportOccurrences();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _open(_Tab tab) {
    final index = _tabs.indexOf(tab);
    if (index >= 0) _controller.animateTo(index);
  }

  /// Open word [index] in the Words tab and scroll it into view.
  void _openWord(int index) {
    setState(() => _expanded.add(index));
    _open(_Tab.words);
    _reveal(index, 30);
  }

  void _reveal(int index, int tries) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final context = _wordKeys[index]?.currentContext;
      final box = context?.findRenderObject();
      final scrollable = context == null ? null : Scrollable.maybeOf(context);
      if (box == null || scrollable == null || _controller.indexIsChanging) {
        if (tries > 0) {
          _reveal(index, tries - 1);
          WidgetsBinding.instance.scheduleFrame();
        }
        return;
      }
      unawaited(
        scrollable.position.ensureVisible(
          box,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = widget.entry.data;
    final scope = _EntryScope(
      entry: widget.entry,
      editing: widget.editing,
      review: widget.showSignOff,
      onEdit: widget.onEdit,
      onReviewNote: widget.onReviewNote,
      onNavigateToPassage: widget.onNavigateToPassage,
      onOpenRoot: _openRoot,
    );
    // English text quotes Hebrew and the cognates' scripts inline, which the
    // app's body font lacks.
    final withScripts = theme.copyWith(
      textTheme: theme.textTheme.apply(
        fontFamilyFallback: const [
          _hebrewFont,
          'Cardo',
          ...cognateFontFallback,
        ],
      ),
      // Tight chips: a sense's verse citations and a word's cognates fit
      // more to a row.
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      chipTheme: theme.chipTheme.copyWith(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        labelPadding: const EdgeInsets.symmetric(horizontal: 4),
      ),
    );
    String counted(String name, String key) {
      final n = _list(data, key).length;
      return n == 0 ? name : '$name ($n)';
    }

    if (widget.embedded || widget.entry.isName) {
      return _EntryScopeProvider(
        scope: scope,
        child: Theme(
          data: withScripts,
          child: _NameEntryBody(
            entry: widget.entry,
            showSignOff: widget.showSignOff,
            editing: widget.editing,
            leading: widget.leading,
            embedded: widget.embedded,
            bottomInset: widget.bottomInset,
            rootLink: _rootLink,
          ),
        ),
      );
    }

    return _EntryScopeProvider(
      scope: scope,
      child: Theme(
        data: withScripts,
        child: LayoutBuilder(
          // The whole entry scrolls: the header scrolls away with the tab's
          // content, so on a phone the content has the height, and the tab
          // bar stays pinned at the top.
          builder: (context, constraints) {
            final compact =
                constraints.maxWidth <
                _tabs.length * MediaQuery.textScalerOf(context).scale(120);
            final tabBar = _pinnedTabBar(theme, compact, counted);
            return ScrollConfiguration(
              // TabBarView keeps adjacent lists attached to the nested primary
              // controller. A desktop auto scrollbar cannot use that controller.
              behavior: ScrollConfiguration.of(
                context,
              ).copyWith(scrollbars: false),
              child: NestedScrollView(
                key: _scrollKey,
                headerSliverBuilder: (context, _) => [
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ?widget.leading,
                        _Header(
                          entry: widget.entry,
                          showSignOff: widget.showSignOff,
                        ),
                      ],
                    ),
                  ),
                  // Absorbed, so the header scrolls away exactly and the body
                  // below, inset by the bar, never slides under it.
                  SliverOverlapAbsorber(
                    handle: NestedScrollView.sliverOverlapAbsorberHandleFor(
                      context,
                    ),
                    sliver: SliverPersistentHeader(
                      pinned: true,
                      delegate: tabBar,
                    ),
                  ),
                ],
                body: Padding(
                  padding: EdgeInsets.only(top: tabBar.maxExtent),
                  child: TabBarView(
                    controller: _controller,
                    children: [
                      for (final tab in _tabs)
                        switch (tab) {
                          _Tab.overview => _overview(context),
                          _Tab.occurrences =>
                            NotificationListener<ScrollNotification>(
                              onNotification: _onOccurrencesScroll,
                              child: widget.occurrences!,
                            ),
                          _Tab.words => _words(context),
                          _Tab.cognates => _tabList(
                            tab,
                            subtitle:
                                'The same root in the other Semitic languages',
                            children: _grouped(
                              context,
                              _byOrigin(data, 'cognates'),
                              keyPrefix: 'haqor-cognate-origin',
                              other: 'Not tied to one root',
                              (cognates) => [
                                for (final (_, c) in cognates)
                                  _CognateRow(cognate: c),
                              ],
                            ),
                          ),
                          _Tab.doctrine => _tabList(
                            tab,
                            subtitle:
                                "What scripture's use of the word teaches",
                            children: [
                              for (final d in _list(data, 'doctrine'))
                                _DoctrineItem(item: d),
                            ],
                          ),
                        },
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  _PinnedTabBar _pinnedTabBar(
    ThemeData theme,
    bool compact,
    String Function(String name, String key) counted,
  ) {
    final height = compact ? 34.0 : _tabHeight;
    Tab buildTab(_Tab tab) {
      final label = switch (tab) {
        _Tab.overview => 'Overview',
        _Tab.occurrences => 'Occurrences',
        _Tab.words => counted('Words', 'words'),
        _Tab.cognates => counted('Cognates', 'cognates'),
        _Tab.doctrine => counted('Doctrine', 'doctrine'),
      };
      if (!compact) return Tab(height: height, text: label);
      final icon = switch (tab) {
        _Tab.overview => Icons.dashboard_outlined,
        _Tab.words => Icons.menu_book_outlined,
        _Tab.cognates => Icons.language,
        _Tab.doctrine => Icons.lightbulb_outline,
        _Tab.occurrences => Icons.manage_search,
      };
      return Tab(
        height: height,
        child: Tooltip(message: label, child: Icon(icon)),
      );
    }

    return _PinnedTabBar(
      height: height,
      color: theme.colorScheme.surface,
      tabBar: TabBar(
        controller: _controller,
        isScrollable: !compact,
        tabAlignment: compact ? TabAlignment.fill : TabAlignment.start,
        labelPadding: compact ? EdgeInsets.zero : null,
        tabs: [for (final tab in _tabs) buildTab(tab)],
      ),
    );
  }

  Widget _tabList(
    _Tab tab, {
    String? subtitle,
    required List<Widget> children,
  }) {
    final theme = Theme.of(context);
    return ListView(
      key: PageStorageKey('${widget.entry.id}/${tab.name}'),
      padding: EdgeInsets.fromLTRB(16, 12, 16, 32 + widget.bottomInset),
      children: [
        if (subtitle != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ...children,
      ],
    );
  }

  /// What tapping the name entry's root at [index] does: the root leading to
  /// the entry behind the page goes where [HaqorLexiconEntryView.onOpenRoot]
  /// says, and any other root with an entry opens that entry. Null for a root with no entry yet.
  VoidCallback? _rootLink(int index, HaqorLexiconNameRoot root) =>
      root.entryId.isEmpty ? null : () => _openRoot(root);

  /// Open the entry [root] leads to, from a name's roots or a root named in
  /// the prose.
  void _openRoot(HaqorLexiconNameRoot root) {
    if (widget.onOpenRoot != null && root.entryId == widget.rootBehind) {
      return widget.onOpenRoot!();
    }
    final onOpenRootEntry = widget.onOpenRootEntry;
    if (onOpenRootEntry != null) return onOpenRootEntry(root.entryId);
    unawaited(
      HaqorLexiconRootPage.open(
        context,
        entryId: root.entryId,
        root: root.root,
        onNavigateToPassage: widget.onNavigateToPassage,
      ),
    );
  }

  void _openName(LexiconEntryDraft name) {
    final onOpenName = widget.onOpenName;
    if (onOpenName != null) return onOpenName(name);
    unawaited(
      HaqorLexiconNamePage.open(
        context,
        name: name,
        rootBehind: widget.entry.id,
        onNavigateToPassage: widget.onNavigateToPassage,
      ),
    );
  }

  Widget _overview(BuildContext context) {
    final theme = Theme.of(context);
    final data = widget.entry.data;
    final words = _list(data, 'words');
    final cognates = _list(data, 'cognates');
    final doctrine = _list(data, 'doctrine');
    final tags = _strings(data, 'tags');
    return _tabList(
      _Tab.overview,
      children: [
        _EditableText(
          node: data,
          field: 'summary',
          label: 'summary',
          multiline: true,
          markdown: true,
          style: theme.textTheme.bodyLarge?.copyWith(height: 1.45),
        ),
        if (tags.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final tag in tags)
                Chip(
                  label: Text(tag),
                  visualDensity: VisualDensity.compact,
                  labelStyle: theme.textTheme.labelSmall,
                ),
            ],
          ),
        ],
        if (words.isNotEmpty)
          _OverviewSection(
            title: 'Words',
            onOpen: () => _open(_Tab.words),
            children: _grouped(
              context,
              _byOrigin(data, 'words'),
              keyPrefix: 'haqor-origin',
              other: 'Other words',
              (words) => [
                for (final spelling in _bySpelling(words))
                  if (spelling.length == 1)
                    _WordSummaryRow(
                      word: spelling.single.$2,
                      onTap: () => _openWord(spelling.single.$1),
                    )
                  else
                    _SpellingSummaryRow(words: spelling, onOpen: _openWord),
              ],
            ),
          ),
        if (cognates.isNotEmpty)
          _OverviewSection(
            title: 'Cognates',
            onOpen: () => _open(_Tab.cognates),
            children: _grouped(
              context,
              _byOrigin(data, 'cognates'),
              keyPrefix: 'haqor-cognate-origin',
              other: 'Not tied to one root',
              (cognates) => [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final (_, c) in cognates)
                      ActionChip(
                        visualDensity: VisualDensity.compact,
                        label: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text:
                                    '${cognateLanguages[_str(c, 'lang')] ?? _str(c, 'lang')} ',
                                style: theme.textTheme.labelMedium,
                              ),
                              TextSpan(
                                text: _str(c, 'form'),
                                style: foreignStyle(_str(c, 'form'), size: 16),
                              ),
                            ],
                          ),
                        ),
                        onPressed: () => _open(_Tab.cognates),
                      ),
                  ],
                ),
              ],
            ),
          ),
        if (widget.entry.names.isNotEmpty)
          _OverviewSection(
            title: 'Names',
            onOpen: () => _openName(widget.entry.names.first),
            children: [
              for (final name in widget.entry.names)
                _NameRow(
                  name: widget.currentName?.call(name) ?? name,
                  showSignOff: widget.showSignOff,
                  onTap: () => _openName(name),
                ),
            ],
          ),
        if (doctrine.isNotEmpty)
          _OverviewSection(
            title: 'Doctrine',
            onOpen: () => _open(_Tab.doctrine),
            children: [
              for (final d in doctrine)
                InkWell(
                  borderRadius: BorderRadius.circular(4),
                  onTap: () => _open(_Tab.doctrine),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: theme.colorScheme.outline,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            _topicTitle(_str(d, 'topic')),
                            style: theme.textTheme.bodyLarge,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        if (widget.editing)
          Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.tertiaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Editor's note (not shown to readers)",
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onTertiaryContainer,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _EditableText(
                    node: data,
                    field: 'note',
                    label: "Editor's note",
                    multiline: true,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onTertiaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _words(BuildContext context) {
    final words = _list(widget.entry.data, 'words');
    final allOpen = _expanded.length >= words.length;
    return _tabList(
      _Tab.words,
      children: [
        if (words.length > 1)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              icon: Icon(allOpen ? Icons.unfold_less : Icons.unfold_more),
              label: Text(allOpen ? 'Collapse all' : 'Expand all'),
              onPressed: () => setState(() {
                if (allOpen) {
                  _expanded.clear();
                } else {
                  _expanded.addAll([for (var i = 0; i < words.length; i++) i]);
                }
              }),
            ),
          ),
        ..._grouped(
          context,
          _byOrigin(widget.entry.data, 'words'),
          keyPrefix: 'haqor-origin',
          other: 'Other words',
          showNote: true,
          (words) {
            _WordPart part(int i, Map<String, dynamic> word, bool showLemma) =>
                _WordPart(
                  key: _wordKeys.putIfAbsent(i, GlobalKey.new),
                  word: word,
                  showLemma: showLemma,
                  support: i < widget.entry.support.length
                      ? widget.entry.support[i]
                      : null,
                  expanded: _expanded.contains(i),
                  onToggle: () => setState(() {
                    if (!_expanded.remove(i)) _expanded.add(i);
                  }),
                );
            return [
              for (final spelling in _bySpelling(words))
                if (spelling.length == 1)
                  _WordCard(
                    child: part(spelling.single.$1, spelling.single.$2, true),
                  )
                else
                  _SpellingCard(
                    words: [for (final (_, word) in spelling) word],
                    children: [
                      for (final (i, word) in spelling) part(i, word, false),
                    ],
                  ),
            ];
          },
        ),
      ],
    );
  }
}

/// What every part of the view needs, without threading it through each.
class _EntryScope {
  const _EntryScope({
    required this.entry,
    required this.editing,
    required this.review,
    required this.onEdit,
    required this.onReviewNote,
    required this.onNavigateToPassage,
    required this.onOpenRoot,
  });

  final LexiconEntryDraft entry;
  final bool editing;

  /// Whether the entry is shown for review, where the evidence for each
  /// word starts open.
  final bool review;
  final LexiconEdit? onEdit;
  final LexiconReviewNote? onReviewNote;
  final LexiconNavigate? onNavigateToPassage;

  /// Open the entry of a root the prose names.
  final ValueChanged<HaqorLexiconNameRoot> onOpenRoot;
}

/// The link the prose gives a root it names: `haqor-root:kwn`.
const _rootScheme = 'haqor-root:';

class _EntryScopeProvider extends InheritedWidget {
  const _EntryScopeProvider({required this.scope, required super.child});

  final _EntryScope scope;

  static _EntryScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_EntryScopeProvider>()!.scope;

  static _EntryScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_EntryScopeProvider>()?.scope;

  @override
  bool updateShouldNotify(_EntryScopeProvider oldWidget) => true;
}

/// A string of the entry, which in editing mode can be tapped to change.
class _EditableText extends StatelessWidget {
  const _EditableText({
    required this.node,
    required this.field,
    required this.label,
    this.style,
    this.multiline = false,
    this.markdown = false,
  });

  final Map<String, dynamic> node;
  final String field;
  final String label;
  final TextStyle? style;
  final bool multiline;

  /// Whether the text is Markdown (a summary or a doctrine statement:
  /// paragraphs and lists), shown
  /// rendered. It is still edited as its source.
  final bool markdown;

  @override
  Widget build(BuildContext context) {
    final scope = _EntryScopeProvider.of(context);
    final text = _str(node, field);
    // Glosses, notes and prose are English even when they open on a Hebrew
    // word, so they always run left to right; the forms themselves are
    // shown by their own widgets.
    const direction = TextDirection.ltr;
    final roots = {for (final r in scope.entry.proseRoots) r.root: r};
    Widget shown(String text, {bool open = true}) => markdown
        ? Directionality(
            textDirection: direction,
            child: MarkdownNote(
              // While editing, a tap edits the text.
              open
                  ? linkProseRoots(
                      linkProseReferences(text),
                      roots.keys.toSet(),
                      (root) => '$_rootScheme${roots[root]!.entryId}',
                    )
                  : linkProseReferences(text),
              onTapHref: (href) {
                if (!href.startsWith(_rootScheme)) return false;
                final id = href.substring(_rootScheme.length);
                for (final root in scope.entry.proseRoots) {
                  if (root.entryId != id) continue;
                  scope.onOpenRoot(root);
                  break;
                }
                return true;
              },
              style: style,
              openElements: open,
            ),
          )
        : Text(text, style: style, textDirection: direction);
    if (!scope.editing || scope.onEdit == null) {
      if (text.isEmpty) return const SizedBox.shrink();
      return shown(text);
    }
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: () =>
          scope.onEdit!(node, field, label: label, multiline: multiline),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: text.isEmpty
                  ? Text(
                      'Add $label',
                      style: style?.copyWith(
                        fontStyle: FontStyle.italic,
                        color: theme.colorScheme.outline,
                      ),
                    )
                  : shown(text, open: false),
            ),
            Icon(
              Icons.edit_outlined,
              size: 14,
              color: theme.colorScheme.outline,
            ),
          ],
        ),
      ),
    );
  }
}

/// The root, its gloss and its review status: what stays above the tabs.
class _Header extends StatelessWidget {
  const _Header({required this.entry, this.showSignOff = false});

  final LexiconEntryDraft entry;
  final bool showSignOff;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = entry.data;
    final root = _str(data, 'root');
    final homograph = data['homograph'];
    // A phone has no room for the sign-off chip beside the root and gloss.
    final chipBelow = showSignOff && MediaQuery.sizeOf(context).width < 600;
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Tooltip(
          message: 'Root',
          child: Text(
            root.split('').join(' '),
            textDirection: TextDirection.rtl,
            style: foreignStyle(root, size: 24),
          ),
        ),
        if (homograph is int)
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text('$homograph', style: theme.textTheme.labelSmall),
          ),
        const SizedBox(width: 16),
        Expanded(
          child: _EditableText(
            node: data,
            field: 'gloss',
            label: 'gloss',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        if (showSignOff && !chipBelow) _SignOffChip(entry: entry),
      ],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
      // Not yet signed off: marked on a line of its own, so the reader sees
      // it even on a phone.
      child: !showSignOff && entry.signOff.toReview
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                row,
                const SizedBox(height: 4),
                LexiconUnreviewedMark(entry: entry),
              ],
            )
          : chipBelow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                row,
                _SignOffChip(entry: entry),
              ],
            )
          : row,
    );
  }
}

/// A part of the Overview: a heading that opens its tab, and its outline.
class _OverviewSection extends StatelessWidget {
  const _OverviewSection({
    required this.title,
    required this.onOpen,
    required this.children,
  });

  final String title;
  final VoidCallback onOpen;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: theme.textTheme.titleSmall)),
              TextButton(onPressed: onOpen, child: const Text('Details')),
            ],
          ),
          const Divider(height: 8),
          ...children,
        ],
      ),
    );
  }
}

/// The grammar a word's header shows: `noun m`, `verb`.
String _grammar(Map<String, dynamic> word) {
  final gender = _str(word, 'gender');
  return [
    _str(word, 'pos'),
    if (gender.isNotEmpty) gender == 'mf' ? 'm/f' : gender,
  ].where((s) => s.isNotEmpty).join(' ');
}

/// What a closed word holds: its stems and how many senses.
String _wordOutline(Map<String, dynamic> word) {
  final stems = _list(word, 'stems');
  final senses =
      _list(word, 'senses').length +
      stems.fold(0, (n, s) => n + _list(s, 'senses').length);
  final stemNames = [
    for (final s in stems) _stemNames[_str(s, 'stem')] ?? _str(s, 'stem'),
  ];
  return [
    if (stemNames.isNotEmpty) stemNames.join(', '),
    if (senses > 0) senses == 1 ? '1 sense' : '$senses senses',
    if (_list(word, 'greek').isNotEmpty) 'NT Greek',
  ].join(' · ');
}

/// One of an entry's older roots (`origins`), null for no one root, with the
/// words or cognates that name it and their indexes in the entry.
typedef _OriginGroup = ({
  Map<String, dynamic>? origin,
  List<(int, Map<String, dynamic>)> items,
});

/// The entry's [key] (`words` or `cognates`) with their indexes, grouped by
/// the older root each names in `origin` (the entry's `origins`), in the
/// order the origins are listed; those naming none of them go last, with no
/// origin. One group with no origin when the entry lists none.
List<_OriginGroup> _byOrigin(Map<String, dynamic> data, String key) {
  final items = _list(data, key);
  final origins = _list(data, 'origins');
  if (origins.isEmpty) return [(origin: null, items: items.indexed.toList())];
  final groups = [
    for (final origin in origins)
      (origin: origin, items: <(int, Map<String, dynamic>)>[]),
  ];
  final rest = <(int, Map<String, dynamic>)>[];
  for (final (i, item) in items.indexed) {
    final id = _str(item, 'origin');
    final group = groups.where((g) => _str(g.origin, 'id') == id).firstOrNull;
    (group?.items ?? rest).add((i, item));
  }
  return [
    ...groups.where((g) => g.items.isNotEmpty),
    if (rest.isNotEmpty) (origin: null, items: rest),
  ];
}

/// [groups], each under its origin's heading with a rule beside it, as
/// [build] lays out its items; just [build]'s widgets when there is only the
/// one group with no origin. [other] heads the items naming no origin.
List<Widget> _grouped(
  BuildContext context,
  List<_OriginGroup> groups,
  List<Widget> Function(List<(int, Map<String, dynamic>)> items) build, {
  required String keyPrefix,
  required String other,
  bool showNote = false,
}) {
  if (groups.length == 1 && groups.single.origin == null) {
    return build(groups.single.items);
  }
  final theme = Theme.of(context);
  return [
    for (final group in groups)
      Padding(
        key: ValueKey('$keyPrefix-${_str(group.origin ?? {}, 'id')}'),
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _OriginHeading(
              origin: group.origin,
              other: other,
              showNote: showNote,
            ),
            Container(
              padding: const EdgeInsetsDirectional.only(start: 12),
              decoration: BoxDecoration(
                border: BorderDirectional(
                  start: BorderSide(
                    color: theme.colorScheme.outlineVariant,
                    width: 2,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: build(group.items),
              ),
            ),
          ],
        ),
      ),
  ];
}

/// The heading of the words or cognates of one of an entry's older roots:
/// the older sound that tells it apart, if any, and its gloss.
class _OriginHeading extends StatelessWidget {
  const _OriginHeading({
    required this.origin,
    required this.other,
    this.showNote = false,
  });

  /// Null for those that name none of the entry's origins, headed [other].
  final Map<String, dynamic>? origin;
  final String other;
  final bool showNote;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final origin = this.origin;
    final sounds = origin?['sounds'];
    final note = origin == null ? '' : _str(origin, 'note');
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (sounds is Map)
                for (final MapEntry(:key, :value) in sounds.entries)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: SemiticSoundTap(
                      translit: '$value',
                      tooltip:
                          '$key from the older sound $value: hear it and see '
                          'how it is made',
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$key $value',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: theme.colorScheme.onSecondaryContainer,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.volume_up_outlined,
                              size: 14,
                              color: theme.colorScheme.onSecondaryContainer,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              Expanded(
                child: Text(
                  origin == null ? other : _str(origin, 'gloss'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
          if (showNote && note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                note,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// [items] (words with their indexes) with those the entry writes alike
/// joined: the same lemma in the same language and of the same root, each a
/// different part of speech (טוֹב the adjective, the noun and the verb). A
/// spelling stands where its first word does. Words written alike in the same
/// part of speech are different words, so none of that spelling is joined.
List<List<(int, Map<String, dynamic>)>> _bySpelling(
  List<(int, Map<String, dynamic>)> items,
) {
  String spelling(Map<String, dynamic> word) =>
      [_str(word, 'lemma'), _wordLanguage(word), _str(word, 'root')].join('\n');
  final alike = <String, List<(int, Map<String, dynamic>)>>{};
  for (final item in items) {
    (alike[spelling(item.$2)] ??= []).add(item);
  }
  final placed = <String>{};
  final joined = <List<(int, Map<String, dynamic>)>>[];
  for (final item in items) {
    final key = spelling(item.$2);
    final group = alike[key]!;
    final parts = {for (final (_, word) in group) _str(word, 'pos')};
    if (group.length == 1 || parts.length < group.length) {
      joined.add([item]);
    } else if (placed.add(key)) {
      joined.add(group);
    }
  }
  return joined;
}

/// Words written alike in the Overview: the lemma once, then each word's
/// grammar and gloss; a tap on one opens it.
class _SpellingSummaryRow extends StatelessWidget {
  const _SpellingSummaryRow({required this.words, required this.onOpen});

  final List<(int, Map<String, dynamic>)> words;
  final void Function(int index) onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lemma = _str(words.first.$2, 'lemma');
    final lang = _wordLanguage(words.first.$2);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          lemma,
          textDirection: TextDirection.rtl,
          style: foreignStyle(lemma, size: 20),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, word) in words)
                InkWell(
                  borderRadius: BorderRadius.circular(4),
                  onTap: () => onOpen(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          _grammar(word),
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontStyle: FontStyle.italic,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            [
                              _str(word, 'gloss'),
                              if (lang.isNotEmpty) '($lang)',
                            ].join(' '),
                            style: theme.textTheme.bodyLarge,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A word in the Overview: lemma, grammar and gloss; a tap opens it.
class _WordSummaryRow extends StatelessWidget {
  const _WordSummaryRow({required this.word, required this.onTap});

  final Map<String, dynamic> word;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lemma = _str(word, 'lemma');
    final lang = _wordLanguage(word);
    return InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              lemma,
              textDirection: TextDirection.rtl,
              style: foreignStyle(lemma, size: 20),
            ),
            const SizedBox(width: 10),
            Text(
              _grammar(word),
              style: theme.textTheme.labelMedium?.copyWith(
                fontStyle: FontStyle.italic,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                [_str(word, 'gloss'), if (lang.isNotEmpty) '($lang)'].join(' '),
                style: theme.textTheme.bodyLarge,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A word the root forms, on a card of its own.
class _WordCard extends StatelessWidget {
  const _WordCard({required this.child});

  final _WordPart child;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}

/// Words written alike (`_bySpelling`) on one card: the lemma once, then
/// each word under its part of speech, opening on its own.
class _SpellingCard extends StatelessWidget {
  const _SpellingCard({required this.words, required this.children});

  final List<Map<String, dynamic>> words;
  final List<_WordPart> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lemma = _str(words.first, 'lemma');
    return Card(
      key: ValueKey('haqor-spelling-$lemma'),
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  lemma,
                  textDirection: TextDirection.rtl,
                  style: foreignStyle(lemma, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    words.map((w) => _str(w, 'pos')).join(' · '),
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontStyle: FontStyle.italic,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (final child in children) ...[const Divider(height: 1), child],
        ],
      ),
    );
  }
}

/// A word the root forms: closed, its lemma, grammar, gloss and outline;
/// open, its summary, stems, senses with their verses, usage and Greek.
/// Without [showLemma] it is one of the words of a `_SpellingCard`, which
/// shows the lemma they share.
class _WordPart extends StatelessWidget {
  const _WordPart({
    super.key,
    required this.word,
    required this.showLemma,
    this.support,
    required this.expanded,
    required this.onToggle,
  });

  final Map<String, dynamic> word;
  final bool showLemma;
  final bool expanded;
  final VoidCallback onToggle;

  /// Its evidence counted (haqor-core's `WordSupport`), when the hub sent it.
  final Map<String, dynamic>? support;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reviewNote = _EntryScopeProvider.of(context).onReviewNote;
    final lemma = _str(word, 'lemma');
    final stems = _list(word, 'stems');
    final senses = _list(word, 'senses');
    final greek = _list(word, 'greek');
    final usage = word['usage'] is Map<String, dynamic>
        ? word['usage'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final lang = _wordLanguage(word);
    final ownRoot = _str(word, 'root');
    final outline = _wordOutline(word);
    return Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            if (showLemma) ...[
                              Text(
                                lemma,
                                textDirection: TextDirection.rtl,
                                style: foreignStyle(lemma, size: 24),
                              ),
                              const SizedBox(width: 12),
                            ],
                            Expanded(
                              child: Text(
                                _grammar(word),
                                style: theme.textTheme.labelLarge?.copyWith(
                                  fontStyle: FontStyle.italic,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                        // Its own line: beside the lemma it began half way
                        // across a narrow pane and wrapped into short lines.
                        _EditableText(
                          node: word,
                          field: 'gloss',
                          label: 'gloss',
                          style: theme.textTheme.titleMedium,
                        ),
                        if (lang.isNotEmpty || ownRoot.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              [
                                if (lang.isNotEmpty) lang,
                                if (ownRoot.isNotEmpty) 'root $ownRoot',
                              ].join(' · '),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.tertiary,
                              ),
                            ),
                          ),
                        if (outline.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              outline,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        if (support != null) _SupportLine(support: support!),
                        if (reviewNote != null)
                          TextButton.icon(
                            icon: const Icon(
                              Icons.rate_review_outlined,
                              size: 16,
                            ),
                            label: const Text('Note on word'),
                            onPressed: () {
                              final scope = _EntryScopeProvider.of(context);
                              final key = _nodePointer(scope.entry.data, word);
                              if (key != null) reviewNote('word', key);
                            },
                          ),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.expand_more,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: !expanded
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Divider(height: 1),
                        const SizedBox(height: 8),
                        _SoundTags(ids: _strings(word, 'cognate_ids')),
                        if (support != null) _SupportDetail(support: support!),
                        _EditableText(
                          node: word,
                          field: 'summary',
                          label: 'summary',
                          multiline: true,
                          markdown: true,
                          style: theme.textTheme.bodyMedium,
                        ),
                        for (final stem in stems) _StemBlock(stem: stem),
                        if (senses.isNotEmpty) _SenseList(senses: senses),
                        if (_list(usage, 'parallels').isNotEmpty ||
                            _list(usage, 'opposites').isNotEmpty ||
                            _list(usage, 'phrases').isNotEmpty)
                          _Usage(usage: usage),
                        if (greek.isNotEmpty) _GreekBridge(greek: greek),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _StemBlock extends StatelessWidget {
  const _StemBlock({required this.stem});

  final Map<String, dynamic> stem;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = _str(stem, 'stem');
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  _stemNames[name] ?? name,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _EditableText(
                  node: stem,
                  field: 'gloss',
                  label: 'stem gloss',
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
          _SoundTags(ids: _strings(stem, 'cognate_ids')),
          _SenseList(senses: _list(stem, 'senses')),
        ],
      ),
    );
  }
}

/// Senses numbered 1, 2…, their narrower senses a, b….
class _SenseList extends StatelessWidget {
  const _SenseList({required this.senses, this.depth = 0});

  final List<Map<String, dynamic>> senses;
  final int depth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reviewNote = _EntryScopeProvider.of(context).onReviewNote;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, sense) in senses.indexed)
          Padding(
            padding: EdgeInsets.only(top: 8, left: depth * 20.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 24,
                  child: Text(
                    depth == 0
                        ? '${i + 1}.'
                        : '${String.fromCharCode(0x61 + i % 26)}.',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _EditableText(
                        node: sense,
                        field: 'gloss',
                        label: 'sense gloss',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      _EditableText(
                        node: sense,
                        field: 'definition',
                        label: 'definition',
                        multiline: true,
                        style: theme.textTheme.bodyMedium,
                      ),
                      if (reviewNote != null)
                        TextButton.icon(
                          icon: const Icon(
                            Icons.rate_review_outlined,
                            size: 16,
                          ),
                          label: const Text('Note on sense'),
                          onPressed: () {
                            final scope = _EntryScopeProvider.of(context);
                            final key = _str(sense, 'id').isNotEmpty
                                ? _str(sense, 'id')
                                : _nodePointer(scope.entry.data, sense);
                            if (key != null) reviewNote('sense', key);
                          },
                        ),
                      if (_strings(sense, 'tags').isNotEmpty)
                        Text(
                          _strings(sense, 'tags').join(', '),
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      _SoundTags(ids: _strings(sense, 'cognate_ids')),
                      _Citations(evidence: _list(sense, 'evidence')),
                      if (_list(sense, 'senses').isNotEmpty)
                        _SenseList(
                          senses: _list(sense, 'senses'),
                          depth: depth + 1,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Usage extends StatelessWidget {
  const _Usage({required this.usage});

  final Map<String, dynamic> usage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget related(String title, List<Map<String, dynamic>> items, String key) {
      if (items.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(title, style: theme.textTheme.labelLarge),
          ),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      Text(
                        _str(item, key),
                        textDirection: TextDirection.rtl,
                        style: foreignStyle(_str(item, key), size: 20),
                      ),
                      _EditableText(
                        node: item,
                        field: key == 'phrase' ? 'gloss' : 'note',
                        label: key == 'phrase' ? 'phrase gloss' : 'note',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                  _Citations(evidence: _list(item, 'evidence')),
                ],
              ),
            ),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          related('Set in parallel with', _list(usage, 'parallels'), 'lemma'),
          related('Set against', _list(usage, 'opposites'), 'lemma'),
          related('Phrases', _list(usage, 'phrases'), 'phrase'),
        ],
      ),
    );
  }
}

/// The Greek words connecting the New Testament to the Hebrew word. Shown
/// last and labelled: the Septuagint is a translation, no evidence of the
/// Hebrew's meaning; a loan (the Hebrew word borrowed into Greek) is marked.
class _GreekBridge extends StatelessWidget {
  const _GreekBridge({required this.greek});

  final List<Map<String, dynamic>> greek;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('In the New Testament', style: theme.textTheme.labelLarge),
          for (final g in greek)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        _str(g, 'lemma'),
                        style: foreignStyle(_str(g, 'lemma'), size: 19),
                      ),
                      _EditableText(
                        node: g,
                        field: 'gloss',
                        label: 'Greek gloss',
                        style: theme.textTheme.bodyMedium,
                      ),
                      if (_str(g, 'relation') == 'loan')
                        Tooltip(
                          message:
                              'The Hebrew word itself, borrowed into Greek: the '
                              "New Testament's use of it is evidence of its sense",
                          child: Chip(
                            label: const Text('loan'),
                            visualDensity: VisualDensity.compact,
                            labelStyle: theme.textTheme.labelSmall,
                          ),
                        ),
                    ],
                  ),
                  _Citations(evidence: _list(g, 'evidence')),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CognateRow extends StatelessWidget {
  const _CognateRow({required this.cognate});

  final Map<String, dynamic> cognate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lang = _str(cognate, 'lang');
    final form = _str(cognate, 'form');
    final translit = _str(cognate, 'translit');
    final relation = _str(cognate, 'relation');
    final sounds = cognate['sounds'] is Map
        ? (cognate['sounds'] as Map).entries.toList()
        : const <MapEntry<dynamic, dynamic>>[];
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              cognateLanguages[lang] ?? lang,
              style: theme.textTheme.labelLarge,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      form,
                      textDirection: directionOf(form),
                      style: foreignStyle(form, size: 22),
                    ),
                    if (translit.isNotEmpty && translit != form)
                      Text(
                        translit,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    if (relation.isNotEmpty && relation != 'cognate')
                      Chip(
                        label: Text(relation),
                        visualDensity: VisualDensity.compact,
                        labelStyle: theme.textTheme.labelSmall,
                      ),
                    for (final MapEntry(:key, :value) in sounds)
                      Tooltip(
                        message:
                            'The older sound this cognate shows behind the '
                            'letter: hear it and see how it is made',
                        child: ActionChip(
                          label: Text('$key = $value'),
                          avatar: const Icon(
                            Icons.volume_up_outlined,
                            size: 14,
                          ),
                          visualDensity: VisualDensity.compact,
                          labelStyle: foreignStyle('$key', size: 13),
                          onPressed: () => showSemiticSound(context, '$value'),
                        ),
                      ),
                  ],
                ),
                _EditableText(
                  node: cognate,
                  field: 'gloss',
                  label: 'cognate gloss',
                  style: theme.textTheme.bodyLarge,
                ),
                _EditableText(
                  node: cognate,
                  field: 'note',
                  label: 'cognate note',
                  multiline: true,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                _Citations(evidence: _list(cognate, 'evidence')),
                Builder(
                  builder: (context) {
                    final entry = _EntryScopeProvider.of(context).entry;
                    return ElementActions(
                      element: ElementRef.cognate(
                        entry: entry.id,
                        root: _str(entry.data, 'root'),
                        language: cognateLanguages[lang] ?? lang,
                        word: form,
                        gloss: _str(cognate, 'gloss'),
                      ),
                      compact: true,
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DoctrineItem extends StatelessWidget {
  const _DoctrineItem({required this.item});

  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reviewNote = _EntryScopeProvider.of(context).onReviewNote;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _topicTitle(_str(item, 'topic')),
            style: theme.textTheme.titleSmall,
          ),
          ElementActions(
            element: ElementRef.doctrine(
              entry: _EntryScopeProvider.of(context).entry.id,
              root: _str(_EntryScopeProvider.of(context).entry.data, 'root'),
              topic: _topicTitle(_str(item, 'topic')),
            ),
            compact: true,
          ),
          if (reviewNote != null)
            TextButton.icon(
              icon: const Icon(Icons.rate_review_outlined, size: 16),
              label: const Text('Note on doctrine'),
              onPressed: () {
                final scope = _EntryScopeProvider.of(context);
                final key = _nodePointer(scope.entry.data, item);
                if (key != null) reviewNote('doctrine', key);
              },
            ),
          const SizedBox(height: 4),
          _EditableText(
            node: item,
            field: 'statement',
            label: 'statement',
            markdown: true,
            multiline: true,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
          ),
          _Citations(evidence: _list(item, 'evidence')),
        ],
      ),
    );
  }
}

/// A sense's, cognate's or statement's evidence as chips: verses (filled
/// for those whose use defines the sense) open the verse; sources open the
/// citation.
class _Citations extends StatelessWidget {
  const _Citations({required this.evidence});

  final List<Map<String, dynamic>> evidence;

  @override
  Widget build(BuildContext context) {
    if (evidence.isEmpty) return const SizedBox.shrink();
    final scope = _EntryScopeProvider.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          for (final citation in evidence)
            if (citation['ref'] is String)
              ActionChip(
                visualDensity: VisualDensity.compact,
                // A defining verse (one fixing the meaning) is filled, not
                // starred: an icon took a chip's worth of width.
                backgroundColor: _str(citation, 'role') == 'defining'
                    ? theme.colorScheme.primaryContainer
                    : null,
                side: _str(citation, 'role') == 'defining'
                    ? BorderSide(color: theme.colorScheme.primaryContainer)
                    : null,
                labelStyle: _str(citation, 'role') == 'defining'
                    ? TextStyle(color: theme.colorScheme.onPrimaryContainer)
                    : null,
                label: Text(referenceLabel(scope.entry, citation)),
                tooltip: _str(citation, 'note').isEmpty
                    ? null
                    : _str(citation, 'note'),
                onPressed: () => _showVerse(context, scope, citation),
              )
            else
              ActionChip(
                visualDensity: VisualDensity.compact,
                avatar: const Icon(Icons.menu_book_outlined, size: 14),
                label: Text(
                  '${_str(citation, 'source')} · ${_str(citation, 'locator')}',
                ),
                tooltip: _str(citation, 'note').isEmpty
                    ? null
                    : _str(citation, 'note'),
                onPressed: () => _showSource(context, scope, citation),
              ),
        ],
      ),
    );
  }
}

/// `Gen.1.3` as `Genesis 1:3`, with a range's end (`–11` or `–2:4`).
String referenceLabel(LexiconEntryDraft entry, Map<String, dynamic> citation) {
  String label(String reference) {
    final verse = entry.verses[reference];
    if (verse == null) return reference;
    final book = bookDisplayName(verse.book - 1, useEnglish: true);
    return '$book ${verse.chapter}:${verse.verse}';
  }

  final first = _str(citation, 'ref');
  final to = _str(citation, 'to');
  if (to.isEmpty) return label(first);
  final a = entry.verses[first];
  final b = entry.verses[to];
  if (a == null || b == null) return '${label(first)}–$to';
  return a.chapter == b.chapter
      ? '${label(first)}–${b.verse}'
      : '${label(first)}–${b.chapter}:${b.verse}';
}

void _showVerse(
  BuildContext context,
  _EntryScope scope,
  Map<String, dynamic> citation,
) {
  final references = [
    _str(citation, 'ref'),
    if (_str(citation, 'to').isNotEmpty) _str(citation, 'to'),
  ];
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => _EntryScopeProvider(
      scope: scope,
      child: StatefulBuilder(
        builder: (context, setSheetState) {
          final theme = Theme.of(context);
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    referenceLabel(scope.entry, citation),
                    style: theme.textTheme.titleMedium,
                  ),
                  if (_str(citation, 'role') == 'defining')
                    Text(
                      'Defines the sense',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  for (final reference in references)
                    if (scope.entry.verses[reference] case final verse?)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              verse.original,
                              textDirection: directionOf(verse.original),
                              style: foreignStyle(
                                verse.original,
                                size: 22,
                              ).copyWith(height: 1.6),
                            ),
                            if (verse.peshitta.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Peshitta',
                                style: theme.textTheme.labelSmall,
                              ),
                              Text(
                                verse.peshitta,
                                textDirection: TextDirection.rtl,
                                style: foreignStyle(
                                  verse.peshitta,
                                  size: 20,
                                ).copyWith(height: 1.6),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Text(
                              verse.english,
                              style: theme.textTheme.bodyLarge,
                            ),
                          ],
                        ),
                      )
                    else
                      Text('$reference: no such verse'),
                  const SizedBox(height: 12),
                  if (scope.editing || _str(citation, 'note').isNotEmpty)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.notes,
                          size: 16,
                          color: theme.colorScheme.outline,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _EditableText(
                            node: citation,
                            field: 'note',
                            label: 'note on this verse',
                            multiline: true,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (scope.onNavigateToPassage != null &&
                      scope.entry.verses[references.first] != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        icon: const Icon(Icons.open_in_new),
                        label: const Text('Go to passage'),
                        onPressed: () {
                          final verse = scope.entry.verses[references.first]!;
                          Navigator.of(sheetContext).pop();
                          scope.onNavigateToPassage!(
                            verse.book - 1,
                            verse.chapter,
                            verse.verse,
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}

void _showSource(
  BuildContext context,
  _EntryScope scope,
  Map<String, dynamic> citation,
) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) => _EntryScopeProvider(
      scope: scope,
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          final url = _str(citation, 'url');
          return AlertDialog(
            title: Text(_str(citation, 'source')),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(
                  _str(citation, 'locator'),
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                _EditableText(
                  node: citation,
                  field: 'note',
                  label: 'note',
                  multiline: true,
                  style: theme.textTheme.bodyMedium,
                ),
                if (url.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SelectableText(url, style: theme.textTheme.bodySmall),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    ),
  );
}

/// The cognates a word, stem or sense names in `cognate_ids`, each with the
/// older sound it shows behind a merged letter of the root (`ע ġ`): what
/// tells one older root from another in a single spelling.
class _SoundTags extends StatelessWidget {
  const _SoundTags({required this.ids});

  final List<String> ids;

  @override
  Widget build(BuildContext context) {
    if (ids.isEmpty) return const SizedBox.shrink();
    final scope = _EntryScopeProvider.of(context);
    final theme = Theme.of(context);
    final cognates = {
      for (final c in _list(scope.entry.data, 'cognates'))
        if (_str(c, 'id').isNotEmpty) _str(c, 'id'): c,
    };
    String label(String id) {
      final c = cognates[id];
      if (c == null) return id;
      final sounds = c['sounds'] is Map
          ? (c['sounds'] as Map).entries
                .map((e) => '${e.key} ${e.value}')
                .join(', ')
          : '';
      final lang = cognateLanguages[_str(c, 'lang')] ?? _str(c, 'lang');
      return [
        if (sounds.isNotEmpty) sounds,
        '$lang ${_str(c, 'form')}',
      ].join(' · ');
    }

    /// The older sound the cognate shows, when it is one the pronunciation
    /// guide can play.
    String? firstSound(String id) {
      final sounds = cognates[id]?['sounds'];
      if (sounds is! Map) return null;
      for (final v in sounds.values) {
        if (semiticSoundFor('$v') != null) return '$v';
      }
      return null;
    }

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          for (final id in ids)
            if (firstSound(id) case final sound?)
              Tooltip(
                message:
                    'Cognate evidence for this sense: tap to hear $sound '
                    'and see how it is made',
                child: ActionChip(
                  avatar: Icon(
                    Icons.call_split,
                    size: 14,
                    color: theme.colorScheme.tertiary,
                  ),
                  label: Text(label(id)),
                  visualDensity: VisualDensity.compact,
                  labelStyle: foreignStyle(label(id), size: 13),
                  onPressed: () => showSemiticSound(context, sound),
                ),
              )
            else
              Tooltip(
                message: 'Cognate evidence for this sense',
                child: Chip(
                  avatar: Icon(
                    Icons.call_split,
                    size: 14,
                    color: theme.colorScheme.tertiary,
                  ),
                  label: Text(label(id)),
                  visualDensity: VisualDensity.compact,
                  labelStyle: foreignStyle(label(id), size: 13),
                ),
              ),
        ],
      ),
    );
  }
}

int _int(Map<String, dynamic> m, String key) => (m[key] as num?)?.toInt() ?? 0;

Map<String, dynamic> _map(Map<String, dynamic> m, String key) =>
    m[key] is Map<String, dynamic>
    ? m[key] as Map<String, dynamic>
    : const <String, dynamic>{};

String _plural(int n, String one, [String? many]) =>
    '$n ${n == 1 ? one : (many ?? '${one}s')}';

/// A word's evidence counted, in a line: its uses in scripture, the verses
/// cited for it, and the balance of cognates sharing its meaning against
/// those against it (which count double): every cognate of the root where
/// it has none of its own, else those of another older root behind a merged
/// letter.
class _SupportLine extends StatelessWidget {
  const _SupportLine({required this.support});

  final Map<String, dynamic> support;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final uses = support['uses'];
    final cognates = _map(support, 'cognates');
    final sharing = _int(cognates, 'sharing_languages');
    final differing = _int(cognates, 'differing_languages');
    final balance = _int(cognates, 'balance');
    final kin = (support['kin'] as List?)?.length ?? 0;
    final style = theme.textTheme.labelMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final balanceColor = balance < 0
        ? theme.colorScheme.error
        : balance > 0
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text.rich(
        TextSpan(
          style: style,
          children: [
            TextSpan(
              text: [
                if (uses is num) _plural(uses.toInt(), 'use'),
                '${_plural(_int(support, 'cited'), 'verse')} '
                    '(${_int(support, 'defining')} defining)',
                'cognates: $sharing for, $differing against',
              ].join(' · '),
            ),
            const TextSpan(text: ' · balance '),
            TextSpan(
              text: balance > 0 ? '+$balance' : '$balance',
              style: style?.copyWith(
                color: balanceColor,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (kin > 0) TextSpan(text: ' · ${_plural(kin, 'kin sense')}'),
          ],
        ),
      ),
    );
  }
}

/// A word's evidence in full: the cognates for and against its meaning, and
/// its kin in sibling words with their own counts.
/// The cognates for and against a word and its kin senses, in a box that
/// opens on a tap: open from the start in review, shut for a reader.
class _SupportDetail extends StatefulWidget {
  const _SupportDetail({required this.support});

  final Map<String, dynamic> support;

  @override
  State<_SupportDetail> createState() => _SupportDetailState();
}

class _SupportDetailState extends State<_SupportDetail> {
  bool? _open;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final support = widget.support;
    final open = _open ?? _EntryScopeProvider.of(context).review;
    final cognates = _map(support, 'cognates');
    List<String> names(String key) => [
      for (final n in (cognates[key] as List?) ?? const []) '$n',
    ];
    final sharing = names('sharing');
    final differing = names('differing');
    final possible = names('possible');
    final kin = [
      for (final k in (support['kin'] as List?) ?? const [])
        if (k is Map<String, dynamic>) k,
    ];
    final style = theme.textTheme.bodySmall;
    Widget line(String label, String text, {Color? color}) => Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: style?.copyWith(fontWeight: FontWeight.w600, color: color),
            ),
            TextSpan(text: text),
          ],
        ),
        style: foreignStyle(text, size: 13),
      ),
    );
    final box = theme.colorScheme.outlineVariant;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        border: Border.all(color: box),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: () => setState(() => _open = !open),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Cognates: ${sharing.length} for, '
                      '${differing.length} against',
                      style: style?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Icon(
                    open ? Icons.expand_less : Icons.expand_more,
                    size: 18,
                    color: theme.colorScheme.outline,
                  ),
                ],
              ),
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  line(
                    'Cognates sharing its meaning',
                    sharing.isEmpty ? 'none' : sharing.join(', '),
                    color: theme.colorScheme.primary,
                  ),
                  line(
                    'Cognates against it (count double)',
                    differing.isEmpty ? 'none' : differing.join(', '),
                    color: differing.isEmpty ? null : theme.colorScheme.error,
                  ),
                  if (possible.isNotEmpty)
                    line('Possible', possible.join(', ')),
                  for (final k in kin)
                    line(
                      'Kin',
                      '${k['sense']} — ${[if (k['uses'] is num) _plural((k['uses'] as num).toInt(), 'use'), '${_plural(_int(k, 'cited'), 'verse')} (${_int(k, 'defining')} defining)', _plural(_int(k, 'cognates'), 'cognate')].join(', ')}',
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The entry's tab bar, kept at the top as the entry scrolls.
class _PinnedTabBar extends SliverPersistentHeaderDelegate {
  const _PinnedTabBar({
    required this.tabBar,
    required this.height,
    required this.color,
  });

  final TabBar tabBar;

  /// The tabs' own height. [TabBar.preferredSize] never reports less than
  /// the default 46, which left a band of empty bar above shorter tabs.
  final double height;
  final Color color;

  @override
  double get minExtent => height + tabBar.indicatorWeight;

  @override
  double get maxExtent => minExtent;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) =>
      Material(
        color: color,
        child: SizedBox(
          height: maxExtent,
          child: Align(alignment: Alignment.bottomLeft, child: tabBar),
        ),
      );

  @override
  bool shouldRebuild(_PinnedTabBar old) =>
      old.tabBar != tabBar || old.height != height || old.color != color;
}

/// Where an entry stands in review, as a chip: signed off (with the day),
/// changed since sign-off, or draft.
class _SignOffChip extends StatelessWidget {
  const _SignOffChip({required this.entry});

  final LexiconEntryDraft entry;

  @override
  Widget build(BuildContext context) {
    final on = entry.signedOffOn;
    final label = switch (entry.signOff) {
      LexiconSignOff.signedOff => on == null ? 'Signed off' : 'Signed off $on',
      LexiconSignOff.changed => 'Changed since sign-off',
      LexiconSignOff.draft => 'Draft',
    };
    return Chip(
      key: const ValueKey('lexicon-sign-off-chip'),
      avatar: LexiconSignOffIcon(entry: entry, tooltip: false),
      label: Text(label),
      visualDensity: VisualDensity.compact,
    );
  }
}

/// The reader's mark on an entry not yet signed off, or changed since it
/// was: it has not been checked by hand. A signed-off entry carries no mark.
class LexiconUnreviewedMark extends StatelessWidget {
  const LexiconUnreviewedMark({
    super.key,
    required this.entry,
    this.dense = false,
  });

  final LexiconEntryDraft entry;

  /// Smaller, for a card.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final signOff = entry.signOff;
    if (!signOff.toReview) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final changed = signOff == LexiconSignOff.changed;
    final label = changed ? 'Changed since review' : 'Not yet reviewed';
    final message = changed
        ? 'This entry has changed since it was reviewed and signed off; '
              'the changes have not been checked yet.'
        : 'This entry is a draft: it has not yet been reviewed and signed '
              'off by hand.';
    final textStyle = dense
        ? theme.textTheme.labelSmall
        : theme.textTheme.labelMedium;
    Widget chip(bool link) => Container(
      key: ValueKey('lexicon-unreviewed-${entry.id}'),
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 6 : 8,
        vertical: dense ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            changed ? Icons.history : Icons.rate_review_outlined,
            size: dense ? 14 : 16,
            color: scheme.onTertiaryContainer,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: textStyle?.copyWith(
              color: scheme.onTertiaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (link) ...[
            const SizedBox(width: 2),
            Icon(
              Icons.chevron_right,
              size: dense ? 14 : 16,
              color: scheme.onTertiaryContainer,
            ),
          ],
        ],
      ),
    );
    // With admin tools on, the mark opens the entry in review, to sign off.
    return ValueListenableBuilder<bool>(
      valueListenable: adminModeChanges,
      builder: (context, admin, _) {
        if (!admin) return Tooltip(message: message, child: chip(false));
        final navigate = _EntryScopeProvider.maybeOf(
          context,
        )?.onNavigateToPassage;
        return Tooltip(
          message: '$message Tap to review it.',
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              key: ValueKey('lexicon-unreviewed-link-${entry.id}'),
              borderRadius: BorderRadius.circular(8),
              onTap: () => unawaited(
                HaqorLexiconReviewPage.open(
                  context,
                  initialEntry: entry,
                  onNavigateToPassage: navigate,
                ),
              ),
              child: chip(true),
            ),
          ),
        );
      },
    );
  }
}

/// An icon for where an entry stands in review, as the review list marks
/// each entry.
class LexiconSignOffIcon extends StatelessWidget {
  const LexiconSignOffIcon({
    super.key,
    required this.entry,
    this.tooltip = true,
    this.size = 18,
    this.label,
  });

  final LexiconEntryDraft entry;
  final bool tooltip;
  final double size;

  /// Which entry the tooltip is about, before where it stands: a root's row
  /// in the review list names each of its names' marks.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final on = entry.signedOffOn;
    final (icon, color, message) = switch (entry.signOff) {
      LexiconSignOff.signedOff => (
        Icons.verified,
        scheme.primary,
        on == null ? 'Signed off' : 'Signed off $on',
      ),
      LexiconSignOff.changed => (
        Icons.history,
        scheme.tertiary,
        'Changed ${entry.data['updated']}, since sign-off'
            '${on == null ? '' : ' on $on'}',
      ),
      LexiconSignOff.draft => (
        Icons.radio_button_unchecked,
        scheme.outline,
        'Draft: not signed off',
      ),
    };
    final glyph = Icon(icon, size: size, color: color);
    if (!tooltip) return glyph;
    return Tooltip(
      message: label == null ? message : '$label: $message',
      child: glyph,
    );
  }
}

/// A name entry (haqor-core `data/lexicon/names`) in full: the name, what it
/// means, the root it is formed from, and the evidence.
class _NameEntryBody extends StatelessWidget {
  const _NameEntryBody({
    required this.entry,
    required this.showSignOff,
    required this.editing,
    required this.bottomInset,
    this.leading,
    this.embedded = false,
    required this.rootLink,
  });

  final LexiconEntryDraft entry;
  final bool showSignOff;
  final bool editing;
  final double bottomInset;
  final Widget? leading;
  final bool embedded;

  /// What tapping the root at an index does; null shows it without a link.
  final VoidCallback? Function(int index, HaqorLexiconNameRoot root) rootLink;

  /// "From the root(s)", then each root the name is formed from: a compound
  /// name has one per element, each linked to its own entry where it has one.
  Widget _roots(ThemeData theme, List<HaqorLexiconNameRoot> roots) {
    Widget root(int index, HaqorLexiconNameRoot root) {
      final label = Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: root.root.split('').join(' '),
              style: foreignStyle(root.root, size: 18),
            ),
            if (root.gloss.isNotEmpty)
              TextSpan(
                text: '  ${_firstGloss(root.gloss)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      );
      final link = rootLink(index, root);
      if (link == null) return label;
      return TextButton.icon(
        key: ValueKey(
          index == 0 ? 'haqor-name-root' : 'haqor-name-root-$index',
        ),
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          visualDensity: VisualDensity.compact,
        ),
        icon: const Icon(Icons.account_tree_outlined, size: 18),
        label: label,
        onPressed: link,
      );
    }

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        Text(
          roots.length == 1 ? 'From the root' : 'From the roots',
          style: theme.textTheme.bodyMedium,
        ),
        for (final (index, r) in roots.indexed) ...[
          if (index > 0) Text('+', style: theme.textTheme.bodyMedium),
          root(index, r),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = entry.data;
    final name = _str(data, 'name');
    final root = _str(data, 'root');
    final hasEtymology = root.isNotEmpty && _str(data, 'entry').isNotEmpty;
    final children = [
      ?leading,
      Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            name,
            textDirection: TextDirection.rtl,
            style: foreignStyle(name, size: 30),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _str(data, 'english'),
              style: theme.textTheme.titleLarge,
            ),
          ),
          if (showSignOff) _SignOffChip(entry: entry),
        ],
      ),
      if (!showSignOff && entry.signOff.toReview) ...[
        const SizedBox(height: 4),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: LexiconUnreviewedMark(entry: entry),
        ),
      ],
      const SizedBox(height: 4),
      _EditableText(
        node: data,
        field: 'gloss',
        label: 'gloss',
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 4),
      if (!hasEtymology)
        Text(
          'Etymology not established',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontStyle: FontStyle.italic,
          ),
        )
      else
        _roots(theme, entry.formedFrom),
      const SizedBox(height: 12),
      _EditableText(
        node: data,
        field: 'summary',
        label: 'summary',
        multiline: true,
        markdown: true,
        style: theme.textTheme.bodyLarge?.copyWith(height: 1.45),
      ),
      const SizedBox(height: 16),
      Text('Evidence', style: theme.textTheme.titleSmall),
      _Citations(evidence: _list(data, 'evidence')),
      if (editing) ...[
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.colorScheme.tertiaryContainer,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Editor's note (not shown to readers)",
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onTertiaryContainer,
                ),
              ),
              const SizedBox(height: 4),
              _EditableText(
                node: data,
                field: 'note',
                label: "Editor's note",
                multiline: true,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onTertiaryContainer,
                ),
              ),
            ],
          ),
        ),
      ],
    ];
    if (embedded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      );
    }
    return ListView(
      key: PageStorageKey('${entry.id}/name'),
      padding: EdgeInsets.fromLTRB(16, 8, 16, 32 + bottomInset),
      children: children,
    );
  }
}

/// A name formed from the root, in a root entry's overview.
class _NameRow extends StatelessWidget {
  const _NameRow({
    required this.name,
    required this.onTap,
    this.showSignOff = false,
  });

  final LexiconEntryDraft name;
  final VoidCallback onTap;

  /// Mark where the name stands in review, as the review list does, to keep
  /// track of which of a root's names are signed off.
  final bool showSignOff;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hebrew = _str(name.data, 'name');
    return InkWell(
      key: ValueKey('haqor-name-row-${name.id}'),
      borderRadius: BorderRadius.circular(4),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Text(
              hebrew,
              textDirection: TextDirection.rtl,
              style: foreignStyle(hebrew, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: _str(name.data, 'english'),
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextSpan(
                      text: '  ${_str(name.data, 'gloss')}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (showSignOff) ...[
              const SizedBox(width: 6),
              LexiconSignOffIcon(
                key: ValueKey('haqor-name-sign-off-${name.id}'),
                entry: name,
              ),
            ],
            Icon(
              Icons.chevron_right,
              size: 18,
              color: theme.colorScheme.outline,
            ),
          ],
        ),
      ),
    );
  }
}

/// A name entry on a page of its own, opened from its root's entry or from
/// the people who bear it.
class HaqorLexiconNamePage extends StatefulWidget {
  const HaqorLexiconNamePage({
    super.key,
    required this.name,
    this.onNavigateToPassage,
    this.onOpenRoot,
    this.rootBehind,
    this.store,
  });

  final LexiconEntryDraft name;
  final LexiconNavigate? onNavigateToPassage;
  final VoidCallback? onOpenRoot;

  /// The id of the root entry [onOpenRoot] returns to.
  final String? rootBehind;

  /// Where a name only listed under a root fetches its verses and roots;
  /// the hub's by default.
  final HaqorLexiconStore? store;

  /// Push the page for [name]. Opened from the root entry [rootBehind], the
  /// name's root that leads to it goes back; its other roots open their own.
  static Future<void> open(
    BuildContext context, {
    required LexiconEntryDraft name,
    LexiconNavigate? onNavigateToPassage,
    String? rootBehind,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => HaqorLexiconNamePage(
        name: name,
        onNavigateToPassage: onNavigateToPassage == null
            ? null
            : (book, chapter, verse) {
                Navigator.of(context).pop();
                onNavigateToPassage(book, chapter, verse);
              },
        onOpenRoot: rootBehind == null
            ? null
            : () => Navigator.of(context).pop(),
        rootBehind: rootBehind,
      ),
    ),
  );

  @override
  State<HaqorLexiconNamePage> createState() => _HaqorLexiconNamePageState();
}

class _HaqorLexiconNamePageState extends State<HaqorLexiconNamePage> {
  late LexiconEntryDraft _name = widget.name;

  @override
  void initState() {
    super.initState();
    if (_name.needsDetail) unawaited(_loadDetail());
  }

  /// A name listed under a root comes without its verses and resolved
  /// roots; fetch them, and keep the listing if that fails.
  Future<void> _loadDetail() async {
    try {
      final detail = await (widget.store ?? HaqorLexiconStore()).loadEntry(
        _name,
      );
      if (mounted) setState(() => _name = detail);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_str(_name.data, 'english'))),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: HaqorLexiconEntryView(
          key: ValueKey(_name),
          entry: _name,
          onNavigateToPassage: widget.onNavigateToPassage,
          onOpenRoot: widget.onOpenRoot,
          rootBehind: widget.rootBehind,
        ),
      ),
    ),
  );
}

/// A root entry on a page of its own, by id: where a compound name's other
/// root leads (Ahiram's אחה, opened from the name's page).
class HaqorLexiconRootPage extends StatefulWidget {
  const HaqorLexiconRootPage({
    super.key,
    required this.entryId,
    required this.root,
    this.onNavigateToPassage,
    this.store,
  });

  final String entryId;

  /// The root key, for the title while the entry loads.
  final String root;
  final LexiconNavigate? onNavigateToPassage;
  final HaqorLexiconStore? store;

  /// Push the page for the entry [entryId].
  static Future<void> open(
    BuildContext context, {
    required String entryId,
    required String root,
    LexiconNavigate? onNavigateToPassage,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => HaqorLexiconRootPage(
        entryId: entryId,
        root: root,
        onNavigateToPassage: onNavigateToPassage == null
            ? null
            : (book, chapter, verse) {
                Navigator.of(context).pop();
                onNavigateToPassage(book, chapter, verse);
              },
      ),
    ),
  );

  @override
  State<HaqorLexiconRootPage> createState() => _HaqorLexiconRootPageState();
}

class _HaqorLexiconRootPageState extends State<HaqorLexiconRootPage> {
  LexiconEntryDraft? _entry;
  Object? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final entry = await (widget.store ?? HaqorLexiconStore()).loadEntry(
        LexiconEntryDraft(id: widget.entryId, data: {}, verses: const {}),
      );
      if (mounted) setState(() => _entry = entry);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entry = _entry;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.root.split('').join(' '),
          textDirection: TextDirection.rtl,
          style: foreignStyle(widget.root, size: 20),
        ),
      ),
      body: entry != null
          ? Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: HaqorLexiconEntryView(
                  entry: entry,
                  onNavigateToPassage: widget.onNavigateToPassage,
                ),
              ),
            )
          : _error != null
          ? Center(child: Text('Could not load ${widget.root}: $_error'))
          : const Center(child: CircularProgressIndicator()),
    );
  }
}

/// The first of an entry's glosses (`father; be willing` → `father`), to
/// label a root with.
String _firstGloss(String gloss) => gloss.split(';').first.trim();

/// What a name means, in brief, from Haqor's name entry: shown on the word
/// sheet of a name with no person or place record, whose page would hold it;
/// a tap opens the entry.
class HaqorNameCard extends StatelessWidget {
  const HaqorNameCard({super.key, required this.name, required this.onOpen});

  final LexiconEntryDraft name;

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = name.data;
    final hebrew = _str(data, 'name');
    // Every root of a compound name, each spelled out (א ח ה + ר ו מ).
    final root = name.formedFrom
        .map((r) => r.root.split('').join(' '))
        .join(' + ');
    return Card(
      key: ValueKey('haqor-name-card-${name.id}'),
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'The name',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    hebrew,
                    textDirection: TextDirection.rtl,
                    style: foreignStyle(hebrew, size: 18),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      root,
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                      overflow: TextOverflow.ellipsis,
                      style: foreignStyle(
                        root,
                        size: 14,
                      ).copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: theme.colorScheme.outline,
                  ),
                ],
              ),
              Text(
                _str(data, 'gloss'),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (name.signOff.toReview) ...[
                const SizedBox(height: 4),
                LexiconUnreviewedMark(entry: name, dense: true),
              ],
              const SizedBox(height: 2),
              Text(
                markdownPlainText(_str(data, 'summary')),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
