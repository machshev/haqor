import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:rinf/rinf.dart';

import '../app_settings.dart';
import '../bible_data.dart';
import '../bindings/bindings.dart';
import '../commentary.dart';
import '../element_hub.dart';
import '../external_link.dart';
import '../request_failure.dart' show requestTimeout;
import '../study_workspace.dart';
import '../lexicon/haqor_lexicon_store.dart';
import '../lexicon/haqor_lexicon_view.dart';
import 'archaeology_page.dart';
import 'bible_timeline_page.dart';
import 'chapter_span.dart';
import 'element_actions.dart';
import 'family_tree.dart';
import 'place_map.dart';
import 'place_photos.dart';
import 'people_page.dart';
import 'places_page.dart';
import 'timeline_chart.dart';
import 'verse_text_cache.dart';
import 'word_info_sheet.dart'
    show
        BibleRefPreviewDialog,
        CanonDistribution,
        OccurrenceVerseRow,
        NtTextButton,
        VerseModeIcon,
        WordInfoSheet;

/// The icon for a kind of name: `person`, `place` or `other`.
IconData nameKindIcon(String kind) => switch (kind) {
  'person' => Icons.person_outline,
  'place' => Icons.place_outlined,
  _ => Icons.auto_awesome_outlined,
};

/// A word's person or place in brief, at the head of its word sheet: who or
/// what the word names here, which a shared name ("Zechariah") cannot say.
/// Tapping opens [NameDetailsPage].
class NameCard extends StatelessWidget {
  const NameCard({super.key, required this.name, required this.onOpen});

  final NameSummaryEntry name;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final details = [
      if (name.description.isNotEmpty) name.description,
      if (name.origin.isNotEmpty) name.origin,
    ].join(' · ');
    return Card.outlined(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: Icon(nameKindIcon(name.kind), color: scheme.primary),
        title: Text(name.name, style: theme.textTheme.titleMedium),
        subtitle: Text(
          [
            if (details.isNotEmpty) details,
            namedLabel(name.occurrences, name.newTestamentVerses),
          ].join('\n'),
        ),
        isThreeLine: details.isNotEmpty,
        trailing: const Icon(Icons.chevron_right),
        onTap: onOpen,
      ),
    );
  }
}

String mentionsLabel(int occurrences) =>
    'Named $occurrences time${occurrences == 1 ? '' : 's'} in the Hebrew Bible';

/// How often a name is given: in the Hebrew Bible by word, in the New
/// Testament by verse, or both, and never a zero beside the other.
String namedLabel(int occurrences, int newTestamentVerses) => [
  if (occurrences > 0 || newTestamentVerses == 0) mentionsLabel(occurrences),
  if (newTestamentVerses > 0)
    newTestamentLabel(newTestamentVerses, alone: occurrences == 0),
].join(' · ');

/// How many New Testament verses name it, following [mentionsLabel] or
/// [alone]: not all its words are tagged, so it is counted by verse.
String newTestamentLabel(int verses, {bool alone = false}) =>
    '${alone ? 'Named in' : 'in'} $verses New Testament '
    'verse${verses == 1 ? '' : 's'}';

/// A position in Google Maps, as a search for it, so the pin lands on it.
Uri googleMapsUri(double latitude, double longitude) => Uri.https(
  'www.google.com',
  '/maps/search/',
  {'api': '1', 'query': '$latitude,$longitude'},
);

/// A position in Google Earth, seen from 5 km, tilted to show the lie of
/// the land.
Uri googleEarthUri(double latitude, double longitude) => Uri.parse(
  'https://earth.google.com/web/@$latitude,$longitude,0a,5000d,35y,0h,45t,0r',
);

/// How a name page bookmarks its person or place in the active study.
class NameBookmarks {
  const NameBookmarks({required this.isBookmarked, required this.toggle});

  /// Whether the record of [key] (id [id] in this database) is bookmarked.
  final bool Function(String key, int id) isBookmarked;

  /// Bookmarks the name, or removes it when it is there: true when it ends
  /// up bookmarked.
  final Future<bool> Function(StudyName name) toggle;
}

/// Ask for the record [record] names: by its key, or by its number where
/// it is a name kept before records had keys.
GetNameEntity nameEntityRequest(int requestId, String record) =>
    switch (int.tryParse(record)) {
      final int id => GetNameEntity(requestId: requestId, id: id, key: ''),
      null => GetNameEntity(requestId: requestId, id: 0, key: record),
    };

/// What a link says the other is, in the singular.
String nameRelationLabel(String relation) => switch (relation) {
  'father' => 'Father',
  'mother' => 'Mother',
  'sibling' => 'Siblings',
  'partner' => 'Married to',
  'child' => 'Children',
  'founder' => 'Founded by',
  'inhabitant' => 'People of the place',
  'land' => 'Dwelt in',
  _ => relation,
};

/// How another name stands to a record's own, in words.
String otherNameLabel(String kind) => switch (kind) {
  'earlier' => 'Earlier named',
  'later' => 'Later named',
  'spelling' => 'Also spelled',
  'perhaps' => 'Perhaps the same as',
  _ => 'Also called',
};

/// [_flagLabel], for other pages' family links.
String? nameFlagLabel(String flag) => _flagLabel(flag);

/// TIPNR's flag on a link, in words.
String? _flagLabel(String flag) => switch (flag) {
  'a' => 'ancestor',
  'd' => 'their descendants',
  'f' => 'founder',
  '?' => 'uncertain',
  // Haqor's: Adam, "of God" (Luke 3:38), and Joseph of Jesus (Luke 3:23).
  'm' => 'by creation',
  's' => 'as was supposed',
  _ => null,
};

/// Everything known of a person, place or other named thing: what the text
/// says of them, their family and other links (each opening its own page),
/// the forms of their name (each opening its word sheet), where a place may
/// have been, and every verse naming them, the name marked in each.
class NameDetailsPage extends StatefulWidget {
  const NameDetailsPage({
    super.key,
    this.id = 0,
    this.wordName,
    this.record = '',
    this.title,
    this.useEnglishBookNames = false,
    this.ntSyriac = false,
    this.ntGreek = false,
    this.onNtGreekChanged,
    this.onNavigateToPassage,
    this.sendRequest,
    this.sendVerseTextsRequest,
    this.sendTimelineRequest,
    this.basemap,
    this.bookmarks,
    this.openOnFamily = false,
  });

  /// The route's name, so going to a passage can close every page of names
  /// opened one from another.
  static const routeName = 'name-details';

  /// The record's id in this database, for a page opened from another; or 0
  /// where it is opened by [record].
  final int id;

  /// Haqor's entry for the word this was opened from, which its record may
  /// not list among its names.
  final HaqorLexiconNameText? wordName;

  /// The record's key, as a study, link or note keeps it (or the number a
  /// name kept before keys holds); empty where it is opened by [id].
  final String record;

  /// Shown until the record arrives.
  final String? title;
  final bool useEnglishBookNames;

  /// Show New Testament verses in Syriac script, as the reader is set to.
  final bool ntSyriac;

  /// Show New Testament verses in Greek, as the reader is set to. The page's
  /// switch between the Greek and the Peshitta is reported to
  /// [onNtGreekChanged], so the reader can follow it.
  final bool ntGreek;
  final ValueChanged<bool>? onNtGreekChanged;
  final void Function(int bookIndex, int chapter, int verse)?
  onNavigateToPassage;

  /// Stand in for the signals to Rust, for tests.
  final void Function(GetNameEntity)? sendRequest;
  final void Function(GetVerseTexts)? sendVerseTextsRequest;
  final void Function(GetBibleEvents)? sendTimelineRequest;
  final Basemap? basemap;

  /// Bookmarking in the active study; without it the page has no bookmark.
  final NameBookmarks? bookmarks;

  /// Open on the Family tab, where it has one: going from one person to
  /// another in a family tree stays in the tree.
  final bool openOnFamily;

  /// Open the page for [id], or [record], over [context].
  static Future<void> open(
    BuildContext context, {
    int id = 0,
    HaqorLexiconNameText? wordName,
    String record = '',
    String? title,
    bool useEnglishBookNames = false,
    bool ntSyriac = false,
    bool ntGreek = false,
    ValueChanged<bool>? onNtGreekChanged,
    void Function(int bookIndex, int chapter, int verse)? onNavigateToPassage,
    NameBookmarks? bookmarks,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: routeName),
      builder: (_) => NameDetailsPage(
        id: id,
        wordName: wordName,
        record: record,
        title: title,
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
  State<NameDetailsPage> createState() => _NameDetailsPageState();
}

class _NameDetailsPageState extends State<NameDetailsPage> {
  static int _nextRequestId = 1;

  /// Whether the overview lists every other record of the name, not only
  /// the first few.
  bool _allNamesakes = false;

  /// Whether the overview shows the whole of a long summary.
  bool _wholeSummary = false;
  StreamSubscription<RustSignalPack<NameEntityInfo>>? _sub;
  int? _requestId;
  NameEntityInfo? _info;

  /// The verses' text, read as their rows scroll into view.
  late final VerseTextCache _verseTexts = VerseTextCache(
    send: widget.sendVerseTextsRequest,
  );

  /// Show the verses in English, as the word sheet's Occurrences tab does.
  bool _englishOnly = false;

  /// Whether New Testament verses are shown in Greek.
  late bool _ntGreek = widget.ntGreek;

  /// The books the verse list is narrowed to (1-based); empty for all.
  final Set<int> _books = {};

  @override
  void initState() {
    super.initState();
    _sub = NameEntityInfo.rustSignalStream.listen((pack) {
      final info = pack.message;
      if (!mounted || info.requestId != _requestId) return;
      setState(() => _info = info);
    });
    final request = widget.record.isEmpty
        ? GetNameEntity(
            requestId: _requestId = _nextRequestId++,
            id: widget.id,
            key: '',
          )
        : nameEntityRequest(_requestId = _nextRequestId++, widget.record);
    final send = widget.sendRequest;
    if (send != null) {
      send(request);
    } else {
      request.sendSignalToRust();
    }
    occurrenceVerseEnglishOnlyEnabled().then((enabled) {
      if (mounted) setState(() => _englishOnly = enabled);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _verseTexts.dispose();
    super.dispose();
  }

  void _toggleEnglishOnly() {
    setState(() => _englishOnly = !_englishOnly);
    setOccurrenceVerseEnglishOnlyEnabled(_englishOnly);
  }

  void _setNtGreek(bool greek) {
    setState(() => _ntGreek = greek);
    widget.onNtGreekChanged?.call(greek);
  }

  void _openOther(NameSummaryEntry other, {bool family = false}) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: NameDetailsPage.routeName),
          builder: (_) => NameDetailsPage(
            id: other.id,
            title: other.name,
            useEnglishBookNames: widget.useEnglishBookNames,
            ntSyriac: widget.ntSyriac,
            ntGreek: _ntGreek,
            onNtGreekChanged: widget.onNtGreekChanged,
            onNavigateToPassage: widget.onNavigateToPassage,
            sendRequest: widget.sendRequest,
            sendVerseTextsRequest: widget.sendVerseTextsRequest,
            sendTimelineRequest: widget.sendTimelineRequest,
            basemap: widget.basemap,
            bookmarks: widget.bookmarks,
            openOnFamily: family,
          ),
        ),
      );

  /// A find naming it, or found there, on a page of its own.
  void _openArtifact(NameEntityInfo info, ArtifactEntry artifact) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          // Named as a page of names, so going to a verse closes it too.
          settings: const RouteSettings(name: NameDetailsPage.routeName),
          builder: (_) => Scaffold(
            appBar: AppBar(title: Text(artifact.name)),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                ArtifactCard(
                  artifact: artifact,
                  sources: info.artifactSources,
                  useEnglishBookNames: widget.useEnglishBookNames,
                  onNavigateToPassage: _navigate,
                  onOpenPerson: _openOther,
                ),
              ],
            ),
          ),
        ),
      );

  /// Bookmark the person or place in the active study, or remove it.
  Future<void> _toggleBookmark(
    NameBookmarks bookmarks,
    NameSummaryEntry name,
  ) async {
    await bookmarks.toggle(
      StudyName(
        record: name.key.isEmpty ? '${name.id}' : name.key,
        id: name.id,
        name: name.name,
        kind: name.kind,
        description: name.description,
      ),
    );
    if (mounted) setState(() {});
  }

  /// Go to a verse in the reader, closing every page of names on the way.
  void Function(int bookIndex, int chapter, int verse)? get _navigate {
    final navigate = widget.onNavigateToPassage;
    if (navigate == null) return null;
    return (bookIndex, chapter, verse) {
      Navigator.of(
        context,
      ).popUntil((route) => route.settings.name != NameDetailsPage.routeName);
      navigate(bookIndex, chapter, verse);
    };
  }

  /// Go to a verse naming it, or with no reader to go to, show it.
  void _openVerse(NameVerse verse) {
    final bookIndex = verse.book - 1;
    final navigate = _navigate;
    if (navigate != null) {
      navigate(bookIndex, verse.chapter, verse.verse);
      return;
    }
    showDialog<void>(
      context: context,
      builder: (_) => BibleRefPreviewDialog(
        displayRef: _reference(verse),
        bookIndex: bookIndex,
        chapter: verse.chapter,
        verse: verse.verse,
        ntSyriac: widget.ntSyriac,
        ntGreek: _ntGreek,
      ),
    );
  }

  String _reference(NameVerse verse) =>
      '${bookDisplayName(verse.book - 1, useEnglish: widget.useEnglishBookNames)} '
      '${verse.chapter}:${verse.verse}';

  /// The word sheet of a form of the name, as for a word in the reader.
  void _openForm(NameFormEntry form) {
    final navigate = _navigate;
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) => WordInfoSheet(
        word: form.hebrew,
        syriac: false,
        sendVerseTextsRequest: widget.sendVerseTextsRequest,
        useEnglishBookNames: widget.useEnglishBookNames,
        nameBookmarks: widget.bookmarks,
        reportContext: {'nameForm': form.hebrew, 'nameEntity': widget.id},
        onNavigateToPassage: navigate == null
            ? null
            : (bookIndex, chapter, verse) {
                Navigator.pop(sheet);
                navigate(bookIndex, chapter, verse);
              },
      ),
    );
  }

  Widget _verseRow(NameVerse verse) => OccurrenceVerseRow(
    key: ValueKey('${verse.book}:${verse.chapter}:${verse.verse}'),
    cache: _verseTexts,
    displayRef: _reference(verse),
    bookIndex: verse.book - 1,
    chapter: verse.chapter,
    verse: verse.verse,
    highlightWords: const [],
    positions: _ntGreek && verse.book >= 40
        ? verse.greekPositions
        : verse.positions,
    englishOnly: _englishOnly,
    syriac: widget.ntSyriac && verse.book >= 40,
    greek: _ntGreek && verse.book >= 40,
    useEnglishBookNames: widget.useEnglishBookNames,
    onTap: () => _openVerse(verse),
  );

  @override
  Widget build(BuildContext context) {
    final info = _info;
    if (info == null || !info.found) {
      return Scaffold(
        appBar: _appBar(info),
        body: info == null
            ? const Center(child: CircularProgressIndicator())
            : const Center(child: Text('Nothing is known of this name.')),
      );
    }
    // The commentary on it has a tab, so it follows the notes as they change.
    final element = _element(info);
    return ValueListenableBuilder<ElementHub?>(
      valueListenable: elementHub,
      builder: (context, hub, _) => hub == null
          ? _tabs(context, info, const [])
          : ListenableBuilder(
              listenable: hub.changes,
              builder: (context, _) =>
                  _tabs(context, info, hub.notesOn(element)),
            ),
    );
  }

  ElementRef _element(NameEntityInfo info) => ElementRef.name(
    record: info.summary.key.isEmpty ? '${info.summary.id}' : info.summary.key,
    name: info.summary.name,
    nameKind: info.summary.kind,
    description: info.summary.description,
  );

  Widget _tabs(
    BuildContext context,
    NameEntityInfo info,
    List<CommentaryNote> notes,
  ) {
    final sections = _sections(context, info, notes);
    if (sections.length == 1) {
      return Scaffold(appBar: _appBar(info), body: sections.single.view);
    }
    final family = widget.openOnFamily
        ? sections.indexWhere((s) => s.key == _SectionKey.links)
        : -1;
    return DefaultTabController(
      length: sections.length,
      initialIndex: family < 0 ? 0 : family,
      child: Scaffold(
        appBar: _appBar(
          info,
          bottom: TabBar(
            tabs: [for (final s in sections) Tab(text: s.label)],
            isScrollable: true,
            tabAlignment: TabAlignment.start,
          ),
        ),
        // A tab that pans keeps its drags: a sideways one would otherwise be
        // taken as a swipe to the next tab, as that claims the finger first.
        body: Builder(
          builder: (context) {
            final tabs = DefaultTabController.of(context);
            return ListenableBuilder(
              listenable: tabs,
              builder: (context, _) => TabBarView(
                physics: sections[tabs.index.clamp(0, sections.length - 1)].pans
                    ? const NeverScrollableScrollPhysics()
                    : null,
                children: [for (final s in sections) s.view],
              ),
            );
          },
        ),
      ),
    );
  }

  /// The page's tabs: an overview, then one for each thing known of it.
  List<_Section> _sections(
    BuildContext context,
    NameEntityInfo info,
    List<CommentaryNote> notes,
  ) {
    final person = info.summary.kind == 'person';
    final linkGroups = _linkGroups(info);
    final places = [
      if (info.locations.isNotEmpty)
        _Section(_SectionKey.where, 'Where', _where(context, info)),
      if (linkGroups.isNotEmpty)
        _Section(
          _SectionKey.links,
          person ? 'Family' : 'Links',
          _links(context, info, linkGroups),
          pans: _hasTree(info),
        ),
      if (_haqorNames(info).isNotEmpty)
        _Section(_SectionKey.etymology, 'Etymology', _etymology(context, info)),
      if (info.artifacts.isNotEmpty)
        _Section(
          _SectionKey.finds,
          'Finds (${info.artifacts.length})',
          _finds(context, info),
        ),
      if (info.verses.isNotEmpty)
        _Section(
          _SectionKey.verses,
          'Verses (${info.verses.length})',
          _verses(context, info),
        ),
      if (info.events.isNotEmpty)
        _Section(
          _SectionKey.timeline,
          'Timeline (${info.events.length})',
          _timeline(context, info),
        ),
      if (notes.isNotEmpty)
        _Section(
          _SectionKey.commentary,
          'Commentary (${notes.length})',
          _page(context, [
            ElementActions(element: _element(info), study: false),
          ]),
        ),
      if (info.forms.isNotEmpty)
        _Section(
          _SectionKey.forms,
          'Forms (${info.forms.length})',
          _forms(context, info),
        ),
    ];
    final tabs = [for (final s in places) s.key];
    return [
      _Section(
        _SectionKey.overview,
        'Overview',
        // Beneath the tab controller, so its links can switch tabs.
        Builder(
          builder: (context) =>
              _overview(context, info, linkGroups, tabs, notes.length),
        ),
      ),
      ...places,
    ];
  }

  Map<String, List<NameLinkEntry>> _linkGroups(NameEntityInfo info) {
    final groups = <String, List<NameLinkEntry>>{};
    for (final link in info.links) {
      groups.putIfAbsent(link.relation, () => []).add(link);
    }
    return groups;
  }

  /// Haqor's entries for its names (Israel is also Jacob and Jeshurun), and
  /// for the word the page was opened from where that is not one of them.
  List<HaqorLexiconNameText> _haqorNames(NameEntityInfo info) => [
    ...info.haqorNames,
    if (widget.wordName case final word?
        when info.haqorNames.every((n) => n.id != word.id))
      word,
  ];

  /// What each of its names means, the root it is from, and the evidence.
  Widget _etymology(BuildContext context, NameEntityInfo info) =>
      _page(context, [
        for (final (i, name) in _haqorNames(info).indexed) ...[
          if (i > 0) const Divider(height: 40),
          HaqorLexiconEntryView(
            key: ValueKey('name-etymology-${name.id}'),
            entry: LexiconEntryDraft.fromName(name),
            embedded: true,
            onNavigateToPassage: _navigate,
          ),
        ],
      ]);

  /// A tab's page: a list at a readable measure.
  Widget _page(BuildContext context, List<Widget> children) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final side = _side(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(side, 8, side, 24 + bottom),
      children: children,
    );
  }

  Widget _section(BuildContext context, String title, List<Widget> children) =>
      Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: _heading(context)),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      );

  List<PlaceImageEntry> _photos(NameEntityInfo info) => [
    for (final image in info.images)
      if (!image.view) image,
  ];

  /// The other records of its name, each told apart by what it is and opening
  /// its own page: the first few, and the rest on asking.
  Widget _namesakes(BuildContext context, NameEntityInfo info) {
    final scheme = Theme.of(context).colorScheme;
    const few = 5;
    final all = info.namesakes;
    final shown = _allNamesakes || all.length <= few + 1
        ? all
        : all.take(few).toList();
    // One who goes by another name is found under it too: Jacob by Israel.
    final named = all.every((o) => o.name == info.summary.name)
        ? 'Others named ${info.summary.name}'
        : 'Others of the same name';
    return _section(context, named, [
      for (final other in shown)
        ListTile(
          key: ValueKey('name-namesake-${other.id}'),
          contentPadding: EdgeInsets.zero,
          dense: true,
          leading: Icon(nameKindIcon(other.kind), color: scheme.secondary),
          title: Text(
            [
              if (other.name != info.summary.name) other.name,
              other.description.isNotEmpty
                  ? other.description
                  : switch (other.kind) {
                      'person' => 'A person',
                      'place' => 'A place',
                      _ => 'Another of the name',
                    },
            ].join(': '),
          ),
          subtitle: Text(
            [
              if (other.origin.isNotEmpty) other.origin,
              namedLabel(other.occurrences, other.newTestamentVerses),
            ].join(' · '),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _openOther(other),
        ),
      if (shown.length < all.length)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            key: const ValueKey('name-namesakes-all'),
            onPressed: () => setState(() => _allNamesakes = true),
            child: Text('Show all ${all.length}'),
          ),
        ),
    ]);
  }

  /// Who or what it is at a glance: its kind and description, what its name
  /// means, a map of a place, its nearest links, and how much each tab holds,
  /// each going to its tab.
  Widget _overview(
    BuildContext context,
    NameEntityInfo info,
    Map<String, List<NameLinkEntry>> linkGroups,
    List<_SectionKey> tabs,
    int notes,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final summary = info.summary;
    final kind = [
      if (info.category.isNotEmpty) info.category,
      if (summary.origin.isNotEmpty) summary.origin,
    ].join(' · ');
    void go(_SectionKey key) {
      final i = tabs.indexOf(key);
      if (i >= 0) DefaultTabController.maybeOf(context)?.animateTo(i + 1);
    }

    final haqorNames = _haqorNames(info);
    final newTestament = info.verses.where((v) => v.book >= 40).length;
    final counts = <(_SectionKey, IconData, String)>[
      if (info.verses.isNotEmpty)
        (
          _SectionKey.verses,
          Icons.format_quote_outlined,
          namedLabel(summary.occurrences, newTestament),
        ),
      if (info.events.isNotEmpty)
        (
          _SectionKey.timeline,
          Icons.timeline,
          info.events.length == 1
              ? 'In 1 event of the Bible timeline'
              : 'In ${info.events.length} events of the Bible timeline',
        ),
      if (info.artifacts.isNotEmpty)
        (
          _SectionKey.finds,
          Icons.account_balance_outlined,
          info.artifacts.length == 1
              ? 'Attested by ${info.artifacts.single.name}'
              : 'Attested by ${info.artifacts.length} finds',
        ),
      if (haqorNames.isNotEmpty)
        (
          _SectionKey.etymology,
          Icons.account_tree_outlined,
          [
            haqorNames.length == 1 ? 'The name: ' : 'The names: ',
            haqorNames
                .map((n) => LexiconEntryDraft.fromName(n).data['gloss'] ?? '')
                .where((gloss) => gloss != '')
                .join(' · '),
          ].join(),
        ),
      if (info.forms.isNotEmpty)
        (
          _SectionKey.forms,
          Icons.translate,
          info.forms.length == 1
              ? 'Written 1 way'
              : 'Written ${info.forms.length} ways',
        ),
      if (notes > 0)
        (
          _SectionKey.commentary,
          Icons.comment_outlined,
          notes == 1 ? '1 commentary note' : '$notes commentary notes',
        ),
    ];
    final photos = _photos(info);

    return _page(context, [
      Row(
        children: [
          Icon(nameKindIcon(summary.kind), color: scheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              kind,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
      if (summary.description.isNotEmpty) ...[
        const SizedBox(height: 8),
        Text(summary.description, style: theme.textTheme.titleMedium),
      ],
      if (info.text.trim().isNotEmpty)
        _section(context, 'Summary', [
          _Summary(
            text: info.text.trim(),
            expanded: _wholeSummary,
            onToggle: () => setState(() => _wholeSummary = !_wholeSummary),
          ),
        ]),
      // The other names it goes by, and where the text gives each.
      if (info.otherNames.isNotEmpty) ...[
        const SizedBox(height: 8),
        for (final (i, other) in info.otherNames.indexed)
          Padding(
            key: ValueKey('name-other-$i'),
            padding: const EdgeInsets.only(bottom: 2),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${otherNameLabel(other.kind)}  ',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.primary,
                    ),
                  ),
                  TextSpan(
                    text: other.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if (other.note.isNotEmpty) TextSpan(text: ': ${other.note}'),
                ],
              ),
              style: theme.textTheme.bodyMedium,
            ),
          ),
      ],
      // Its own bookmark is in the app bar; adding commentary here, the
      // notes on their own tab.
      ElementActions(
        element: _element(info),
        study: false,
        notes: false,
        padding: const EdgeInsets.only(top: 4),
      ),
      if (info.locations.isNotEmpty) ...[
        const SizedBox(height: 16),
        _map(info, height: 220),
        if (info.locations.first.label.isNotEmpty || photos.isNotEmpty)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => go(_SectionKey.where),
              icon: const Icon(Icons.place_outlined, size: 18),
              label: Text(
                [
                  if (info.locations.first.label.isNotEmpty)
                    info.locations.first.label
                  else
                    'Where it was',
                  if (info.locations.length > 1)
                    '${info.locations.length - 1} other '
                        'site${info.locations.length == 2 ? '' : 's'}',
                  if (photos.isNotEmpty)
                    '${photos.length} photo${photos.length == 1 ? '' : 's'}',
                ].join(' · '),
              ),
            ),
          ),
      ],
      if (linkGroups.isNotEmpty)
        _section(context, summary.kind == 'person' ? 'Family' : 'Links', [
          for (final MapEntry(key: relation, value: links)
              in linkGroups.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${nameRelationLabel(relation)}  ',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.primary,
                      ),
                    ),
                    TextSpan(
                      text: links.length <= 5
                          ? links.map((l) => l.other.name).join(', ')
                          : '${links.take(4).map((l) => l.other.name).join(', ')} '
                                'and ${links.length - 4} more',
                    ),
                  ],
                ),
                style: theme.textTheme.bodyMedium,
              ),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => go(_SectionKey.links),
              child: Text(
                summary.kind == 'person' ? 'Open the family' : 'Open the links',
              ),
            ),
          ),
        ]),
      if (info.namesakes.isNotEmpty) _namesakes(context, info),
      if (counts.isNotEmpty) ...[
        const SizedBox(height: 12),
        for (final (key, icon, label) in counts)
          ListTile(
            key: ValueKey('name-overview-${key.name}'),
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: Icon(icon, color: scheme.secondary),
            title: Text(label),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => go(key),
          ),
      ],
      _credits(context, info),
    ]);
  }

  Widget _map(NameEntityInfo info, {required double height}) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: SizedBox(
      height: height,
      child: PlaceMap(
        basemap: widget.basemap,
        pins: [
          for (final (i, location) in info.locations.indexed)
            placePin(
              location,
              label: i == 0 ? info.summary.name : '',
              primary: i == 0,
            ),
        ],
      ),
    ),
  );

  /// Where a place was: the sites proposed, the likeliest first, with
  /// photographs.
  Widget _where(BuildContext context, NameEntityInfo info) {
    final photos = _photos(info);
    return _page(context, [
      _map(info, height: 300),
      if (photos.isNotEmpty) ...[
        const SizedBox(height: 12),
        PlacePhotoStrip(
          photos: photos,
          siteLabel: (i) =>
              i < info.locations.length ? info.locations[i].label : '',
        ),
      ],
      _section(context, 'Where it was', [
        for (final (i, location) in info.locations.indexed)
          _LocationRow(
            location: location,
            likeliest: i == 0,
            views: [
              for (final image in info.images)
                if (image.view && image.location == i) image,
            ],
          ),
      ]),
      _credits(context, info),
    ]);
  }

  /// Its family, or a place's founders and people, each opening its page.
  Widget _links(
    BuildContext context,
    NameEntityInfo info,
    Map<String, List<NameLinkEntry>> linkGroups,
  ) {
    // A person's family as a tree, opened a generation at a time; what
    // else links to it (or all of a place's links) as chips.
    final tree = _hasTree(info);
    final others = [
      for (final MapEntry(key: relation, value: links) in linkGroups.entries)
        if (!tree || !FamilyTree.shows.contains(relation))
          _chips(context, relation, links),
    ];
    if (!tree) return _page(context, others);
    // The tree fills the tab, panning and zooming on its own; any other
    // links below it.
    final side = _side(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ClipRect(
            child: FamilyTree(
              person: info.summary,
              links: info.links,
              linksOf: _linksOf,
              onOpen: (other) => _openOther(other, family: true),
            ),
          ),
        ),
        if (others.isNotEmpty)
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 180),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(side, 0, side, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: others,
              ),
            ),
          ),
      ],
    );
  }

  static const _treeRelations = {'father', 'mother', 'child'};

  /// Whether [info]'s links are drawn as a family tree.
  static bool _hasTree(NameEntityInfo info) =>
      info.summary.kind == 'person' &&
      info.links.any((l) => _treeRelations.contains(l.relation));

  /// The people of a person's family the tree draws, fetched as their
  /// branches open: the page's own record's links straight away.
  final Map<int, Future<List<NameLinkEntry>>> _family = {};

  Future<List<NameLinkEntry>> _linksOf(int id) =>
      _family[id] ??= _fetchLinks(id)
        ..catchError((Object _) {
          _family.remove(id);
          return const <NameLinkEntry>[];
        });

  Future<List<NameLinkEntry>> _fetchLinks(int id) async {
    final request = GetNameEntity(requestId: _nextRequestId++, id: id, key: '');
    final reply = NameEntityInfo.rustSignalStream
        .map((pack) => pack.message)
        .firstWhere((m) => m.requestId == request.requestId)
        .timeout(requestTimeout);
    final send = widget.sendRequest;
    if (send != null) {
      send(request);
    } else {
      request.sendSignalToRust();
    }
    return (await reply).links;
  }

  Widget _chips(
    BuildContext context,
    String relation,
    List<NameLinkEntry> links,
  ) => _section(context, nameRelationLabel(relation), [
    Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final link in links)
          ActionChip(
            avatar: Icon(nameKindIcon(link.other.kind), size: 18),
            label: Text(
              [
                link.other.name,
                if (_flagLabel(link.flag) case final flag?) '($flag)',
              ].join(' '),
            ),
            tooltip: link.other.description.isEmpty
                ? null
                : link.other.description,
            onPressed: () => _openOther(link.other),
          ),
      ],
    ),
  ]);

  /// The finds that name it or were found there.
  Widget _finds(BuildContext context, NameEntityInfo info) => _page(context, [
    for (final artifact in info.artifacts)
      _ArtifactRow(
        artifact: artifact,
        entity: info.summary.id,
        onOpen: () => _openArtifact(info, artifact),
      ),
  ]);

  /// The forms of its name, each opening its word sheet.
  Widget _forms(BuildContext context, NameEntityInfo info) => _page(context, [
    for (final form in info.forms)
      _FormRow(form: form, onOpen: () => _openForm(form)),
  ]);

  Widget _credits(BuildContext context, NameEntityInfo info) {
    final photos = _photos(info);
    return _footnote(
      context,
      [
        "From STEP Bible's TIPNR (Tyndale House Cambridge, CC BY 4.0), "
            'amended by Haqor where the text says more or otherwise',
        // Nearly every person's is written for Haqor; few places' are.
        if (info.summary.kind == 'person' && info.text.trim().isNotEmpty)
          "Most people's summaries are Haqor's own",
        if (info.locations.any((l) => l.confidence >= 0))
          'Locations from OpenBible.info (CC BY 4.0)',
        // Haqor's own identifications carry a label but no confidence;
        // TIPNR's positions carry neither.
        if (info.locations.any((l) => l.confidence < 0 && l.label.isNotEmpty))
          "Location as Haqor identifies it, in place of OpenBible.info's "
              '(see About)',
        if (photos.isNotEmpty)
          'Photographs from Wikimedia Commons, chosen by OpenBible.info; '
              'tap one for its credit and licence',
      ].join('. '),
    );
  }

  PreferredSizeWidget _appBar(
    NameEntityInfo? info, {
    PreferredSizeWidget? bottom,
  }) => AppBar(
    title: Text(info?.summary.name ?? widget.title ?? ''),
    bottom: bottom,
    actions: [
      if (widget.bookmarks case final bookmarks?)
        if (info != null && info.found)
          bookmarks.isBookmarked(info.summary.key, info.summary.id)
              ? IconButton(
                  tooltip: 'Remove from the study',
                  icon: const Icon(Icons.bookmark),
                  onPressed: () => _toggleBookmark(bookmarks, info.summary),
                )
              : IconButton(
                  tooltip: 'Bookmark in the study',
                  icon: const Icon(Icons.bookmark_border),
                  onPressed: () => _toggleBookmark(bookmarks, info.summary),
                ),
    ],
  );

  /// The side margin keeping a readable measure on a wide window.
  double _side(BuildContext context) =>
      20 + math.max(0.0, (MediaQuery.sizeOf(context).width - 760) / 2);

  TextStyle? _heading(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.titleSmall?.copyWith(
      color: theme.colorScheme.primary,
    );
  }

  Widget _footnote(BuildContext context, String text) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Text(
        text,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  /// The verses naming it, narrowed by book.
  Widget _verses(BuildContext context, NameEntityInfo info) {
    final summary = info.summary;
    // How often each book names it, for the book filter, and the verses in
    // the books chosen.
    // A New Testament verse counts once: not all its words are tagged.
    final countsByBook = <int, int>{};
    var newTestament = 0;
    for (final verse in info.verses) {
      countsByBook[verse.book] =
          (countsByBook[verse.book] ?? 0) +
          (verse.book >= 40 ? 1 : math.max(verse.positions.length, 1));
      if (verse.book >= 40) newTestament++;
    }
    final verses = _books.isEmpty
        ? info.verses
        : [
            for (final verse in info.verses)
              if (_books.contains(verse.book)) verse,
          ];
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final side = _side(context);
    final head = <Widget>[
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                [
                  namedLabel(summary.occurrences, newTestament),
                  if (_books.isNotEmpty)
                    '${verses.length} of ${info.verses.length} verses'
                  else if (newTestament == 0 &&
                      info.verses.length != summary.occurrences)
                    '${info.verses.length} verses',
                ].join(' · '),
                style: _heading(context),
              ),
            ),
            if (newTestament > 0)
              NtTextButton(
                greek: _ntGreek,
                syriacScript: widget.ntSyriac,
                onChanged: _setNtGreek,
              ),
            IconButton(
              tooltip: _englishOnly
                  ? 'Show Hebrew verse text'
                  : 'Show English-only verse text',
              icon: VerseModeIcon(englishOnly: _englishOnly),
              onPressed: _toggleEnglishOnly,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: CanonDistribution(
          countsByBook: countsByBook,
          selectedBooks: _books,
          useEnglishBookNames: widget.useEnglishBookNames,
          onSelect: (books) => setState(() {
            _books
              ..clear()
              ..addAll(books);
          }),
        ),
      ),
    ];

    // The verses are built as they scroll into view, so a name in a thousand
    // verses costs no more to open than one in three.
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(side, 8, side, 0),
          sliver: SliverList.list(children: head),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(side - 4, 0, side - 4, 24 + bottom),
          sliver: SliverList.builder(
            itemCount: verses.length,
            itemBuilder: (context, i) => _verseRow(verses[i]),
          ),
        ),
      ],
    );
  }

  /// Opens the Bible timeline, at [eventId]'s event if one is given.
  void _openTimeline({String? eventId}) => BibleTimelinePage.open(
    context,
    initialEventId: eventId,
    useEnglishBookNames: widget.useEnglishBookNames,
    ntSyriac: widget.ntSyriac,
    ntGreek: _ntGreek,
    onNtGreekChanged: _setNtGreek,
    bookmarks: widget.bookmarks,
    onNavigateToPassage: _navigate,
    sendRequest: widget.sendTimelineRequest,
  );

  /// The events it takes part in: drawn to scale as a timeline of their
  /// own, and listed, each opening on the Bible timeline.
  Widget _timeline(BuildContext context, NameEntityInfo info) {
    final theme = Theme.of(context);
    final entries = bibleTimelineEntries(info.events);
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final side = _side(context);
    final first = entries.first.start;
    final last = entries
        .map((e) => e.last)
        .reduce(
          (a, b) => bibleTimeline.positionOf(a) >= bibleTimeline.positionOf(b)
              ? a
              : b,
        );
    final span = first == last
        ? bibleTimeline.formatTime(first)
        : '${bibleTimeline.formatTime(first)} – '
              '${bibleTimeline.formatTime(last)}';
    return ListView(
      padding: EdgeInsets.fromLTRB(0, 8, 0, 24 + bottom),
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: side),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${info.events.length == 1 ? '1 event' : '${info.events.length} events'}'
                  ' · $span',
                  style: _heading(context),
                ),
              ),
              TextButton.icon(
                onPressed: _openTimeline,
                icon: const Icon(Icons.timeline),
                label: const Text('Bible timeline'),
              ),
            ],
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final extent = timelineExtent(bibleTimeline, entries);
            final label = math.min(width / 3, 140.0);
            final ppu = math.max(
              1e-6,
              (width - TimelineChart.padding * 2 - label) /
                  (extent.end - extent.start),
            );
            return SingleChildScrollView(
              key: const ValueKey('name-timeline-chart'),
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(top: 8),
              child: TimelineChart(
                timeline: bibleTimeline,
                entries: entries,
                pixelsPerUnit: ppu,
                onTapEntry: (entry) => _openTimeline(eventId: entry.id),
              ),
            );
          },
        ),
        const Divider(height: 1),
        for (final entry in entries)
          ListTile(
            key: ValueKey('name-event-${entry.id}'),
            contentPadding: EdgeInsets.symmetric(horizontal: side),
            leading: Icon(
              timelineEntryIcon(entry),
              color: entry.isSpan
                  ? theme.colorScheme.primary
                  : theme.colorScheme.tertiary,
            ),
            title: Text(entry.title),
            subtitle: Text(
              [
                timelineEntryTime(bibleTimeline, entry),
                for (final passage in entry.verses)
                  '${bookDisplayName(passage.bookIndex, useEnglish: widget.useEnglishBookNames)} '
                      '${passage.reference}',
              ].join(' · '),
            ),
            onTap: () => _openTimeline(eventId: entry.id),
          ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: side),
          child: _footnote(
            context,
            'Events from Theographic Bible Metadata (CC BY-SA 4.0), dated '
            'from the creation in 4004 BC',
          ),
        ),
      ],
    );
  }
}

/// A place's location as a pin on a [PlaceMap]: a region as its ground, a
/// river as its course.
MapPin placePin(
  PlaceLocationEntry location, {
  required String label,
  int? id,
  bool primary = true,
  bool highlighted = false,
}) => MapPin(
  latitude: location.latitude,
  longitude: location.longitude,
  label: label,
  id: id,
  primary: primary,
  confidence: location.confidence < 0 ? null : location.confidence,
  estimated: location.estimated,
  kind: location.kind,
  area: location.area,
  line: location.line,
  highlighted: highlighted,
);

class _LocationRow extends StatelessWidget {
  const _LocationRow({
    required this.location,
    required this.likeliest,
    this.views = const [],
  });

  final PlaceLocationEntry location;
  final bool likeliest;

  /// Views of the site on Google Maps (Street View and the like), chosen by
  /// OpenBible.info: they open there, beside Maps and Earth.
  final List<PlaceImageEntry> views;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final confidence = location.estimated
        ? 'estimated · low certainty'
        : location.confidence < 0
        ? null
        : '${(location.confidence / 10).round()}% confident';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: Icon(
        likeliest ? Icons.location_on : Icons.location_on_outlined,
        color: likeliest ? theme.colorScheme.primary : null,
      ),
      title: Text(
        location.label.isEmpty ? 'Position given by TIPNR' : location.label,
      ),
      subtitle: Text(
        [if (location.kind.isNotEmpty) location.kind, ?confidence].join(' · '),
      ),
      trailing: PopupMenuButton<Uri>(
        tooltip: 'Open in Google Maps or Google Earth',
        icon: const Icon(Icons.open_in_new, size: 20),
        onSelected: (uri) => openExternalLink(uri),
        itemBuilder: (_) => [
          PopupMenuItem(
            value: googleMapsUri(location.latitude, location.longitude),
            child: const ListTile(
              leading: Icon(Icons.map_outlined),
              title: Text('Google Maps'),
            ),
          ),
          PopupMenuItem(
            value: googleEarthUri(location.latitude, location.longitude),
            child: const ListTile(
              leading: Icon(Icons.public),
              title: Text('Google Earth'),
            ),
          ),
          for (final view in views)
            PopupMenuItem(
              value: Uri.parse(view.pageUrl),
              child: ListTile(
                leading: const Icon(Icons.streetview),
                title: Text(_viewLabel(view)),
              ),
            ),
        ],
      ),
    );
  }
}

/// A Google view's menu entry: "Street View", or "Google Maps" for a place
/// page; the row already names the site.
String _viewLabel(PlaceImageEntry view) =>
    view.description.startsWith('Google Streetview')
    ? 'Street View'
    : 'Google Maps photos';

/// An archaeological find on a person's or place's page: its name and date,
/// and for a person, how strongly and how it names them.
class _ArtifactRow extends StatelessWidget {
  const _ArtifactRow({
    required this.artifact,
    required this.entity,
    required this.onOpen,
  });

  final ArtifactEntry artifact;

  /// The person or place whose page it is on, for the link naming them; a
  /// find from a place need not name it.
  final int entity;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final link = artifact.attestations
        .where((t) => t.person.id == entity)
        .firstOrNull;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: const Icon(Icons.account_balance_outlined),
      title: Text(artifact.name),
      subtitle: Text(
        [artifact.date, if (link != null) link.how].join(' · '),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: StrengthBadge(
        strength: link?.strength ?? strongestOf(artifact),
      ),
      onTap: onOpen,
    );
  }
}

/// A form of the name, its Hebrew a link to its word sheet.
class _FormRow extends StatelessWidget {
  const _FormRow({required this.form, required this.onOpen});

  final NameFormEntry form;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final link = theme.colorScheme.primary;
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    form.english.join(', '),
                    style: theme.textTheme.bodyLarge,
                  ),
                  Text(
                    form.significance,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Tooltip(
              message: 'Open the word',
              child: Text(
                form.hebrew,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'Noto Serif Hebrew',
                  fontFamilyFallback: const ['Cardo'],
                  fontSize: 22,
                  color: link,
                  decoration: TextDecoration.underline,
                  decorationColor: link.withValues(alpha: .5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The places a chapter names, on a map and in a list: tapping either opens
/// the place's page.
class ChapterPlacesSheet extends StatefulWidget {
  const ChapterPlacesSheet({
    super.key,
    required this.bookIndex,
    required this.chapter,
    this.lastChapter,
    this.useEnglishBookNames = false,
    this.ntSyriac = false,
    this.ntGreek = false,
    this.onNtGreekChanged,
    this.onNavigateToPassage,
    this.sendRequest,
    this.basemap,
    this.bookmarks,
    this.showTitle = true,
  });

  /// Zero-based, as the reader counts books.
  final int bookIndex;
  final int chapter;

  /// The last of a run of chapters from [chapter], or none for [chapter]
  /// alone.
  final int? lastChapter;
  int get toChapter => lastChapter ?? chapter;
  bool get oneChapter => toChapter == chapter;
  final bool useEnglishBookNames;

  /// How the reader shows the New Testament, for the pages these open, and
  /// where a page's switch between the Greek and the Peshitta is reported.
  final bool ntSyriac;
  final bool ntGreek;
  final ValueChanged<bool>? onNtGreekChanged;
  final void Function(int bookIndex, int chapter, int verse)?
  onNavigateToPassage;
  final void Function(GetChapterPlaces)? sendRequest;
  final Basemap? basemap;
  final NameBookmarks? bookmarks;

  /// Whether the sheet names its chapter, as it does standing alone; a
  /// tab of [ChapterContextSheet] leaves that to the tabs' own heading.
  final bool showTitle;

  @override
  State<ChapterPlacesSheet> createState() => _ChapterPlacesSheetState();
}

class _ChapterPlacesSheetState extends State<ChapterPlacesSheet> {
  /// The NT text a name page was last switched to, for the next one opened.
  late bool _ntGreek = widget.ntGreek;

  void _ntGreekChanged(bool greek) {
    _ntGreek = greek;
    widget.onNtGreekChanged?.call(greek);
  }

  static int _nextRequestId = 1;
  StreamSubscription<RustSignalPack<ChapterPlaces>>? _sub;
  int? _requestId;
  ChapterPlaces? _places;

  @override
  void initState() {
    super.initState();
    _sub = ChapterPlaces.rustSignalStream.listen((pack) {
      final places = pack.message;
      if (!mounted || places.requestId != _requestId) return;
      setState(() => _places = places);
    });
    final request = GetChapterPlaces(
      requestId: _requestId = _nextRequestId++,
      book: widget.bookIndex + 1,
      chapter: widget.chapter,
      lastChapter: widget.toChapter,
    );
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
    super.dispose();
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

  /// The whole Bible's places on a page of their own, filtered at first to
  /// the chapters', so the map can be seen full size and widened from them.
  void _expand(ChapterPlaces places) {
    final navigate = widget.onNavigateToPassage;
    // Reading a verse goes back to where the sheet stands, past the places
    // page and any place page opened from it.
    final navigator = Navigator.of(context);
    final here = ModalRoute.of(context);
    PlacesPage.open(
      context,
      useEnglishBookNames: widget.useEnglishBookNames,
      ntSyriac: widget.ntSyriac,
      ntGreek: _ntGreek,
      onNtGreekChanged: _ntGreekChanged,
      bookmarks: widget.bookmarks,
      onNavigateToPassage: navigate == null
          ? null
          : (book, chapter, verse) {
              navigator.popUntil((route) => route == here);
              navigate(book, chapter, verse);
            },
      initialPassage: PlacesPassage(
        chapterSpanName(
          widget.bookIndex,
          widget.chapter,
          widget.toChapter,
          useEnglish: widget.useEnglishBookNames,
        ),
        {for (final entry in places.places) entry.place.id},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final places = _places;
    final title =
        'Places in ${chapterSpanName(widget.bookIndex, widget.chapter, widget.toChapter, useEnglish: widget.useEnglishBookNames)}';
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.showTitle)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(title, style: theme.textTheme.titleMedium),
            ),
          Expanded(
            child: places == null
                ? const Center(child: CircularProgressIndicator())
                : places.places.isEmpty
                ? Center(
                    child: Text(
                      'This chapter names no place with a known location.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 3,
                        child: PlaceMap(
                          basemap: widget.basemap,
                          onExpand: () => _expand(places),
                          pins: [
                            for (final entry in places.places)
                              placePin(
                                entry.location,
                                label: entry.place.name,
                                id: entry.place.id,
                              ),
                          ],
                          onPinTap: (pin) => _open(
                            places.places
                                .firstWhere((p) => p.place.id == pin.id)
                                .place,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: ListView(
                          children: [
                            for (final entry in places.places)
                              ListTile(
                                leading: const Icon(Icons.place_outlined),
                                title: Text(entry.place.name),
                                subtitle: Text(
                                  [
                                    if (entry.place.origin.isNotEmpty)
                                      entry.place.origin,
                                    namedVersesLabel(
                                      entry.verses,
                                      oneChapter: widget.oneChapter,
                                    ),
                                  ].join(' · '),
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => _open(entry.place),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// The people a chapter names, in the order it first names them: who each is,
/// how they are related to the others named there, and the verses naming
/// them. Tapping one opens their page.
class ChapterPeopleSheet extends StatefulWidget {
  const ChapterPeopleSheet({
    super.key,
    required this.bookIndex,
    required this.chapter,
    this.lastChapter,
    this.useEnglishBookNames = false,
    this.ntSyriac = false,
    this.ntGreek = false,
    this.onNtGreekChanged,
    this.onNavigateToPassage,
    this.sendRequest,
    this.sendPeopleRequest,
    this.bookmarks,
    this.showTitle = true,
  });

  /// Zero-based, as the reader counts books.
  final int bookIndex;
  final int chapter;

  /// The last of a run of chapters from [chapter], or none for [chapter]
  /// alone.
  final int? lastChapter;
  int get toChapter => lastChapter ?? chapter;
  bool get oneChapter => toChapter == chapter;
  final bool useEnglishBookNames;

  /// How the reader shows the New Testament, for the pages these open, and
  /// where a page's switch between the Greek and the Peshitta is reported.
  final bool ntSyriac;
  final bool ntGreek;
  final ValueChanged<bool>? onNtGreekChanged;
  final void Function(int bookIndex, int chapter, int verse)?
  onNavigateToPassage;
  final void Function(GetChapterPeople)? sendRequest;

  /// Stands in for the signal to Rust of the Bible people page it opens,
  /// for tests.
  final void Function(GetPeople)? sendPeopleRequest;
  final NameBookmarks? bookmarks;

  /// Whether the sheet names its chapter, as it does standing alone; a
  /// tab of [ChapterContextSheet] leaves that to the tabs' own heading.
  final bool showTitle;

  @override
  State<ChapterPeopleSheet> createState() => _ChapterPeopleSheetState();
}

class _ChapterPeopleSheetState extends State<ChapterPeopleSheet> {
  /// The NT text a name page was last switched to, for the next one opened.
  late bool _ntGreek = widget.ntGreek;

  void _ntGreekChanged(bool greek) {
    _ntGreek = greek;
    widget.onNtGreekChanged?.call(greek);
  }

  static int _nextRequestId = 1;
  StreamSubscription<RustSignalPack<ChapterPeople>>? _sub;
  int? _requestId;
  ChapterPeople? _people;

  @override
  void initState() {
    super.initState();
    _sub = ChapterPeople.rustSignalStream.listen((pack) {
      final people = pack.message;
      if (!mounted || people.requestId != _requestId) return;
      setState(() => _people = people);
    });
    final request = GetChapterPeople(
      requestId: _requestId = _nextRequestId++,
      book: widget.bookIndex + 1,
      chapter: widget.chapter,
      lastChapter: widget.toChapter,
    );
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

  /// Opens Bible people narrowed to the people of these chapters.
  void _openAll(ChapterPeople people) {
    final navigate = widget.onNavigateToPassage;
    // Reading a verse goes back to where the sheet stands, past the people
    // page and any name page opened from it.
    final navigator = Navigator.of(context);
    final here = ModalRoute.of(context);
    PeoplePage.open(
      context,
      useEnglishBookNames: widget.useEnglishBookNames,
      ntSyriac: widget.ntSyriac,
      ntGreek: _ntGreek,
      onNtGreekChanged: _ntGreekChanged,
      bookmarks: widget.bookmarks,
      onNavigateToPassage: navigate == null
          ? null
          : (book, chapter, verse) {
              navigator.popUntil((route) => route == here);
              navigate(book, chapter, verse);
            },
      initialPassage: PeoplePassage(
        chapterSpanName(
          widget.bookIndex,
          widget.chapter,
          widget.toChapter,
          useEnglish: widget.useEnglishBookNames,
        ),
        {for (final entry in people.people) entry.person.id},
      ),
      sendRequest: widget.sendPeopleRequest,
    );
  }

  /// How [entry] is related to the others, by kind: "Father: Lamech".
  static String _relations(
    ChapterPersonEntry entry,
    Map<int, NameSummaryEntry> byId,
  ) {
    final groups = <String, List<String>>{};
    for (final relation in entry.relations) {
      final other = byId[relation.otherId];
      if (other == null) continue;
      groups
          .putIfAbsent(nameRelationLabel(relation.relation), () => [])
          .add(
            [
              other.name,
              if (_flagLabel(relation.flag) case final flag?) '($flag)',
            ].join(' '),
          );
    }
    return [
      for (final MapEntry(:key, :value) in groups.entries)
        '$key: ${value.join(', ')}',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final people = _people;
    final title =
        'People in ${chapterSpanName(widget.bookIndex, widget.chapter, widget.toChapter, useEnglish: widget.useEnglishBookNames)}';
    final byId = <int, NameSummaryEntry>{
      for (final p in people?.people ?? const <ChapterPersonEntry>[])
        p.person.id: p.person,
    };
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.showTitle)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(title, style: theme.textTheme.titleMedium),
            ),
          Expanded(
            child: people == null
                ? const Center(child: CircularProgressIndicator())
                : people.people.isEmpty
                ? Center(
                    child: Text(
                      'This chapter names no one.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  )
                : ListView(
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
                          child: TextButton.icon(
                            key: const ValueKey('chapter-people-open-all'),
                            icon: const Icon(Icons.groups_outlined),
                            label: const Text('Open in Bible people'),
                            onPressed: () => _openAll(people),
                          ),
                        ),
                      ),
                      for (final entry in people.people)
                        _personTile(theme, entry, byId),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _personTile(
    ThemeData theme,
    ChapterPersonEntry entry,
    Map<int, NameSummaryEntry> byId,
  ) {
    final person = entry.person;
    final relations = _relations(entry, byId);
    final lines = [
      [
        if (person.description.isNotEmpty) person.description,
        if (person.origin.isNotEmpty) person.origin,
      ].join(' · '),
      relations,
      namedVersesLabel(entry.verses, oneChapter: widget.oneChapter),
    ].where((line) => line.isNotEmpty).toList();
    return ListTile(
      leading: Icon(nameKindIcon(person.kind)),
      title: Text(person.name),
      subtitle: Text(lines.join('\n')),
      isThreeLine: lines.length > 1,
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _open(person),
    );
  }
}

/// What the text says of a person or place: its first lines, and where there
/// is more, the whole of it on asking.
class _Summary extends StatelessWidget {
  const _Summary({
    required this.text,
    required this.expanded,
    required this.onToggle,
  });

  final String text;
  final bool expanded;
  final VoidCallback onToggle;

  static const _few = 3;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Measured as [Text] lays it out, bold text and scaling included.
        final painter = TextPainter(
          text: TextSpan(
            text: text,
            style: DefaultTextStyle.of(context).style
                .merge(style)
                .merge(
                  MediaQuery.boldTextOf(context)
                      ? const TextStyle(fontWeight: FontWeight.bold)
                      : null,
                ),
          ),
          maxLines: _few,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final long = painter.didExceedMaxLines;
        painter.dispose();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              alignment: Alignment.topCenter,
              child: Text(
                text,
                key: const ValueKey('name-summary'),
                style: style,
                maxLines: expanded ? null : _few,
                overflow: expanded ? null : TextOverflow.ellipsis,
              ),
            ),
            if (long)
              TextButton.icon(
                key: const ValueKey('name-summary-toggle'),
                onPressed: onToggle,
                icon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
                label: Text(expanded ? 'Show less' : 'Show more'),
              ),
          ],
        );
      },
    );
  }
}

/// The tabs of a page of names.
enum _SectionKey {
  overview,
  where,
  links,
  etymology,
  finds,
  verses,
  timeline,
  commentary,
  forms,
}

class _Section {
  const _Section(this.key, this.label, this.view, {this.pans = false});

  final _SectionKey key;
  final String label;
  final Widget view;

  /// Whether [view] is panned by dragging, so a swipe does not change tab.
  final bool pans;
}
