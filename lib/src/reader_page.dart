import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show ContainerParentDataMixin, RenderSliver, RenderSliverPadding;
import 'package:flutter/services.dart';
import 'package:rinf/rinf.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'about_page.dart';
import 'apologetics.dart';
import 'app_background.dart';
import 'outlines.dart';
import 'app_settings.dart';
import 'bible_data.dart';
import 'christadelphian_readings.dart';
import 'commentary.dart';
import 'element_hub.dart';
import 'element_share.dart';
import 'gospel_parallels.dart';
import 'bindings/bindings.dart' hide StudyItem;
import 'issue_reporting.dart';
import 'prefs_read.dart';
import 'meetings/duty_reminder.dart';
import 'meetings/meetings_page.dart';
import 'presiding/presiding_page.dart';
import 'games/games_page.dart';
import 'games/games_store.dart';
import 'games/question_review_page.dart';
import 'memorise/memorise_page.dart';
import 'passage_selection.dart';
import 'symbol_histories.dart';
import 'symbol_history_page.dart';
import 'singing/chant_panel.dart';
import 'singing/chant_player.dart';
import 'singing/chant_sheet_page.dart';
import 'surface.dart';
import 'standard_studies.dart';
import 'statement_of_faith_page.dart';
import 'study_workspace.dart';
import 'study_workspace_store.dart';
import 'talk/talk_file.dart';
import 'talk/talk_sync.dart' show embedQuotations, setInTalk;
import 'talk/talk_sync_ui.dart';
import 'syntax_tree.dart';
import 'tutor/onboarding.dart';
import 'tutor/progress_sync.dart' show scheduleProgressSync;
import 'widgets/book_selector.dart';
import 'widgets/chapter_selector.dart';
import 'widgets/chapter_context_sheet.dart';
import 'widgets/chapter_words_sheet.dart';
import 'widgets/paged_columns.dart';
import 'widgets/commentary_view.dart';
import 'widgets/cross_references_sheet.dart';
import 'widgets/greek_word_sheet.dart';
import 'widgets/gospel_parallels_sheet.dart';
import 'widgets/markdown_note.dart';
import 'widgets/name_details.dart';
import 'widgets/passage_picking.dart';
import 'widgets/bible_timeline_page.dart';
import 'widgets/places_page.dart';
import 'widgets/encyclopedia_page.dart';
import 'widgets/people_page.dart';
import 'widgets/apologetics_page.dart';
import 'lexicon/early_alphabet_page.dart';
import 'lexicon/haqor_lexicon_review_page.dart';
import 'lexicon/semitic_sounds_page.dart';
import 'tutor/concept_reference.dart';
import 'tutor/pronunciation_page.dart';
import 'reference_page.dart';
import 'widgets/archaeology_page.dart';
import 'walkthrough/walk_refs.dart';
import 'widgets/walk_item_page.dart';
import 'widgets/walkthrough_page.dart';
import 'widgets/idioms_page.dart';
import 'widgets/outlines_page.dart';
import 'widgets/prophecy_page.dart';
import 'widgets/side_scroll.dart';
import 'widgets/study_workspace_panel.dart';
import 'widgets/study_section_editor.dart';
import 'widgets/study_timeline_editor.dart';
import 'widgets/timeline_chart.dart';
import 'widgets/syntax_sheet.dart';
import 'widgets/verse_row.dart';
import 'widgets/word_info_sheet.dart';
import 'widgets/word_search_page.dart';
import 'winter_feasts_page.dart';
import 'word_proximity.dart';

class _PassageRef {
  final int bookIndex;
  final int chapter;
  final int? verse;
  const _PassageRef({
    required this.bookIndex,
    required this.chapter,
    this.verse,
  });

  String toStorageString() =>
      verse != null ? '$bookIndex,$chapter,$verse' : '$bookIndex,$chapter';

  static _PassageRef? fromStorageString(String s) {
    final parts = s.split(',');
    if (parts.length < 2) return null;
    final b = int.tryParse(parts[0]);
    final c = int.tryParse(parts[1]);
    if (b == null || c == null) return null;
    if (b < 0 || b >= kBooks.length) return null;
    if (c < 1 || c > kBooks[b].chapters) return null;
    final v = parts.length >= 3 ? int.tryParse(parts[2]) : null;
    return _PassageRef(bookIndex: b, chapter: c, verse: v);
  }
}

/// The furthest from the epoch, in milliseconds, that [DateTime] can represent.
const _maxDateMillis = 8640000000000000;

class _ReadingPlan {
  _ReadingPlan({required this.bookIndex, Map<int, DateTime?>? completed})
    : _completed = completed ?? {};

  final int bookIndex;

  /// Completed chapter -> completion time. Null timestamps come from entries
  /// saved before completion times were recorded.
  final Map<int, DateTime?> _completed;

  int get completedCount => _completed.length;

  bool isCompleted(int chapter) => _completed.containsKey(chapter);

  int? get nextChapter {
    for (var chapter = 1; chapter <= kBooks[bookIndex].chapters; chapter++) {
      if (!_completed.containsKey(chapter)) return chapter;
    }
    return null;
  }

  void completeChapter(int chapter) => _completed[chapter] = DateTime.now();

  /// Rewrites progress so [chapter] becomes the next chapter to read;
  /// `kBooks[bookIndex].chapters + 1` marks the whole book read. Completion
  /// times of chapters that stay completed are preserved.
  void setNextChapter(int chapter) {
    final kept = <int, DateTime?>{
      for (var c = 1; c < chapter; c++) c: _completed[c],
    };
    _completed
      ..clear()
      ..addAll(kept);
  }

  /// Completion times of all timestamped chapters, oldest first.
  List<DateTime> get completionTimes =>
      _completed.values.whereType<DateTime>().toList()..sort();

  /// A plan as the progress database keeps it, which syncs between devices.
  static _ReadingPlan? fromEntry(ReadingPlanEntry entry) {
    if (entry.book >= kBooks.length) return null;
    return _ReadingPlan(
      bookIndex: entry.book,
      completed: {
        for (final c in entry.chapters)
          if (c.chapter >= 1 && c.chapter <= kBooks[entry.book].chapters)
            c.chapter: switch (c.completedEpoch) {
              final seconds? when seconds.abs() * 1000 <= _maxDateMillis =>
                DateTime.fromMillisecondsSinceEpoch(seconds * 1000),
              _ => null,
            },
      },
    );
  }

  ReadingPlanEntry toEntry() => ReadingPlanEntry(
    book: bookIndex,
    chapters: [
      for (final chapter in _completed.keys.toList()..sort())
        ReadingPlanChapter(
          chapter: chapter,
          completedEpoch: switch (_completed[chapter]) {
            final time? => time.millisecondsSinceEpoch ~/ 1000,
            null => null,
          },
        ),
    ],
  );

  static _ReadingPlan? fromStorageString(String value) {
    final parts = value.split('|');
    if (parts.length != 2) return null;
    final bookIndex = int.tryParse(parts[0]);
    if (bookIndex == null || bookIndex < 0 || bookIndex >= kBooks.length) {
      return null;
    }
    final completed = <int, DateTime?>{};
    for (final entry in parts[1].split(',')) {
      final pieces = entry.split('@');
      final chapter = int.tryParse(pieces[0]);
      if (chapter == null ||
          chapter < 1 ||
          chapter > kBooks[bookIndex].chapters) {
        continue;
      }
      final millis = pieces.length == 2 ? int.tryParse(pieces[1]) : null;
      // DateTime throws outside this range; an unreadable time is just unknown.
      completed[chapter] = millis == null || millis.abs() > _maxDateMillis
          ? null
          : DateTime.fromMillisecondsSinceEpoch(millis);
    }
    return _ReadingPlan(bookIndex: bookIndex, completed: completed);
  }
}

class _Section {
  final int bookIndex; // 0-based
  final int chapter; // 1-based
  List<VerseEntry> verses;
  final GlobalKey key;
  final Map<int, GlobalKey> verseKeys;

  /// What the verses were fetched as, to tell when a setting has made them
  /// out of date.
  _ChapterRequest request;

  _Section({
    required this.bookIndex,
    required this.chapter,
    required this.verses,
    required this.request,
  }) : key = GlobalKey(),
       verseKeys = {for (final verse in verses) verse.verse: GlobalKey()};
}

typedef _ChapterRequest = (int, int, bool, bool, bool, bool, bool, bool);

class _SelectedWord {
  const _SelectedWord({
    required this.word,
    required this.bookIndex,
    required this.chapter,
    required this.verse,
    required this.position,
    required this.root,
    this.readerGloss,
    this.bdbId,
    this.greek = false,
    this.syriac,
    this.bookmarkedForm = false,
    this.openOccurrences = false,
    this.forms,
    this.lexeme,
  });

  final String word;
  final int bookIndex;
  final int? chapter;
  final int? verse;
  final int? position;
  final String root;
  final String? readerGloss;
  final String? bdbId;

  /// Whether the word is the Greek New Testament's, which its own pane
  /// shows.
  final bool greek;

  /// Whether the word is the Peshitta's: by default, whether it stands in the
  /// New Testament and is not Greek. A bookmarked word says for itself.
  final bool? syriac;
  bool get isSyriac => !greek && (syriac ?? bookIndex >= 39);

  /// Whether a placeless word is a bookmarked form, to be found spelled as
  /// it is, rather than a root.
  final bool bookmarkedForm;

  /// Whether the pane opens on the word's occurrences, as for a word found
  /// by a search, narrowed to its dictionary word's [forms] (Hebrew) or
  /// [lexeme] (the Peshitta) where given.
  final bool openOccurrences;
  final Set<String>? forms;
  final String? lexeme;
}

/// The reader top bar's own actions, in the order the bar shows them.
enum _ReaderBarAction {
  chapterContext,
  parallels,
  chapterGames,
  text,
  ntText,
  interlinear,
  commentary,
  columns,
  rapidReading,
  sing,
  back,
  forward,
}

enum _ReaderMenuAction {
  wordSearch,
  studyWorkspace,
  commentary,
  crossReferences,
  readingPlan,
  outlines,
  places,
  people,
  encyclopedia,
  timeline,
  prophecy,
  idioms,
  archaeology,
  walkthroughs,
  apologetics,
  games,
  meetings,
  presiding,
  lexiconReview,
  questionReview,
  reference,
  tutor,
  memorise,
  reportIssue,
  settings,
  about,
}

/// A heading in one of the workspace bar's menus, and the actions under it.
typedef _ReaderMenuGroup = (String, List<_ReaderMenuAction>);

enum _ResolvedReaderLayout { focus, split, threePanel }

/// What a verse number's menu offers.
enum _VerseMenuAction {
  copy,
  share,
  crossReferences,
  chapterCrossReferences,
  parallels,
  syntax,
  singVerse,
  singOnward,
  memoriseChapter,
  addCommentary,
  linkCommentary,
  addTimelineEvent,
  addTimelineSpan,
}

enum _WordMenuAction {
  open,
  openNewPane,
  searchNear,
  bookmarkRoot,
  bookmarkForm,
  selectWords,
  addHeading,
  addTimelineEntry,
}

enum _StudyHeadingAction { edit, addSubheading, delete }

/// What a docked side panel shows, switched between when more than one is open.
enum _SidePanelView { study, word, crossReferences, chapterContext, commentary }

/// One open word inspector, with its own lexical-navigation history.
class _WordPane {
  _WordPane(this.id, _SelectedWord word) : history = [word];

  final String id;
  final List<_SelectedWord> history;
  int index = 0;
  // Where a phone's system back stops retracing [history] and returns to the
  // reader: the word last opened from the text, so back does not step
  // through the words of earlier visits to the word page.
  int systemBackFloor = 0;

  _SelectedWord get word => history[index];
  bool get canGoBack => index > 0;
  bool get canGoForward => index < history.length - 1;
}

const _workspaceMinimumTileWidth = 260.0;
const _workspacePanelDividerWidth = 9.0;

class BibleReaderPage extends StatefulWidget {
  const BibleReaderPage({
    super.key,
    this.sendChapterRequest,
    this.sendStudyStateRequest,
    this.saveStudyState,
    this.sendCommentaryRequest,
    this.saveCommentaryNote,
    this.sendApologeticsRequest,
    this.sendOutlinesRequest,
    this.deleteCommentaryNote,
    this.sendWordInfoRequest,
    this.sendGreekWordRequest,
    this.sendWordOccurrencesRequest,
    this.sendVerseTextsRequest,
    this.sendCrossReferencesRequest,
    this.sendQuotationsRequest,
    this.sendThematicReferencesRequest,
    this.sendThematicOverviewRequest,
    this.sendVerseProphecyRequest,
    this.sendProphecyOverviewRequest,
    this.sendSyntaxTreesRequest,
    this.sendTranslationRequest,
    this.sendBibleEventsRequest,
    this.sendReadingPlanSignal,
    this.makeChantPlayer,
  });

  final void Function(GetChapter request)? sendChapterRequest;
  final void Function(GetStudyState request)? sendStudyStateRequest;
  final void Function(SaveStudyState request)? saveStudyState;
  final void Function(GetCommentaryNotes request)? sendCommentaryRequest;

  /// Stands in for the request for the apologetics, which the reader marks
  /// verses with, for tests.
  final void Function(GetApologetics request)? sendApologeticsRequest;

  /// Stands in for the request for the book outlines, which the chapter
  /// context tells empty tabs from, for tests.
  final void Function(GetOutlines request)? sendOutlinesRequest;
  final void Function(SaveCommentaryNote request)? saveCommentaryNote;
  final void Function(DeleteCommentaryNote request)? deleteCommentaryNote;
  final void Function(GetWordInfo request)? sendWordInfoRequest;

  /// Test seam: how the Greek word pane asks for its word.
  final void Function(GetGreekWord request)? sendGreekWordRequest;
  final void Function(GetWordOccurrences request)? sendWordOccurrencesRequest;
  final void Function(GetVerseTexts request)? sendVerseTextsRequest;
  final void Function(GetCrossReferences request)? sendCrossReferencesRequest;
  final void Function(GetQuotations request)? sendQuotationsRequest;
  final void Function(GetThematicReferences request)?
  sendThematicReferencesRequest;
  final void Function(GetThematicOverview request)? sendThematicOverviewRequest;
  final void Function(GetVerseProphecies request)? sendVerseProphecyRequest;
  final void Function(GetProphecies request)? sendProphecyOverviewRequest;
  final void Function(GetSyntaxTrees request)? sendSyntaxTreesRequest;
  final void Function(GetChapterTranslation request)? sendTranslationRequest;

  /// Stands in for the request for the Bible's events, whose Gospel
  /// parallels the reader offers, for tests.
  final void Function(GetBibleEvents request)? sendBibleEventsRequest;

  /// Test seam: how the reading-plan signals ([GetReadingPlans],
  /// [AddReadingPlan], [RemoveReadingPlan], [CompleteReadingChapter],
  /// [SetReadingPlanNext], [ImportReadingPlans]) reach the Rust side.
  final void Function(Object signal)? sendReadingPlanSignal;

  /// Test seam: how a reader makes its singing player.
  final ChantPlayer Function()? makeChantPlayer;

  @override
  State<BibleReaderPage> createState() => _BibleReaderPageState();
}

class _ReaderTab {
  const _ReaderTab(this.id);

  final String id;
}

class _WorkspaceTile {
  const _WorkspaceTile({required this.id, required this.child});

  final String id;
  final Widget child;
}

class _BibleReaderPageState extends State<BibleReaderPage> {
  static const _kTabs = 'reader_tabs';
  static const _kActiveTab = 'reader_active_tab';
  static const _kTiled = 'reader_tabs_tiled';
  static const _kTiledPanelWidth = 'reader_tiled_panel_width';
  static const _kSidePanelWidth = 'reader_side_panel_width';

  final List<_ReaderTab> _tabs = [const _ReaderTab('primary')];
  final Map<String, GlobalKey<_ReaderSessionState>> _readerKeys = {
    'primary': GlobalKey<_ReaderSessionState>(),
  };
  late PageController _pageController;
  bool? _mobileLayout;
  bool _studyPageSelected = false;
  bool _wordPageSelected = false;
  bool? _wordPanelVisible;
  bool _crossReferencesPageSelected = false;
  int? _pageTarget;
  String _activeTabId = 'primary';
  bool _tiled = false;
  double _tiledPanelWidth = 360;
  // The inspector belongs to the workspace, including while reader pages
  // are switched, removed, or rearranged by the responsive layout.
  final GlobalKey _wordInspectorKey = GlobalKey();
  // Several words can be open at once, one pane each, switched between like
  // studies. The open panes are what a proximity search combines.
  final List<_WordPane> _wordPanes = [];
  String? _activeWordPaneId;
  int _nextWordPaneId = 0;
  final WordProximity _proximity = WordProximity();
  // The study workspaces every reader tab shares.
  late final StudyWorkspaceStore _studyStore;
  late final AppLifecycleListener _lifecycle;
  // The commentary notes every reader tab shares; where there is room they
  // dock beside the reader, and they can be marked in the text.
  late final CommentaryStore _commentaryStore;
  // What any page can do with an element, through the active reader.
  late final ElementHub _elementHub;
  // The passage being chosen, in whichever reader tab.
  final PassageChoice _passageChoice = PassageChoice();
  bool _commentaryVisible = false;
  bool _commentaryInText = true;
  final GlobalKey _commentaryKey = GlobalKey();
  _WordPane? get _activeWordPane {
    for (final pane in _wordPanes) {
      if (pane.id == _activeWordPaneId) return pane;
    }
    return null;
  }

  _SelectedWord? get _selectedWord => _activeWordPane?.word;
  bool get _canGoBackWord => _activeWordPane?.canGoBack ?? false;
  bool get _canGoForwardWord => _activeWordPane?.canGoForward ?? false;
  _SidePanelView _sidePanelView = _SidePanelView.study;
  // The cross-reference panel docks beside the reader like the word inspector,
  // and like it belongs to the workspace, so it keeps its filters while the
  // layout moves it around.
  bool _crossReferencesVisible = false;
  final GlobalKey _crossReferencesKey = GlobalKey();
  // The verse it was last asked to open (1-based book), and a count of such
  // requests so asking for the same verse again reopens it.
  ({int book, int chapter, int verse})? _crossReferenceTarget;
  int _crossReferenceRequest = 0;
  // Where there is room the chapter context docks beside the reader too, and
  // follows the active reader's chapter; a phone shows it as a sheet.
  bool _chapterContextVisible = false;
  final GlobalKey _chapterContextKey = GlobalKey();
  double _sidePanelWidth = 360;
  bool _loaded = false;
  bool _mobileBarHidden = false;
  Timer? _mobileBarTransitionTimer;

  @override
  void initState() {
    super.initState();
    // The menu's admin tools follow the setting as it changes.
    adminModeChanges.addListener(_onAdminModeChanged);
    // The walk a verse was read from takes a place on the tab bar.
    leftWalk.addListener(_onAdminModeChanged);
    // Which chapters have a quiz, for the menu.
    GamesStore.instance.addListener(_onAdminModeChanged);
    GamesStore.instance.load();
    unawaited(adminModeEnabled());
    _studyStore = StudyWorkspaceStore(
      sendRequest: widget.sendStudyStateRequest,
      save: widget.saveStudyState,
    )..addListener(_onStudyStoreChanged);
    _studyStore.start();
    _commentaryStore = CommentaryStore(
      sendRequest: widget.sendCommentaryRequest,
      save: widget.saveCommentaryNote,
      delete: widget.deleteCommentaryNote,
    )..addListener(_onStudyStoreChanged);
    _commentaryStore.start();
    _elementHub = ElementHub(
      commentary: _commentaryStore,
      changes: Listenable.merge([_commentaryStore, _studyStore]),
      useEnglishBookNames: () => _activeReader?._englishBookNames ?? true,
      open: (element) => _activeReader?._openElement(element),
      isInStudy: (element) =>
          _activeReader?._activeStudyWorkspace?.hasElement(element) ?? false,
      studyName: () => _activeReader?._activeStudyWorkspace?.name,
      toggleStudy: (element) async =>
          await _activeReader?._toggleStudyElement(element) ?? false,
      addCommentary: (element) async =>
          await _activeReader?._addCommentaryOn(element) ?? false,
      linkCommentary: (element) async =>
          await _activeReader?._linkElementToCommentary(element) ?? false,
      onCommentaryAction: (note, action) =>
          _activeReader?._onCommentaryAction(note, action),
    );
    elementHub.value = _elementHub;
    _lifecycle = AppLifecycleListener(onResume: _remindOfDuties);
    WidgetsBinding.instance.addPostFrameCallback((_) => _remindOfDuties());
    ApologeticsStore.instance.load(send: widget.sendApologeticsRequest);
    OutlinesStore.instance.load(send: widget.sendOutlinesRequest);
    commentaryInText().then((shown) {
      if (mounted) setState(() => _commentaryInText = shown);
    });
    _loadWorkspace();
  }

  // Study pages and tiled panels are built here, outside any one session.
  void _onStudyStoreChanged() {
    if (mounted) setState(() {});
  }

  int get _readerPageOffset => _mobileLayout == true ? 1 : 0;

  bool get _hasWordPage => _mobileLayout == true && _selectedWord != null;

  int get _wordPageIndex => _tabs.length + _readerPageOffset;

  /// On a phone, open cross references are a page after the word page.
  bool get _hasCrossReferencesPage =>
      _mobileLayout == true && _crossReferencesVisible;

  int get _crossReferencesPageIndex => _wordPageIndex + (_hasWordPage ? 1 : 0);

  int get _activeReaderPage =>
      _tabs.indexWhere((tab) => tab.id == _activeTabId) + _readerPageOffset;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final mobile = MediaQuery.sizeOf(context).width < 900;
    if (_mobileLayout == mobile) return;
    if (_mobileLayout != null) {
      final previousController = _pageController;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        previousController.dispose();
      });
    }
    _mobileLayout = mobile;
    _studyPageSelected = false;
    _wordPageSelected = false;
    _crossReferencesPageSelected = false;
    _pageTarget = null;
    _pageController = PageController(
      initialPage: _activeReaderPage,
      keepPage: false,
    );
  }

  void _selectPage(int index) {
    setState(() {
      _studyPageSelected = _mobileLayout == true && index == 0;
      _wordPageSelected = _hasWordPage && index == _wordPageIndex;
      _crossReferencesPageSelected =
          _hasCrossReferencesPage && index == _crossReferencesPageIndex;
      if (!_studyPageSelected &&
          !_wordPageSelected &&
          !_crossReferencesPageSelected) {
        _activeTabId = _tabs[index - _readerPageOffset].id;
      }
      _mobileBarHidden = false;
    });
    _saveWorkspace();
  }

  Future<void> _showPage(int index) async {
    final controller = _pageController;
    if (!controller.hasClients) return;
    // Passing another reader during an animation must not change the active
    // reader used by study actions and passage links.
    _pageTarget = index;
    await controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
    if (!mounted || controller != _pageController || _pageTarget != index) {
      return;
    }
    _pageTarget = null;
    if (controller.hasClients) _selectPage(controller.page!.round());
  }

  void _onWorkspaceWheel(PointerSignalEvent event) {
    if (event is! PointerScrollEvent ||
        !HardwareKeyboard.instance.isShiftPressed ||
        !_pageController.hasClients) {
      return;
    }
    final delta = event.scrollDelta.dx != 0
        ? event.scrollDelta.dx
        : event.scrollDelta.dy;
    if (delta == 0) return;
    final current = _pageTarget ?? _pageController.page!.round();
    final last =
        _readerPageOffset +
        _tabs.length +
        (_hasWordPage ? 1 : 0) +
        (_hasCrossReferencesPage ? 1 : 0) -
        1;
    final next = (current + (delta > 0 ? 1 : -1)).clamp(0, last);
    if (next != current) {
      // Let the PageView finish handling this pointer signal before its
      // partial wheel movement can interrupt the page animation.
      scheduleMicrotask(() {
        if (mounted) _showPage(next);
      });
    }
  }

  void _showReaderPage() => _showPage(_activeReaderPage);

  Future<void> _loadWorkspace() async {
    final prefs = await SharedPreferences.getInstance();
    final savedIds = prefs.readStringList(_kTabs) ?? const [];
    final ids = savedIds.where((id) => id.isNotEmpty).toSet().toList();
    if (!ids.contains('primary')) ids.insert(0, 'primary');
    final active = prefs.readString(_kActiveTab);
    if (!mounted) return;
    setState(() {
      _tabs
        ..clear()
        ..addAll(ids.map(_ReaderTab.new));
      for (final tab in _tabs) {
        _readerKeys.putIfAbsent(tab.id, () => GlobalKey<_ReaderSessionState>());
      }
      _activeTabId = ids.contains(active) ? active! : ids.first;
      _tiled = prefs.readBool(_kTiled) ?? false;
      _tiledPanelWidth = prefs.readDouble(_kTiledPanelWidth) ?? 360;
      _sidePanelWidth = (prefs.readDouble(_kSidePanelWidth) ?? 360).clamp(
        280,
        600,
      );
      _loaded = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_pageController.hasClients) return;
      _pageController.jumpToPage(_activeReaderPage);
    });
  }

  Future<void> _saveWorkspace() async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.setStringList(_kTabs, _tabs.map((tab) => tab.id).toList()),
      prefs.setString(_kActiveTab, _activeTabId),
      prefs.setBool(_kTiled, _tiled),
      prefs.setDouble(_kTiledPanelWidth, _tiledPanelWidth),
      prefs.setDouble(_kSidePanelWidth, _sidePanelWidth),
    ]);
  }

  Future<void> _addTab() async {
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final source = _readerKeys[_activeTabId]?.currentState;
    if (source != null) {
      await _ReaderSession.seedNavigation(
        id,
        source._bookIndex,
        source._chapter,
        source._visibleVerse,
      );
      if (!mounted) return;
    }
    setState(() {
      _tabs.add(_ReaderTab(id));
      _readerKeys[id] = GlobalKey<_ReaderSessionState>();
      _activeTabId = id;
      _mobileBarHidden = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pageController.hasClients) {
        _showReaderPage();
      }
    });
    _saveWorkspace();
  }

  KeyEventResult _handleWorkspaceKey(FocusNode node, KeyEvent event) {
    if ((event is! KeyDownEvent && event is! KeyRepeatEvent) ||
        !_tiled ||
        MediaQuery.sizeOf(context).width < 900) {
      return KeyEventResult.ignored;
    }
    final direction = event.logicalKey == LogicalKeyboardKey.arrowLeft
        ? -1
        : event.logicalKey == LogicalKeyboardKey.arrowRight
        ? 1
        : 0;
    if (direction == 0) return KeyEventResult.ignored;

    final activeIndex = _tabs.indexWhere((tab) => tab.id == _activeTabId);
    final targetIndex = (activeIndex + direction).clamp(0, _tabs.length - 1);
    if (targetIndex != activeIndex) {
      setState(() => _activeTabId = _tabs[targetIndex].id);
      _saveWorkspace();
    }
    return KeyEventResult.handled;
  }

  void _closeTab(String id) {
    if (_tabs.length == 1) return;
    final index = _tabs.indexWhere((tab) => tab.id == id);
    if (index < 0) return;
    setState(() {
      _tabs.removeAt(index);
      _mobileBarHidden = false;
      if (_activeTabId == id) {
        _activeTabId = _tabs[math.min(index, _tabs.length - 1)].id;
      }
      // Reader removal shifts page indices, but must leave a global page open.
      _pageTarget = _studyPageSelected
          ? 0
          : _wordPageSelected
          ? _wordPageIndex
          : _crossReferencesPageSelected
          ? _crossReferencesPageIndex
          : _activeReaderPage;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pageController.hasClients) {
        final target = _pageTarget ?? _activeReaderPage;
        _pageController.jumpToPage(target);
        _selectPage(target);
      }
      _pageTarget = null;
    });
    _saveWorkspace();
  }

  /// Rebuilds for what the workspace shows from outside it: the admin
  /// tools, and the walk tab.
  void _onAdminModeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    adminModeChanges.removeListener(_onAdminModeChanged);
    leftWalk.removeListener(_onAdminModeChanged);
    GamesStore.instance.removeListener(_onAdminModeChanged);
    _wordToolbarActions.dispose();
    _lifecycle.dispose();
    _studyStore.dispose();
    if (elementHub.value == _elementHub) elementHub.value = null;
    _commentaryStore.dispose();
    _passageChoice.dispose();
    _mobileBarTransitionTimer?.cancel();
    _pageController.dispose();
    _proximity.dispose();
    super.dispose();
  }

  Widget _tabLabel(_ReaderTab tab) {
    final state = _readerKeys[tab.id]?.currentState;
    final label = state == null
        ? 'Reader'
        : '${bookDisplayName(state._bookIndex, useEnglish: state._englishBookNames)} '
              '${state._chapter}';
    return Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);
  }

  /// Makes [id] the active reader, which the side panel follows, when it is
  /// not already.
  void _activateTab(String id) {
    if (id == _activeTabId) return;
    setState(() => _activeTabId = id);
    _saveWorkspace();
  }

  Widget _reader(_ReaderTab tab, {required bool tiled}) => _ReaderSession(
    key: _readerKeys[tab.id],
    sessionId: tab.id,
    tiled: tiled,
    onWorkspaceTilesChanged: () {
      if (!mounted) return;
      setState(() {
        if (_tiled && _mobileLayout == false) _activeTabId = tab.id;
      });
      if (_tiled && _mobileLayout == false) _saveWorkspace();
    },
    onCrossReferencesRequested: (bookIndex, chapter, verse) {
      setState(() => _activeTabId = tab.id);
      _requestCrossReferences(bookIndex, chapter, verse);
    },
    chapterContextDocked:
        _chapterContextVisible &&
        _mobileLayout != true &&
        tab.id == _activeTabId,
    onChapterContextToggled: () {
      setState(() => _activeTabId = tab.id);
      _toggleChapterContext();
    },
    commentaryStore: _commentaryStore,
    passageChoice: _passageChoice,
    commentaryInText: _commentaryInText,
    onCommentaryInTextChanged: _setCommentaryInText,
    onRevealReader: () {
      setState(() => _activeTabId = tab.id);
      if (_mobileLayout == true) _showReaderPage();
    },
    commentaryDocked:
        _commentaryVisible && _mobileLayout != true && tab.id == _activeTabId,
    onCommentaryToggled: () {
      setState(() => _activeTabId = tab.id);
      _toggleCommentary();
    },
    proximity: _proximity,
    onWordInfoRequested: (selected, {newPane = false}) {
      setState(() => _activeTabId = tab.id);
      _selectInspectorWord(selected, newPane: newPane);
      if (_mobileLayout == true) {
        final pane = _activeWordPane;
        if (pane != null) pane.systemBackFloor = pane.index;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _hasWordPage) _showPage(_wordPageIndex);
        });
      }
    },
    onScrollChromeChanged: (hidden) {
      if (_studyPageSelected ||
          _wordPageSelected ||
          _crossReferencesPageSelected ||
          tab.id != _activeTabId ||
          MediaQuery.sizeOf(context).width >= 900 ||
          _mobileBarHidden == hidden) {
        return;
      }
      _setMobileBarHidden(hidden);
    },
    sendChapterRequest: widget.sendChapterRequest,
    studyStore: _studyStore,
    sendReadingPlanSignal: widget.sendReadingPlanSignal,
    makeChantPlayer: widget.makeChantPlayer,
    sendSyntaxTreesRequest: widget.sendSyntaxTreesRequest,
    sendTranslationRequest: widget.sendTranslationRequest,
    sendVerseTextsRequest: widget.sendVerseTextsRequest,
    sendQuotationsRequest: widget.sendQuotationsRequest,
    sendThematicOverviewRequest: widget.sendThematicOverviewRequest,
    sendProphecyOverviewRequest: widget.sendProphecyOverviewRequest,
    sendBibleEventsRequest: widget.sendBibleEventsRequest,
    onPassageChanged: () {
      if (mounted) setState(() {});
    },
  );

  bool get _studyWorkspaceVisible =>
      _activeReader?._studyWorkspaceVisible ?? false;

  Widget _studyWorkspacePanel() =>
      _activeReader?._studyWorkspacePanel() ?? const SizedBox.shrink();

  List<_SidePanelView> _panelViews(bool threePanel) {
    final otherViews = [
      if (_crossReferencesVisible) _SidePanelView.crossReferences,
      if (_chapterContextVisible) _SidePanelView.chapterContext,
      if (_commentaryVisible) _SidePanelView.commentary,
    ];
    final showWord =
        _wordPanelVisible ??
        (_selectedWord != null || (threePanel && otherViews.isEmpty));
    return [
      if (!threePanel && _studyWorkspaceVisible) _SidePanelView.study,
      if (showWord) _SidePanelView.word,
      ...otherViews,
    ];
  }

  void _setWordPanelVisible(bool visible) {
    if (_mobileLayout == true) {
      _showPage(visible ? _wordPageIndex : _activeReaderPage);
      return;
    }
    setState(() {
      _wordPanelVisible = visible;
      if (visible) _sidePanelView = _SidePanelView.word;
    });
  }

  Widget _hideWordButton() => IconButton(
    tooltip: 'Hide word info',
    icon: const Icon(Icons.close, size: 18),
    visualDensity: VisualDensity.compact,
    onPressed: () => _setWordPanelVisible(false),
  );

  /// A side panel showing one of [views], with a switcher when there are
  /// several. Null when none is open.
  Widget? _sidePanel(List<_SidePanelView> views, _SidePanelView? view) {
    if (view == null) return null;
    final single = views.length == 1;
    final body = switch (view) {
      _SidePanelView.study => _studyWorkspacePanel(),
      _SidePanelView.word => _wordInspector(showNavigation: single),
      _SidePanelView.crossReferences => _crossReferencesPanel(),
      _SidePanelView.chapterContext => _chapterContextPanel(),
      _SidePanelView.commentary => _commentaryPanel(),
    };
    if (single) return body;
    return Column(
      children: [
        _wordNavigationToolbar(views: views, current: view),
        const Divider(height: 1),
        Expanded(child: body),
      ],
    );
  }

  /// Opens cross references: docked beside the reader, or on a phone as a
  /// page of its own beside the readers, as study and word info are. With a
  /// verse its links, else the overview, which follows the reader.
  void _requestCrossReferences(int bookIndex, int chapter, int? verse) {
    setState(() {
      _crossReferencesVisible = true;
      _sidePanelView = _SidePanelView.crossReferences;
      // Without a verse the panel goes back to the overview.
      _crossReferenceTarget = verse == null
          ? null
          : (book: bookIndex + 1, chapter: chapter, verse: verse);
      _crossReferenceRequest++;
    });
    if (_mobileLayout == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _hasCrossReferencesPage) {
          _showPage(_crossReferencesPageIndex);
        }
      });
    }
  }

  /// Closes cross references, returning a phone to the reader first so the
  /// page leaves without the reader jumping.
  Future<void> _closeCrossReferences() async {
    if (_crossReferencesPageSelected) await _showPage(_activeReaderPage);
    if (mounted) setState(() => _crossReferencesVisible = false);
  }

  /// Docks the chapter context beside the reader, or brings it forward when
  /// another view of the side panel is showing; showing, it hides it.
  void _toggleChapterContext() {
    setState(() {
      if (_chapterContextVisible &&
          _sidePanelView == _SidePanelView.chapterContext) {
        _chapterContextVisible = false;
      } else {
        _chapterContextVisible = true;
        _sidePanelView = _SidePanelView.chapterContext;
      }
    });
  }

  /// Docks the commentary beside the reader, or brings it forward when
  /// another view of the side panel is showing; showing, it hides it.
  void _toggleCommentary() {
    setState(() {
      if (_commentaryVisible && _sidePanelView == _SidePanelView.commentary) {
        _commentaryVisible = false;
      } else {
        _commentaryVisible = true;
        _sidePanelView = _SidePanelView.commentary;
      }
    });
  }

  void _setCommentaryInText(bool shown) {
    setState(() => _commentaryInText = shown);
    setCommentaryInText(shown).catchError((Object _) {});
  }

  Widget _commentaryPanel() => _movablePanel(
    _commentaryKey,
    Material(
      color: Theme.of(context).colorScheme.surface,
      child:
          _activeReader?._commentaryPanel(
            onClose: () => setState(() => _commentaryVisible = false),
          ) ??
          const SizedBox.shrink(),
    ),
  );

  Widget _chapterContextPanel() {
    final reader = _activeReader;
    return _movablePanel(
      _chapterContextKey,
      Material(
        color: Theme.of(context).colorScheme.surface,
        child:
            reader?._chapterContextSheet(
              onClose: () => setState(() => _chapterContextVisible = false),
            ) ??
            const SizedBox.shrink(),
      ),
    );
  }

  /// A panel that moves between a phone's pages and the side panel under
  /// [key], with its own overlay so its tooltips move with it (see
  /// [_ReaderSessionState.build]).
  Widget _movablePanel(GlobalKey key, Widget child) => KeyedSubtree(
    key: key,
    child: Overlay.wrap(child: child),
  );

  Widget _crossReferencesPanel() {
    final reader = _activeReader;
    return _movablePanel(
      _crossReferencesKey,
      Material(
        color: Theme.of(context).colorScheme.surface,
        child: reader == null
            ? const SizedBox.shrink()
            : CrossReferencesPanel(
                book: reader._bookIndex + 1,
                chapter: reader._chapter,
                target: _crossReferenceTarget,
                targetRequest: _crossReferenceRequest,
                useEnglishBookNames: reader._englishBookNames,
                ntSyriac: reader._ntSyriac,
                ntGreek: reader._ntGreek,
                onNtGreekChanged: _setActiveNtGreek,
                isLinkBookmarked: reader._isStudyLinkBookmarked,
                onToggleLinkBookmark: reader._toggleStudyLinkBookmark,
                minScore: reader._crossReferenceMinScore,
                onMinScoreChanged: reader._setCrossReferenceMinScore,
                onNavigateToPassage: (book, chapter, verse) {
                  reader._navigateTo(book, chapter, verse: verse);
                  // A phone shows the reader in place of the page.
                  if (_crossReferencesPageSelected) _showReaderPage();
                },
                onClose: _closeCrossReferences,
                sendRequest: widget.sendCrossReferencesRequest,
                sendQuotationsRequest: widget.sendQuotationsRequest,
                sendThematicReferencesRequest:
                    widget.sendThematicReferencesRequest,
                sendThematicOverviewRequest: widget.sendThematicOverviewRequest,
                sendVerseProphecyRequest: widget.sendVerseProphecyRequest,
                sendProphecyOverviewRequest: widget.sendProphecyOverviewRequest,
                sendVerseTextsRequest: widget.sendVerseTextsRequest,
              ),
      ),
    );
  }

  /// Shows [selected] in the active word pane, adding to its history, or in a
  /// new pane when asked (or when none is open yet).
  void _selectInspectorWord(_SelectedWord selected, {bool newPane = false}) {
    setState(() {
      final pane = _activeWordPane;
      if (pane == null || newPane) {
        final created = _WordPane('word-${_nextWordPaneId++}', selected);
        _wordPanes.add(created);
        _activeWordPaneId = created.id;
      } else {
        pane.history
          ..removeRange(pane.index + 1, pane.history.length)
          ..add(selected);
        pane.index = pane.history.length - 1;
      }
      _wordPanelVisible = true;
      _sidePanelView = _SidePanelView.word;
    });
  }

  /// Closes a word pane. The last one stays, as the inspector's only word.
  void _closeWordPane(String id) {
    if (_wordPanes.length < 2) return;
    final index = _wordPanes.indexWhere((pane) => pane.id == id);
    if (index < 0) return;
    setState(() {
      _wordPanes.removeAt(index);
      if (_activeWordPaneId == id) {
        _activeWordPaneId =
            _wordPanes[math.min(index, _wordPanes.length - 1)].id;
      }
    });
    _proximity.forget(id);
  }

  /// Opens another dictionary form of a Greek word's root in the pane, found
  /// by itself, as a Hebrew headword is.
  void _openInspectorGreekLemma(String lemma) => _selectInspectorWord(
    _SelectedWord(
      word: lemma,
      bookIndex: 39,
      chapter: null,
      verse: null,
      position: null,
      root: lemma,
      greek: true,
    ),
  );

  void _openInspectorWord(String word, String? bdbId) {
    final current = _selectedWord;
    if (current == null) return;
    _selectInspectorWord(
      _SelectedWord(
        word: word,
        bookIndex: bdbId == null ? current.bookIndex : 0,
        chapter: null,
        verse: null,
        position: null,
        root: '',
        bdbId: bdbId,
      ),
    );
  }

  void _moveInspectorHistory(int delta) {
    final pane = _activeWordPane;
    if (pane == null) return;
    final index = pane.index + delta;
    if (index < 0 || index >= pane.history.length) return;
    setState(() {
      pane.index = index;
      _wordPanelVisible = true;
      _sidePanelView = _SidePanelView.word;
    });
  }

  /// The shown word pane's header icons (study bookmark, commentary, share,
  /// admin tools), which the docked [WordInfoSheet] hands up to sit beside
  /// the history arrows rather than take a header row of their own.
  final WordToolbarActions _wordToolbarActions = WordToolbarActions();

  /// The side panel's header: a switcher between the open [views] when there
  /// are several, and the word history arrows while a word is shown. Without
  /// [views] it is the word inspector's own header.
  Widget _wordNavigationToolbar({
    List<_SidePanelView>? views,
    _SidePanelView current = _SidePanelView.word,
  }) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 2, 8, 0),
    child: LayoutBuilder(
      builder: (context, constraints) =>
          _wordToolbarRow(views, current, constraints.maxWidth),
    ),
  );

  Widget _wordToolbarRow(
    List<_SidePanelView>? views,
    _SidePanelView current,
    double width,
  ) => Row(
    children: [
      if (current == _SidePanelView.word) _hideWordButton(),
      if (views != null)
        Expanded(
          // A narrow panel (two passages side by side, say) leaves too
          // little room beside the word actions for labelled segments, so
          // they drop to icons, then shrink, rather than wrap a letter per
          // line.
          child: LayoutBuilder(
            builder: (context, constraints) {
              final iconsOnly =
                  views.length > 3 || constraints.maxWidth < views.length * 104;
              return Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: SegmentedButton<_SidePanelView>(
                    key: const ValueKey('side-panel-switcher'),
                    showSelectedIcon: false,
                    style: const ButtonStyle(
                      visualDensity: VisualDensity.compact,
                      padding: WidgetStatePropertyAll(
                        EdgeInsets.symmetric(horizontal: 8),
                      ),
                    ),
                    segments: [
                      for (final view in views)
                        switch (view) {
                          _SidePanelView.study => ButtonSegment(
                            value: _SidePanelView.study,
                            icon: const Icon(Icons.account_tree_outlined),
                            label: iconsOnly ? null : const Text('Study'),
                            tooltip: 'Study',
                          ),
                          _SidePanelView.word => ButtonSegment(
                            value: _SidePanelView.word,
                            icon: const Icon(Icons.menu_book_outlined),
                            label: iconsOnly ? null : const Text('Word'),
                            tooltip: 'Word',
                          ),
                          _SidePanelView.crossReferences => ButtonSegment(
                            value: _SidePanelView.crossReferences,
                            icon: const Icon(Icons.link),
                            label: iconsOnly ? null : const Text('Links'),
                            tooltip: 'Cross references',
                          ),
                          _SidePanelView.chapterContext => ButtonSegment(
                            value: _SidePanelView.chapterContext,
                            icon: const Icon(Icons.explore_outlined),
                            label: iconsOnly ? null : const Text('Context'),
                            tooltip: 'Chapter context',
                          ),
                          _SidePanelView.commentary => ButtonSegment(
                            value: _SidePanelView.commentary,
                            icon: const Icon(Icons.comment_outlined),
                            label: iconsOnly ? null : const Text('Notes'),
                            tooltip: 'Commentary',
                          ),
                        },
                    ],
                    selected: {current},
                    onSelectionChanged: (selection) {
                      setState(() => _sidePanelView = selection.single);
                    },
                  ),
                ),
              );
            },
          ),
        )
      else
        const Spacer(),
      if (current == _SidePanelView.word) ...[
        // Reserve the close and history buttons plus room for the switcher.
        // Let the actions take only their natural width up to that limit.
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: math.max(0, width - 3 * 40 - (views == null ? 0 : 64)),
          ),
          child: ListenableBuilder(
            listenable: _wordToolbarActions,
            builder: (context, _) =>
                _wordToolbarActions.builder?.call(context) ??
                const SizedBox.shrink(),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _canGoBackWord ? () => _moveInspectorHistory(-1) : null,
          tooltip: 'Back to previous word',
          visualDensity: VisualDensity.compact,
        ),
        IconButton(
          icon: const Icon(Icons.arrow_forward),
          onPressed: _canGoForwardWord ? () => _moveInspectorHistory(1) : null,
          tooltip: 'Forward to next word',
          visualDensity: VisualDensity.compact,
        ),
      ],
    ],
  );

  /// Switches between open word panes, as the study panel switches studies.
  Widget _wordPaneSelector() {
    final active = _activeWordPaneId;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 0, 4),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              key: ValueKey('word-pane-selector-$active'),
              initialValue: active,
              isExpanded: true,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                for (final pane in _wordPanes)
                  DropdownMenuItem(
                    value: pane.id,
                    child: Text(
                      pane.word.word,
                      overflow: TextOverflow.ellipsis,
                      textDirection: wordDirection(pane.word.word),
                      style: const TextStyle(
                        fontFamily: 'Cardo',
                        fontFamilyFallback: ['Noto Serif Hebrew'],
                        fontSize: 18,
                      ),
                    ),
                  ),
              ],
              onChanged: (id) {
                if (id != null) setState(() => _activeWordPaneId = id);
              },
            ),
          ),
          IconButton(
            tooltip: 'Close word pane',
            icon: const Icon(Icons.close),
            onPressed: active == null ? null : () => _closeWordPane(active),
          ),
        ],
      ),
    );
  }

  Widget _wordInspector({bool showNavigation = true}) {
    final theme = Theme.of(context);
    final selected = _selectedWord;
    final activeIndex = _wordPanes.indexWhere(
      (pane) => pane.id == _activeWordPaneId,
    );
    return _movablePanel(
      _wordInspectorKey,
      Material(
        color: theme.colorScheme.surface,
        child: SafeArea(
          top: false,
          child: selected == null
              ? Stack(
                  children: [
                    if (showNavigation) _hideWordButton(),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Select a Hebrew, Aramaic or Greek word to keep its '
                          'lexicon and occurrences beside the passage.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : Column(
                  children: [
                    if (showNavigation) _wordNavigationToolbar(),
                    if (_wordPanes.length > 1) _wordPaneSelector(),
                    // Every pane stays built, so a hidden one keeps its tab,
                    // filters, and loaded occurrences, and can take part in a
                    // proximity search from the pane on show.
                    Expanded(
                      child: IndexedStack(
                        index: activeIndex,
                        children: [
                          for (final pane in _wordPanes)
                            KeyedSubtree(
                              key: ValueKey(pane.id),
                              child: TickerMode(
                                enabled: pane.id == _activeWordPaneId,
                                child: _wordInfoSheet(pane),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  /// Sets the active reader's New Testament to the Greek or the Peshitta, as
  /// a page a pane opened asks.
  void _setActiveNtGreek(bool greek) {
    _activeReader?._setNtGreek(greek);
    setState(() {});
  }

  Widget _wordInfoSheet(_WordPane pane) {
    final selected = pane.word;
    if (selected.greek) {
      // A word with no position in its verse is found by its dictionary form.
      final placed = selected.chapter != null && selected.position != null;
      return GreekWordSheet(
        key: ValueKey(
          'greek:${selected.bookIndex}:${selected.chapter}:'
          '${selected.verse}:${selected.position}:${selected.word}:'
          '${selected.root}',
        ),
        sendRequest: widget.sendGreekWordRequest,
        sendVerseTextsRequest: widget.sendVerseTextsRequest,
        word: selected.word,
        book: placed ? selected.bookIndex + 1 : null,
        chapter: placed ? selected.chapter : null,
        verse: placed ? selected.verse : null,
        position: placed ? selected.position : null,
        lemma: selected.root,
        matchSpelling: selected.bookmarkedForm,
        openOccurrences: selected.openOccurrences,
        useEnglishBookNames: _activeReader?._englishBookNames ?? false,
        ntSyriac: _activeReader?._ntSyriac ?? false,
        nameBookmarks: _activeReader?._nameBookmarks,
        onNtGreekChanged: _setActiveNtGreek,
        proximity: _proximity,
        proximityId: pane.id,
        onOpenLemma: _openInspectorGreekLemma,
        reportContext: {
          if (placed) ...{
            'bookIndex': selected.bookIndex,
            'book': kBooks[selected.bookIndex].transliteration,
            'chapter': selected.chapter,
            'verse': selected.verse,
          },
        },
        isStudyBookmarked: (bookmark) =>
            _activeReader?._activeStudyWorkspace?.wordForBookmark(bookmark) !=
            null,
        onToggleStudyBookmark: (bookmark) async {
          return await _activeReader?._toggleStudyWordBookmark(bookmark) ??
              false;
        },
        onNavigateToPassage: (book, chapter, verse) {
          _activeReader?._navigateTo(book, chapter, verse: verse);
          if (_mobileLayout == true) _showReaderPage();
        },
      );
    }
    return WordInfoSheet(
      sendInfoRequest: widget.sendWordInfoRequest,
      sendOccurrencesRequest: widget.sendWordOccurrencesRequest,
      sendVerseTextsRequest: widget.sendVerseTextsRequest,
      key: ValueKey(
        '${selected.bookIndex}:${selected.chapter}:'
        '${selected.verse}:${selected.position}:${selected.word}:${selected.root}:${selected.bdbId}',
      ),
      docked: true,
      toolbarActions: _wordToolbarActions,
      proximity: _proximity,
      proximityId: pane.id,
      word: selected.word,
      bdbId: selected.bdbId,
      onOpenWord: _openInspectorWord,
      initialRoot: selected.root.isEmpty ? null : selected.root,
      openOccurrences: selected.openOccurrences,
      initialForms: selected.forms,
      initialLexeme: selected.lexeme,
      syriac: selected.isSyriac,
      ntSyriac: _activeReader?._ntSyriac ?? false,
      ntGreek: _activeReader?._ntGreek ?? false,
      onNtGreekChanged: _setActiveNtGreek,
      book: selected.chapter == null ? null : selected.bookIndex + 1,
      chapter: selected.chapter,
      verse: selected.verse,
      position: selected.position,
      readerGloss: selected.readerGloss,
      useEnglishBookNames: _activeReader?._englishBookNames ?? false,
      reportContext: {
        if (selected.chapter != null) ...{
          'bookIndex': selected.bookIndex,
          'book': kBooks[selected.bookIndex].transliteration,
          'chapter': selected.chapter,
          'verse': selected.verse,
        },
      },
      isStudyBookmarked: (bookmark) =>
          _activeReader?._activeStudyWorkspace?.wordForBookmark(bookmark) !=
          null,
      onToggleStudyBookmark: (bookmark) async {
        return await _activeReader?._toggleStudyWordBookmark(bookmark) ?? false;
      },
      nameBookmarks: _activeReader?._nameBookmarks,
      onNavigateToPassage: (book, chapter, verse) {
        _activeReader?._navigateTo(book, chapter, verse: verse);
        if (_mobileLayout == true) _showReaderPage();
      },
    );
  }

  double _resolvedSidePanelWidth(double availableWidth) =>
      _sidePanelWidth.clamp(280, math.max(280, availableWidth - 420));

  Widget _sidePanelResizeHandle(double availableWidth) => MouseRegion(
    cursor: SystemMouseCursors.resizeColumn,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: (details) {
        setState(() {
          _sidePanelWidth = (_sidePanelWidth - details.delta.dx).clamp(
            280,
            math.max(280, availableWidth - 420),
          );
        });
      },
      onHorizontalDragEnd: (_) => _saveWorkspace(),
      child: Tooltip(
        message: 'Drag to resize side panel',
        child: SizedBox(
          width: 9,
          child: Center(
            child: Container(
              width: 2,
              height: 40,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _responsiveWorkspaceBody(
    Widget reader,
    bool threePanel,
    Widget? panel,
  ) {
    if (_mobileLayout == true) return reader;
    return LayoutBuilder(
      builder: (context, constraints) {
        final showStudy = threePanel && _studyWorkspaceVisible;
        final available = constraints.maxWidth - (showStudy ? 301 : 0);
        return Row(
          children: [
            if (showStudy) ...[
              SizedBox(width: 300, child: _studyWorkspacePanel()),
              const VerticalDivider(width: 1),
            ],
            Expanded(child: reader),
            if (panel != null) ...[
              _sidePanelResizeHandle(available),
              SizedBox(width: _resolvedSidePanelWidth(available), child: panel),
            ],
          ],
        );
      },
    );
  }

  _ReaderSessionState? get _activeReader =>
      _readerKeys[_activeTabId]?.currentState;

  /// The pages to look things up in, under the bar's Library button.
  static const List<_ReaderMenuGroup> _libraryGroups = [
    (
      'People, places and things',
      [
        _ReaderMenuAction.people,
        _ReaderMenuAction.places,
        _ReaderMenuAction.encyclopedia,
      ],
    ),
    (
      'History',
      [
        _ReaderMenuAction.timeline,
        _ReaderMenuAction.archaeology,
        _ReaderMenuAction.walkthroughs,
      ],
    ),
    (
      'Understanding the text',
      [
        _ReaderMenuAction.outlines,
        _ReaderMenuAction.idioms,
        _ReaderMenuAction.prophecy,
        _ReaderMenuAction.apologetics,
        _ReaderMenuAction.reference,
      ],
    ),
  ];

  /// What is done day by day, under the bar's Learn button, or in the
  /// overflow menu of a bar short of room.
  static const _ReaderMenuGroup _learnGroup = (
    'Learn',
    [
      _ReaderMenuAction.readingPlan,
      _ReaderMenuAction.tutor,
      _ReaderMenuAction.memorise,
      _ReaderMenuAction.games,
    ],
  );

  /// The overflow menu, ending the bar: the app itself, and what a [compact]
  /// bar has no room for.
  List<_ReaderMenuGroup> _overflowGroups({
    required bool mobile,
    required bool compact,
  }) => [
    if (compact) ...[
      ('Study', const [_ReaderMenuAction.commentary]),
      _learnGroup,
    ],
    (
      'Meeting',
      const [_ReaderMenuAction.meetings, _ReaderMenuAction.presiding],
    ),
    if (adminModeChanges.value)
      (
        'Admin',
        const [
          _ReaderMenuAction.lexiconReview,
          _ReaderMenuAction.questionReview,
          _ReaderMenuAction.reportIssue,
        ],
      ),
    (
      'Haqor',
      [if (mobile) _ReaderMenuAction.settings, _ReaderMenuAction.about],
    ),
  ];

  (IconData, String) _workspaceActionPresentation(
    _ReaderMenuAction action,
  ) => switch (action) {
    _ReaderMenuAction.studyWorkspace => (
      Icons.account_tree_outlined,
      'Study workspace',
    ),
    _ReaderMenuAction.crossReferences => (Icons.link, 'Cross references'),
    _ReaderMenuAction.commentary => (Icons.comment_outlined, 'Commentary'),
    _ReaderMenuAction.readingPlan => (
      Icons.auto_stories_outlined,
      'Reading plan',
    ),
    _ReaderMenuAction.places => (Icons.travel_explore, 'Bible places'),
    _ReaderMenuAction.people => (Icons.groups_outlined, 'Bible people'),
    _ReaderMenuAction.encyclopedia => (
      Icons.sort_by_alpha,
      'Bible encyclopedia',
    ),
    _ReaderMenuAction.timeline => (Icons.timeline, 'Bible timeline'),
    _ReaderMenuAction.prophecy => (
      Icons.history_edu_outlined,
      'Bible prophecy',
    ),
    _ReaderMenuAction.archaeology => (
      Icons.account_balance_outlined,
      'Bible archaeology',
    ),
    _ReaderMenuAction.walkthroughs => (
      Icons.view_in_ar_outlined,
      'Bible walkthroughs',
    ),
    _ReaderMenuAction.outlines => (Icons.toc, 'Book outlines'),
    _ReaderMenuAction.idioms => (Icons.format_quote_outlined, 'Bible idioms'),
    _ReaderMenuAction.apologetics => (Icons.shield_outlined, 'Apologetics'),
    _ReaderMenuAction.lexiconReview => (Icons.translate, 'Lexicon review'),
    _ReaderMenuAction.questionReview => (
      Icons.fact_check_outlined,
      'Question review',
    ),
    _ReaderMenuAction.reference => (
      Icons.article_outlined,
      'Reference articles',
    ),
    _ReaderMenuAction.tutor => (Icons.school_outlined, 'Tutor'),
    _ReaderMenuAction.memorise => (Icons.psychology_outlined, 'Memorise'),
    _ReaderMenuAction.games => (Icons.extension_outlined, 'Games'),
    _ReaderMenuAction.meetings => (Icons.event_note_outlined, 'Meetings'),
    _ReaderMenuAction.presiding => (Icons.format_list_numbered, 'Presiding'),
    _ReaderMenuAction.reportIssue => (Icons.flag_outlined, 'Report an issue'),
    _ReaderMenuAction.settings => (Icons.settings_outlined, 'Settings'),
    _ReaderMenuAction.about => (Icons.info_outline, 'About'),
    _ReaderMenuAction.wordSearch => (Icons.search, 'Find a word or verse'),
  };

  PopupMenuEntry<_ReaderMenuAction> _workspaceMenuItem(
    _ReaderMenuAction action,
  ) {
    final (icon, label) = _workspaceActionPresentation(action);
    return PopupMenuItem(
      value: action,
      child: ListTile(leading: Icon(icon), title: Text(label)),
    );
  }

  /// One of the bar's menus, its actions under their headings; with its name
  /// beside the icon where [labelled].
  Widget _workspaceMenuButton({
    required IconData icon,
    required String tooltip,
    required List<_ReaderMenuGroup> groups,
    bool labelled = false,
  }) {
    final theme = Theme.of(context);
    return PopupMenuButton<_ReaderMenuAction>(
      icon: labelled ? null : Icon(icon),
      tooltip: tooltip,
      style: ButtonStyle(visualDensity: _barDensity),
      onSelected: _handleWorkspaceMenuAction,
      itemBuilder: (_) => [
        for (final (heading, actions) in groups) ...[
          PopupMenuItem(
            enabled: false,
            height: 32,
            child: Text(
              heading,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          for (final action in actions) _workspaceMenuItem(action),
        ],
      ],
      child: labelled
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: theme.colorScheme.onSurfaceVariant),
                  const SizedBox(width: 6),
                  // The tooltip names it to a screen reader already.
                  ExcludeSemantics(
                    child: Text(tooltip, style: theme.textTheme.labelLarge),
                  ),
                ],
              ),
            )
          : null,
    );
  }

  // Keep the desktop controls compact to leave room for reader tabs.
  VisualDensity? get _barDensity =>
      _mobileLayout == true ? null : const VisualDensity(horizontal: -2);

  Widget _workspaceActionButton(_ReaderMenuAction action) {
    final (icon, label) = _workspaceActionPresentation(action);
    final studySelected =
        action == _ReaderMenuAction.studyWorkspace &&
        (_mobileLayout == true
            ? _studyPageSelected
            : (_activeReader?._studyWorkspaceVisible ?? false));
    final crossReferencesSelected =
        action == _ReaderMenuAction.crossReferences &&
        _mobileLayout != true &&
        _crossReferencesVisible;
    final commentarySelected =
        action == _ReaderMenuAction.commentary &&
        _mobileLayout != true &&
        _commentaryVisible;
    return IconButton(
      visualDensity: _barDensity,
      isSelected:
          studySelected || crossReferencesSelected || commentarySelected,
      selectedIcon: action == _ReaderMenuAction.studyWorkspace
          ? const Icon(Icons.account_tree)
          : null,
      icon: Icon(icon),
      tooltip: label,
      onPressed: () => _handleWorkspaceMenuAction(action),
    );
  }

  Future<void> _showSharedReaderSettings() async {
    final active = _activeReader;
    if (active == null) return;
    await showAppSettings(
      context,
      readingSettings: active._readingSettings,
      onReadingSettingsChanged: (settings) {
        for (final key in _readerKeys.values) {
          key.currentState?._applyReadingSettings(settings);
        }
        if (mounted) setState(() {});
      },
    );
  }

  void _openMeetings() {
    final reader = ModalRoute.of(context);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MeetingsPage(
          studies: _studyStore,
          onOpenStudy: () {
            if (!mounted || reader == null) return;
            Navigator.of(context).popUntil((route) => route == reader);
            if (_mobileLayout == true) {
              _showPage(0);
            } else if (!(_activeReader?._studyWorkspaceVisible ?? true)) {
              _handleWorkspaceMenuAction(_ReaderMenuAction.studyWorkspace);
            }
          },
        ),
      ),
    );
  }

  /// Say what the user has on in the next days, as the app is opened or
  /// returned to.
  void _remindOfDuties() {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger != null) {
      unawaited(
        remindOfDuties(messenger, () {
          if (mounted) _openMeetings();
        }),
      );
    }
  }

  void _handleWorkspaceMenuAction(_ReaderMenuAction action) {
    if (action == _ReaderMenuAction.studyWorkspace && _mobileLayout == true) {
      _showPage(_studyPageSelected ? _activeReaderPage : 0);
      return;
    }
    if (action == _ReaderMenuAction.meetings) {
      _openMeetings();
      return;
    }
    if (action == _ReaderMenuAction.presiding) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const PresidingPage()));
      return;
    }
    if (action == _ReaderMenuAction.settings) {
      _showSharedReaderSettings();
      return;
    }
    // Docked, the toolbar button shows and hides the panel as the study
    // button does; opening it starts on the selected verse, if any.
    if (action == _ReaderMenuAction.crossReferences &&
        _mobileLayout != true &&
        _crossReferencesVisible) {
      setState(() => _crossReferencesVisible = false);
      return;
    }
    if (action == _ReaderMenuAction.studyWorkspace) {
      setState(() => _sidePanelView = _SidePanelView.study);
    }
    _activeReader?._handleReaderMenuAction(action);
  }

  void _setMobileBarHidden(bool hidden) {
    if (_mobileBarTransitionTimer?.isActive ?? false) return;
    setState(() => _mobileBarHidden = hidden);
    _mobileBarTransitionTimer = Timer(const Duration(milliseconds: 200), () {});
  }

  /// The system back button steps back within the workspace before it closes
  /// the app: a phone's study, word or cross-reference page returns to the
  /// reader (the word page first retracing the words followed from it since
  /// it was opened from the text), and the reader
  /// retraces the passages opened since the app started, and only then does
  /// the app go to the background. Pages pushed over
  /// the workspace pop as usual and never reach here.
  void _handleSystemBack() {
    if (_mobileLayout == true && _pageController.hasClients) {
      final page = _pageTarget ?? _pageController.page?.round();
      if (page != null && page != _activeReaderPage) {
        final pane = _activeWordPane;
        if (page == _wordPageIndex &&
            _hasWordPage &&
            pane != null &&
            pane.index > pane.systemBackFloor) {
          _moveInspectorHistory(-1);
        } else {
          _showReaderPage();
        }
        return;
      }
    }
    final reader = _activeReader;
    if (reader != null && reader._canSystemBack) {
      reader._goBack();
      return;
    }
    leaveApp();
  }

  /// The reader tabs, as wide as they need up to the room they are given;
  /// and after them the walk a verse was read from ([leftWalk]), to go back
  /// to where it was left.
  Widget _workspaceTabStrip() {
    final walk = leftWalk.value;
    return ScrollConfiguration(
      behavior: mouseDraggable(context),
      child: ListView.separated(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        scrollDirection: Axis.horizontal,
        itemCount: _tabs.length + (walk == null ? 0 : 1),
        separatorBuilder: (_, _) => const SizedBox(width: 4),
        itemBuilder: (context, index) => index < _tabs.length
            ? _readerTabChip(_tabs[index])
            : _walkTabChip(walk!),
      ),
    );
  }

  Widget _walkTabChip(ElementRef walk) => InputChip(
    key: const ValueKey('reader-walk-tab'),
    avatar: const Icon(Icons.view_in_ar, size: 18),
    label: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 160),
      child: Text(walk.label, maxLines: 1, overflow: TextOverflow.ellipsis),
    ),
    onPressed: () => _activeReader?._openElement(walk),
    onDeleted: () => leftWalk.value = null,
    deleteButtonTooltipMessage: 'Close walkthrough tab',
  );

  Widget _readerTabChip(_ReaderTab tab) => InputChip(
    label: _tabLabel(tab),
    selected:
        !_studyPageSelected &&
        !_wordPageSelected &&
        !_crossReferencesPageSelected &&
        tab.id == _activeTabId,
    onPressed: () {
      setState(() => _activeTabId = tab.id);
      _showReaderPage();
      _saveWorkspace();
    },
    onDeleted: _tabs.length > 1 ? () => _closeTab(tab.id) : null,
    deleteButtonTooltipMessage: 'Close reader tab',
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _handleSystemBack();
    },
    child: _buildWorkspace(context),
  );

  Widget _buildWorkspace(BuildContext context) {
    if (!_loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final mobile = MediaQuery.sizeOf(context).width < 900;
    final canTile = !mobile;
    final tiled = _tiled && canTile && _tabs.length > 1;
    final threePanel =
        !mobile &&
        !tiled &&
        _activeReader?._resolveReaderLayout(MediaQuery.sizeOf(context).width) ==
            _ResolvedReaderLayout.threePanel;
    final views = _panelViews(threePanel);
    final current = views.contains(_sidePanelView)
        ? _sidePanelView
        : views.firstOrNull;
    final panel = mobile ? null : _sidePanel(views, current);
    final wordVisible = mobile
        ? _wordPageSelected
        : current == _SidePanelView.word;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Material(
              color: Theme.of(context).colorScheme.surfaceContainer,
              child: AnimatedContainer(
                key: const ValueKey('reader-workspace-bar'),
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                height: mobile && _mobileBarHidden ? 0 : 48,
                child: ClipRect(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final tabWidth =
                          _tabs.length * 150.0 +
                          // The walk tab: its icon, title and close.
                          (leftWalk.value == null ? 0 : 240);
                      // The bar's ten buttons as icons, and the names of
                      // the menus beside theirs where there is room.
                      final room = constraints.maxWidth - tabWidth;
                      final labelled = !mobile && room >= 600;
                      // Short of room for them all, some go in the overflow
                      // menu, leaving it to the tabs.
                      final compact = mobile || room < 400;

                      return Row(
                        children: [
                          // The tabs, with new tab and tiling straight after
                          // them, then the rest of the bar to the right.
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(child: _workspaceTabStrip()),
                                IconButton(
                                  visualDensity: _barDensity,
                                  icon: const Icon(Icons.add),
                                  tooltip: 'New reader tab',
                                  onPressed: _addTab,
                                ),
                                if (canTile)
                                  IconButton(
                                    visualDensity: _barDensity,
                                    isSelected: tiled,
                                    selectedIcon: const Icon(Icons.view_column),
                                    icon: const Icon(
                                      Icons.view_column_outlined,
                                    ),
                                    tooltip: tiled
                                        ? 'Show reader tabs'
                                        : 'Tile reader tabs',
                                    onPressed: _tabs.length > 1
                                        ? () {
                                            setState(() => _tiled = !_tiled);
                                            _saveWorkspace();
                                          }
                                        : null,
                                  ),
                              ],
                            ),
                          ),
                          // Search is shared across all reader layouts.
                          IconButton(
                            visualDensity: _barDensity,
                            key: const ValueKey('reader-word-search'),
                            icon: const Icon(Icons.search),
                            tooltip: 'Find a word or verse',
                            onPressed: () => _handleWorkspaceMenuAction(
                              _ReaderMenuAction.wordSearch,
                            ),
                          ),
                          if (!mobile || _hasWordPage)
                            IconButton(
                              visualDensity: _barDensity,
                              isSelected: wordVisible,
                              selectedIcon: const Icon(Icons.menu_book),
                              icon: const Icon(Icons.menu_book_outlined),
                              tooltip: 'Word info',
                              onPressed: () =>
                                  _setWordPanelVisible(!wordVisible),
                            ),
                          if (_hasCrossReferencesPage)
                            IconButton(
                              isSelected: _crossReferencesPageSelected,
                              icon: const Icon(Icons.link),
                              tooltip: 'Cross references',
                              onPressed: () => _showPage(
                                _crossReferencesPageSelected
                                    ? _activeReaderPage
                                    : _crossReferencesPageIndex,
                              ),
                            ),
                          _workspaceActionButton(
                            _ReaderMenuAction.studyWorkspace,
                          ),
                          if (!compact)
                            _workspaceActionButton(
                              _ReaderMenuAction.commentary,
                            ),
                          // On the bar however narrow.
                          _workspaceMenuButton(
                            icon: Icons.local_library_outlined,
                            tooltip: 'Library',
                            groups: _libraryGroups,
                            labelled: labelled,
                          ),
                          if (!compact)
                            _workspaceMenuButton(
                              icon: Icons.school_outlined,
                              tooltip: _learnGroup.$1,
                              groups: const [_learnGroup],
                              labelled: labelled,
                            ),
                          if (!mobile)
                            _workspaceActionButton(_ReaderMenuAction.settings),
                          // The menu always ends the bar.
                          _workspaceMenuButton(
                            icon: Icons.more_vert,
                            tooltip: 'Reader options',
                            groups: _overflowGroups(
                              mobile: mobile,
                              compact: compact,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
            Expanded(
              child: Focus(
                onKeyEvent: _handleWorkspaceKey,
                child: tiled
                    ? _ResponsiveTiledWorkspace(
                        readers: [
                          for (final tab in _tabs)
                            _WorkspaceTile(
                              id: 'reader:${tab.id}',
                              // Side by side, the reader last touched is the
                              // one the panels follow.
                              child: Listener(
                                onPointerDown: (_) => _activateTab(tab.id),
                                onPointerSignal: (_) => _activateTab(tab.id),
                                child: _reader(tab, tiled: true),
                              ),
                            ),
                        ],
                        activeReaderId: 'reader:$_activeTabId',
                        auxiliaryPanel: panel,
                        auxiliaryPanelWidth: _tiledPanelWidth,
                        onAuxiliaryPanelWidthChanged: (width) {
                          setState(() => _tiledPanelWidth = width);
                        },
                        onAuxiliaryPanelResizeEnd: _saveWorkspace,
                      )
                    : _responsiveWorkspaceBody(
                        Listener(
                          onPointerSignal: _onWorkspaceWheel,
                          child: PageView(
                            key: ValueKey(mobile),
                            controller: _pageController,
                            onPageChanged: (index) {
                              if (_pageTarget == null) _selectPage(index);
                            },
                            children: [
                              if (mobile)
                                Material(
                                  key: const ValueKey('study-workspace-page'),
                                  child:
                                      _activeReader?._studyWorkspacePanel(
                                        onOpenReader: _showReaderPage,
                                      ) ??
                                      const SizedBox.shrink(),
                                ),
                              for (final tab in _tabs)
                                _reader(tab, tiled: false),
                              if (_hasWordPage)
                                _WordInfoPage(
                                  key: const ValueKey('word-info-page'),
                                  active: _wordPageSelected,
                                  // Leave a swipe margin outside the inspector's
                                  // text selection and lexicon/occurrence tabs.
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    child: _wordInspector(),
                                  ),
                                ),
                              if (_hasCrossReferencesPage)
                                _WordInfoPage(
                                  key: const ValueKey('cross-references-page'),
                                  active: _crossReferencesPageSelected,
                                  child: _crossReferencesPanel(),
                                ),
                            ],
                          ),
                        ),
                        threePanel,
                        panel,
                      ),
              ),
            ),
            // Move the inspector offstage without losing its loaded sheets.
            if (!mobile && _wordPanelVisible == false && _selectedWord != null)
              Offstage(
                child: TickerMode(
                  enabled: false,
                  child: SizedBox(
                    height: MediaQuery.sizeOf(context).height,
                    width: _sidePanelWidth,
                    child: _wordInspector(),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// Keep lexicon/occurrence tabs, filters, and loaded results (and the cross
// references page's) when swiping back to a reader. Reader sessions have their own independent keep-alive state.
class _WordInfoPage extends StatefulWidget {
  const _WordInfoPage({super.key, required this.child, required this.active});

  final Widget child;
  final bool active;

  @override
  State<_WordInfoPage> createState() => _WordInfoPageState();
}

class _WordInfoPageState extends State<_WordInfoPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return TickerMode(enabled: widget.active, child: widget.child);
  }
}

class _ResponsiveTiledWorkspace extends StatefulWidget {
  const _ResponsiveTiledWorkspace({
    required this.readers,
    required this.activeReaderId,
    required this.auxiliaryPanel,
    required this.auxiliaryPanelWidth,
    required this.onAuxiliaryPanelWidthChanged,
    required this.onAuxiliaryPanelResizeEnd,
  });

  final List<_WorkspaceTile> readers;
  final String activeReaderId;
  final Widget? auxiliaryPanel;
  final double auxiliaryPanelWidth;
  final ValueChanged<double> onAuxiliaryPanelWidthChanged;
  final VoidCallback onAuxiliaryPanelResizeEnd;

  @override
  State<_ResponsiveTiledWorkspace> createState() =>
      _ResponsiveTiledWorkspaceState();
}

class _ResponsiveTiledWorkspaceState extends State<_ResponsiveTiledWorkspace> {
  /// The first reader shown when they do not all fit.
  int _start = 0;

  List<_WorkspaceTile> get readers => widget.readers;
  double get auxiliaryPanelWidth => widget.auxiliaryPanelWidth;

  /// The [count] readers shown: the window moves only as far as it must to
  /// show the active reader, so touching a reader already in view, which
  /// makes it active, never shifts the tiles under the pointer.
  List<_WorkspaceTile> _visibleReaders(int count) {
    if (count >= readers.length) return readers;
    final activeIndex = readers.indexWhere(
      (reader) => reader.id == widget.activeReaderId,
    );
    var start = _start;
    if (activeIndex >= 0 && activeIndex < start) start = activeIndex;
    if (activeIndex >= start + count) start = activeIndex - count + 1;
    _start = start.clamp(0, readers.length - count);
    return readers.sublist(_start, _start + count);
  }

  Widget _divider(BuildContext context, double availableWidth) => MouseRegion(
    cursor: SystemMouseCursors.resizeColumn,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: (details) {
        widget.onAuxiliaryPanelWidthChanged(
          (auxiliaryPanelWidth - details.delta.dx).clamp(
            _workspaceMinimumTileWidth,
            availableWidth -
                _workspaceMinimumTileWidth -
                _workspacePanelDividerWidth,
          ),
        );
      },
      onHorizontalDragEnd: (_) => widget.onAuxiliaryPanelResizeEnd(),
      child: Tooltip(
        message: 'Drag to resize study and word panel',
        child: SizedBox(
          width: _workspacePanelDividerWidth,
          child: Center(
            child: Container(
              width: 2,
              height: 40,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final hasPanel = widget.auxiliaryPanel != null;
      final panelWidth = hasPanel
          ? auxiliaryPanelWidth.clamp(
              _workspaceMinimumTileWidth,
              constraints.maxWidth -
                  _workspaceMinimumTileWidth -
                  _workspacePanelDividerWidth,
            )
          : 0.0;
      final readerSpace =
          constraints.maxWidth -
          panelWidth -
          (hasPanel ? _workspacePanelDividerWidth : 0);
      final visibleCount = math.min(
        readers.length,
        math.max(1, readerSpace ~/ _workspaceMinimumTileWidth),
      );
      final visibleReaders = _visibleReaders(visibleCount);

      return Row(
        children: [
          for (var index = 0; index < visibleReaders.length; index++) ...[
            if (index > 0) const VerticalDivider(width: 1),
            Expanded(
              child: KeyedSubtree(
                key: ValueKey(visibleReaders[index].id),
                child: visibleReaders[index].child,
              ),
            ),
          ],
          if (hasPanel) ...[
            _divider(context, constraints.maxWidth),
            SizedBox(
              key: const ValueKey('study-word-panel'),
              width: panelWidth,
              child: widget.auxiliaryPanel,
            ),
          ],
        ],
      );
    },
  );
}

class _ReaderSession extends StatefulWidget {
  const _ReaderSession({
    super.key,
    required this.sessionId,
    required this.onPassageChanged,
    required this.onScrollChromeChanged,
    required this.tiled,
    required this.onWorkspaceTilesChanged,
    required this.onWordInfoRequested,
    required this.onCrossReferencesRequested,
    this.chapterContextDocked = false,
    this.onChapterContextToggled,
    required this.studyStore,
    required this.commentaryStore,
    required this.passageChoice,
    this.commentaryInText = true,
    this.commentaryDocked = false,
    this.onCommentaryToggled,
    this.onCommentaryInTextChanged,
    this.onRevealReader,
    required this.proximity,
    this.sendChapterRequest,
    this.sendSyntaxTreesRequest,
    this.sendTranslationRequest,
    this.sendVerseTextsRequest,
    this.sendQuotationsRequest,
    this.sendThematicOverviewRequest,
    this.sendProphecyOverviewRequest,
    this.sendBibleEventsRequest,
    this.sendReadingPlanSignal,
    this.makeChantPlayer,
  });

  /// Test seam: how the reading-plan signals reach the Rust side.
  final void Function(Object signal)? sendReadingPlanSignal;

  /// Test seam: how the singing player is made.
  final ChantPlayer Function()? makeChantPlayer;

  final String sessionId;

  /// The study workspaces, shared with the other readers.
  final StudyWorkspaceStore studyStore;
  final VoidCallback onPassageChanged;
  final ValueChanged<bool> onScrollChromeChanged;
  final bool tiled;
  final VoidCallback onWorkspaceTilesChanged;

  /// Shows a word in the active word pane, or in a new one beside it.
  final void Function(_SelectedWord selected, {bool newPane})
  onWordInfoRequested;

  /// The open word panes' proximity search, which the word menu can open a
  /// word into.
  final WordProximity proximity;

  /// A verse's cross references (0-based book), or with no verse the overview
  /// of a chapter: docked beside the reader where there is room.
  final void Function(int bookIndex, int chapter, int? verse)
  onCrossReferencesRequested;

  /// Whether the workspace shows this reader's chapter context docked beside
  /// it, and how the reader's button shows or hides it there.
  final bool chapterContextDocked;
  final VoidCallback? onChapterContextToggled;

  /// The commentary notes, shared with the other readers; whether they are
  /// marked in the text (and on a wide reader shown in its margin); and
  /// whether the workspace shows them docked beside this reader, and how
  /// the reader shows or hides them there.
  final CommentaryStore commentaryStore;

  /// The passage being chosen, shared with the other readers.
  final PassageChoice passageChoice;
  final bool commentaryInText;
  final bool commentaryDocked;
  final VoidCallback? onCommentaryToggled;
  final ValueChanged<bool>? onCommentaryInTextChanged;

  /// Brings this reader to the front, as when a passage is to be chosen in
  /// it from a phone's study page.
  final VoidCallback? onRevealReader;

  /// Test seam: how a [GetChapter] request reaches the Rust side. Defaults to
  /// the real rinf signal; widget tests substitute a stub that answers via
  /// `assignRustSignal['ChapterText']`.
  final void Function(GetChapter request)? sendChapterRequest;

  /// Test seam: how a [GetSyntaxTrees] request for the reader's role
  /// colouring reaches the Rust side.
  final void Function(GetSyntaxTrees request)? sendSyntaxTreesRequest;

  /// Test seam: how a [GetChapterTranslation] request for the reader's
  /// English reaches the Rust side.
  final void Function(GetChapterTranslation request)? sendTranslationRequest;

  /// Test seam: how the Syntax sheet asks for its verse's words.
  final void Function(GetVerseTexts request)? sendVerseTextsRequest;

  /// Test seams: how the chapter sheet's cross references reach Rust.
  final void Function(GetQuotations)? sendQuotationsRequest;
  final void Function(GetThematicOverview)? sendThematicOverviewRequest;
  final void Function(GetProphecies)? sendProphecyOverviewRequest;

  /// Test seam: how the reader asks for the events whose Gospel parallels
  /// it offers.
  final void Function(GetBibleEvents)? sendBibleEventsRequest;

  static Future<void> seedNavigation(
    String sessionId,
    int book,
    int chapter,
    int verse,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final prefix = 'reader_session_${sessionId}_';
    await Future.wait([
      prefs.setInt('${prefix}book', book),
      prefs.setInt('${prefix}chapter', chapter),
      prefs.setInt('${prefix}verse', verse),
    ]);
  }

  @override
  State<_ReaderSession> createState() => _ReaderSessionState();
}

class _ReaderSessionState extends State<_ReaderSession>
    with AutomaticKeepAliveClientMixin {
  static const _kBook = 'book';
  static const _kChapter = 'chapter';
  static const _kVerse = 'verse';
  static const _kHistory = 'nav_history';
  static const _kHistoryIndex = 'nav_history_index';
  static const _kCrossReferenceMinScore = 'cross_reference_min_score';
  static const _kReadingPlanBook = 'reading_plan_book';
  static const _kReadingPlanCompleted = 'reading_plan_completed';
  static const _kReadingPlans = 'reading_plans';
  static const _kStudyWorkspaceVisible = 'study_workspace_visible';
  static const _kPagedColumns = 'reader_paged_columns';

  // Displayed in AppBar — tracks the chapter currently at the top of the viewport
  int _bookIndex = 0;
  int _chapter = 1;

  /// The chapter at the top, as the games know it.
  QuizChapter get _gamesChapter => QuizChapter(_bookIndex + 1, _chapter);

  /// Whether the chapter at the top has quiz questions to play.
  bool get _hasChapterQuiz =>
      GamesStore.instance.hasChapterQuiz(_bookIndex + 1, _chapter);

  /// The places the chapter at the top names whose site is known, for
  /// "where in the land?"; none until they have been found.
  int get _chapterGamePlaces =>
      GamesStore.instance.chapterPlaces(_gamesChapter)?.length ?? 0;

  /// Whether the chapter at the top has a game of its own: its quiz, or
  /// finding its places.
  bool get _hasChapterGames => _hasChapterQuiz || _chapterGamePlaces > 0;

  IconData get _chapterGamesIcon => _hasChapterQuiz || _chapterGamePlaces == 0
      ? Icons.quiz_outlined
      : Icons.pin_drop_outlined;

  void _openChapterQuiz() => GamesPage.open(
    context,
    useEnglishBookNames: _englishBookNames,
    chapter: _gamesChapter,
    readerChapter: _gamesChapter,
  );

  void _openChapterPlaceGame() => GamesPage.open(
    context,
    useEnglishBookNames: _englishBookNames,
    placeChapter: _gamesChapter,
    readerChapter: _gamesChapter,
  );

  /// The games on the chapter at the top: the one it has, or a choice
  /// between its quiz and finding its places.
  Future<void> _openChapterGames() async {
    final places = _chapterGamePlaces;
    if (!_hasChapterQuiz) return _openChapterPlaceGame();
    if (places == 0) return _openChapterQuiz();
    final questions = GamesStore.instance
        .chapterQuestions(_gamesChapter)
        .length;
    final name =
        '${bookDisplayName(_bookIndex, useEnglish: _englishBookNames)} '
        '$_chapter';
    final map = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                'Games on $name',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            ListTile(
              key: const ValueKey('chapter-game-quiz'),
              leading: const Icon(Icons.quiz_outlined),
              title: const Text('Chapter quiz'),
              subtitle: Text(
                questions == 1
                    ? 'One question on the chapter'
                    : '$questions questions on the chapter',
              ),
              onTap: () => Navigator.of(context).pop(false),
            ),
            ListTile(
              key: const ValueKey('chapter-game-places'),
              leading: const Icon(Icons.pin_drop_outlined),
              title: const Text('Where in the land?'),
              subtitle: Text(
                places == 1
                    ? 'Find the one place the chapter names'
                    : 'Find the $places places the chapter names',
              ),
              onTap: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      ),
    );
    if (map == null || !mounted) return;
    map ? _openChapterPlaceGame() : _openChapterQuiz();
  }

  int _visibleVerse = 1;

  // Gates the generic issue-report menu item, matching the word-info sheet's
  // admin-only flag button.

  // Selected verse (across any section)
  int? _selectedBook;
  int? _selectedChapter;
  int? _selectedVerse;
  int? _pendingVerse;
  GlobalKey? _targetVerseKey;

  final List<_PassageRef> _history = [];
  int _historyIndex = -1;
  bool _navigatingHistory = false;

  // How many of the steps back in [_history] were taken since the app
  // started. The system back button retraces only these, so it never walks
  // into last week's reading before letting the app close.
  int _sessionBackSteps = 0;

  bool get _canGoBack => _historyIndex > 0;
  bool get _canSystemBack => _canGoBack && _sessionBackSteps > 0;
  bool get _canGoForward => _historyIndex < _history.length - 1;

  static const _chapterCacheLimit = 6;

  // Loaded chapters in reading order. The scroll view is anchored on a
  // zero-height `center` sliver placed just before _sections[_centerIndex]:
  // chapters inserted above the center occupy negative scroll offsets, so
  // prepending (and trimming the far ends) never moves on-screen content.
  // The scrolling view never corrects its scroll offset; the paged view does
  // only to move the center past chapters it drops, whose widths are exact
  // (see _trimHead).
  static const _chapterWindow = 8;
  final List<_Section> _sections = [];
  int _centerIndex = 0;
  final Key _centerKey = const ValueKey('reader-center');
  // (1-based book, chapter, Syriac, include glosses, include name flags)
  final Set<_ChapterRequest> _pendingFetches = {};
  final Set<_ChapterRequest> _prefetches = {};
  final Map<_ChapterRequest, Timer> _fetchTimeouts = {};
  // Requests in flight when a lexicon correction landed: their replies may hold
  // the old gloss, so they are not cached.
  final Set<_ChapterRequest> _staleFetches = {};
  // Requests that timed out, by whether they were prefetches, in case the
  // reply still comes.
  final Map<_ChapterRequest, bool> _lateFetches = {};
  final LinkedHashMap<_ChapterRequest, List<VerseEntry>> _chapterCache =
      LinkedHashMap();
  bool _initialLoading = true;
  bool _loadingNext = false;
  bool _loadingPrev = false;

  bool _ntSyriac = false;
  bool _ntGreek = false;
  bool _englishBookNames = false;
  bool _hebrewNumerals = true;

  // How strong a cross reference must be to be listed or marked; shared by
  // the panel's strength filter and the verse-number markers.
  double _crossReferenceMinScore = 0;
  double _fontSize = 20.0;
  String _fontFamily = 'Cardo';
  bool _showCantillation = true;
  bool _glossInterlinear = false;
  bool _morphologyInterlinear = false;
  bool _rapidReading = false;
  bool _showInterlinear = true;
  RapidReveal _rapidReveal = RapidReveal.verse;

  // What rapid reading has revealed, by (book index, chapter, verse): the
  // lexical positions shown, or null for the whole verse.
  final Map<(int, int, int), Set<int>?> _revealed = {};
  bool _highlightProperNames = false;
  bool _syntaxRoles = false;
  bool _markIdioms = true;
  SyntaxView _syntaxView = SyntaxView.outline;
  ReaderText _readerText = ReaderText.source;
  bool _studyWorkspaceVisible = false;
  KetivDisplay _ketivDisplay = KetivDisplay.superscript;
  ReaderLayoutMode _readerLayoutMode = ReaderLayoutMode.automatic;
  double _columnWidth = kDefaultColumnWidth;
  SideBySideColumns _sideBySideColumns = SideBySideColumns.left;
  List<_ReadingPlan> _readingPlans = [];
  List<StudyWorkspace> get _studyWorkspaces => widget.studyStore.workspaces;
  String? get _activeStudyWorkspaceId => widget.studyStore.activeId;
  double _chromeScrollDelta = 0;
  double? _lastChromeScrollPixels;
  Timer? _positionSaveTimer;
  final _scrollViewKey = GlobalKey();

  // The paged columns: whether chosen, whether shown (the reader is wide
  // enough), how many, which way they run, and where the first starts.
  bool _pagedColumns = false;
  bool _pagedLayout = false;
  int _pagedColumnsShown = 1;
  bool _pagedRtl = true;
  final _paged = PagedColumnsController();

  // Whether the reader is going back to the verse it was at rather than
  // to one asked for, which it then leaves unselected.
  bool _pendingVerseUnselected = false;
  bool _passageUpdateScheduled = false;

  @override
  bool get wantKeepAlive => true;

  String _sessionKey(String key) => widget.sessionId == 'primary'
      ? key
      : 'reader_session_${widget.sessionId}_$key';

  _ReadingPlan? _planForChapter(int bookIndex, int chapter) {
    for (final plan in _readingPlans) {
      if (plan.bookIndex == bookIndex && plan.nextChapter == chapter) {
        return plan;
      }
    }
    return null;
  }

  StreamSubscription<RustSignalPack<ChapterText>>? _sub;
  StreamSubscription<RustSignalPack<LexiconEntryOverrideStatus>>?
  _lexiconOverrideSub;
  StreamSubscription<RustSignalPack<SyntaxTrees>>? _syntaxSub;
  StreamSubscription<RustSignalPack<ReadingPlans>>? _readingPlansSub;

  /// Plans read from an older version's preferences have been sent to Rust;
  /// the preferences are cleared once Rust confirms it holds them.
  bool _legacyPlansSent = false;

  /// Bumped when Rust sends the plans, so an open plan sheet shows them.
  final ValueNotifier<int> _readingPlansVersion = ValueNotifier(0);

  /// Each OT chapter's syntax marks by verse, keyed by (0-based book,
  /// chapter), once asked for: the reader asks the first time a row of the
  /// chapter shows with [_syntaxRoles] on.
  final Map<(int, int), Map<int, VerseSyntaxMarks>> _syntaxMarks = {};

  /// The chapters whose trees are on their way, by request id.
  final Map<int, (int, int)> _syntaxRequests = {};
  static int _nextSyntaxRequestId = 1;

  StreamSubscription<RustSignalPack<ChapterTranslation>>? _translationSub;

  /// Each OT chapter's English by verse, keyed by (0-based book, chapter),
  /// once asked for: the reader asks the first time a row of the chapter
  /// shows with the English on.
  final Map<(int, int), Map<int, List<TranslationSpanEntry>>> _translations =
      {};

  /// The chapters whose English is on its way, by request id.
  final Map<int, (int, int)> _translationRequests = {};
  static int _nextTranslationRequestId = 1;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    ApologeticsStore.instance.addListener(_apologeticsChanged);
    // The bar's chapter quiz, once the games are in (drafts in admin mode).
    GamesStore.instance.addListener(_apologeticsChanged);
    adminModeChanges.addListener(_apologeticsChanged);
    _sub = ChapterText.rustSignalStream.listen((pack) {
      final msg = pack.message;
      final fetchKey = (
        msg.book,
        msg.chapter,
        msg.syriac,
        msg.greek,
        msg.includeGlosses,
        msg.includeMorphology,
        msg.includeNames,
        msg.includeRoots,
      );
      // A reply after the timeout is still the chapter, so it is kept and, if
      // the chapter is still wanted, shown in place of the error.
      final late = _lateFetches.remove(fetchKey);
      if (!_pendingFetches.remove(fetchKey) && late == null) return;
      _fetchTimeouts.remove(fetchKey)?.cancel();
      final prefetch = _prefetches.remove(fetchKey) || late == true;
      if (_staleFetches.remove(fetchKey)) {
        if (!prefetch) _fetchChapter(msg.book - 1, msg.chapter, force: true);
        return;
      }
      _cacheChapter(fetchKey, msg.verses);
      if (prefetch) return;
      final bookIdx = msg.book - 1;
      // Asked for before a setting changed: the verses would lack what the
      // setting now shows, so ask again as the page now wants them.
      if (fetchKey != _chapterRequest(bookIdx, msg.chapter)) {
        _fetchChapter(bookIdx, msg.chapter, force: true);
        return;
      }
      if (late == false && mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
      }
      _acceptChapter(bookIdx, msg.chapter, msg.verses, fetchKey);
    });
    _syntaxSub = SyntaxTrees.rustSignalStream.listen((pack) {
      final chapter = _syntaxRequests.remove(pack.message.requestId);
      if (chapter == null || !mounted) return;
      setState(() {
        _syntaxMarks[chapter] = {
          for (final verse in pack.message.verses)
            if (SyntaxTreeNode.fromEntry(verse) case final tree?)
              verse.verse: VerseSyntaxMarks.of(tree),
        };
      });
    });
    _translationSub = ChapterTranslation.rustSignalStream.listen((pack) {
      final chapter = _translationRequests.remove(pack.message.requestId);
      if (chapter == null || !mounted) return;
      setState(() {
        _translations[chapter] = {
          for (final verse in pack.message.verses) verse.verse: verse.spans,
        };
      });
    });
    // Rust answers every request and change with all the plans, and sends
    // them again after a sync, so this is the one place they are taken in.
    _readingPlansSub = ReadingPlans.rustSignalStream.listen((pack) {
      if (!pack.message.ok) return;
      if (_legacyPlansSent) {
        _legacyPlansSent = false;
        unawaited(_clearLegacyReadingPlans());
      }
      if (!mounted) return;
      setState(() {
        // In place: an open plan sheet holds this list.
        _readingPlans
          ..clear()
          ..addAll(
            pack.message.plans
                .map(_ReadingPlan.fromEntry)
                .whereType<_ReadingPlan>(),
          );
      });
      _readingPlansVersion.value++;
    });
    _lexiconOverrideSub = LexiconEntryOverrideStatus.rustSignalStream.listen((
      pack,
    ) {
      if (mounted && pack.message.success) _refreshLoadedOtChapters();
    });
    widget.studyStore.addListener(_onStudyStoreChanged);
    widget.commentaryStore.addListener(_onCommentaryChanged);
    widget.passageChoice.addListener(_onCommentaryChanged);
    _loadPrefs();
  }

  void _onCommentaryChanged() {
    if (mounted) setState(() {});
  }

  void _onStudyStoreChanged() {
    if (!mounted) return;
    setState(() {});
    // Workspaces from Rust can turn root highlighting on or off.
    _refreshLoadedChaptersForStudyRoots();
  }

  /// A verse's syntax marks while the reader colours roles; null otherwise,
  /// and while its chapter's trees are on their way, which the first row to
  /// ask for them sends for.
  VerseSyntaxMarks? _syntaxMarksFor(int bookIndex, int chapter, int verse) {
    if (!_syntaxRoles || bookIndex >= 39) return null;
    final marks = _syntaxMarks[(bookIndex, chapter)];
    if (marks == null) {
      _requestSyntax(bookIndex, chapter);
      return null;
    }
    return marks[verse] ?? VerseSyntaxMarks.empty;
  }

  /// A verse's English while the reader shows it, and whether it is still on
  /// its way, which the first row to ask for its chapter sends for. Null and
  /// not pending for a verse without English. The New Testament's is
  /// Murdock's translation of the Peshitta, which names no words.
  ({List<TranslationSpanEntry>? spans, bool pending}) _translationFor(
    int bookIndex,
    int chapter,
    int verse,
  ) {
    if (_readerText == ReaderText.source) {
      return (spans: null, pending: false);
    }
    final verses = _translations[(bookIndex, chapter)];
    if (verses == null) {
      _requestTranslation(bookIndex, chapter);
      return (spans: null, pending: true);
    }
    return (spans: verses[verse], pending: false);
  }

  void _requestTranslation(int bookIndex, int chapter) {
    if (_translationRequests.containsValue((bookIndex, chapter))) return;
    final id = _nextTranslationRequestId++;
    _translationRequests[id] = (bookIndex, chapter);
    final request = GetChapterTranslation(
      requestId: id,
      book: bookIndex + 1,
      chapter: chapter,
      greek: _isGreek(bookIndex),
    );
    final send = widget.sendTranslationRequest;
    if (send != null) {
      send(request);
    } else {
      request.sendSignalToRust();
    }
  }

  /// The Hebrew word an English word renders, as a word tap would name it:
  /// its text, gloss and root, read from its verse's row. Null when that
  /// verse is not loaded, which a word of the verse beside it rarely is not.
  ({String word, String? gloss, String root})? _translatedWord(
    int bookIndex,
    TranslationWordEntry target,
  ) {
    final section = _sections
        .where((s) => s.bookIndex == bookIndex && s.chapter == target.chapter)
        .firstOrNull;
    final entry = section?.verses
        .where((v) => v.verse == target.verse)
        .firstOrNull;
    if (entry == null) return null;
    final words = entry.text.split(' ').where((w) => w.isNotEmpty).toList();
    final positions = verseGlossPositions(words);
    final index = positions.indexOf(target.position);
    if (index < 0) return null;
    final position = target.position;
    return (
      word: words[index],
      gloss: position < entry.glosses.length ? entry.glosses[position] : null,
      root: position < entry.roots.length ? entry.roots[position] : '',
    );
  }

  /// The source text's name: the Hebrew of the Old Testament, and the
  /// New's Aramaic (the Peshitta) or Greek.
  String get _sourceLabel => _isOldTestament
      ? 'Hebrew'
      : _ntGreek
      ? 'Greek'
      : 'Aramaic';

  /// How the text toggle names [text], the source text by its language.
  String _readerTextLabel(ReaderText text) =>
      text == ReaderText.source ? _sourceLabel : text.label;

  /// Switches the New Testament between the Peshitta and the Greek, as the
  /// setting does.
  void _toggleNtGreek() =>
      _applyReadingSettings(_readingSettings.copyWith(ntGreek: !_ntGreek));

  /// Sets the New Testament to the Greek or the Peshitta, as a verse list's
  /// own switch asks.
  void _setNtGreek(bool greek) {
    if (greek != _ntGreek) _toggleNtGreek();
  }

  void _cycleReaderText() => _setReaderText(_readerText.next);

  void _setReaderText(ReaderText text) {
    setState(() => _readerText = text);
    _savePrefs();
  }

  static const _bookTitleStyle = TextStyle(
    fontFamily: 'Cardo',
    fontFamilyFallback: ['Noto Serif Hebrew'],
    fontSize: 20,
    fontWeight: FontWeight.bold,
  );

  static const _chapterChipStyle = TextStyle(fontWeight: FontWeight.bold);

  /// The width the bar's title takes: the longer of the book's two names,
  /// then its chapter chip, with the bar's spacing either side.
  double _titleRoom(BuildContext context) {
    final theme = Theme.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    double measure(String text, TextStyle? style) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: theme.textTheme.titleLarge?.merge(style) ?? style,
        ),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    final names = math.max(
      measure(bookTitle(_bookIndex), _bookTitleStyle),
      measure(
        bookDisplayName(_bookIndex, useEnglish: _englishBookNames),
        theme.textTheme.labelSmall,
      ),
    );
    // The chip's label padding, border and outer padding about its number.
    final chip = measure('$_chapter', _chapterChipStyle) + 34;
    return NavigationToolbar.kMiddleSpacing * 2 + names + 8 + chip;
  }

  /// The reader's top-bar actions, as many as [width] leaves room for beside
  /// the title, which is as wide as the book's name. The [_pinnedBarActions]
  /// keep their buttons wherever they show; the rest give way in
  /// [_barPriority] order to one overflow menu.
  List<Widget> _barActions(double width) {
    final titleRoom = _titleRoom(context);
    final slots = ((width - titleRoom) / kMinInteractiveDimension).floor();
    // The New Testament's Aramaic or Greek has no place in the Old, nor the
    // interlinear and rapid reading in the English alone.
    final englishOnly = _readerText == ReaderText.english;
    final actions = [
      for (final action in _ReaderBarAction.values)
        if (!switch (action) {
          _ReaderBarAction.ntText => _isOldTestament,
          // Only the Hebrew Bible has accents to sing.
          _ReaderBarAction.sing => !_isOldTestament,
          // Only a Gospel chapter telling an event another Gospel tells.
          _ReaderBarAction.parallels => _chapterParallels.isEmpty,
          // Only a chapter with a quiz, or places to find.
          _ReaderBarAction.chapterGames => !_hasChapterGames,
          // Marking commentary means nothing until there is some.
          _ReaderBarAction.commentary => widget.commentaryStore.notes.isEmpty,
          // Columns only where there is room for them.
          _ReaderBarAction.columns => !_pagedFits(width),
          _ReaderBarAction.interlinear ||
          _ReaderBarAction.rapidReading => englishOnly,
          _ => false,
        })
          action,
    ];
    final pinned = _pinnedBarActions.where(actions.contains).toSet();
    final others = actions.where((action) => !pinned.contains(action)).toList();
    final Set<_ReaderBarAction> shown;
    if (slots >= actions.length) {
      shown = actions.toSet();
    } else {
      // A slot for each pinned action, and one for the menu.
      shown = {
        ...pinned,
        ..._barPriority
            .where(actions.contains)
            .take(math.max(0, slots - pinned.length - 1)),
      };
    }
    final overflow = others.where((action) => !shown.contains(action));
    return [
      for (final action in actions)
        if (shown.contains(action)) _barButton(action),
      if (overflow.isNotEmpty)
        PopupMenuButton<Object>(
          key: const ValueKey('reader-view-menu'),
          icon: const Icon(Icons.more_vert),
          tooltip: 'More',
          onSelected: (choice) => switch (choice) {
            ReaderText text => _setReaderText(text),
            _ReaderBarAction action => _runBarAction(action),
            _ => null,
          },
          itemBuilder: (context) => [
            for (final action in overflow) ..._barMenuItems(action),
          ],
        ),
    ];
  }

  /// Kept on the bar however narrow: the chapter context, first on the left,
  /// and rapid reading, the toggle a reader reaches for mid-passage.
  static const _pinnedBarActions = {
    _ReaderBarAction.chapterContext,
    _ReaderBarAction.rapidReading,
  };

  /// Which actions stay in the bar as it narrows, the first kept longest.
  static const _barPriority = [
    _ReaderBarAction.interlinear,
    _ReaderBarAction.text,
    _ReaderBarAction.ntText,
    _ReaderBarAction.back,
    _ReaderBarAction.forward,
    _ReaderBarAction.chapterGames,
    _ReaderBarAction.parallels,
    _ReaderBarAction.columns,
    _ReaderBarAction.sing,
  ];

  void _runBarAction(_ReaderBarAction action) => switch (action) {
    _ReaderBarAction.chapterContext => _showChapterContext(),
    _ReaderBarAction.parallels => _showChapterParallels(),
    _ReaderBarAction.chapterGames => _openChapterGames(),
    _ReaderBarAction.text => _cycleReaderText(),
    _ReaderBarAction.ntText => _toggleNtGreek(),
    _ReaderBarAction.interlinear => _toggleInterlinear(),
    _ReaderBarAction.commentary => widget.onCommentaryInTextChanged?.call(
      !widget.commentaryInText,
    ),
    _ReaderBarAction.rapidReading => _toggleRapidReading(),
    _ReaderBarAction.columns => _togglePagedColumns(),
    _ReaderBarAction.sing => _toggleSinging(),
    _ReaderBarAction.back => _canGoBack ? _goBack() : null,
    _ReaderBarAction.forward => _canGoForward ? _goForward() : null,
  };

  Widget _barButton(_ReaderBarAction action) => switch (action) {
    _ReaderBarAction.chapterContext => IconButton(
      key: const ValueKey('reader-chapter-context'),
      isSelected: widget.chapterContextDocked,
      icon: const Icon(Icons.explore_outlined),
      selectedIcon: const Icon(Icons.explore),
      onPressed: () => _runBarAction(action),
      tooltip: 'Cross references, places, people and archaeology',
    ),
    _ReaderBarAction.chapterGames => IconButton(
      key: const ValueKey('reader-chapter-games'),
      icon: Icon(_chapterGamesIcon),
      onPressed: () => _runBarAction(action),
      tooltip: 'Chapter games',
    ),
    _ReaderBarAction.parallels => IconButton(
      key: const ValueKey('reader-gospel-parallels'),
      icon: const Icon(Icons.view_column_outlined),
      onPressed: _showChapterParallels,
      tooltip: 'Parallel accounts',
    ),
    _ReaderBarAction.text => IconButton(
      key: const ValueKey('reader-text-toggle'),
      icon: Icon(switch (_readerText) {
        ReaderText.source => Icons.format_textdirection_r_to_l,
        ReaderText.english => Icons.format_textdirection_l_to_r,
        ReaderText.parallel => Icons.vertical_split_outlined,
      }),
      onPressed: _cycleReaderText,
      tooltip:
          '${_readerTextLabel(_readerText)} · '
          'switch to ${_readerTextLabel(_readerText.next)}',
    ),
    _ReaderBarAction.ntText => IconButton(
      key: const ValueKey('reader-nt-text-toggle'),
      // The letter of the text shown: alaph for the Peshitta, alpha for the
      // Greek.
      icon: SizedBox.square(
        dimension: 24,
        child: Center(
          child: Text(
            _ntGreek ? 'α' : (_ntSyriac ? 'ܐ' : 'א'),
            style: const TextStyle(
              fontFamily: 'Cardo',
              fontFamilyFallback: ['Noto Serif Hebrew'],
              fontSize: 20,
              height: 1.0,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      onPressed: _toggleNtGreek,
      tooltip: _ntGreek
          ? 'Greek · switch to Aramaic'
          : 'Aramaic · switch to Greek',
    ),
    _ReaderBarAction.interlinear => IconButton(
      key: const ValueKey('reader-interlinear-toggle'),
      isSelected: _interlinearShown,
      icon: const Icon(Icons.subtitles_off_outlined),
      selectedIcon: const Icon(Icons.subtitles),
      onPressed: _toggleInterlinear,
      tooltip: _interlinearShown ? 'Hide interlinear' : 'Show interlinear',
    ),
    _ReaderBarAction.commentary => IconButton(
      key: const ValueKey('reader-commentary-toggle'),
      isSelected: widget.commentaryInText,
      icon: const Icon(Icons.comments_disabled_outlined),
      selectedIcon: const Icon(Icons.comment),
      onPressed: () =>
          widget.onCommentaryInTextChanged?.call(!widget.commentaryInText),
      tooltip: widget.commentaryInText
          ? 'Hide commentary in the text'
          : 'Show commentary in the text',
    ),
    _ReaderBarAction.columns => IconButton(
      key: const ValueKey('reader-columns-toggle'),
      isSelected: _pagedColumns,
      icon: const Icon(Icons.view_agenda_outlined),
      selectedIcon: const Icon(Icons.auto_stories),
      onPressed: _togglePagedColumns,
      tooltip: _pagedColumns
          ? 'Paged columns · switch to scrolling'
          : 'Scrolling · switch to paged columns',
    ),
    _ReaderBarAction.rapidReading => IconButton(
      key: const ValueKey('reader-rapid-toggle'),
      isSelected: _rapidReading,
      icon: const Icon(Icons.touch_app_outlined),
      selectedIcon: const Icon(Icons.touch_app),
      onPressed: _toggleRapidReading,
      tooltip: _rapidReading ? 'Stop rapid reading' : 'Rapid reading',
    ),
    _ReaderBarAction.sing => IconButton(
      key: const ValueKey('reader-sing-toggle'),
      isSelected: _singingShown,
      icon: const Icon(Icons.music_note_outlined),
      selectedIcon: const Icon(Icons.music_note),
      onPressed: _toggleSinging,
      tooltip: _singingShown ? 'Close the singing player' : 'Sing',
    ),
    _ReaderBarAction.back => IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: _canGoBack ? _goBack : null,
      tooltip: 'Back',
    ),
    _ReaderBarAction.forward => IconButton(
      icon: const Icon(Icons.arrow_forward),
      onPressed: _canGoForward ? _goForward : null,
      tooltip: 'Forward',
    ),
  };

  List<PopupMenuEntry<Object>> _barMenuItems(_ReaderBarAction action) {
    PopupMenuItem<Object> item(IconData icon, String label, {bool? enabled}) =>
        PopupMenuItem(
          value: action,
          enabled: enabled ?? true,
          child: ListTile(leading: Icon(icon), title: Text(label)),
        );
    return switch (action) {
      _ReaderBarAction.chapterContext => [
        item(Icons.explore_outlined, 'Chapter context'),
      ],
      _ReaderBarAction.parallels => [
        item(Icons.view_column_outlined, 'Parallel accounts'),
      ],
      _ReaderBarAction.chapterGames => [
        item(_chapterGamesIcon, 'Chapter games'),
      ],
      _ReaderBarAction.text => [
        for (final text in ReaderText.values)
          CheckedPopupMenuItem(
            value: text,
            checked: text == _readerText,
            child: Text(_readerTextLabel(text)),
          ),
        const PopupMenuDivider(),
      ],
      _ReaderBarAction.ntText => [
        CheckedPopupMenuItem(
          value: action,
          checked: _ntGreek,
          child: const Text('Greek New Testament'),
        ),
      ],
      _ReaderBarAction.interlinear => [
        CheckedPopupMenuItem(
          value: action,
          checked: _interlinearShown,
          child: const Text('Interlinear'),
        ),
      ],
      _ReaderBarAction.commentary => [
        CheckedPopupMenuItem(
          value: action,
          checked: widget.commentaryInText,
          child: const Text('Commentary in the text'),
        ),
      ],
      _ReaderBarAction.columns => [
        CheckedPopupMenuItem(
          value: action,
          checked: _pagedColumns,
          child: const Text('Paged columns'),
        ),
      ],
      _ReaderBarAction.rapidReading => const [],
      _ReaderBarAction.sing => [
        CheckedPopupMenuItem(
          value: action,
          checked: _singingShown,
          child: const Text('Sing'),
        ),
      ],
      _ReaderBarAction.back => [
        item(Icons.arrow_back, 'Back', enabled: _canGoBack),
      ],
      _ReaderBarAction.forward => [
        item(Icons.arrow_forward, 'Forward', enabled: _canGoForward),
      ],
    };
  }

  /// The singing player, made when first asked for, and whether its panel
  /// shows; the verse it was last seen singing.
  ChantPlayer? _chant;
  bool _singingShown = false;
  (int, int, int)? _sungVerse;

  void _toggleSinging() => _singingShown
      ? _closeSinging()
      : _sing(_bookIndex, _chapter, first: _visibleVerse);

  /// Sings verses [first] to [last], or on to the end of the chapter.
  void _sing(int bookIndex, int chapter, {required int first, int? last}) {
    final player = _chant ??= (widget.makeChantPlayer?.call() ?? ChantPlayer())
      ..addListener(_singingChanged);
    setState(() => _singingShown = true);
    unawaited(player.open(bookIndex + 1, chapter, first: first, last: last));
  }

  bool _sheetShown = false;

  /// Opens the sheet music of what is being sung over the reader, which comes
  /// to the verse reached when it closes.
  Future<void> _openSheetMusic(String bookName) async {
    _sheetShown = true;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChantSheetPage(player: _chant!, bookName: bookName),
      ),
    );
    _sheetShown = false;
    if (!mounted) return;
    _sungVerse = null;
    _singingChanged();
  }

  void _closeSinging() {
    _chant?.close();
    setState(() => _singingShown = false);
  }

  /// Whether all of a verse's row shows: in paged columns, running on into
  /// the next column too, unless the last.
  bool _verseInView(BuildContext? row) {
    final box = row?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    final area = _pagedLayout
        ? row!.findAncestorRenderObjectOfType<RenderPagedColumns>()
        : _scrollViewKey.currentContext?.findRenderObject();
    if (area is! RenderBox) return false;
    final at = box.localToGlobal(Offset.zero, ancestor: area) & box.size;
    final shown = Offset.zero & area.size;
    if (at.top < -1 ||
        at.top >= shown.bottom ||
        at.right < 1 ||
        at.left > shown.right - 1) {
      return false;
    }
    if (at.bottom <= shown.bottom + 1) return true;
    if (area is! RenderPagedColumns) return false;
    return _pagedRtl
        ? at.left >= area.columnWidth
        : at.right <= shown.right - area.columnWidth;
  }

  /// Marks the verse now being sung, and brings it into view.
  void _singingChanged() {
    final player = _chant!;
    final verse = player.score.isEmpty ? null : player.current;
    final now = verse == null
        ? null
        : (player.book - 1, player.chapter, verse.verse);
    if (now == _sungVerse || !mounted) return;
    setState(() => _sungVerse = now);
    if (now == null || !player.settings.follow || _sheetShown) return;
    final (book, chapter, number) = now;
    for (final section in _sections) {
      if (section.bookIndex != book || section.chapter != chapter) continue;
      final index = section.verses.indexWhere((v) => v.verse == number);
      if (index < 0) return;
      if (_verseInView(section.verseKeys[number]?.currentContext)) return;
      _targetVerseKey = section.verseKeys[number];
      _attemptScrollToVerse(section, index, retriesLeft: 3);
      return;
    }
  }

  void _requestSyntax(int bookIndex, int chapter) {
    if (_syntaxRequests.containsValue((bookIndex, chapter))) return;
    final id = _nextSyntaxRequestId++;
    _syntaxRequests[id] = (bookIndex, chapter);
    final request = GetSyntaxTrees(
      requestId: id,
      book: bookIndex + 1,
      chapter: chapter,
      firstVerse: 0,
      lastVerse: 0,
    );
    final send = widget.sendSyntaxTreesRequest;
    if (send != null) {
      send(request);
    } else {
      request.sendSignalToRust();
    }
  }

  void _acceptChapter(
    int bookIdx,
    int chapter,
    List<VerseEntry> verses,
    _ChapterRequest request,
  ) {
    // A successful in-app lexicon edit re-requests the loaded OT chapters so
    // their interlinear glosses update behind the word-info sheet. Preserve
    // the existing section/key to avoid disturbing the scroll position.
    final loadedIndex = _sections.indexWhere(
      (s) => s.bookIndex == bookIdx && s.chapter == chapter,
    );
    if (loadedIndex >= 0) {
      setState(() {
        final loaded = _sections[loadedIndex];
        loaded.verses = verses;
        loaded.request = request;
        for (final verse in verses) {
          loaded.verseKeys.putIfAbsent(verse.verse, GlobalKey.new);
        }
      });
      return;
    }

    final section = _Section(
      bookIndex: bookIdx,
      chapter: chapter,
      verses: verses,
      request: request,
    );

    if (_sections.isEmpty) {
      // A reply for a chapter the reader has since left is not the one wanted.
      if (bookIdx != _bookIndex || chapter != _chapter) return;
      int? targetVerse;
      if (_pendingVerse != null &&
          bookIdx == _bookIndex &&
          chapter == _chapter) {
        targetVerse = _pendingVerse;
        if (!_pendingVerseUnselected) {
          _selectedBook = bookIdx;
          _selectedChapter = chapter;
          _selectedVerse = targetVerse;
        }
        _pendingVerseUnselected = false;
        _targetVerseKey = section.verseKeys[targetVerse];
        _pendingVerse = null;
      }
      setState(() {
        _sections.add(section);
        _centerIndex = 0;
        _paged.jumpTo((id: _pagedId(section, 0), offset: 0));
        _initialLoading = false;
        _loadingPrev = false;
        _loadingNext = false;
      });
      _prefetchAdjacentChapters(bookIdx, chapter);
      if (targetVerse != null) _scheduleScrollToVerse(section, targetVerse);
      _scheduleEdgeCheck();
      return;
    }

    final first = _sections.first;
    final last = _sections.last;
    final prev = _previousChapterBefore(first.bookIndex, first.chapter);
    final next = _nextChapterAfter(last.bookIndex, last.chapter);
    // The paged columns build only what they show: a chapter joining either
    // end has them laid out again, not the page built again.
    void join(VoidCallback change) {
      if (_pagedLayout) {
        change();
        _paged.refresh();
      } else {
        setState(change);
      }
    }

    if (prev != null && bookIdx == prev.$1 && chapter == prev.$2) {
      join(() {
        _sections.insert(0, section);
        _centerIndex++;
        _loadingPrev = false;
        _trimTail();
      });
    } else if (next != null && bookIdx == next.$1 && chapter == next.$2) {
      join(() {
        _sections.add(section);
        _loadingNext = false;
        _trimHead();
      });
    } else {
      // Stale response — e.g. delivered after the window moved elsewhere.
      setState(() {
        _loadingPrev = false;
        _loadingNext = false;
      });
      return;
    }
    _prefetchAdjacentChapters(bookIdx, chapter);
    _scheduleEdgeCheck();
  }

  // A fresh window starts with pixels == minScrollExtent, where clamping
  // physics swallow upward drags without emitting scroll events, so relying
  // on _onScroll alone would leave the reader unable to scroll up. Re-run the
  // edge triggers once the new window has been laid out; this settles after
  // at most one chapter per side because each accept pushes the extents past
  // the trigger distance.
  ///
  /// One check at a time: each accepted chapter asks for one, and a check can
  /// accept a chapter at either end at once from the cache.
  void _scheduleEdgeCheck() {
    if (_edgeCheckScheduled) return;
    _edgeCheckScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _edgeCheckScheduled = false;
      if (mounted) _onScroll();
    });
  }

  bool _edgeCheckScheduled = false;

  bool _isSyriac(int bookIndex) => bookIndex >= 39 && _ntSyriac && !_ntGreek;

  /// Whether a book is read in Greek: the New Testament, set to the TR.
  bool _isGreek(int bookIndex) => bookIndex >= 39 && _ntGreek;

  int? _currentSectionIndex() {
    final idx = _sections.indexWhere(
      (s) => s.bookIndex == _bookIndex && s.chapter == _chapter,
    );
    return idx >= 0 ? idx : null;
  }

  // Trimming is only ever allowed at the far ends, on the side the reader is
  // moving away from, and never at or past the center section. Both rules
  // together guarantee that dropping a section changes only the scroll
  // extents, never the position of laid-out content. Sections between the
  // center and the viewport are intentionally kept: they are cheap (lazy
  // slivers plus verse data) and removing them would require the scroll
  // corrections this design exists to avoid.
  //
  // A section is dropped only when what stays on its side still reaches well
  // past the edge trigger. Short chapters on a tall screen, or many paged
  // columns, can hold more than [_chapterWindow] chapters within the
  // trigger: dropping one there brought the edge back within reach, so it
  // loaded again, which trimmed the other end, and so on for ever.
  //
  // The paged view trims its own way ([_onPagedLayout]).
  void _trimHead() {
    if (_pagedLayout) return;
    var currentIdx = _currentSectionIndex();
    if (currentIdx == null) return;
    var room = _edgeRoom(head: true);
    while (_sections.length > _chapterWindow &&
        _centerIndex > 0 &&
        currentIdx! >= 3) {
      final extent = _sectionExtent(_sections.first);
      if (room == null || extent == null || !_leavesRoom(room - extent)) {
        return;
      }
      room -= extent;
      _sections.removeAt(0);
      _centerIndex--;
      currentIdx--;
    }
  }

  void _trimTail() {
    if (_pagedLayout) return;
    final currentIdx = _currentSectionIndex();
    if (currentIdx == null) return;
    var room = _edgeRoom(head: false);
    while (_sections.length > _chapterWindow &&
        _sections.length - 1 > _centerIndex &&
        _sections.length - 1 - currentIdx >= 3) {
      final extent = _sectionExtent(_sections.last);
      if (room == null || extent == null || !_leavesRoom(room - extent)) {
        return;
      }
      room -= extent;
      _sections.removeLast();
    }
  }

  /// How far the reader is from the loaded edge before or after it, as last
  /// laid out.
  double? _edgeRoom({required bool head}) {
    if (!_scrollController.hasClients) return null;
    final position = _scrollController.position;
    if (!position.hasContentDimensions) return null;
    return head
        ? position.pixels - position.minScrollExtent
        : position.maxScrollExtent - position.pixels;
  }

  /// Whether [room] left on one side keeps its edge clear of the trigger
  /// that loads another chapter, with a margin so the two cannot chase.
  bool _leavesRoom(double room) =>
      room > _edgeTriggerDistance(_scrollController.position) * 1.5;

  /// How close to a loaded edge the reader comes before the next chapter
  /// there is loaded.
  static double _edgeTriggerDistance(ScrollPosition position) =>
      math.max(800.0, position.viewportDimension * 2);

  /// How far [section] reaches along the scrolling view as last laid out:
  /// its heading, verses and closing slivers. Null when it has not been laid
  /// out.
  double? _sectionExtent(_Section section) {
    RenderSliver? sliver = section.key.currentContext
        ?.findAncestorRenderObjectOfType<RenderSliver>();
    if (sliver == null || sliver.geometry == null) return null;
    var extent = 0.0;
    for (var i = 0; i < 3 && sliver != null; i++) {
      extent += sliver.geometry?.scrollExtent ?? 0;
      final data = sliver.parentData;
      sliver = data is ContainerParentDataMixin<RenderSliver>
          ? data.nextSibling
          : null;
    }
    return extent;
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final reading = readReadingSettings(prefs);
    setState(() {
      _bookIndex = (prefs.readInt(_sessionKey(_kBook)) ?? 0).clamp(
        0,
        kBooks.length - 1,
      );
      _chapter = (prefs.readInt(_sessionKey(_kChapter)) ?? 1).clamp(
        1,
        kBooks[_bookIndex].chapters,
      );
      _visibleVerse = (prefs.readInt(_sessionKey(_kVerse)) ?? 1).clamp(1, 999);
      _adoptReadingSettings(reading);
      _crossReferenceMinScore = prefs.readDouble(_kCrossReferenceMinScore) ?? 0;
      _studyWorkspaceVisible = prefs.readBool(_kStudyWorkspaceVisible) ?? false;
      _pagedColumns = prefs.readBool(_kPagedColumns) ?? false;
      final savedPlans = prefs.readStringList(_kReadingPlans);
      if (savedPlans != null) {
        _readingPlans = savedPlans
            .map(_ReadingPlan.fromStorageString)
            .whereType<_ReadingPlan>()
            .toList();
      } else {
        final planBook = prefs.readInt(_kReadingPlanBook);
        if (planBook != null && planBook >= 0 && planBook < kBooks.length) {
          _readingPlans = [
            _ReadingPlan(
              bookIndex: planBook,
              completed: {
                for (final chapter
                    in (prefs.readStringList(_kReadingPlanCompleted) ?? [])
                        .map(int.tryParse)
                        .whereType<int>()
                        .where(
                          (chapter) =>
                              chapter >= 1 &&
                              chapter <= kBooks[planBook].chapters,
                        ))
                  chapter: null,
              },
            ),
          ];
        }
      }
    });
    // Plans now live in the progress database, which syncs. Plans an older
    // version kept in preferences are shown at once and handed over; Rust
    // adds only what it lacks, and answers with every plan either way.
    if (prefs.containsKey(_kReadingPlans) ||
        prefs.containsKey(_kReadingPlanBook)) {
      _legacyPlansSent = true;
      _sendReadingPlanSignal(
        ImportReadingPlans(
          plans: [for (final plan in _readingPlans) plan.toEntry()],
        ),
      );
      _syncReadingPlans();
    } else {
      _sendReadingPlanSignal(const GetReadingPlans());
    }
    final rawHistory = prefs.readStringList(_sessionKey(_kHistory)) ?? [];
    final savedIndex = prefs.readInt(_sessionKey(_kHistoryIndex)) ?? -1;
    if (rawHistory.isNotEmpty &&
        savedIndex >= 0 &&
        savedIndex < rawHistory.length) {
      _history.clear();
      for (final s in rawHistory) {
        final ref = _PassageRef.fromStorageString(s);
        if (ref != null) _history.add(ref);
      }
      if (_history.isNotEmpty) {
        _historyIndex = savedIndex.clamp(0, _history.length - 1);
        final current = _history[_historyIndex];
        _bookIndex = current.bookIndex;
        _chapter = current.chapter;
        if (current.verse != null) {
          setState(() => _pendingVerse = current.verse);
        }
        _startAt(_bookIndex, _chapter);
        widget.onPassageChanged();
        return;
      }
    }
    _history.clear();
    _pendingVerse = _visibleVerse;
    _history.add(
      _PassageRef(
        bookIndex: _bookIndex,
        chapter: _chapter,
        verse: _visibleVerse,
      ),
    );
    _historyIndex = 0;
    _startAt(_bookIndex, _chapter);
    widget.onPassageChanged();
  }

  Future<void> _saveHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.setStringList(
        _sessionKey(_kHistory),
        _history.map((r) => r.toStorageString()).toList(),
      ),
      prefs.setInt(_sessionKey(_kHistoryIndex), _historyIndex),
    ]);
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.setInt(_sessionKey(_kBook), _bookIndex),
      prefs.setInt(_sessionKey(_kChapter), _chapter),
      prefs.setInt(_sessionKey(_kVerse), _visibleVerse),
      writeReadingSettings(prefs, _readingSettings),
      prefs.setDouble(_kCrossReferenceMinScore, _crossReferenceMinScore),
      prefs.setBool(_kStudyWorkspaceVisible, _studyWorkspaceVisible),
      prefs.setBool(_kPagedColumns, _pagedColumns),
    ]);
  }

  /// Drop the plans an older version kept in preferences, once Rust holds
  /// them.
  Future<void> _clearLegacyReadingPlans() async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.remove(_kReadingPlans),
      prefs.remove(_kReadingPlanBook),
      prefs.remove(_kReadingPlanCompleted),
    ]);
  }

  void _sendReadingPlanSignal(Object signal) {
    final send = widget.sendReadingPlanSignal;
    if (send != null) {
      send(signal);
      return;
    }
    switch (signal) {
      case GetReadingPlans s:
        s.sendSignalToRust();
      case AddReadingPlan s:
        s.sendSignalToRust();
      case RemoveReadingPlan s:
        s.sendSignalToRust();
      case CompleteReadingChapter s:
        s.sendSignalToRust();
      case SetReadingPlanNext s:
        s.sendSignalToRust();
      case ImportReadingPlans s:
        s.sendSignalToRust();
    }
  }

  /// Store a change to the plans and send it on to the other devices. The
  /// change is shown at once; Rust's answer then confirms it.
  void _saveReadingPlanChange(Object signal) {
    _sendReadingPlanSignal(signal);
    _syncReadingPlans();
  }

  /// Send plan changes to the other devices; not where a test stands in for
  /// Rust, which has no progress database to sync.
  void _syncReadingPlans() {
    if (widget.sendReadingPlanSignal == null) scheduleProgressSync();
  }

  void _applyReadingSettings(AppReadingSettings settings) {
    final reloadChapter =
        ((settings.ntSyriac != _ntSyriac || settings.ntGreek != _ntGreek) &&
            _bookIndex >= 39) ||
        settings.glossInterlinear != _glossInterlinear ||
        settings.morphologyInterlinear != _morphologyInterlinear ||
        settings.highlightProperNames != _highlightProperNames;
    setState(() {
      // The New Testament's English is Murdock's beside the Peshitta and
      // the ULT's beside the Greek.
      if (settings.ntGreek != _ntGreek) {
        _translations.removeWhere((chapter, _) => chapter.$1 >= 39);
        _translationRequests.removeWhere((_, chapter) => chapter.$1 >= 39);
      }
      if (settings.rapidReading != _rapidReading ||
          settings.rapidReveal != _rapidReveal) {
        _revealed.clear();
      }
      _adoptReadingSettings(settings);
    });
    if (reloadChapter) {
      _pendingVerse = _visibleVerse;
      _startAt(_bookIndex, _chapter);
    } else {
      _savePrefs();
    }
    // The page names this reader's book in its tab, and docks its panels.
    widget.onPassageChanged();
  }

  void _adoptReadingSettings(AppReadingSettings settings) {
    _ntSyriac = settings.ntSyriac;
    _ntGreek = settings.ntGreek;
    greekBookNames = settings.ntGreek;
    _englishBookNames = settings.englishBookNames;
    _hebrewNumerals = settings.hebrewNumerals;
    _showCantillation = settings.showCantillation;
    _glossInterlinear = settings.glossInterlinear;
    _morphologyInterlinear = settings.morphologyInterlinear;
    _highlightProperNames = settings.highlightProperNames;
    _syntaxRoles = settings.syntaxRoles;
    _markIdioms = settings.markIdioms;
    _syntaxView = settings.syntaxView;
    _readerText = settings.readerText;
    _rapidReading = settings.rapidReading;
    _showInterlinear = settings.showInterlinear;
    _rapidReveal = settings.rapidReveal;
    _ketivDisplay = settings.ketivDisplay;
    _fontSize = settings.fontSize;
    _fontFamily = settings.fontFamily;
    _readerLayoutMode = settings.readerLayoutMode;
    _columnWidth = settings.columnWidth;
    _sideBySideColumns = settings.sideBySideColumns;
  }

  AppReadingSettings get _readingSettings => AppReadingSettings(
    ntSyriac: _ntSyriac,
    ntGreek: _ntGreek,
    englishBookNames: _englishBookNames,
    hebrewNumerals: _hebrewNumerals,
    showCantillation: _showCantillation,
    glossInterlinear: _glossInterlinear,
    morphologyInterlinear: _morphologyInterlinear,
    highlightProperNames: _highlightProperNames,
    rapidReveal: _rapidReveal,
    ketivDisplay: _ketivDisplay,
    fontSize: _fontSize,
    fontFamily: _fontFamily,
    readerLayoutMode: _readerLayoutMode,
    syntaxRoles: _syntaxRoles,
    markIdioms: _markIdioms,
    syntaxView: _syntaxView,
    readerText: _readerText,
    rapidReading: _rapidReading,
    showInterlinear: _showInterlinear,
    columnWidth: _columnWidth,
    sideBySideColumns: _sideBySideColumns,
  );

  /// Whether the interlinear shows beneath every word: on, and not hidden
  /// behind rapid reading's taps.
  bool get _interlinearShown => _showInterlinear && !_rapidReading;

  /// Shows or hides the interlinear. Showing it leaves rapid reading, whose
  /// whole point is that the interlinear stays hidden until asked for.
  void _toggleInterlinear() {
    final show = !_interlinearShown;
    setState(() {
      _showInterlinear = show;
      if (show && _rapidReading) {
        _rapidReading = false;
        _revealed.clear();
      }
    });
    _ensureInterlinearLayer(show);
  }

  /// Starts or ends rapid reading: the Hebrew alone, a tap revealing the
  /// interlinear where it is needed. Ending it returns to the interlinear as
  /// it was before.
  /// Switches between the scrolling text and the paged columns, the verse
  /// being read kept in view.
  void _togglePagedColumns() {
    setState(() => _pagedColumns = !_pagedColumns);
    _savePrefs();
  }

  void _toggleRapidReading() {
    final rapid = !_rapidReading;
    setState(() {
      _rapidReading = rapid;
      _revealed.clear();
    });
    _ensureInterlinearLayer(rapid || _showInterlinear);
  }

  /// An interlinear with no layers enabled would look just like the bare
  /// text, so asking for one turns the glosses on.
  void _ensureInterlinearLayer(bool wanted) {
    if (wanted && !_glossInterlinear && !_morphologyInterlinear) {
      _applyReadingSettings(_readingSettings.copyWith(glossInterlinear: true));
    } else {
      _savePrefs();
    }
  }

  /// Shows or hides the interlinear a rapid-reading tap on the word at
  /// [position] asks for: the word's own, or its verse's.
  void _toggleReveal(int bookIndex, int chapter, int verse, int position) {
    final key = (bookIndex, chapter, verse);
    setState(() {
      switch (_rapidReveal) {
        case RapidReveal.verse:
          if (_revealed.containsKey(key)) {
            _revealed.remove(key);
          } else {
            _revealed[key] = null;
          }
        case RapidReveal.word:
          if (!_revealed.containsKey(key)) {
            _revealed[key] = {position};
            break;
          }
          final positions = _revealed[key];
          if (positions == null) {
            // Revealed whole before the setting changed: hide it all.
            _revealed.remove(key);
          } else if (!positions.remove(position)) {
            positions.add(position);
          } else if (positions.isEmpty) {
            _revealed.remove(key);
          }
      }
    });
  }

  Set<int>? _interlinearPositions(int bookIndex, int chapter, int verse) =>
      _rapidReading
      ? (_revealed.containsKey((bookIndex, chapter, verse))
            ? _revealed[(bookIndex, chapter, verse)]
            : const <int>{})
      : _showInterlinear
      ? null
      : const <int>{};

  Future<void> _showAppSettings() async {
    await showAppSettings(
      context,
      readingSettings: _readingSettings,
      onReadingSettingsChanged: _applyReadingSettings,
    );
  }

  /// Generic issue entry, not tied to a specific word or card — reachable from
  /// the reader menu so an idea can be logged from anywhere in the app.
  void _reportGeneralIssue() => showIssueReportDialog(
    context,
    source: 'general',
    contextData: {
      'reader': {
        'bookIndex': _bookIndex,
        'book': kBooks[_bookIndex].transliteration,
        'chapter': _chapter,
      },
    },
  );

  StudyWorkspace? get _activeStudyWorkspace {
    for (final workspace in _studyWorkspaces) {
      if (workspace.id == _activeStudyWorkspaceId) return workspace;
    }
    return null;
  }

  StudyPassage get _currentStudyPassage {
    if (_selectedBook != null &&
        _selectedChapter != null &&
        _selectedVerse != null) {
      return StudyPassage(
        bookIndex: _selectedBook!,
        chapter: _selectedChapter!,
        verse: _selectedVerse!,
      );
    }
    return StudyPassage(
      bookIndex: _bookIndex,
      chapter: _chapter,
      verse: _visibleVerse,
    );
  }

  // Study edits go through the store every reader shares, which keeps and
  // sends them. The tiled panels and study pages are built by the outer
  // workspace, outside this session's setState scope, so refresh them too.
  void _replaceStudyWorkspace(StudyWorkspace updated) {
    widget.onWorkspaceTilesChanged();
    widget.studyStore.replace(updated);
  }

  Future<String?> _askForText({
    required String title,
    required String initialValue,
    required String label,
    int maxLines = 1,
    String confirmLabel = 'Save',
  }) async {
    var value = initialValue;
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextFormField(
          initialValue: initialValue,
          autofocus: true,
          maxLines: maxLines,
          minLines: maxLines > 1 ? 3 : 1,
          decoration: InputDecoration(labelText: label),
          onChanged: (text) => value = text,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final trimmed = value.trim();
              if (trimmed.isNotEmpty || maxLines > 1) {
                Navigator.pop(dialogContext, trimmed);
              }
            },
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
  }

  /// Asks whether to start a study afresh or to read one that comes with
  /// the app: null for neither, else the standard study chosen, or false
  /// for a new one.
  Future<Object?> _askForStudyKind() => showDialog<Object>(
    context: context,
    builder: (dialogContext) => SimpleDialog(
      title: const Text('Studies'),
      children: [
        SimpleDialogOption(
          key: const ValueKey('study-kind-new'),
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const ListTile(
            leading: Icon(Icons.note_add_outlined),
            title: Text('New study'),
            subtitle: Text('Of your own, empty to begin with.'),
          ),
        ),
        SimpleDialogOption(
          key: const ValueKey('study-kind-import'),
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const ListTile(
            leading: Icon(Icons.file_open_outlined),
            title: Text('Import a talk'),
            subtitle: Text('The whole outline, from a talk’s Markdown file.'),
          ),
        ),
        for (final standard in standardStudies)
          SimpleDialogOption(
            key: ValueKey('study-kind-${standard.id}'),
            onPressed: () => Navigator.pop(dialogContext, standard),
            child: ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: Text(standard.name),
              subtitle: Text(
                '${standard.description} Comes with the app; opens to '
                'read, and may be copied to change.',
              ),
            ),
          ),
      ],
    ),
  );

  /// Makes a study and opens it; with [offerStandard], one that comes with
  /// the app may be opened to read instead, and nothing is made.
  Future<StudyWorkspace?> _createStudyWorkspace({
    bool offerStandard = false,
  }) async {
    if (offerStandard) {
      final kind = await _askForStudyKind();
      if (kind == null || !mounted) return null;
      if (kind == true) {
        final imported = await importTalkFile(
          context,
          store: widget.studyStore,
        );
        if (imported != null) widget.onWorkspaceTilesChanged();
        return imported;
      }
      if (kind case final StandardStudy standard) {
        _viewStandardStudy(standard);
        return null;
      }
    }
    final passage = _currentStudyPassage;
    final defaultName =
        '${bookDisplayName(passage.bookIndex, useEnglish: _englishBookNames)} '
        '${passage.chapter}:${passage.verse} study';
    final name = await _askForText(
      title: 'New study workspace',
      initialValue: defaultName,
      label: 'Workspace name',
      confirmLabel: 'Create',
    );
    if (name == null || !mounted) return null;
    final workspace = StudyWorkspace(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
    );
    widget.onWorkspaceTilesChanged();
    await widget.studyStore.add(workspace);
    return workspace;
  }

  /// Shows [standard], a study that comes with the app, to be read as it
  /// is in place of the active study.
  void _viewStandardStudy(StandardStudy standard) =>
      widget.studyStore.view(viewOfStandardStudy(standard));

  /// Makes the standard study being read a study of the reader's own, and
  /// opens that.
  Future<void> _copyViewedStudy() async {
    final viewed = widget.studyStore.viewed;
    final standard = viewed == null ? null : standardStudyViewed(viewed);
    if (standard == null) return;
    widget.onWorkspaceTilesChanged();
    await widget.studyStore.add(
      standard.build(DateTime.now().microsecondsSinceEpoch.toString()),
    );
  }

  void _selectStudyWorkspace(String id) {
    widget.onWorkspaceTilesChanged();
    widget.studyStore.select(id);
  }

  Future<StudyWorkspace?> _ensureStudyWorkspace() async =>
      _activeStudyWorkspace ?? await _createStudyWorkspace();

  Future<void> _renameStudyWorkspace() async {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    final name = await _askForText(
      title: 'Rename workspace',
      initialValue: workspace.name,
      label: 'Workspace name',
    );
    if (name != null && mounted) {
      _replaceStudyWorkspace(workspace.copyWith(name: name));
    }
  }

  Future<void> _deleteStudyWorkspace() async {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete ${workspace.name}?'),
        content: const Text(
          'Its passage links, highlights and notes will be removed from '
          'this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    widget.onWorkspaceTilesChanged();
    widget.studyStore.remove(workspace.id);
  }

  Future<void> _createStudyGroup(String? parentId) async {
    final workspace = await _ensureStudyWorkspace();
    if (workspace == null || !mounted) return;
    final name = await _askForText(
      title: parentId == null ? 'New study group' : 'New subgroup',
      initialValue: '',
      label: 'Group name',
      confirmLabel: 'Create',
    );
    if (name == null || !mounted) return;
    _replaceStudyWorkspace(
      workspace.putGroup(
        StudyGroup(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          name: name,
          parentId: parentId,
        ),
      ),
    );
  }

  Future<void> _editStudyGroup(StudyGroup group) async {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    final name = await _askForText(
      title: 'Edit study group',
      initialValue: group.name,
      label: 'Group name',
      confirmLabel: 'Save',
    );
    if (name != null && mounted) {
      _replaceStudyWorkspace(workspace.putGroup(group.copyWith(name: name)));
    }
  }

  Future<void> _deleteStudyGroup(StudyGroup group) async {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete ${group.name}?'),
        content: const Text(
          'Its study items and subgroups will be kept and moved up one level.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      _replaceStudyWorkspace(workspace.removeGroup(group));
    }
  }

  Future<List<VerseEntry>> _loadStudyChapter(int book, int chapter) async {
    for (final section in _sections) {
      if (section.bookIndex == book && section.chapter == chapter) {
        return section.verses;
      }
    }
    final request = GetChapter(
      book: book + 1,
      chapter: chapter,
      syriac: _isSyriac(book),
      greek: _isGreek(book),
      includeGlosses: false,
      includeMorphology: false,
      includeNames: false,
      includeRoots: false,
    );
    final result = Completer<List<VerseEntry>>();
    final subscription = ChapterText.rustSignalStream.listen((pack) {
      final msg = pack.message;
      if (msg.book == request.book &&
          msg.chapter == chapter &&
          msg.syriac == request.syriac &&
          msg.greek == request.greek &&
          !result.isCompleted) {
        result.complete(msg.verses);
      }
    });
    try {
      final send = widget.sendChapterRequest;
      if (send != null) {
        send(request);
      } else {
        request.sendSignalToRust();
      }
      return await result.future.timeout(const Duration(seconds: 10));
    } finally {
      await subscription.cancel();
    }
  }

  /// A study passage and its note; the passage is chosen in the reader.
  Future<StudyPassage?> _askForStudyPassage(
    StudyWorkspace workspace,
    StudyPassage passage, {
    required bool creating,
  }) async {
    final draft = await _passageNoteDialog(
      title: creating ? 'Bookmark passage' : 'Edit passage',
      confirmLabel: creating ? 'Bookmark' : 'Save',
      passages: [passage],
      text: passage.note,
      noteLabel: 'Passage note',
      // A quotation may be of a verse bookmarked or quoted elsewhere too.
      validate: (passages) =>
          !passage.isQuoted &&
              (_studyWorkspaces
                          .where((w) => w.id == workspace.id)
                          .firstOrNull ??
                      workspace)
                  .passages
                  .any(
                    (p) =>
                        p.locationKey == passages.single.locationKey &&
                        (creating || p.locationKey != passage.locationKey),
                  )
          ? 'This reference is already bookmarked in this study.'
          : null,
    );
    if (draft == null) return null;
    return passage
        .withReference(draft.passages.single)
        .copyWith(note: draft.text);
  }

  Future<void> _bookmarkCurrentStudyPassage(String? groupId) async {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    final passage = await _askForStudyPassage(
      workspace,
      _currentStudyPassage.copyWith(groupId: () => groupId),
      creating: true,
    );
    if (passage == null || !mounted) return;
    final current = _studyWorkspaces
        .where((w) => w.id == workspace.id)
        .firstOrNull;
    if (current != null) _replaceStudyWorkspace(current.putPassage(passage));
  }

  Future<void> _editStudyPassage(StudyPassage passage) async {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    final edited = await _askForStudyPassage(
      workspace,
      passage,
      creating: false,
    );
    if (edited == null || !mounted) return;
    final current = _studyWorkspaces
        .where((w) => w.id == workspace.id)
        .firstOrNull;
    if (current != null) {
      _replaceStudyWorkspace(current.replacePassage(passage, edited));
    }
  }

  Future<void> _editStudyQuotation(StudyPassage passage) async {
    final text = await showMarkdownNoteDialog(
      context,
      words: _activeStudyWorkspace?.words,
      title: 'Edit quotation',
      initialValue: passage.quotedText,
      label: 'Quotation',
    );
    if (text != null && mounted) {
      _updateStudyPassage(passage.withQuotedText(text));
    }
  }

  void _updateStudyPassage(StudyPassage passage) {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    _replaceStudyWorkspace(workspace.putPassage(passage));
  }

  void _removeStudyPassage(StudyPassage passage) {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    _replaceStudyWorkspace(workspace.removePassage(passage));
  }

  void _toggleStudyHighlights(bool enabled) {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    _replaceStudyWorkspace(workspace.copyWith(highlightsEnabled: enabled));
    if (enabled) _refreshLoadedChaptersForStudyRoots();
  }

  Future<bool> _toggleStudyWordBookmark(StudyWord bookmark) async {
    if (bookmark.kind == StudyWordKind.root && bookmark.root.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This word has no resolved root.')),
        );
      }
      return false;
    }
    final workspace = await _ensureStudyWorkspace();
    if (workspace == null || !mounted) return false;
    final existing = workspace.wordForBookmark(bookmark);
    if (existing == null) {
      _replaceStudyWorkspace(workspace.putWord(bookmark));
      _refreshLoadedChaptersForStudyRoots();
      return true;
    }
    _replaceStudyWorkspace(workspace.removeWord(existing));
    return false;
  }

  Future<void> _editStudyWord(StudyWord word) async {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    final note = await showMarkdownNoteDialog(
      context,
      words: _activeStudyWorkspace?.words,
      title: word.title,
      initialValue: word.note,
      label: 'Word note',
    );
    if (note == null || !mounted) return;
    _replaceStudyWorkspace(workspace.putWord(word.copyWith(note: note)));
  }

  void _updateStudyWord(StudyWord word) {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    _replaceStudyWorkspace(workspace.putWord(word));
    if (word.highlightEnabled) _refreshLoadedChaptersForStudyRoots();
  }

  void _switchStudyWordKind(StudyWord word) {
    final workspace = _activeStudyWorkspace;
    if (workspace == null || !workspace.canSwitchWordKind(word)) return;
    _replaceStudyWorkspace(workspace.switchWordKind(word));
    if (word.highlightEnabled) _refreshLoadedChaptersForStudyRoots();
  }

  void _removeStudyWord(StudyWord word) {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    _replaceStudyWorkspace(workspace.removeWord(word));
  }

  /// Bookmarks a cross reference in the active study (creating one if need
  /// be), or removes it when it is already there. True when it was added.
  Future<bool> _toggleStudyLinkBookmark(StudyLink link) async {
    final workspace = await _ensureStudyWorkspace();
    if (workspace == null || !mounted) return false;
    final existing = workspace.linkBetween(link.earlier, link.later);
    if (existing == null) {
      _replaceStudyWorkspace(workspace.putLink(link));
      return true;
    }
    _replaceStudyWorkspace(workspace.removeLink(existing));
    return false;
  }

  bool _isStudyLinkBookmarked(StudyLinkVerse earlier, StudyLinkVerse later) =>
      _activeStudyWorkspace?.linkBetween(earlier, later) != null;

  Future<void> _editStudyLink(StudyLink link) async {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    final note = await showMarkdownNoteDialog(
      context,
      words: _activeStudyWorkspace?.words,
      title: 'Cross-reference note',
      initialValue: link.note,
      label: 'Note',
    );
    if (note == null || !mounted) return;
    _replaceStudyWorkspace(workspace.putLink(link.copyWith(note: note)));
  }

  void _updateStudyLink(StudyLink link) {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    _replaceStudyWorkspace(workspace.putLink(link));
  }

  void _removeStudyLink(StudyLink link) {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    _replaceStudyWorkspace(workspace.removeLink(link));
  }

  /// Bookmarking a person or place, on its page, in the active study.
  NameBookmarks get _nameBookmarks => NameBookmarks(
    isBookmarked: (key, id) =>
        _activeStudyWorkspace?.nameFor(key, id: id) != null,
    toggle: _toggleStudyNameBookmark,
  );

  /// Bookmarks a person or place in the active study (creating one if need
  /// be), or removes it when it is already there. True when it was added.
  Future<bool> _toggleStudyNameBookmark(StudyName name) async {
    final workspace = await _ensureStudyWorkspace();
    if (workspace == null || !mounted) return false;
    final existing = workspace.nameFor(name.record, id: name.id);
    if (existing == null) {
      _replaceStudyWorkspace(workspace.putName(name));
      return true;
    }
    _replaceStudyWorkspace(workspace.removeName(existing));
    return false;
  }

  Future<void> _editStudyName(StudyName name) async {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    final note = await showMarkdownNoteDialog(
      context,
      words: _activeStudyWorkspace?.words,
      title: 'Note on ${name.name}',
      initialValue: name.note,
      label: 'Note',
    );
    if (note == null || !mounted) return;
    _replaceStudyWorkspace(workspace.putName(name.copyWith(note: note)));
  }

  void _removeStudyName(StudyName name) {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    _replaceStudyWorkspace(workspace.removeName(name));
  }

  Future<void> _editStudyElement(StudyElement element) async {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    final note = await showMarkdownNoteDialog(
      context,
      words: _activeStudyWorkspace?.words,
      title: 'Note on ${element.ref.label}',
      initialValue: element.note,
      label: 'Note',
    );
    if (note == null || !mounted) return;
    _replaceStudyWorkspace(
      workspace.putStudyElement(element.copyWith(note: note)),
    );
  }

  void _addStudyElement(ElementRef element) {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    _replaceStudyWorkspace(workspace.putElement(element));
  }

  void _removeStudyElement(StudyElement element) {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    _replaceStudyWorkspace(workspace.removeElement(element.ref));
  }

  void _openStudyName(StudyName name) => NameDetailsPage.open(
    context,
    record: name.record,
    title: name.name,
    useEnglishBookNames: _englishBookNames,
    ntSyriac: _ntSyriac,
    ntGreek: _ntGreek,
    onNtGreekChanged: _setNtGreek,
    bookmarks: _nameBookmarks,
    onNavigateToPassage: (book, chapter, verse) =>
        _navigateTo(book, chapter, verse: verse),
  );

  Future<void> _createStudyNote(String? groupId) async {
    final workspace = await _ensureStudyWorkspace();
    if (workspace == null || !mounted) return;
    final text = await showMarkdownNoteDialog(
      context,
      words: _activeStudyWorkspace?.words,
      title: 'New study note',
      initialValue: '',
      label: 'Note',
      confirmLabel: 'Add',
    );
    if (text == null || !mounted) return;
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    _replaceStudyWorkspace(
      embedQuotations(
        workspace.putNote(StudyNote(id: id, text: text, groupId: groupId)),
        id,
      ),
    );
  }

  Future<void> _editStudyNote(StudyNote note) async {
    // A link edits the commentary note itself, which updates every copy.
    final commentary = widget.commentaryStore.byId(note.commentaryId);
    if (commentary != null) return _editCommentary(commentary);
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    final text = await showMarkdownNoteDialog(
      context,
      words: _activeStudyWorkspace?.words,
      title: 'Edit study note',
      initialValue: note.text,
      label: 'Note',
    );
    if (text != null && mounted) {
      _replaceStudyWorkspace(
        embedQuotations(workspace.putNote(note.copyWith(text: text)), note.id),
      );
    }
  }

  void _updateStudyNote(StudyNote note) {
    final workspace = _activeStudyWorkspace;
    if (workspace != null) {
      _replaceStudyWorkspace(workspace.putNote(note));
    }
  }

  void _removeStudyNote(StudyNote note) {
    final workspace = _activeStudyWorkspace;
    if (workspace != null) {
      _replaceStudyWorkspace(workspace.removeNote(note));
    }
  }

  Future<void> _syncStudyTalk({bool choose = false}) => syncTalk(
    context,
    store: widget.studyStore,
    onReplace: _replaceStudyWorkspace,
    choose: choose,
  );

  void _setInTalk(String id, bool include) {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    _replaceStudyWorkspace(setInTalk(workspace, id, include));
  }

  void _toggleStudyHeadings(bool enabled) {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    _replaceStudyWorkspace(workspace.copyWith(headingsEnabled: enabled));
  }

  Future<StudySection?> _askForStudySection(
    StudySection section, {
    required bool creating,
    List<StudySection> parents = const [],
  }) {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return Future.value();
    final parent = workspace.sectionById(section.parentId);
    return showDialog<StudySection>(
      context: context,
      builder: (_) => StudySectionEditor(
        words: workspace.words,
        initial: section,
        creating: creating,
        useEnglishBookNames: _englishBookNames,
        loadChapter: _loadStudyChapter,
        summary: section.isSummary || parent == null
            ? null
            : workspace.summaryOf(parent),
        parents: parents,
        // Checked against the workspace as it is when saving.
        validate: (edited) =>
            (_activeStudyWorkspace ?? workspace).sectionProblem(edited),
      ),
    );
  }

  /// Adds a section heading to the section [parentId], or else a passage
  /// summary, of the reader's current chapter, to [parentId] or the top.
  Future<void> _createStudySection(String? parentId) async {
    final workspace = await _ensureStudyWorkspace();
    if (workspace == null || !mounted) return;
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final current = _currentStudyPassage;
    final parent = workspace.sectionById(parentId);
    final StudySection initial;
    if (parent == null) {
      initial = StudySection(
        id: id,
        title: '',
        chapter: current.chapter,
        verse: 1,
        bookIndex: current.bookIndex,
        wholeChapter: true,
        parentId: parentId,
      );
    } else {
      // The verse being read, where a heading may start there.
      final summary = workspace.summaryOf(parent);
      final here = (chapter: current.chapter, verse: current.verse);
      final start =
          summary?.bookIndex == current.bookIndex &&
              workspace.canPlaceHeading(parent.id, here)
          ? here
          : parent.start;
      initial = StudySection(
        id: id,
        title: '',
        chapter: start.chapter,
        verse: start.verse,
        parentId: parentId,
      );
    }
    final created = await _askForStudySection(initial, creating: true);
    final latest = _activeStudyWorkspace;
    if (created == null || latest == null || !mounted) return;
    _replaceStudyWorkspace(latest.putSection(created));
  }

  /// Adds, from the reader, a heading starting at a verse to the summary
  /// covering it (asking which heading to put it under), or else a new
  /// summary starting there. Its headings are then shown, to see it land.
  Future<void> _addStudyHeadingAt(int book, int chapter, int verse) async {
    final workspace = await _ensureStudyWorkspace();
    if (workspace == null || !mounted) return;
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final covering = workspace.sectionsCovering(book, chapter, verse);
    final parent = workspace.headingParentAt(covering, (
      chapter: chapter,
      verse: verse,
    ));
    final created = await _askForStudySection(
      parent == null
          ? StudySection(
              id: id,
              title: '',
              chapter: chapter,
              verse: verse,
              bookIndex: book,
              // From the top of a chapter, the whole chapter by default.
              wholeChapter: verse == 1,
              endChapter: verse == 1 ? null : chapter,
              endVerse: verse == 1 ? null : verse,
            )
          : StudySection(
              id: id,
              title: '',
              chapter: chapter,
              verse: verse,
              parentId: parent.id,
            ),
      creating: true,
      parents: covering,
    );
    final latest = _activeStudyWorkspace;
    if (created == null || latest == null || !mounted) return;
    var updated = latest.putSection(created).copyWith(headingsEnabled: true);
    final summary = updated.summaryOf(created);
    if (summary != null && !summary.showInReader) {
      updated = updated.putSection(summary.copyWith(showInReader: true));
    }
    _replaceStudyWorkspace(updated);
  }

  Future<void> _editStudySection(StudySection section) async {
    final edited = await _askForStudySection(section, creating: false);
    final workspace = _activeStudyWorkspace;
    if (edited == null || workspace == null || !mounted) return;
    _replaceStudyWorkspace(workspace.putSection(edited));
  }

  void _updateStudySection(StudySection section) {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    _replaceStudyWorkspace(workspace.putSection(section));
  }

  Future<void> _deleteStudySection(StudySection section) async {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete ${section.title}?'),
        content: Text(
          section.isSummary
              ? 'Its section headings will be deleted. Its other study items '
                    'will be kept and moved up one level.'
              : 'Its study items and subheadings will be kept and moved up '
                    'one level.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    final latest = _activeStudyWorkspace;
    if (confirmed == true && latest != null && mounted) {
      _replaceStudyWorkspace(latest.removeSection(section));
    }
  }

  void _openStudySection(StudySection section) {
    final summary = _activeStudyWorkspace?.summaryOf(section);
    final book = summary?.bookIndex;
    if (book == null) return;
    _navigateTo(
      book,
      section.chapter,
      verse: section.isSummary && section.wholeChapter ? null : section.verse,
    );
  }

  Future<StudyTimeline?> _askForStudyTimeline(
    StudyTimeline timeline, {
    required bool creating,
  }) => showDialog<StudyTimeline>(
    context: context,
    builder: (_) => StudyTimelineEditor(
      words: _activeStudyWorkspace?.words,
      initial: timeline,
      creating: creating,
      bases: _activeStudyWorkspace?.timelines ?? const [],
    ),
  );

  /// Asks whether to start a timeline afresh or to add one that comes with
  /// the app: null for neither, else the standard timeline chosen, or
  /// false for a new one.
  Future<Object?> _askForTimelineKind() => showDialog<Object>(
    context: context,
    builder: (dialogContext) => SimpleDialog(
      title: const Text('Add a timeline'),
      children: [
        SimpleDialogOption(
          key: const ValueKey('timeline-kind-new'),
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const ListTile(
            leading: Icon(Icons.timeline),
            title: Text('New timeline'),
            subtitle: Text('Of your own: calendar years, a year, or a unit.'),
          ),
        ),
        for (final standard in standardTimelines)
          SimpleDialogOption(
            key: ValueKey('timeline-kind-${standard.id}'),
            onPressed: () => Navigator.pop(dialogContext, standard),
            child: ListTile(
              leading: const Icon(Icons.event_note_outlined),
              title: Text(standard.template.title),
              subtitle: Text(
                '${standard.description} Comes with the app; build on it.',
              ),
            ),
          ),
      ],
    ),
  );

  /// Adds a timeline to the container [parentId], or the top, returning it:
  /// with [offerStandard], perhaps one that comes with the app, linked;
  /// given [base], one built on it, beside it.
  Future<StudyTimeline?> _createStudyTimeline(
    String? parentId, {
    bool offerStandard = false,
    StudyTimeline? base,
  }) async {
    final workspace = await _ensureStudyWorkspace();
    if (workspace == null || !mounted) return null;
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    if (offerStandard && standardTimelines.isNotEmpty) {
      final kind = await _askForTimelineKind();
      final latest = _activeStudyWorkspace;
      if (kind == null || latest == null || !mounted) return null;
      if (kind case final StandardTimeline standard) {
        final added = latest.addStandardTimeline(
          standard,
          id: id,
          parentId: parentId,
        );
        _replaceStudyWorkspace(added);
        return added.timelineById(id);
      }
    }
    final created = await _askForStudyTimeline(
      base == null
          ? StudyTimeline(
              id: id,
              title: '',
              scale: TimelineScale.calendar,
              parentId: parentId,
            )
          : StudyTimeline(
              id: id,
              title: '',
              scale: base.scale,
              extent: base.extent,
              monthDays: base.monthDays,
              unit: base.unit,
              leapMonths: base.leapMonths,
              leapYears: base.leapYears,
              monthNaming: base.monthNaming,
              nisanWeekday: base.nisanWeekday,
              weekYear: base.weekYear,
              showSeasons: base.showSeasons,
              baseId: base.id,
              parentId: base.parentId,
            ),
      creating: true,
    );
    final latest = _activeStudyWorkspace;
    if (created == null || latest == null || !mounted) return null;
    _replaceStudyWorkspace(latest.putTimeline(created));
    return created;
  }

  Future<void> _editStudyTimeline(StudyTimeline timeline) async {
    final edited = await _askForStudyTimeline(timeline, creating: false);
    final workspace = _activeStudyWorkspace;
    if (edited == null || workspace == null || !mounted) return;
    _replaceStudyWorkspace(workspace.putTimeline(edited));
  }

  /// Adds a timeline built on [base], beside it.
  Future<void> _buildOnStudyTimeline(StudyTimeline base) async {
    await _createStudyTimeline(base.parentId, base: base);
  }

  /// Makes [timeline], linked to one that comes with the app, the study's
  /// own, its entries copied in to be changed.
  void _detachStudyTimeline(StudyTimeline timeline) {
    final workspace = _activeStudyWorkspace;
    if (workspace != null) {
      _replaceStudyWorkspace(workspace.detachStandardTimeline(timeline));
    }
  }

  Future<void> _deleteStudyTimeline(StudyTimeline timeline) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete ${timeline.title}?'),
        content: const Text(
          'Its events and spans will be deleted. Its other study items will '
          'be kept and moved up one level.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    final latest = _activeStudyWorkspace;
    if (confirmed == true && latest != null && mounted) {
      _replaceStudyWorkspace(latest.removeTimeline(timeline));
    }
  }

  /// The links [entry] has to entries on other timelines (or its own),
  /// and those that link to it, as its sheet shows them.
  List<TimelineLinkView> _timelineLinksOf(StudyTimelineEntry entry) {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return const [];
    String timelineTitle(String id) => id == bibleTimelineId
        ? bibleTimeline.title
        : workspace.timelineById(id)?.title ??
              standardTimelineLinkedAs(id)?.template.title ??
              '';
    // The entry as now stored, the page's copy perhaps older.
    final stored = workspace.timelineEntries
        .where((e) => e.id == entry.id && e.timelineId == entry.timelineId)
        .firstOrNull;
    final forward = [
      for (final link in (stored ?? entry).links)
        (
          link: link,
          title:
              workspace.timelineEntries
                  .where(link.leadsTo)
                  .firstOrNull
                  ?.title ??
              link.title,
          timelineTitle: timelineTitle(link.timelineId),
          back: false,
        ),
    ];
    return [
      ...forward,
      for (final e in workspace.entriesLinkedTo(entry.timelineId, entry.id))
        if (!forward.any((f) => f.link.leadsTo(e)))
          (
            link: TimelineLink(e.timelineId, e.id, title: e.title),
            title: e.title,
            timelineTitle: timelineTitle(e.timelineId),
            back: true,
          ),
      for (final link in workspace.standardLinksBackOutside(entry))
        if (!forward.any((f) => f.link == link))
          (
            link: link,
            title: link.title,
            timelineTitle: timelineTitle(link.timelineId),
            back: true,
          ),
    ];
  }

  /// Opens the timeline [link] leads to, on its entry.
  void _openTimelineLink(TimelineLink link) {
    if (link.timelineId == bibleTimelineId) {
      _openBibleTimeline(initialEventId: link.entryId);
      return;
    }
    // One that comes with the app, which the study does not hold.
    if (standardTimelineLinkedAs(link.timelineId) case final standard?) {
      openStandardTimeline(
        context,
        standard,
        entryId: link.entryId,
        useEnglishBookNames: _englishBookNames,
        onOpenPassage: (passage) => _navigateTo(
          passage.bookIndex,
          passage.chapter,
          verse: passage.wholeChapter ? null : passage.verse,
        ),
      );
      return;
    }
    final timeline = _activeStudyWorkspace?.timelineById(link.timelineId);
    if (timeline == null) return;
    _openStudyTimeline(timeline, selectedId: link.entryId, showSelected: true);
  }

  /// Opens the Bible timeline, on [initialEventId]'s event if given.
  void _openBibleTimeline({String? initialEventId}) => BibleTimelinePage.open(
    context,
    initialEventId: initialEventId,
    useEnglishBookNames: _englishBookNames,
    ntSyriac: _ntSyriac,
    ntGreek: _ntGreek,
    onNtGreekChanged: _setNtGreek,
    bookmarks: _nameBookmarks,
    onNavigateToPassage: (book, chapter, verse) =>
        _navigateTo(book, chapter, verse: verse),
    linksOf: _timelineLinksOf,
    onOpenLink: _openTimelineLink,
  );

  /// Opens a timeline's full view; its verses open in the reader, and then
  /// [onOpenReader] brings the reader forward. [selectedId]'s entry is
  /// picked out, and with [showSelected], its details shown.
  void _openStudyTimeline(
    StudyTimeline timeline, {
    String? selectedId,
    bool showSelected = false,
    bool calendar = false,
    VoidCallback? onOpenReader,
  }) {
    // One in a study read as it comes is read as it comes too.
    final viewed = widget.studyStore.viewed;
    if (viewed != null && viewed.timelineById(timeline.id) != null) {
      final standard = standardTimelineById(timeline.standardId);
      if (standard == null) return;
      openStandardTimeline(
        context,
        standard,
        entryId: selectedId?.split(':').last,
        useEnglishBookNames: _englishBookNames,
        onOpenPassage: (passage) {
          _navigateTo(
            passage.bookIndex,
            passage.chapter,
            verse: passage.wholeChapter ? null : passage.verse,
          );
          onOpenReader?.call();
        },
      );
      return;
    }
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TimelinePage(
          timeline: workspace.viewTimeline(timeline.id) ?? timeline,
          entries: workspace.viewOf(timeline.id),
          variants: workspace.variantsOf(timeline.id),
          baseTitles: {
            for (final base in workspace.baseChainOf(timeline))
              base.id: base.title,
          },
          useEnglishBookNames: _englishBookNames,
          initialSelectedId: selectedId,
          showInitialSelected: showSelected && selectedId != null,
          initialCalendar: calendar,
          onOpenPassage: (passage) {
            _navigateTo(
              passage.bookIndex,
              passage.chapter,
              verse: passage.wholeChapter ? null : passage.verse,
            );
            onOpenReader?.call();
          },
          reload: () {
            final workspace = _activeStudyWorkspace;
            final current = workspace?.viewTimeline(timeline.id);
            if (workspace == null || current == null) return null;
            return (timeline: current, entries: workspace.viewOf(timeline.id));
          },
          onEditTimeline: () async {
            final current = _activeStudyWorkspace?.timelineById(timeline.id);
            if (current != null) await _editStudyTimeline(current);
          },
          onUpdateTimeline: (changed) async => _updateStudyTimeline(changed),
          // The verse being read is no clue to an entry added here. One
          // that comes with the app is built on, not added to.
          onAddEntry: timeline.isStandard
              ? null
              : (span, at, {sabbath = false, anchor}) =>
                    _createStudyTimelineEntry(
                      timeline.id,
                      span,
                      linkVerse: false,
                      at: at,
                      sabbath: sabbath,
                      anchor: anchor,
                    ),
          onEditEntry: timeline.isStandard ? null : _editStudyTimelineEntry,
          onRemoveEntry: timeline.isStandard
              ? null
              : (entry) async => _removeStudyTimelineEntry(entry),
          onDuplicateEntry: timeline.isStandard
              ? null
              : _duplicateStudyTimelineEntry,
          linksOf: _timelineLinksOf,
          onOpenLink: _openTimelineLink,
        ),
      ),
    );
  }

  Future<void> _askForStudyTimelineEntry(
    StudyTimelineEntry entry, {
    required bool creating,
  }) async {
    final workspace = _activeStudyWorkspace;
    if (workspace == null || workspace.timelines.isEmpty) return;
    final edited = await showDialog<StudyTimelineEntry>(
      context: context,
      builder: (_) => StudyTimelineEntryEditor(
        words: workspace.words,
        initial: entry,
        creating: creating,
        timelines: [
          for (final t in workspace.timelines)
            if (!t.isStandard) t,
        ],
        entries: workspace.timelineEntries,
        anchorsFor: (id) =>
            _activeStudyWorkspace?.viewOf(id) ?? workspace.viewOf(id),
        variantsFor: (id) =>
            (_activeStudyWorkspace ?? workspace).variantsOf(id),
        loadBibleEntries: loadBibleTimelineEntries,
        useEnglishBookNames: _englishBookNames,
        loadChapter: _loadStudyChapter,
      ),
    );
    final latest = _activeStudyWorkspace;
    if (edited == null || latest == null || !mounted) return;
    _replaceStudyWorkspace(latest.putTimelineEntry(edited));
  }

  StudyTimelineEntry _newStudyTimelineEntry(
    String timelineId, {
    required bool span,
    StudyPassage? verse,
    TimelineTime? at,
    bool sabbath = false,
    StudyTimelineEntry? anchor,
  }) => StudyTimelineEntry(
    id: DateTime.now().microsecondsSinceEpoch.toString(),
    title: sabbath ? 'Shabbaton' : '',
    sabbath: sabbath,
    timelineId: timelineId,
    start: at ?? anchor?.start ?? const TimelineTime(0),
    pin: anchor == null
        ? null
        : _activeStudyWorkspace?.timelineById(timelineId)?.firstPinTo(anchor),
    end: span ? at ?? const TimelineTime(0) : null,
    verses: [
      if (verse != null)
        StudyPassage(
          bookIndex: verse.bookIndex,
          chapter: verse.chapter,
          verse: verse.verse,
        ),
    ],
  );

  /// Adds an event or span to a timeline, linked to the verse being read
  /// unless [linkVerse] is false, starting [at] a day where one is chosen;
  /// with [sabbath], a high Sabbath on that day; or an event pinned into
  /// the entry [anchor].
  Future<void> _createStudyTimelineEntry(
    String timelineId,
    bool span, {
    bool linkVerse = true,
    TimelineTime? at,
    bool sabbath = false,
    StudyTimelineEntry? anchor,
  }) => _askForStudyTimelineEntry(
    _newStudyTimelineEntry(
      timelineId,
      span: span,
      verse: linkVerse ? _currentStudyPassage : null,
      at: at,
      sabbath: sabbath,
      anchor: anchor,
    ),
    creating: true,
  );

  void _updateStudyTimeline(StudyTimeline timeline) {
    final workspace = _activeStudyWorkspace;
    if (workspace != null) {
      _replaceStudyWorkspace(workspace.putTimeline(timeline));
    }
  }

  /// Adds, from the reader, an event or span linked to a verse: to the
  /// timeline last given an entry in its book, else the newest timeline,
  /// else a new one. Markers are then shown, to see it land.
  Future<void> _addStudyTimelineEntryAt(
    int book,
    int chapter,
    int verse, {
    required bool span,
  }) async {
    final workspace = await _ensureStudyWorkspace();
    if (workspace == null || !mounted) return;
    StudyTimeline? timeline;
    for (final entry in workspace.timelineEntries.reversed) {
      if (entry.verses.any((p) => p.bookIndex == book)) {
        timeline = workspace.timelineById(entry.timelineId);
        break;
      }
    }
    timeline ??= workspace.timelines.where((t) => !t.isStandard).lastOrNull;
    timeline ??= await _createStudyTimeline(null);
    if (timeline == null || !mounted) return;
    await _askForStudyTimelineEntry(
      _newStudyTimelineEntry(
        timeline.id,
        span: span,
        verse: StudyPassage(bookIndex: book, chapter: chapter, verse: verse),
      ),
      creating: true,
    );
    final latest = _activeStudyWorkspace;
    if (latest != null &&
        !latest.timelineMarkersEnabled &&
        latest.timelineEntriesAt(book, chapter, verse).isNotEmpty) {
      _replaceStudyWorkspace(latest.copyWith(timelineMarkersEnabled: true));
    }
  }

  Future<void> _editStudyTimelineEntry(StudyTimelineEntry entry) =>
      _askForStudyTimelineEntry(entry, creating: false);

  /// Adds a copy of [entry] beside it, to set out another reading of its
  /// time, and opens it to edit.
  Future<void> _duplicateStudyTimelineEntry(StudyTimelineEntry entry) async {
    final workspace = _activeStudyWorkspace;
    final copy = StudyTimelineEntry.fromJson({
      ...entry.toJson(),
      'id': DateTime.now().microsecondsSinceEpoch.toString(),
      'title': '${entry.title} (copy)',
    });
    if (workspace == null || copy == null) return;
    _replaceStudyWorkspace(workspace.putTimelineEntry(copy));
    await _editStudyTimelineEntry(copy);
  }

  void _removeStudyTimelineEntry(StudyTimelineEntry entry) {
    final workspace = _activeStudyWorkspace;
    if (workspace != null) {
      _replaceStudyWorkspace(workspace.removeTimelineEntry(entry));
    }
  }

  void _toggleStudyTimelineMarkers(bool enabled) {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    _replaceStudyWorkspace(workspace.copyWith(timelineMarkersEnabled: enabled));
  }

  /// The events and spans linked to a verse, from its marker: each opens its
  /// timeline, picked out there, or its editor.
  Future<void> _showStudyTimelineEntriesAt(
    int book,
    int chapter,
    int verse,
  ) async {
    final workspace = _activeStudyWorkspace;
    if (workspace == null) return;
    final entries = workspace.timelineEntriesAt(book, chapter, verse);
    if (entries.isEmpty) return;
    final choice = await showModalBottomSheet<(StudyTimelineEntry, bool)>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final entry in entries)
              if (workspace.timelineById(entry.timelineId) case final timeline?)
                ListTile(
                  leading: Icon(timelineEntryIcon(entry)),
                  title: Text(entry.title),
                  subtitle: Text(
                    '${timeline.title} · '
                    '${timelineEntryTime(timeline, entry)}',
                  ),
                  onTap: () => Navigator.pop(sheetContext, (entry, false)),
                  trailing: IconButton(
                    tooltip: entry.isSpan ? 'Edit span' : 'Edit event',
                    icon: const Icon(Icons.edit_note),
                    onPressed: () => Navigator.pop(sheetContext, (entry, true)),
                  ),
                ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    final (entry, edit) = choice;
    if (edit) {
      await _editStudyTimelineEntry(entry);
      return;
    }
    final timeline = _activeStudyWorkspace?.timelineById(entry.timelineId);
    if (timeline != null) _openStudyTimeline(timeline, selectedId: entry.id);
  }

  void _moveStudyItem(StudyItem item, String? groupId, int? index) {
    final workspace = _activeStudyWorkspace;
    if (workspace != null) {
      _replaceStudyWorkspace(workspace.moveItem(item, groupId, index: index));
    }
  }

  /// Open a verse in this reader or a dictionary word in its word pane.
  Future<void> _openWordSearch() async {
    final match = await WordSearchPage.open(
      context,
      onVerse: (hit) {
        if (mounted) _navigateTo(hit.book - 1, hit.chapter, verse: hit.verse);
      },
    );
    if (match == null || !mounted) return;
    final language = WordSearchLanguage.of(match);
    switch (language) {
      case WordSearchLanguage.greek:
        _setNtGreek(true);
      case WordSearchLanguage.aramaic:
        _setNtGreek(false);
      case WordSearchLanguage.hebrew:
        break;
    }
    widget.onWordInfoRequested(
      _SelectedWord(
        word: match.word,
        bookIndex: language == WordSearchLanguage.hebrew ? 0 : 39,
        chapter: null,
        verse: null,
        position: null,
        root: language == WordSearchLanguage.greek
            ? match.headword
            : match.root,
        greek: language == WordSearchLanguage.greek,
        syriac: language == WordSearchLanguage.aramaic,
        openOccurrences: true,
        forms: match.forms.isEmpty ? null : match.forms.toSet(),
        lexeme: match.lexeme.isEmpty ? null : match.lexeme,
      ),
      newPane: true,
    );
  }

  /// Opens a bookmarked word in the text it was read in, switching the New
  /// Testament to the Greek or the Peshitta first for a word of either.
  void _openStudyWord(StudyWord word) {
    final language = word.language;
    switch (language) {
      case StudyWordLanguage.greek:
        _setNtGreek(true);
      case StudyWordLanguage.aramaic:
        _setNtGreek(false);
      case StudyWordLanguage.hebrew:
        break;
    }
    final passage = _currentStudyPassage;
    final greek = language == StudyWordLanguage.greek;
    // The word is read where the reader stands when that is in its own
    // text. A Greek word never is, having no position in the verse, and is
    // found by its dictionary form.
    final here =
        !greek &&
        (language == StudyWordLanguage.hebrew) == (passage.bookIndex < 39);
    widget.onWordInfoRequested(
      _SelectedWord(
        word: word.surface,
        bookIndex: here
            ? passage.bookIndex
            : language == StudyWordLanguage.hebrew
            ? 0
            : 39,
        chapter: here ? passage.chapter : null,
        verse: here ? passage.verse : null,
        position: null,
        root: word.root,
        greek: greek,
        syriac: language == StudyWordLanguage.aramaic,
        bookmarkedForm: word.kind == StudyWordKind.form,
      ),
    );
  }

  void _refreshLoadedChaptersForStudyRoots() {
    for (final section in List<_Section>.of(_sections)) {
      // Nothing to ask again when the verses came with what is wanted now.
      if (section.request ==
          _chapterRequest(section.bookIndex, section.chapter)) {
        continue;
      }
      _fetchChapter(section.bookIndex, section.chapter, force: true);
    }
  }

  void _toggleStudyWorkspacePanel() {
    final enabled = !_studyWorkspaceVisible;
    setState(() {
      _studyWorkspaceVisible = enabled;
    });
    widget.onWorkspaceTilesChanged();
    _savePrefs();
    if (enabled) _refreshLoadedChaptersForStudyRoots();
  }

  void _setCrossReferenceMinScore(double score) {
    setState(() => _crossReferenceMinScore = score);
    _savePrefs();
  }

  /// The toolbar's cross references: the selected verse's links, or the
  /// overview of the chapter being read when no verse is selected. The
  /// workspace docks the panel beside the reader, or asks for the sheet.
  void _openCrossReferences() {
    final book = _selectedBook;
    final chapter = _selectedChapter;
    final verse = _selectedVerse;
    if (book != null && chapter != null && verse != null) {
      widget.onCrossReferencesRequested(book, chapter, verse);
    } else {
      widget.onCrossReferencesRequested(_bookIndex, _chapter, null);
    }
  }

  /// Whether the chapter at the top of the reader is in the Hebrew Bible.
  bool get _isOldTestament => _bookIndex < 39;

  /// The tab and scope the chapter sheet last showed, for it to open on
  /// next.
  ChapterContextTab _chapterContextTab = ChapterContextTab.crossReferences;
  ChapterContextScope _chapterContextScope = ChapterContextScope.chapter;
  ChapterContextRange? _chapterContextRange;
  ChapterWordsView _chapterWordsView = const ChapterWordsView();

  /// The places, people and archaeological finds of the chapter at the top
  /// of the reader, a tab each: docked beside the reader where there is
  /// room, else in a sheet.
  /// The events another Gospel tells too, once loaded; asked for when the
  /// reader first reaches a Gospel.
  GospelParallels _gospelParallels = GospelParallels.empty;
  bool _gospelParallelsAsked = false;

  void _askGospelParallels() {
    if (_gospelParallelsAsked) return;
    _gospelParallelsAsked = true;
    loadGospelParallels(sendRequest: widget.sendBibleEventsRequest).then((
      parallels,
    ) {
      if (mounted) setState(() => _gospelParallels = parallels);
    });
  }

  /// The paralleled events of the chapter read, where it is a Gospel's.
  List<BibleEventEntry> get _chapterParallels {
    if (!GospelParallels.isGospel(_bookIndex + 1)) return const [];
    _askGospelParallels();
    return _gospelParallels.inChapter(_bookIndex + 1, _chapter);
  }

  void _showChapterParallels() => _showParallels(
    '${bookDisplayName(_bookIndex, useEnglish: _englishBookNames)} $_chapter',
    _bookIndex,
    _chapterParallels,
  );

  void _showParallels(
    String where,
    int bookIndex,
    List<BibleEventEntry> events,
  ) => GospelParallelsSheet.show(
    context,
    heading: 'Parallel accounts · $where',
    events: events,
    book: bookIndex + 1,
    useEnglishBookNames: _englishBookNames,
    onOpenPassage: (passage) =>
        _navigateTo(passage.bookIndex, passage.chapter, verse: passage.verse),
    sendChapterRequest: widget.sendChapterRequest,
    sendTranslationRequest: widget.sendTranslationRequest,
  );

  Future<void> _showChapterContext() async {
    final dock = widget.onChapterContextToggled;
    if (dock != null && MediaQuery.sizeOf(context).width >= 900) {
      dock();
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * 0.82,
        child: _chapterContextSheet(),
      ),
    );
  }

  // --- choosing passages in the reader --------------------------------------

  // A passage being chosen in the reader: words tapped or highlighted in the
  // original or the English (which chooses the original words it renders),
  // or verses tapped, widened to verses or the chapter as asked. Chosen for
  // a new note, or for a dialog left to choose it; shared by every reader
  // tab, so it can be made in any.
  PassageChoice get _choice => widget.passageChoice;
  PassageSelection? get _selection => _choice.selection;
  bool get _picking => _choice.picking;

  StudyPassage? get _wordSelection => _selection?.passage;

  void _select(PassageSelection? selection) =>
      _choice.select(selection, owner: widget.sessionId);

  /// A word tapped while a passage is being chosen.
  void _tapSelectionWord(int book, int chapter, int verse, int position) {
    final point = (
      book: book,
      chapter: chapter,
      verse: verse,
      position: position,
    );
    _select(_selection?.tapWord(point) ?? PassageSelection.word(point));
  }

  /// Ends the choice: [passage] to the dialog waiting for it, if any, and
  /// the selection gone either way.
  void _finishSelection([StudyPassage? passage]) => _choice.finish(passage);

  /// Choose a passage in the reader, starting from [initial] (opened there)
  /// or the reader's own place: what is open over the reader closes, the
  /// reader can go anywhere, and the passage comes back when "Use passage"
  /// is pressed; null when cancelled.
  Future<StudyPassage?> _pickPassage({
    required String title,
    StudyPassage? initial,
  }) {
    final route = ModalRoute.of(context);
    if (route != null) Navigator.of(context).popUntil((r) => r == route);
    widget.onRevealReader?.call();
    final pick = _choice.pick(
      title: title,
      owner: widget.sessionId,
      initial: initial == null ? null : PassageSelection.of(initial),
    );
    if (initial != null) {
      _navigateTo(
        initial.bookIndex,
        initial.chapter,
        verse: initial.wholeChapter ? null : initial.verse,
      );
    }
    return pick;
  }

  /// A dialog for a note on passages, which leaves to choose each passage in
  /// the reader ([_pickPassage]) and opens again with it, keeping the note
  /// as written. Null when cancelled.
  Future<
    ({
      List<StudyPassage> passages,
      List<ElementRef> refs,
      String text,
      String title,
    })?
  >
  _passageNoteDialog({
    required String title,
    required String confirmLabel,
    required List<StudyPassage> passages,
    List<ElementRef> refs = const [],
    String? heading,
    String text = '',
    String noteLabel = 'Note',
    bool noteRequired = false,
    bool multiple = false,
    String? Function(List<StudyPassage> passages)? validate,
  }) async {
    var current = passages;
    var note = text;
    var draftHeading = heading;
    var currentRefs = refs;
    while (mounted) {
      final result = await showPassageNoteDialog(
        context,
        words: _activeStudyWorkspace?.words,
        title: title,
        confirmLabel: confirmLabel,
        passages: current,
        refs: currentRefs,
        text: note,
        noteLabel: noteLabel,
        heading: draftHeading,
        noteRequired: noteRequired,
        multiple: multiple,
        useEnglishBookNames: _englishBookNames,
        validate: validate,
      );
      switch (result) {
        case null:
          return null;
        case PassageNoteSaved(
          :final passages,
          :final refs,
          :final text,
          :final title,
        ):
          return (passages: passages, refs: refs, text: text, title: title);
        case PassageNotePick(
          :final passages,
          :final refs,
          :final text,
          title: final pickedHeading,
          :final index,
        ):
          current = passages;
          currentRefs = refs;
          note = text;
          if (draftHeading != null) draftHeading = pickedHeading;
          final picked = await _pickPassage(
            title:
                '$title: ${index == null ? 'add a passage' : 'choose the passage'}',
            initial: index == null ? null : passages[index],
          );
          if (picked == null || !mounted) continue;
          current = [
            for (final (i, p) in current.indexed) i == index ? picked : p,
            if (index == null &&
                !current.any((p) => p.locationKey == picked.locationKey))
              picked,
          ];
      }
    }
    return null;
  }

  /// Write a note on the chosen passage; the choice stays should the editor
  /// be cancelled.
  Future<void> _commentOnWordSelection() async {
    final selection = _wordSelection;
    if (selection == null) return;
    if (await _addCommentary(selection) && mounted) _finishSelection();
  }

  Future<void> _linkWordSelection() async {
    final selection = _wordSelection;
    if (selection == null) return;
    if (await _linkToCommentary(selection) && mounted) _finishSelection();
  }

  Widget _selectionBar(PassageSelection selection) => PassageSelectionBar(
    selection: selection,
    title: _choice.title,
    useEnglishBookNames: _englishBookNames,
    onScopeChanged: (scope) => _select(selection.withScope(scope)),
    actions: [
      TextButton(
        onPressed: () => _finishSelection(),
        child: const Text('Cancel'),
      ),
      if (_picking)
        FilledButton(
          key: const ValueKey('passage-pick-done'),
          onPressed: () => _finishSelection(selection.passage),
          child: const Text('Use passage'),
        )
      else ...[
        IconButton(
          key: const ValueKey('word-selection-copy'),
          tooltip: 'Copy the verses',
          onPressed: () => copyElement(ElementRef.passage(selection.passage)),
          icon: const Icon(Icons.copy),
        ),
        Builder(
          builder: (context) => IconButton(
            key: const ValueKey('word-selection-share'),
            tooltip: 'Share the verses',
            onPressed: () =>
                shareElement(context, ElementRef.passage(selection.passage)),
            icon: const Icon(Icons.share),
          ),
        ),
        if (widget.commentaryStore.notes.isNotEmpty)
          TextButton(
            key: const ValueKey('word-selection-link'),
            onPressed: _linkWordSelection,
            child: const Text('Link to a note'),
          ),
        FilledButton.icon(
          key: const ValueKey('word-selection-comment'),
          onPressed: _commentOnWordSelection,
          icon: const Icon(Icons.add_comment_outlined),
          label: const Text('Add commentary'),
        ),
      ],
    ],
  );

  /// While a passage is chosen for a dialog but nothing is chosen yet.
  Widget _pickPrompt() {
    final theme = Theme.of(context);
    return Center(
      child: Material(
        key: const ValueKey('passage-pick-prompt'),
        elevation: 6,
        borderRadius: BorderRadius.circular(12),
        color: theme.colorScheme.surfaceContainerHigh,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  '${_choice.title ?? 'Choose a passage'}: tap a word or a verse',
                ),
              ),
              TextButton(
                onPressed: () => _finishSelection(),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- commentary -----------------------------------------------------------

  /// The commentary on the chapter at the top of the reader: docked beside
  /// it where there is room, else in a sheet.
  Future<void> _showCommentary() async {
    final dock = widget.onCommentaryToggled;
    if (dock != null && MediaQuery.sizeOf(context).width >= 900) {
      dock();
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * 0.7,
        child: _commentaryPanel(),
      ),
    );
  }

  /// The commentary panel of the chapter at the top of the reader. With
  /// [onClose] it is docked: closing hides it, and a note's passage opens in
  /// the reader beside it rather than in place of a sheet.
  Widget _commentaryPanel({VoidCallback? onClose}) => CommentaryPanel(
    store: widget.commentaryStore,
    bookIndex: _bookIndex,
    chapter: _chapter,
    useEnglishBookNames: _englishBookNames,
    onClose: onClose,
    onAdd: () => _addCommentary(_currentStudyPassage),
    onAction: _onCommentaryAction,
    onOpen: (element) {
      if (onClose == null) Navigator.of(context).maybePop();
      _openElement(element);
    },
    onBrowse: () {
      if (onClose == null) Navigator.of(context).maybePop();
      _browseCommentary();
    },
  );

  /// Every commentary note, on a page of its own.
  void _browseCommentary() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => CommentaryPage(
        store: widget.commentaryStore,
        useEnglishBookNames: _englishBookNames,
        onAction: _onCommentaryAction,
        onOpen: _openElement,
      ),
    ),
  );

  void _openPassageOf(StudyPassage anchor) => _navigateTo(
    anchor.bookIndex,
    anchor.chapter,
    verse: anchor.wholeChapter ? null : anchor.verse,
  );

  void _onCommentaryAction(CommentaryNote note, CommentaryAction action) {
    switch (action) {
      case CommentaryAction.edit:
        _editCommentary(note);
      case CommentaryAction.linkNote:
        _linkNoteToNote(note);
      case CommentaryAction.addToStudy:
        _addCommentaryToStudy(note);
      case CommentaryAction.delete:
        _deleteCommentary(note);
    }
  }

  /// Write a commentary note on [anchor]. Whether a note was written.
  Future<bool> _addCommentary(StudyPassage anchor) =>
      _addCommentaryOn(ElementRef.passage(anchor));

  /// Write a commentary note on [element], whatever it is. Whether a note
  /// was written.
  Future<bool> _addCommentaryOn(ElementRef element) async {
    final passage = element.knownKind == ElementKind.passage
        ? element.passage
        : null;
    final draft = await _passageNoteDialog(
      title: 'Add commentary',
      confirmLabel: 'Add',
      passages: [?passage],
      refs: [if (passage == null) element],
      heading: '',
      noteLabel: 'Commentary',
      noteRequired: true,
      multiple: true,
    );
    if (draft == null || !mounted) return false;
    if (draft.passages.isEmpty && draft.refs.isEmpty) return false;
    final now = DateTime.now();
    widget.commentaryStore.put(
      CommentaryNote(
        id: newCommentaryId(),
        anchors: draft.passages,
        title: draft.title,
        refs: draft.refs,
        text: draft.text,
        created: now,
        updated: now,
      ),
    );
    return true;
  }

  /// Haqor's own note, to read: it cannot be edited.
  Future<void> _showBuiltinCommentary(CommentaryNote note) => showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(
        note.title.isEmpty ? 'Haqor commentary' : markdownPlainText(note.title),
      ),
      content: SizedBox(
        width: 540,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CommentaryReferences(
                elements: note.elements,
                useEnglishBookNames: _englishBookNames,
                onOpen: (element) {
                  Navigator.pop(dialogContext);
                  _openElement(element);
                },
                style: Theme.of(dialogContext).textTheme.labelLarge,
              ),
              const SizedBox(height: 12),
              MarkdownNote(note.text, elements: note.elements),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Close'),
        ),
      ],
    ),
  );

  Future<void> _editCommentary(CommentaryNote note) async {
    if (note.builtin) return _showBuiltinCommentary(note);
    final draft = await _passageNoteDialog(
      title: 'Edit commentary',
      confirmLabel: 'Save',
      passages: note.anchors,
      refs: note.refs,
      text: note.text,
      noteLabel: 'Commentary',
      heading: note.title,
      noteRequired: true,
      multiple: true,
    );
    if (draft == null || !mounted) return;
    if (draft.passages.isEmpty && draft.refs.isEmpty) return;
    final current = widget.commentaryStore.byId(note.id) ?? note;
    _saveCommentary(
      current.copyWith(
        anchors: draft.passages,
        refs: draft.refs,
        text: draft.text,
        title: draft.title,
      ),
    );
  }

  void _saveCommentary(CommentaryNote note) {
    widget.commentaryStore.put(note);
    // The studies linking to it keep a copy of its text.
    for (final workspace in widget.studyStore.workspaces) {
      final synced = workspace.withCommentaryText(note.id, note.text);
      if (!identical(synced, workspace)) _replaceStudyWorkspace(synced);
    }
  }

  /// Link [anchor] to a note already written, chosen from a list. Whether it
  /// was linked.
  Future<bool> _linkToCommentary(StudyPassage anchor) =>
      _linkElementToCommentary(ElementRef.passage(anchor));

  /// Link [element] to a note already written, chosen from a list. Whether
  /// it was linked.
  Future<bool> _linkElementToCommentary(ElementRef element) async {
    final reference = element.labelFor(useEnglishBookNames: _englishBookNames);
    final note = await pickCommentaryNote(
      context,
      store: widget.commentaryStore,
      useEnglishBookNames: _englishBookNames,
      title: 'Link $reference to a note',
      ownOnly: true,
    );
    if (note == null || !mounted) return false;
    final linked = note.linkedToElement(element);
    if (!identical(linked, note)) widget.commentaryStore.put(linked);
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(
          identical(linked, note)
              ? 'That note is already on $reference'
              : 'Linked $reference to the note on '
                    '${commentaryNoteLabel(note, useEnglishBookNames: _englishBookNames)}',
        ),
      ),
    );
    return true;
  }

  /// A note as an element another note can be on: its first words.
  ElementRef _commentaryElement(CommentaryNote note) {
    final text = commentaryNoteTitle(note);
    return ElementRef.commentary(
      note.id,
      label: text.length <= 48 ? text : '${text.substring(0, 47)}…',
    ).relabelled(
      detail: commentaryNoteLabel(note, useEnglishBookNames: _englishBookNames),
    );
  }

  /// Link [note] to another note, chosen from a list: each is then on the
  /// other, and opens it.
  Future<void> _linkNoteToNote(CommentaryNote note) async {
    final other = await pickCommentaryNote(
      context,
      store: widget.commentaryStore,
      useEnglishBookNames: _englishBookNames,
      title: 'Link to another note',
      except: note.id,
      // Haqor's cannot be changed, so one of the two must be the reader's.
      ownOnly: note.builtin,
    );
    if (other == null || !mounted) return;
    final current = widget.commentaryStore.byId(note.id) ?? note;
    widget.commentaryStore.put(
      current.linkedToElement(_commentaryElement(other)),
    );
    widget.commentaryStore.put(
      other.linkedToElement(_commentaryElement(current)),
    );
  }

  Future<void> _deleteCommentary(CommentaryNote note) async {
    if (note.builtin) return;
    final linked = widget.studyStore.workspaces
        .where((w) => w.linksCommentary(note.id))
        .length;
    final reference = commentaryNoteLabel(
      note,
      useEnglishBookNames: _englishBookNames,
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete commentary?'),
        content: Text(
          'This deletes your note on $reference.'
          '${linked == 0
              ? ''
              : linked == 1
              ? ' The study linking to it keeps a copy of its text.'
              : ' The $linked studies linking to it keep a copy of its text.'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) widget.commentaryStore.remove(note.id);
  }

  // --- elements ---------------------------------------------------------------

  /// Bookmark [element] in the active study (making one if need be), or
  /// remove it when it is there. True when it ends up bookmarked.
  Future<bool> _toggleStudyElement(ElementRef element) async {
    final workspace = await _ensureStudyWorkspace();
    if (workspace == null || !mounted) return false;
    if (workspace.hasElement(element)) {
      _replaceStudyWorkspace(workspace.removeElement(element));
      return false;
    }
    _replaceStudyWorkspace(workspace.putElement(element));
    return true;
  }

  /// Show [element]: a passage, a link's verse or a prophecy's in the
  /// reader, a word in the word inspector, anything else on its page.
  void _openElement(ElementRef element) {
    // Whatever page shows it, the reader is where a verse goes.
    void verse(int book, int chapter, int verse) =>
        _navigateTo(book, chapter, verse: verse);
    switch (element.knownKind) {
      case ElementKind.passage:
        final passage = element.passage;
        if (passage != null) {
          _popToReader();
          _openPassageOf(passage);
        }
      case ElementKind.link:
        final verses = element.linkVerses;
        if (verses != null) {
          _popToReader();
          _navigateTo(
            verses.$1.bookIndex,
            verses.$1.chapter,
            verse: verses.$1.verse,
          );
          widget.onCrossReferencesRequested(
            verses.$1.bookIndex,
            verses.$1.chapter,
            verses.$1.verse,
          );
        }
      case ElementKind.word:
        final word = element.word;
        if (word != null) {
          _popToReader();
          _openStudyWord(word);
        }
      case ElementKind.name:
        final record = element.nameRecord;
        if (record != null) {
          _openStudyName(
            StudyName(record: record, name: element.label, kind: 'person'),
          );
        }
      case ElementKind.prophecy:
        ProphecyPage.open(
          context,
          useEnglishBookNames: _englishBookNames,
          ntSyriac: _ntSyriac,
          ntGreek: _ntGreek,
          initialElementId: element.id,
          onNavigateToPassage: verse,
        );
      case ElementKind.find:
        ArchaeologyPage.open(
          context,
          useEnglishBookNames: _englishBookNames,
          ntSyriac: _ntSyriac,
          ntGreek: _ntGreek,
          onNtGreekChanged: _setNtGreek,
          bookmarks: _nameBookmarks,
          initialElementId: element.id,
          onNavigateToPassage: verse,
        );
      case ElementKind.doctrine || ElementKind.cognate:
        final root = element.lexiconRoot ?? '';
        if (root.isNotEmpty) {
          _popToReader();
          _openStudyWord(StudyWord(root: root, surface: root));
        }
      case ElementKind.reference:
        final Widget? page = switch (element.data['page']) {
          'concept' => const ConceptReferencePage(),
          'sounds' => SemiticSoundsPage(onNavigateToPassage: verse),
          'alphabet' => const EarlyAlphabetPage(),
          WinterFeastsPage.page => const WinterFeastsPage(),
          StatementOfFaithPage.page => const StatementOfFaithPage(),
          'pronunciation' => PronunciationPage(
            initialGlyph: element.data['card'] as String?,
          ),
          final id => switch (symbolHistoryFor(id)) {
            final history? => SymbolHistoryPage(history),
            null => null,
          },
        };
        if (page == null) {
          ReferencePage.open(context, onNavigateToPassage: verse);
        } else {
          Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => page));
        }
      case ElementKind.commentary:
        final note = widget.commentaryStore.byId(element.id);
        if (note != null) _editCommentary(note);
      case ElementKind.outline:
        OutlinesPage.open(
          context,
          useEnglishBookNames: _englishBookNames,
          onNavigateToPassage: verse,
        );
      case ElementKind.apologetics:
        ApologeticsPage.open(
          context,
          useEnglishBookNames: _englishBookNames,
          onNavigateToPassage: verse,
        );
      case ElementKind.idiom:
        IdiomsPage.open(
          context,
          useEnglishBookNames: _englishBookNames,
          initialElementId: element.id,
          onNavigateToPassage: verse,
        );
      case ElementKind.walkthrough:
        final view = walkViewOf(element);
        if (view == null) {
          WalkthroughIndexPage.open(
            context,
            useEnglishBookNames: _englishBookNames,
            onNavigateToPassage: verse,
          );
        } else {
          WalkthroughPage.open(
            context,
            view.model,
            useEnglishBookNames: _englishBookNames,
            onNavigateToPassage: verse,
            initialStation: view.station,
            initialCamera: view.camera,
            initialHidden: view.hidden,
            initialNight: view.night,
          );
        }
      case ElementKind.walkItem:
        final item = walkItemOf(element);
        if (item == null) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(content: Text('${element.label} cannot be opened here')),
          );
        } else {
          WalkItemPage.open(
            context,
            item.model,
            item.part,
            orbit: item.orbit,
            useEnglishBookNames: _englishBookNames,
            onNavigateToPassage: verse,
          );
        }
      case ElementKind.journey:
        PlacesPage.open(
          context,
          useEnglishBookNames: _englishBookNames,
          ntSyriac: _ntSyriac,
          ntGreek: _ntGreek,
          onNtGreekChanged: _setNtGreek,
          bookmarks: _nameBookmarks,
          initialJourneyElementId: element.id,
          onNavigateToPassage: verse,
        );
      case ElementKind.sequence:
        _openBibleTimeline();
      case ElementKind.study:
        if (widget.studyStore.workspaces.any((w) => w.id == element.id)) {
          _popToReader();
          _selectStudyWorkspace(element.id);
          if (!_studyWorkspaceVisible) _toggleStudyWorkspacePanel();
        } else {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(content: Text('The study ${element.label} is gone')),
          );
        }
      case ElementKind.event || ElementKind.parallel || null:
        final passage = element.passage;
        if (passage != null) {
          _popToReader();
          _openPassageOf(passage);
        } else if (element.knownKind == ElementKind.event) {
          _openBibleTimeline();
        } else {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(content: Text('${element.label} cannot be opened here')),
          );
        }
    }
  }

  /// Close the pages over the reader, so what opens shows in it.
  void _popToReader() {
    final route = ModalRoute.of(context);
    if (route != null) Navigator.of(context).popUntil((r) => r == route);
  }

  /// Link [note] into a study: the active one, or with several, the one
  /// chosen.
  Future<void> _addCommentaryToStudy(CommentaryNote note) async {
    final workspaces = widget.studyStore.workspaces;
    StudyWorkspace? workspace;
    if (workspaces.length > 1) {
      final active = _activeStudyWorkspace;
      final id = await showDialog<String>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          title: const Text('Add to study'),
          children: [
            for (final w in [
              ?active,
              ...workspaces.where((w) => w.id != active?.id),
            ])
              SimpleDialogOption(
                onPressed: () => Navigator.pop(dialogContext, w.id),
                child: Row(
                  children: [
                    Expanded(child: Text(w.name)),
                    if (w.linksCommentary(note.id))
                      const Icon(Icons.check, size: 18),
                  ],
                ),
              ),
          ],
        ),
      );
      if (id == null || !mounted) return;
      workspace = workspaces.where((w) => w.id == id).firstOrNull;
    } else {
      workspace = await _ensureStudyWorkspace();
    }
    if (workspace == null || !mounted) return;
    final current =
        widget.studyStore.workspaces
            .where((w) => w.id == workspace!.id)
            .firstOrNull ??
        workspace;
    final already = current.linksCommentary(note.id);
    if (!already) {
      _replaceStudyWorkspace(
        current.putNote(
          StudyNote(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            text: note.text,
            commentaryId: note.id,
          ),
        ),
      );
    }
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(
          already ? 'Already in ${current.name}' : 'Added to ${current.name}',
        ),
      ),
    );
  }

  /// The chapter context of the chapter at the top of the reader. With
  /// [onClose] it is docked: closing hides it, and a linked verse opens in
  /// the reader beside it rather than in place of a sheet.
  Widget _chapterContextSheet({VoidCallback? onClose}) => ChapterContextSheet(
    bookIndex: _bookIndex,
    chapter: _chapter,
    initialTab: _chapterContextTab,
    onTabChanged: (tab) => _chapterContextTab = tab,
    initialScope: _chapterContextScope,
    onScopeChanged: (scope) => _chapterContextScope = scope,
    initialRange: _chapterContextRange,
    onRangeChanged: (range) => _chapterContextRange = range,
    initialWordsView: _chapterWordsView,
    onWordsViewChanged: (view) => _chapterWordsView = view,
    // A word opens in its own pane, in place of a sheet.
    onOpenWord: (word) {
      if (onClose == null) Navigator.of(context).maybePop();
      _showWordInfo(
        word.surface,
        _bookIndex,
        word.chapter,
        word.verse,
        position: word.position,
        root: word.root,
      );
    },
    onClose: onClose,
    useEnglishBookNames: _englishBookNames,
    ntSyriac: _ntSyriac,
    ntGreek: _ntGreek,
    onNtGreekChanged: _setNtGreek,
    bookmarks: _nameBookmarks,
    onNavigateToPassage: (book, chapter, verse) =>
        _navigateTo(book, chapter, verse: verse),
    commentaryStore: widget.commentaryStore,
    commentaryBuilder: (context, first, last) => CommentaryPanel(
      store: widget.commentaryStore,
      bookIndex: _bookIndex,
      chapter: first,
      lastChapter: last,
      showTitle: false,
      useEnglishBookNames: _englishBookNames,
      onAdd: () => _addCommentary(_currentStudyPassage),
      onAction: _onCommentaryAction,
      // A note's element opens in the reader, in place of a sheet.
      onOpen: (element) {
        if (onClose == null) Navigator.of(context).maybePop();
        _openElement(element);
      },
      onBrowse: () {
        if (onClose == null) Navigator.of(context).maybePop();
        _browseCommentary();
      },
    ),
    crossReferencesBuilder: (context, first, last) => CrossReferencesPanel(
      book: _bookIndex + 1,
      chapter: _chapter,
      chapterSpan: (first, last),
      useEnglishBookNames: _englishBookNames,
      ntSyriac: _ntSyriac,
      ntGreek: _ntGreek,
      onNtGreekChanged: _setNtGreek,
      isLinkBookmarked: _isStudyLinkBookmarked,
      onToggleLinkBookmark: _toggleStudyLinkBookmark,
      minScore: _crossReferenceMinScore,
      onMinScoreChanged: _setCrossReferenceMinScore,
      // A linked verse opens in the reader, in place of a sheet.
      onNavigateToPassage: (book, chapter, verse) {
        if (onClose == null) Navigator.of(context).maybePop();
        _navigateTo(book, chapter, verse: verse);
      },
      sendVerseTextsRequest: widget.sendVerseTextsRequest,
      sendQuotationsRequest: widget.sendQuotationsRequest,
      sendThematicOverviewRequest: widget.sendThematicOverviewRequest,
      sendProphecyOverviewRequest: widget.sendProphecyOverviewRequest,
    ),
  );

  Future<void> _showStudyWorkspaceSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.82,
          child: StudyWorkspacePanel(
            workspaces: _studyWorkspaces,
            activeWorkspace: _activeStudyWorkspace,
            standards: standardStudies,
            viewed: widget.studyStore.viewed,
            onViewStandard: (standard) {
              _viewStandardStudy(standard);
              setSheetState(() {});
            },
            onCopyViewed: () async {
              await _copyViewedStudy();
              if (sheetContext.mounted) setSheetState(() {});
            },
            onSyncTalk: talkFilesSupported
                ? () async {
                    await _syncStudyTalk();
                    if (sheetContext.mounted) setSheetState(() {});
                  }
                : null,
            onChooseTalkFile: talkFilesSupported
                ? () async {
                    await _syncStudyTalk(choose: true);
                    if (sheetContext.mounted) setSheetState(() {});
                  }
                : null,
            onSetInTalk: (id, include) {
              _setInTalk(id, include);
              setSheetState(() {});
            },
            currentPassage: _currentStudyPassage,
            useEnglishBookNames: _englishBookNames,
            onCreate: () async {
              await _createStudyWorkspace(offerStandard: true);
              setSheetState(() {});
            },
            onSelect: (id) {
              _selectStudyWorkspace(id);
              _refreshLoadedChaptersForStudyRoots();
              setSheetState(() {});
            },
            onRename: () async {
              await _renameStudyWorkspace();
              setSheetState(() {});
            },
            onDelete: () async {
              await _deleteStudyWorkspace();
              setSheetState(() {});
            },
            onToggleHighlights: (enabled) {
              _toggleStudyHighlights(enabled);
              setSheetState(() {});
            },
            onCreateGroup: (parentId) async {
              await _createStudyGroup(parentId);
              setSheetState(() {});
            },
            onEditGroup: (group) async {
              await _editStudyGroup(group);
              setSheetState(() {});
            },
            onDeleteGroup: (group) async {
              await _deleteStudyGroup(group);
              setSheetState(() {});
            },
            onBookmarkCurrent: (groupId) async {
              await _bookmarkCurrentStudyPassage(groupId);
              if (sheetContext.mounted) setSheetState(() {});
            },
            onOpenPassage: (passage) {
              Navigator.pop(sheetContext);
              _navigateTo(
                passage.bookIndex,
                passage.chapter,
                verse: passage.wholeChapter ? null : passage.verse,
              );
            },
            onEditQuotation: (passage) async {
              await _editStudyQuotation(passage);
              if (sheetContext.mounted) setSheetState(() {});
            },
            onEditPassage: (passage) async {
              await _editStudyPassage(passage);
              if (sheetContext.mounted) setSheetState(() {});
            },
            onUpdatePassage: (passage) {
              _updateStudyPassage(passage);
              setSheetState(() {});
            },
            onRemovePassage: (passage) {
              _removeStudyPassage(passage);
              setSheetState(() {});
            },
            onEditWord: (word) async {
              await _editStudyWord(word);
              setSheetState(() {});
            },
            onUpdateWord: (word) {
              _updateStudyWord(word);
              setSheetState(() {});
            },
            onSwitchWordKind: (word) {
              _switchStudyWordKind(word);
              setSheetState(() {});
            },
            onRemoveWord: (word) {
              _removeStudyWord(word);
              setSheetState(() {});
            },
            onOpenWord: (word) {
              Navigator.pop(sheetContext);
              _openStudyWord(word);
            },
            onCreateNote: (groupId) async {
              await _createStudyNote(groupId);
              setSheetState(() {});
            },
            onEditNote: (note) async {
              await _editStudyNote(note);
              setSheetState(() {});
            },
            onUpdateNote: (note) {
              _updateStudyNote(note);
              setSheetState(() {});
            },
            onRemoveNote: (note) {
              _removeStudyNote(note);
              setSheetState(() {});
            },
            commentaryById: widget.commentaryStore.byId,
            onOpenCommentary: (note) => showCommentaryNote(
              sheetContext,
              note: note,
              useEnglishBookNames: _englishBookNames,
              onOpen: (element) {
                Navigator.pop(sheetContext);
                _openElement(element);
              },
              onAction: _onCommentaryAction,
            ),
            onMoveItem: (item, groupId, index) {
              _moveStudyItem(item, groupId, index);
              setSheetState(() {});
            },
            onOpenLinkVerse: (link, verse) {
              Navigator.pop(sheetContext);
              _navigateTo(verse.bookIndex, verse.chapter, verse: verse.verse);
            },
            onShowLink: (link) {
              Navigator.pop(sheetContext);
              widget.onCrossReferencesRequested(
                link.later.bookIndex,
                link.later.chapter,
                link.later.verse,
              );
            },
            onEditLink: (link) async {
              await _editStudyLink(link);
              if (sheetContext.mounted) setSheetState(() {});
            },
            onUpdateLink: (link) {
              _updateStudyLink(link);
              setSheetState(() {});
            },
            onRemoveLink: (link) {
              _removeStudyLink(link);
              setSheetState(() {});
            },
            onOpenName: (name) {
              Navigator.pop(sheetContext);
              _openStudyName(name);
            },
            onEditName: (name) async {
              await _editStudyName(name);
              if (sheetContext.mounted) setSheetState(() {});
            },
            onRemoveName: (name) {
              _removeStudyName(name);
              setSheetState(() {});
            },
            onOpenElement: (element) {
              Navigator.pop(sheetContext);
              _openElement(element);
            },
            onEditElement: (element) async {
              await _editStudyElement(element);
              if (sheetContext.mounted) setSheetState(() {});
            },
            onRemoveElement: (element) {
              _removeStudyElement(element);
              setSheetState(() {});
            },
            onAddElement: (element) {
              _addStudyElement(element);
              setSheetState(() {});
            },
            onToggleHeadings: (enabled) {
              _toggleStudyHeadings(enabled);
              setSheetState(() {});
            },
            onCreateSection: (parentId) async {
              await _createStudySection(parentId);
              if (sheetContext.mounted) setSheetState(() {});
            },
            onEditSection: (section) async {
              await _editStudySection(section);
              if (sheetContext.mounted) setSheetState(() {});
            },
            onUpdateSection: (section) {
              _updateStudySection(section);
              setSheetState(() {});
            },
            onDeleteSection: (section) async {
              await _deleteStudySection(section);
              if (sheetContext.mounted) setSheetState(() {});
            },
            onOpenSection: (section) {
              Navigator.pop(sheetContext);
              _openStudySection(section);
            },
            onToggleTimelineMarkers: (enabled) {
              _toggleStudyTimelineMarkers(enabled);
              setSheetState(() {});
            },
            onCreateTimeline: (parentId) async {
              await _createStudyTimeline(parentId, offerStandard: true);
              if (sheetContext.mounted) setSheetState(() {});
            },
            onEditTimeline: (timeline) async {
              await _editStudyTimeline(timeline);
              if (sheetContext.mounted) setSheetState(() {});
            },
            onDeleteTimeline: (timeline) async {
              await _deleteStudyTimeline(timeline);
              if (sheetContext.mounted) setSheetState(() {});
            },
            onBuildOnTimeline: (timeline) async {
              await _buildOnStudyTimeline(timeline);
              if (sheetContext.mounted) setSheetState(() {});
            },
            onDetachTimeline: (timeline) {
              _detachStudyTimeline(timeline);
              setSheetState(() {});
            },
            onOpenTimeline: (timeline) => _openStudyTimeline(
              timeline,
              onOpenReader: () {
                if (sheetContext.mounted) Navigator.pop(sheetContext);
              },
            ),
            onOpenTimelineCalendar: (timeline) => _openStudyTimeline(
              timeline,
              calendar: true,
              onOpenReader: () {
                if (sheetContext.mounted) Navigator.pop(sheetContext);
              },
            ),
            onCreateTimelineEntry: (timelineId, span) async {
              await _createStudyTimelineEntry(timelineId, span);
              if (sheetContext.mounted) setSheetState(() {});
            },
            onEditTimelineEntry: (entry) async {
              await _editStudyTimelineEntry(entry);
              if (sheetContext.mounted) setSheetState(() {});
            },
            onRemoveTimelineEntry: (entry) {
              _removeStudyTimelineEntry(entry);
              setSheetState(() {});
            },
          ),
        ),
      ),
    );
  }

  Future<void> _showReadingPlan() async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => ListenableBuilder(
        listenable: _readingPlansVersion,
        builder: (ctx, _) => StatefulBuilder(
          builder: (ctx, setSheetState) => _ReadingPlanSheet(
            plans: _readingPlans,
            christadelphianReadings: christadelphianReadingsFor(DateTime.now()),
            useEnglishBookNames: _englishBookNames,
            onChooseBook: () {
              Navigator.pop(ctx);
              _choosePlanBook();
            },
            onOpenNext: (plan) {
              Navigator.pop(ctx);
              final chapter = plan.nextChapter;
              if (chapter != null) _navigateTo(plan.bookIndex, chapter);
            },
            onEdit: (plan) async {
              final position = await _choosePlanPosition(ctx, plan);
              if (position == null) return;
              setState(() => plan.setNextChapter(position));
              setSheetState(() {});
              _saveReadingPlanChange(
                SetReadingPlanNext(book: plan.bookIndex, nextChapter: position),
              );
            },
            onClear: (plan) async {
              final confirmed = await _confirmRemovePlan(ctx, plan);
              if (confirmed != true) return;
              setState(() => _readingPlans.remove(plan));
              setSheetState(() {});
              _saveReadingPlanChange(RemoveReadingPlan(book: plan.bookIndex));
            },
            onOpenChristadelphianReading: (reading) {
              Navigator.pop(ctx);
              _navigateTo(
                reading.bookIndex,
                reading.chapter,
                verse: reading.verse,
              );
            },
          ),
        ),
      ),
    );
  }

  Future<bool?> _confirmRemovePlan(BuildContext ctx, _ReadingPlan plan) {
    final book = kBooks[plan.bookIndex];
    return showDialog<bool>(
      context: ctx,
      builder: (dialogCtx) => AlertDialog(
        title: Text(
          'Remove ${bookDisplayName(plan.bookIndex, useEnglish: _englishBookNames)}?',
        ),
        content: Text(
          'Your progress (${plan.completedCount} of ${book.chapters} '
          'chapters) will be lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogCtx).colorScheme.error,
              foregroundColor: Theme.of(dialogCtx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  /// Lets the user pick the plan's position: returns the chapter to read
  /// next (1-based), `book.chapters + 1` for "mark all read", or null if
  /// cancelled.
  Future<int?> _choosePlanPosition(BuildContext ctx, _ReadingPlan plan) {
    final book = kBooks[plan.bookIndex];
    return showDialog<int>(
      context: ctx,
      builder: (dialogCtx) {
        final theme = Theme.of(dialogCtx);
        return AlertDialog(
          title: Text(
            bookDisplayName(plan.bookIndex, useEnglish: _englishBookNames),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tap the chapter you want to read next. Earlier chapters '
                    'are marked as read.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (var chapter = 1; chapter <= book.chapters; chapter++)
                        _PlanChapterChip(
                          chapter: chapter,
                          isNext: plan.nextChapter == chapter,
                          isCompleted: plan.isCompleted(chapter),
                          onTap: () => Navigator.pop(dialogCtx, chapter),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, book.chapters + 1),
              child: const Text('Mark all read'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _choosePlanBook() async {
    final result = await showModalBottomSheet<int>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => BookSelectorSheet(
        currentIndex: _bookIndex,
        useEnglishBookNames: _englishBookNames,
      ),
    );
    if (result == null) return;
    if (_readingPlans.any((plan) => plan.bookIndex == result)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${bookDisplayName(result, useEnglish: _englishBookNames)} '
              'is already in your plan.',
            ),
          ),
        );
      }
      return;
    }
    setState(() {
      _readingPlans.add(_ReadingPlan(bookIndex: result));
    });
    _saveReadingPlanChange(AddReadingPlan(book: result));
  }

  void _completePlanChapter(_ReadingPlan plan) {
    final chapter = plan.nextChapter;
    if (chapter == null) return;
    setState(() => plan.completeChapter(chapter));
    _saveReadingPlanChange(
      CompleteReadingChapter(
        book: plan.bookIndex,
        chapter: chapter,
        completedEpoch: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      ),
    );
    final nextChapter = plan.nextChapter;
    if (nextChapter != null) {
      _navigateTo(plan.bookIndex, nextChapter);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${bookDisplayName(plan.bookIndex, useEnglish: _englishBookNames)} '
            'complete!',
          ),
        ),
      );
    }
  }

  void _navigateTo(int bookIndex, int chapter, {int? verse}) {
    if (!_navigatingHistory) {
      if (_historyIndex < _history.length - 1) {
        _history.removeRange(_historyIndex + 1, _history.length);
      }
      _history.add(
        _PassageRef(bookIndex: bookIndex, chapter: chapter, verse: verse),
      );
      if (_history.length > 10) _history.removeAt(0);
      _historyIndex = _history.length - 1;
      _sessionBackSteps = math.min(_sessionBackSteps + 1, _historyIndex);
    }
    setState(() {
      _pendingVerse = verse;
      _pendingVerseUnselected = false;
      _visibleVerse = verse ?? 1;
    });
    widget.onWorkspaceTilesChanged();
    _startAt(bookIndex, chapter);
    _saveHistory();
    widget.onPassageChanged();
  }

  void _goBack() {
    if (!_canGoBack) return;
    _historyIndex--;
    if (_sessionBackSteps > 0) _sessionBackSteps--;
    final ref = _history[_historyIndex];
    _navigatingHistory = true;
    _navigateTo(ref.bookIndex, ref.chapter, verse: ref.verse);
    _navigatingHistory = false;
  }

  void _goForward() {
    if (!_canGoForward) return;
    _historyIndex++;
    _sessionBackSteps++;
    final ref = _history[_historyIndex];
    _navigatingHistory = true;
    _navigateTo(ref.bookIndex, ref.chapter, verse: ref.verse);
    _navigatingHistory = false;
  }

  void _startAt(int bookIndex, int chapter) {
    setState(() {
      _sections.clear();
      _pendingFetches.clear();
      _prefetches.clear();
      for (final timeout in _fetchTimeouts.values) {
        timeout.cancel();
      }
      _fetchTimeouts.clear();
      _centerIndex = 0;
      _lastChromeScrollPixels = null;
      _chromeScrollDelta = 0;
      _bookIndex = bookIndex;
      _chapter = chapter;
      _initialLoading = true;
      _loadingNext = false;
      _loadingPrev = false;
      _selectedBook = null;
      _selectedChapter = null;
      _selectedVerse = null;
    });
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
    _savePrefs();
    _fetchChapter(bookIndex, chapter);
  }

  _ChapterRequest _chapterRequest(int bookIndex, int chapter) => (
    bookIndex + 1,
    chapter,
    _isSyriac(bookIndex),
    _isGreek(bookIndex),
    _glossInterlinear,
    _morphologyInterlinear,
    _highlightProperNames,
    _studyWorkspaceVisible ||
        (_activeStudyWorkspace?.words.any(
              (word) => word.highlightEnabled && word.root.isNotEmpty,
            ) ??
            false),
  );

  void _cacheChapter(_ChapterRequest key, List<VerseEntry> verses) {
    _chapterCache.remove(key);
    _chapterCache[key] = List<VerseEntry>.of(verses);
    while (_chapterCache.length > _chapterCacheLimit) {
      _chapterCache.remove(_chapterCache.keys.first);
    }
  }

  List<VerseEntry>? _cachedChapter(_ChapterRequest key) {
    final verses = _chapterCache.remove(key);
    if (verses != null) _chapterCache[key] = verses;
    return verses;
  }

  void _fetchChapter(
    int bookIndex,
    int chapter, {
    bool prefetch = false,
    bool force = false,
  }) {
    final key = _chapterRequest(bookIndex, chapter);
    if (_pendingFetches.contains(key)) {
      if (!prefetch) _prefetches.remove(key);
      return;
    }
    if (!force &&
        _sections.any(
          (s) => s.bookIndex == bookIndex && s.chapter == chapter,
        )) {
      return;
    }
    final cached = _cachedChapter(key);
    if (cached != null) {
      if (!prefetch) _acceptChapter(bookIndex, chapter, cached, key);
      return;
    }
    _pendingFetches.add(key);
    _lateFetches.remove(key);
    if (prefetch) _prefetches.add(key);
    _fetchTimeouts[key] = Timer(const Duration(seconds: 10), () {
      _fetchTimeouts.remove(key);
      if (!_pendingFetches.remove(key)) return;
      final wasPrefetch = _prefetches.remove(key);
      _lateFetches[key] = wasPrefetch;
      if (!mounted || wasPrefetch) return;
      setState(() {
        _initialLoading = false;
        _loadingPrev = false;
        _loadingNext = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Could not load this chapter.'),
          action: SnackBarAction(
            label: 'Retry',
            onPressed: () => _fetchChapter(bookIndex, chapter),
          ),
        ),
      );
    });
    final request = GetChapter(
      book: bookIndex + 1,
      chapter: chapter,
      syriac: _isSyriac(bookIndex),
      greek: _isGreek(bookIndex),
      includeGlosses: _glossInterlinear,
      includeMorphology: _morphologyInterlinear,
      includeNames: _highlightProperNames,
      includeRoots: key.$8,
    );
    final send = widget.sendChapterRequest;
    if (send != null) {
      send(request);
    } else {
      request.sendSignalToRust();
    }
  }

  void _refreshLoadedOtChapters() {
    // Chapters cached or prefetched outside the window hold the old gloss too,
    // and so may any reply still on its way.
    _chapterCache.clear();
    _staleFetches
      ..addAll(_pendingFetches)
      ..addAll(_lateFetches.keys);
    for (final section in List<_Section>.of(_sections)) {
      if (section.bookIndex >= 39) continue;
      _fetchChapter(section.bookIndex, section.chapter, force: true);
    }
  }

  void _scheduleScrollToVerse(_Section section, int verse) {
    final verseIdx = section.verses.indexWhere((v) => v.verse == verse);
    if (verseIdx <= 0) {
      // First verse is already at the top after navigation; nothing to do.
      _targetVerseKey = null;
      return;
    }
    _attemptScrollToVerse(section, verseIdx, retriesLeft: 3);
  }

  /// Where the verses of [section] start, and how far they extend, in scroll
  /// offsets. Null while none of its rows is built, or when it lies above the
  /// center, whose verses grow the other way.
  ({double start, double extent})? _verseSpan(_Section section) {
    if (_sections.indexOf(section) < _centerIndex) return null;
    for (final key in section.verseKeys.values) {
      final sliver = key.currentContext
          ?.findAncestorRenderObjectOfType<RenderSliverPadding>();
      final geometry = sliver?.geometry;
      if (sliver == null || geometry == null) continue;
      return (
        start:
            _scrollController.position.pixels - sliver.constraints.scrollOffset,
        extent: geometry.scrollExtent,
      );
    }
    return null;
  }

  void _attemptScrollToVerse(
    _Section section,
    int verseIdx, {
    required int retriesLeft,
  }) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_pagedLayout) {
        _revealPagedVerse(
          section.bookIndex,
          section.chapter,
          section.verses[verseIdx].verse,
        );
        _targetVerseKey = null;
        return;
      }
      final ctx = _targetVerseKey?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
        _targetVerseKey = null;
        return;
      }
      if (retriesLeft <= 0) {
        _targetVerseKey = null;
        return;
      }
      // Verse not yet built; jump proportionally within the chapter's own
      // verses (Flutter extrapolates their extent from laid-out items, so it
      // improves each retry). The whole scroll extent would also count any
      // chapter appended after it.
      final span = _scrollController.hasClients ? _verseSpan(section) : null;
      if (span != null) {
        final position = _scrollController.position;
        final offset =
            span.start + verseIdx / section.verses.length * span.extent;
        _scrollController.jumpTo(
          offset.clamp(position.minScrollExtent, position.maxScrollExtent),
        );
      }
      _attemptScrollToVerse(section, verseIdx, retriesLeft: retriesLeft - 1);
    });
  }

  void _onScroll() {
    // Scroll listeners run before layout; measure the final visible content
    // once the frame has laid out, including any changes to the reader chrome.
    if (!_passageUpdateScheduled) {
      _passageUpdateScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _passageUpdateScheduled = false;
        _updateCurrentPassage();
      });
    }
    if (!_scrollController.hasClients || _sections.isEmpty) return;
    final position = _scrollController.position;
    final previousPixels = _lastChromeScrollPixels;
    _lastChromeScrollPixels = position.pixels;
    if (previousPixels != null) {
      final delta = position.pixels - previousPixels;
      if (_chromeScrollDelta != 0 &&
          delta != 0 &&
          _chromeScrollDelta.sign != delta.sign) {
        _chromeScrollDelta = 0;
      }
      _chromeScrollDelta += delta;
      // Columns would reflow if the chrome moved: it stays while paged.
      if (_pagedLayout) {
        _chromeScrollDelta = 0;
      } else if (_chromeScrollDelta > 24) {
        widget.onScrollChromeChanged(true);
        _chromeScrollDelta = 0;
      } else if (_chromeScrollDelta < -24) {
        widget.onScrollChromeChanged(false);
        _chromeScrollDelta = 0;
      }
    }
    final triggerDistance = _edgeTriggerDistance(position);
    // Content above the center sliver lives at negative offsets, so the top
    // trigger is relative to minScrollExtent rather than zero.
    if (!_loadingPrev &&
        position.pixels <= position.minScrollExtent + triggerDistance) {
      _maybeLoadPrev();
    }
    if (!_loadingNext &&
        position.pixels >= position.maxScrollExtent - triggerDistance) {
      _maybeLoadNext();
    }
  }

  KeyEventResult _handleReaderKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape && _choice.active) {
      _finishSelection();
      return KeyEventResult.handled;
    }
    if (_pagedLayout) {
      final columns = _pagedColumnsShown;
      if (key == LogicalKeyboardKey.arrowLeft) {
        _turnTowardsLeft();
      } else if (key == LogicalKeyboardKey.arrowRight) {
        _turnTowardsRight();
      } else if (key == LogicalKeyboardKey.arrowDown) {
        _turnColumns(1);
      } else if (key == LogicalKeyboardKey.arrowUp) {
        _turnColumns(-1);
      } else if (key == LogicalKeyboardKey.pageDown ||
          key == LogicalKeyboardKey.space) {
        _turnColumns(columns);
      } else if (key == LogicalKeyboardKey.pageUp) {
        _turnColumns(-columns);
      } else {
        return KeyEventResult.ignored;
      }
      return KeyEventResult.handled;
    }
    if (!_scrollController.hasClients) return KeyEventResult.ignored;
    final distance = key == LogicalKeyboardKey.arrowUp
        ? -verseRowScrollExtent(fontSize: _fontSize, fontFamily: _fontFamily)
        : key == LogicalKeyboardKey.arrowDown
        ? verseRowScrollExtent(fontSize: _fontSize, fontFamily: _fontFamily)
        : key == LogicalKeyboardKey.pageUp
        ? -_scrollController.position.viewportDimension * 0.9
        : key == LogicalKeyboardKey.pageDown
        ? _scrollController.position.viewportDimension * 0.9
        : null;
    if (distance == null) return KeyEventResult.ignored;

    final position = _scrollController.position;
    final target = (position.pixels + distance).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.arrowDown) {
      _scrollController.jumpTo(target);
    } else {
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    }
    return KeyEventResult.handled;
  }

  (int, int)? _nextChapterAfter(int bookIndex, int chapter) {
    var nextBook = bookIndex;
    var nextChapter = chapter + 1;
    if (nextChapter > kBooks[nextBook].chapters) {
      nextBook++;
      nextChapter = 1;
    }
    return nextBook < kBooks.length ? (nextBook, nextChapter) : null;
  }

  (int, int)? _previousChapterBefore(int bookIndex, int chapter) {
    var previousBook = bookIndex;
    var previousChapter = chapter - 1;
    if (previousChapter < 1) {
      previousBook--;
      if (previousBook < 0) return null;
      previousChapter = kBooks[previousBook].chapters;
    }
    return (previousBook, previousChapter);
  }

  void _prefetchAdjacentChapters(int bookIndex, int chapter) {
    final previous = _previousChapterBefore(bookIndex, chapter);
    if (previous != null) {
      _fetchChapter(previous.$1, previous.$2, prefetch: true);
    }
    final next = _nextChapterAfter(bookIndex, chapter);
    if (next != null) _fetchChapter(next.$1, next.$2, prefetch: true);
  }

  void _maybeLoadNext() {
    if (_sections.isEmpty) return;
    final last = _sections.last;
    final next = _nextChapterAfter(last.bookIndex, last.chapter);
    if (next == null) return;
    // Chapters join the paged columns ahead of the reading, unseen.
    if (_pagedLayout) {
      _loadingNext = true;
    } else {
      setState(() => _loadingNext = true);
    }
    _fetchChapter(next.$1, next.$2);
  }

  void _maybeLoadPrev() {
    if (_sections.isEmpty) return;
    final first = _sections.first;
    final previous = _previousChapterBefore(first.bookIndex, first.chapter);
    if (previous == null) return;
    if (_pagedLayout) {
      _loadingPrev = true;
    } else {
      setState(() => _loadingPrev = true);
    }
    _fetchChapter(previous.$1, previous.$2);
  }

  /// The chapter the paged view's first column is in, and the verse it
  /// opens with.
  ({_Section section, int? verse})? _pagedPassage() {
    final place = _paged.starts.firstOrNull ?? _paged.place;
    final item = place == null ? null : _pagedItem(place.id);
    if (item == null) return null;
    final verses = item.section.verses;
    if (verses.isEmpty) return (section: item.section, verse: null);
    final index = (item.child - 1).clamp(0, verses.length - 1);
    return (section: item.section, verse: verses[index].verse);
  }

  void _updateCurrentPassage() {
    if (!mounted || _sections.isEmpty) return;
    final paged = _pagedLayout ? _pagedPassage() : null;
    if (_pagedLayout && paged == null) return;
    final viewport = _pagedLayout
        ? null
        : _scrollViewKey.currentContext?.findRenderObject() as RenderBox?;
    if (!_pagedLayout && (viewport == null || !viewport.attached)) return;
    final readingLine = viewport == null
        ? 0.0
        : viewport.localToGlobal(Offset.zero).dy + 8;
    _Section? visibleSection = paged?.section;
    for (int i = _sections.length - 1; paged == null && i >= 0; i--) {
      final ctx = _sections[i].key.currentContext;
      final box = ctx?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) continue;
      if (box.localToGlobal(Offset.zero).dy <= readingLine) {
        visibleSection = _sections[i];
        break;
      }
    }
    if (visibleSection == null) return;

    // Lazy slivers can keep children from adjacent chapters mounted while
    // scrolling. Resolve the chapter from its divider first, then inspect only
    // that chapter's verse rows; otherwise a retained neighbour can make the
    // indicator alternate between books at a boundary.
    ({int verse, double y})? firstVisibleVerse = paged?.verse == null
        ? null
        : (verse: paged!.verse!, y: 0);
    for (final entry
        in paged == null ? visibleSection.verses : const <VerseEntry>[]) {
      final ctx = visibleSection.verseKeys[entry.verse]?.currentContext;
      final box = ctx?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) continue;
      final y = box.localToGlobal(Offset.zero).dy;
      if (y + box.size.height <= readingLine) continue;
      if (firstVisibleVerse == null || y < firstVisibleVerse.y) {
        firstVisibleVerse = (verse: entry.verse, y: y);
      }
    }
    final book = visibleSection.bookIndex;
    final chapter = visibleSection.chapter;
    final verse = firstVisibleVerse?.verse ?? _visibleVerse;
    if (_bookIndex == book && _chapter == chapter && _visibleVerse == verse) {
      return;
    }
    setState(() {
      _bookIndex = book;
      _chapter = chapter;
      _visibleVerse = verse;
      if (_historyIndex >= 0 && _historyIndex < _history.length) {
        _history[_historyIndex] = _PassageRef(
          bookIndex: book,
          chapter: chapter,
          verse: verse,
        );
      }
    });
    _positionSaveTimer?.cancel();
    _positionSaveTimer = Timer(const Duration(milliseconds: 250), () {
      _savePrefs();
      _saveHistory();
    });
    widget.onPassageChanged();
  }

  void _apologeticsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _positionSaveTimer?.cancel();
    ApologeticsStore.instance.removeListener(_apologeticsChanged);
    GamesStore.instance.removeListener(_apologeticsChanged);
    adminModeChanges.removeListener(_apologeticsChanged);
    _chant?.dispose();
    _scrollController.dispose();
    _paged.dispose();
    _sub?.cancel();
    _lexiconOverrideSub?.cancel();
    _syntaxSub?.cancel();
    _readingPlansSub?.cancel();
    _readingPlansVersion.dispose();
    _translationSub?.cancel();
    widget.studyStore.removeListener(_onStudyStoreChanged);
    widget.commentaryStore.removeListener(_onCommentaryChanged);
    widget.passageChoice.removeListener(_onCommentaryChanged);
    for (final timeout in _fetchTimeouts.values) {
      timeout.cancel();
    }
    super.dispose();
  }

  Future<void> _showBookSelector() async {
    final result = await showModalBottomSheet<int>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => BookSelectorSheet(
        currentIndex: _bookIndex,
        useEnglishBookNames: _englishBookNames,
      ),
    );
    if (result == null || result == _bookIndex) return;
    int newChapter = 1;
    if (kBooks[result].chapters > 1) {
      if (!mounted) return;
      final picked = await showModalBottomSheet<int>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        builder: (ctx) =>
            ChapterSelectorSheet(total: kBooks[result].chapters, current: 1),
      );
      newChapter = picked ?? 1;
    }
    _navigateTo(result, newChapter);
  }

  Future<void> _selectChapter() async {
    final result = await showModalBottomSheet<int>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => ChapterSelectorSheet(
        total: kBooks[_bookIndex].chapters,
        current: _chapter,
      ),
    );
    if (result != null && result != _chapter) {
      _navigateTo(_bookIndex, result);
    }
  }

  void _showWordInfo(
    String word,
    int bookIndex,
    int chapter,
    int verse, {
    String? readerGloss,
    int? position,
    String root = '',
    bool newPane = false,
  }) {
    final selected = _SelectedWord(
      word: word,
      bookIndex: bookIndex,
      chapter: chapter,
      verse: verse,
      position: position,
      root: root,
      readerGloss: readerGloss,
      greek: _isGreek(bookIndex),
    );
    widget.onWordInfoRequested(selected, newPane: newPane);
  }

  /// A verse's syntax tree, in a sheet over the reader. Tapping a word in it
  /// closes the sheet and shows the word's details.
  Future<void> _showSyntax(int bookIndex, int chapter, int verse) =>
      showSyntaxSheet(
        context,
        book: bookIndex + 1,
        chapter: chapter,
        verse: verse,
        title:
            '${bookDisplayName(bookIndex, useEnglish: _englishBookNames)} '
            '$chapter:$verse',
        initialView: _syntaxView,
        fontFamily: _fontFamily,
        onViewChanged: (view) {
          setState(() => _syntaxView = view);
          _savePrefs();
        },
        onWordTap: (word, position, gloss) {
          Navigator.of(context).pop();
          _showWordInfo(
            word,
            bookIndex,
            chapter,
            verse,
            readerGloss: gloss.isEmpty ? null : gloss,
            position: position,
          );
        },
        sendRequest: widget.sendSyntaxTreesRequest,
        sendVerseTextsRequest: widget.sendVerseTextsRequest,
      );

  /// A word's long-press (or secondary-click) menu: open it in the active word
  /// pane or a new one, or bookmark it in the active study.
  /// A verse's menu, from a long press or a secondary click on its number:
  /// its cross references, or the chapter's.
  Future<void> _showVerseMenu(
    int bookIndex,
    int chapter,
    int verse,
    Offset globalPosition,
  ) async {
    final verseParallels = _gospelParallels.atVerse(
      bookIndex + 1,
      chapter,
      verse,
    );
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final at = overlay.globalToLocal(globalPosition);
    final theme = Theme.of(context);
    final action = await showMenu<_VerseMenuAction>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(at.dx, at.dy, 0, 0),
        Offset.zero & overlay.size,
      ),
      items: [
        PopupMenuItem(
          enabled: false,
          height: 36,
          child: Text(
            '${bookDisplayName(bookIndex, useEnglish: _englishBookNames)} '
            '$chapter:$verse',
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
        const PopupMenuItem(
          value: _VerseMenuAction.copy,
          child: ListTile(leading: Icon(Icons.copy), title: Text('Copy')),
        ),
        const PopupMenuItem(
          value: _VerseMenuAction.share,
          child: ListTile(leading: Icon(Icons.share), title: Text('Share')),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: _VerseMenuAction.crossReferences,
          child: ListTile(
            leading: Icon(Icons.link),
            title: Text('Cross references'),
          ),
        ),
        const PopupMenuItem(
          value: _VerseMenuAction.chapterCrossReferences,
          child: ListTile(
            leading: Icon(Icons.format_list_bulleted),
            title: Text('Chapter cross references'),
          ),
        ),
        if (verseParallels.isNotEmpty)
          const PopupMenuItem(
            value: _VerseMenuAction.parallels,
            child: ListTile(
              leading: Icon(Icons.view_column_outlined),
              title: Text('Parallel accounts'),
            ),
          ),
        // The trees cover the Hebrew Bible only.
        if (bookIndex < 39)
          const PopupMenuItem(
            value: _VerseMenuAction.syntax,
            child: ListTile(
              leading: Icon(Icons.lan_outlined),
              title: Text('Syntax'),
            ),
          ),
        if (bookIndex < 39) ...[
          const PopupMenuItem(
            value: _VerseMenuAction.singVerse,
            child: ListTile(
              leading: Icon(Icons.music_note_outlined),
              title: Text('Sing this verse'),
            ),
          ),
          const PopupMenuItem(
            value: _VerseMenuAction.singOnward,
            child: ListTile(
              leading: Icon(Icons.queue_music),
              title: Text('Sing from here'),
            ),
          ),
        ],
        const PopupMenuItem(
          value: _VerseMenuAction.memoriseChapter,
          child: ListTile(
            leading: Icon(Icons.psychology_outlined),
            title: Text('Memorise this chapter'),
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: _VerseMenuAction.addCommentary,
          child: ListTile(
            leading: Icon(Icons.add_comment_outlined),
            title: Text('Add commentary'),
          ),
        ),
        if (widget.commentaryStore.notes.isNotEmpty)
          const PopupMenuItem(
            value: _VerseMenuAction.linkCommentary,
            child: ListTile(
              leading: Icon(Icons.add_link),
              title: Text('Link to a note'),
            ),
          ),
        const PopupMenuItem(
          value: _VerseMenuAction.addTimelineEvent,
          child: ListTile(
            leading: Icon(Icons.radio_button_checked),
            title: Text('Add timeline event here'),
          ),
        ),
        const PopupMenuItem(
          value: _VerseMenuAction.addTimelineSpan,
          child: ListTile(
            leading: Icon(Icons.linear_scale),
            title: Text('Add timeline span here'),
          ),
        ),
      ],
    );
    if (!mounted) return;
    switch (action) {
      case _VerseMenuAction.copy || _VerseMenuAction.share:
        final element = ElementRef.passage(
          StudyPassage(bookIndex: bookIndex, chapter: chapter, verse: verse),
        );
        if (action == _VerseMenuAction.copy) {
          await copyElement(element);
        } else {
          await shareElement(context, element);
        }
      case _VerseMenuAction.crossReferences:
        widget.onCrossReferencesRequested(bookIndex, chapter, verse);
      case _VerseMenuAction.chapterCrossReferences:
        widget.onCrossReferencesRequested(bookIndex, chapter, null);
      case _VerseMenuAction.parallels:
        _showParallels(
          '${bookDisplayName(bookIndex, useEnglish: _englishBookNames)} '
          '$chapter:$verse',
          bookIndex,
          verseParallels,
        );
      case _VerseMenuAction.syntax:
        await _showSyntax(bookIndex, chapter, verse);
      case _VerseMenuAction.singVerse:
        _sing(bookIndex, chapter, first: verse, last: verse);
      case _VerseMenuAction.singOnward:
        _sing(bookIndex, chapter, first: verse);
      case _VerseMenuAction.memoriseChapter:
        await memoriseChapter(
          context,
          bookIndex,
          chapter,
          greek: _isGreek(bookIndex),
        );
      case _VerseMenuAction.addCommentary:
        await _addCommentary(
          StudyPassage(bookIndex: bookIndex, chapter: chapter, verse: verse),
        );
      case _VerseMenuAction.linkCommentary:
        await _linkToCommentary(
          StudyPassage(bookIndex: bookIndex, chapter: chapter, verse: verse),
        );
      case _VerseMenuAction.addTimelineEvent:
      case _VerseMenuAction.addTimelineSpan:
        await _addStudyTimelineEntryAt(
          bookIndex,
          chapter,
          verse,
          span: action == _VerseMenuAction.addTimelineSpan,
        );
      case null:
        break;
    }
  }

  Future<void> _showWordMenu(
    String word,
    int bookIndex,
    int chapter,
    int verse, {
    required Offset globalPosition,
    String? readerGloss,
    int? position,
    String root = '',
  }) async {
    final workspace = _activeStudyWorkspace;
    final language = bookIndex < 39
        ? StudyWordLanguage.hebrew
        : _isGreek(bookIndex)
        ? StudyWordLanguage.greek
        : StudyWordLanguage.aramaic;
    StudyWord bookmark(StudyWordKind kind) =>
        StudyWord(root: root, surface: word, kind: kind, language: language);
    bool bookmarked(StudyWordKind kind) =>
        workspace?.wordForBookmark(bookmark(kind)) != null;
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final at = overlay.globalToLocal(globalPosition);
    final theme = Theme.of(context);
    final action = await showMenu<_WordMenuAction>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(at.dx, at.dy, 0, 0),
        Offset.zero & overlay.size,
      ),
      items: [
        PopupMenuItem(
          enabled: false,
          height: 36,
          child: Align(
            alignment: _isGreek(bookIndex)
                ? Alignment.centerLeft
                : Alignment.centerRight,
            child: Text(
              word,
              textDirection: _isGreek(bookIndex)
                  ? TextDirection.ltr
                  : TextDirection.rtl,
              style: TextStyle(
                fontFamily: 'Cardo',
                fontFamilyFallback: const ['Noto Serif Hebrew'],
                fontSize: 20,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ),
        const PopupMenuItem(
          value: _WordMenuAction.open,
          child: ListTile(
            leading: Icon(Icons.menu_book_outlined),
            title: Text('Word info'),
          ),
        ),
        const PopupMenuItem(
          value: _WordMenuAction.openNewPane,
          child: ListTile(
            leading: Icon(Icons.library_add_outlined),
            title: Text('Open in new word pane'),
          ),
        ),
        // Only words of one kind, Greek or not, are searched together.
        if (widget.proximity.sourcesOf(greek: _isGreek(bookIndex)).isNotEmpty)
          const PopupMenuItem(
            value: _WordMenuAction.searchNear,
            child: ListTile(
              leading: Icon(Icons.join_inner),
              title: Text(kProximityMenuLabel),
            ),
          ),
        const PopupMenuDivider(),
        if (root.isNotEmpty)
          PopupMenuItem(
            value: _WordMenuAction.bookmarkRoot,
            child: ListTile(
              leading: Icon(
                bookmarked(StudyWordKind.root)
                    ? Icons.bookmark_remove_outlined
                    : Icons.bookmark_add_outlined,
              ),
              title: Text(
                bookmarked(StudyWordKind.root)
                    ? 'Remove root bookmark'
                    : 'Bookmark this root',
              ),
            ),
          ),
        PopupMenuItem(
          value: _WordMenuAction.bookmarkForm,
          child: ListTile(
            leading: Icon(
              bookmarked(StudyWordKind.form)
                  ? Icons.bookmark_remove_outlined
                  : Icons.bookmark_add_outlined,
            ),
            title: Text(
              bookmarked(StudyWordKind.form)
                  ? 'Remove form bookmark'
                  : 'Bookmark this form',
            ),
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: _WordMenuAction.selectWords,
          enabled: position != null,
          child: const ListTile(
            leading: Icon(Icons.add_comment_outlined),
            title: Text('Select words for commentary'),
          ),
        ),
        PopupMenuItem(
          value: _WordMenuAction.addHeading,
          child: ListTile(
            leading: const Icon(Icons.toc),
            title: Text(
              workspace == null ||
                      workspace
                          .sectionsCovering(bookIndex, chapter, verse)
                          .isEmpty
                  ? 'Start a passage summary here'
                  : 'Add heading at $chapter:$verse',
            ),
          ),
        ),
        PopupMenuItem(
          value: _WordMenuAction.addTimelineEntry,
          child: ListTile(
            leading: const Icon(Icons.timeline),
            title: Text('Add to timeline at $chapter:$verse'),
          ),
        ),
      ],
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _WordMenuAction.selectWords:
        if (position != null) {
          _select(
            PassageSelection.word((
              book: bookIndex,
              chapter: chapter,
              verse: verse,
              position: position,
            )),
          );
        }
      case _WordMenuAction.addHeading:
        await _addStudyHeadingAt(bookIndex, chapter, verse);
      case _WordMenuAction.addTimelineEntry:
        await _addStudyTimelineEntryAt(bookIndex, chapter, verse, span: false);
      case _WordMenuAction.open:
      case _WordMenuAction.openNewPane:
      case _WordMenuAction.searchNear:
        if (action == _WordMenuAction.searchNear) {
          widget.proximity.enabled = true;
        }
        _showWordInfo(
          word,
          bookIndex,
          chapter,
          verse,
          readerGloss: readerGloss,
          position: position,
          root: root,
          newPane: action != _WordMenuAction.open,
        );
      case _WordMenuAction.bookmarkRoot:
      case _WordMenuAction.bookmarkForm:
        final kind = action == _WordMenuAction.bookmarkRoot
            ? StudyWordKind.root
            : StudyWordKind.form;
        final wasBookmarked = bookmarked(kind);
        final added = await _toggleStudyWordBookmark(bookmark(kind));
        // Neither added nor removed: no study was chosen to hold it.
        if (!mounted || (!added && !wasBookmarked)) return;
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(
              added
                  ? 'Bookmarked ${kind.name}'
                  : 'Removed ${kind.name} bookmark',
            ),
          ),
        );
    }
  }

  _ResolvedReaderLayout _resolveReaderLayout(double width) {
    switch (_readerLayoutMode) {
      case ReaderLayoutMode.automatic:
        if (width >= 1320) return _ResolvedReaderLayout.threePanel;
        if (width >= 900) return _ResolvedReaderLayout.split;
        return _ResolvedReaderLayout.focus;
      case ReaderLayoutMode.focus:
        return _ResolvedReaderLayout.focus;
      case ReaderLayoutMode.split:
        return width >= 900
            ? _ResolvedReaderLayout.split
            : _ResolvedReaderLayout.focus;
      case ReaderLayoutMode.threePanel:
        if (width >= 1180) return _ResolvedReaderLayout.threePanel;
        if (width >= 900) return _ResolvedReaderLayout.split;
        return _ResolvedReaderLayout.focus;
    }
  }

  Widget _studyWorkspacePanel({VoidCallback? onOpenReader}) =>
      StudyWorkspacePanel(
        workspaces: _studyWorkspaces,
        activeWorkspace: _activeStudyWorkspace,
        standards: standardStudies,
        viewed: widget.studyStore.viewed,
        onViewStandard: _viewStandardStudy,
        onCopyViewed: _copyViewedStudy,
        onSyncTalk: talkFilesSupported ? _syncStudyTalk : null,
        onChooseTalkFile: talkFilesSupported
            ? () => _syncStudyTalk(choose: true)
            : null,
        onSetInTalk: _setInTalk,
        currentPassage: _currentStudyPassage,
        useEnglishBookNames: _englishBookNames,
        onCreate: () => _createStudyWorkspace(offerStandard: true),
        onSelect: (id) {
          _selectStudyWorkspace(id);
          _refreshLoadedChaptersForStudyRoots();
        },
        onRename: _renameStudyWorkspace,
        onDelete: _deleteStudyWorkspace,
        onToggleHighlights: _toggleStudyHighlights,
        onCreateGroup: _createStudyGroup,
        onEditGroup: _editStudyGroup,
        onDeleteGroup: _deleteStudyGroup,
        onBookmarkCurrent: _bookmarkCurrentStudyPassage,
        onOpenPassage: (passage) {
          _navigateTo(
            passage.bookIndex,
            passage.chapter,
            verse: passage.wholeChapter ? null : passage.verse,
          );
          onOpenReader?.call();
        },
        onEditPassage: _editStudyPassage,
        onEditQuotation: _editStudyQuotation,
        onUpdatePassage: _updateStudyPassage,
        onRemovePassage: _removeStudyPassage,
        onEditWord: _editStudyWord,
        onUpdateWord: _updateStudyWord,
        onSwitchWordKind: _switchStudyWordKind,
        onRemoveWord: _removeStudyWord,
        onOpenWord: (word) {
          onOpenReader?.call();
          _openStudyWord(word);
        },
        onCreateNote: _createStudyNote,
        onEditNote: _editStudyNote,
        onUpdateNote: _updateStudyNote,
        onRemoveNote: _removeStudyNote,
        onMoveItem: _moveStudyItem,
        commentaryById: widget.commentaryStore.byId,
        onOpenCommentary: (note) => showCommentaryNote(
          context,
          note: note,
          useEnglishBookNames: _englishBookNames,
          onOpen: (element) {
            _openElement(element);
            if (element.knownKind == ElementKind.passage) onOpenReader?.call();
          },
          onAction: _onCommentaryAction,
        ),
        onOpenLinkVerse: (link, verse) {
          _navigateTo(verse.bookIndex, verse.chapter, verse: verse.verse);
          onOpenReader?.call();
        },
        // The later verse's links, where the bookmarked one is found again.
        onShowLink: (link) => widget.onCrossReferencesRequested(
          link.later.bookIndex,
          link.later.chapter,
          link.later.verse,
        ),
        onEditLink: _editStudyLink,
        onUpdateLink: _updateStudyLink,
        onRemoveLink: _removeStudyLink,
        onOpenName: _openStudyName,
        onEditName: _editStudyName,
        onRemoveName: _removeStudyName,
        onOpenElement: _openElement,
        onEditElement: _editStudyElement,
        onRemoveElement: _removeStudyElement,
        onAddElement: _addStudyElement,
        onToggleHeadings: _toggleStudyHeadings,
        onCreateSection: _createStudySection,
        onEditSection: _editStudySection,
        onUpdateSection: _updateStudySection,
        onDeleteSection: _deleteStudySection,
        onOpenSection: (section) {
          _openStudySection(section);
          onOpenReader?.call();
        },
        onToggleTimelineMarkers: _toggleStudyTimelineMarkers,
        onCreateTimeline: (parentId) =>
            _createStudyTimeline(parentId, offerStandard: true),
        onEditTimeline: _editStudyTimeline,
        onDeleteTimeline: _deleteStudyTimeline,
        onBuildOnTimeline: _buildOnStudyTimeline,
        onDetachTimeline: _detachStudyTimeline,
        onOpenTimeline: (timeline) =>
            _openStudyTimeline(timeline, onOpenReader: onOpenReader),
        onOpenTimelineCalendar: (timeline) => _openStudyTimeline(
          timeline,
          calendar: true,
          onOpenReader: onOpenReader,
        ),
        onCreateTimelineEntry: _createStudyTimelineEntry,
        onEditTimelineEntry: _editStudyTimelineEntry,
        onRemoveTimelineEntry: _removeStudyTimelineEntry,
      );

  Widget _readerSurface() {
    if (_initialLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_sections.isEmpty) return const Center(child: Text('No text found'));
    return Focus(
      autofocus: true,
      onKeyEvent: _handleReaderKey,
      child: Stack(
        children: [
          if (_pagedLayout) _buildPagedView() else _buildScrollView(),
          // Turning a column with the mouse: a button at either edge, shown
          // while the mouse is over that edge.
          if (_pagedLayout) ...[
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: _PageEdgeButton(
                key: const ValueKey('reader-page-left'),
                icon: Icons.chevron_left,
                tooltip: _pagedRtl ? 'Next column' : 'Previous column',
                onPressed: _turnTowardsLeft,
              ),
            ),
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              child: _PageEdgeButton(
                key: const ValueKey('reader-page-right'),
                icon: Icons.chevron_right,
                tooltip: _pagedRtl ? 'Previous column' : 'Next column',
                onPressed: _turnTowardsRight,
              ),
            ),
          ],
          // At the top, clear of notices at the foot of the screen, in the
          // tab last chosen in.
          if (_choice.owner == widget.sessionId)
            if (_selection case final selection?)
              Positioned(
                left: 12,
                right: 12,
                top: 8,
                child: _selectionBar(selection),
              )
            else if (_picking)
              Positioned(left: 12, right: 12, top: 8, child: _pickPrompt()),
          // The paged columns load chapters ahead of the reading, unseen.
          if (_loadingPrev && !_pagedLayout)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(child: LinearProgressIndicator()),
            ),
          if (_loadingNext && !_pagedLayout)
            const Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(child: LinearProgressIndicator()),
            ),
        ],
      ),
    );
  }

  void _handleReaderMenuAction(_ReaderMenuAction action) {
    final layout = widget.tiled
        ? _ResolvedReaderLayout.split
        : _resolveReaderLayout(MediaQuery.sizeOf(context).width);
    switch (action) {
      case _ReaderMenuAction.studyWorkspace:
        if (layout == _ResolvedReaderLayout.focus) {
          _showStudyWorkspaceSheet();
        } else {
          _toggleStudyWorkspacePanel();
        }
      case _ReaderMenuAction.commentary:
        _showCommentary();
      case _ReaderMenuAction.crossReferences:
        _openCrossReferences();
      case _ReaderMenuAction.readingPlan:
        _showReadingPlan();
      case _ReaderMenuAction.places:
        PlacesPage.open(
          context,
          useEnglishBookNames: _englishBookNames,
          ntSyriac: _ntSyriac,
          ntGreek: _ntGreek,
          onNtGreekChanged: _setNtGreek,
          bookmarks: _nameBookmarks,
          onNavigateToPassage: (book, chapter, verse) =>
              _navigateTo(book, chapter, verse: verse),
        );
      case _ReaderMenuAction.people:
        PeoplePage.open(
          context,
          useEnglishBookNames: _englishBookNames,
          ntSyriac: _ntSyriac,
          ntGreek: _ntGreek,
          onNtGreekChanged: _setNtGreek,
          bookmarks: _nameBookmarks,
          onNavigateToPassage: (book, chapter, verse) =>
              _navigateTo(book, chapter, verse: verse),
        );
      case _ReaderMenuAction.encyclopedia:
        EncyclopediaPage.open(
          context,
          useEnglishBookNames: _englishBookNames,
          ntSyriac: _ntSyriac,
          ntGreek: _ntGreek,
          onNtGreekChanged: _setNtGreek,
          bookmarks: _nameBookmarks,
          onNavigateToPassage: (book, chapter, verse) =>
              _navigateTo(book, chapter, verse: verse),
        );
      case _ReaderMenuAction.timeline:
        _openBibleTimeline();
      case _ReaderMenuAction.prophecy:
        ProphecyPage.open(
          context,
          useEnglishBookNames: _englishBookNames,
          ntSyriac: _ntSyriac,
          ntGreek: _ntGreek,
          onNavigateToPassage: (book, chapter, verse) =>
              _navigateTo(book, chapter, verse: verse),
        );
      case _ReaderMenuAction.idioms:
        IdiomsPage.open(
          context,
          useEnglishBookNames: _englishBookNames,
          onNavigateToPassage: (book, chapter, verse) =>
              _navigateTo(book, chapter, verse: verse),
        );
      case _ReaderMenuAction.archaeology:
        ArchaeologyPage.open(
          context,
          useEnglishBookNames: _englishBookNames,
          ntSyriac: _ntSyriac,
          ntGreek: _ntGreek,
          onNtGreekChanged: _setNtGreek,
          bookmarks: _nameBookmarks,
          onNavigateToPassage: (book, chapter, verse) =>
              _navigateTo(book, chapter, verse: verse),
        );
      case _ReaderMenuAction.walkthroughs:
        WalkthroughIndexPage.open(
          context,
          useEnglishBookNames: _englishBookNames,
          onNavigateToPassage: (book, chapter, verse) =>
              _navigateTo(book, chapter, verse: verse),
        );
      case _ReaderMenuAction.outlines:
        OutlinesPage.open(
          context,
          useEnglishBookNames: _englishBookNames,
          onNavigateToPassage: (book, chapter, verse) =>
              _navigateTo(book, chapter, verse: verse),
        );
      case _ReaderMenuAction.apologetics:
        ApologeticsPage.open(
          context,
          useEnglishBookNames: _englishBookNames,
          onNavigateToPassage: (book, chapter, verse) =>
              _navigateTo(book, chapter, verse: verse),
        );
      case _ReaderMenuAction.meetings:
      case _ReaderMenuAction.presiding:
        return; // Handled directly by the main workspace toolbar.
      case _ReaderMenuAction.games:
        GamesPage.open(
          context,
          useEnglishBookNames: _englishBookNames,
          readerChapter: _gamesChapter,
        );
      case _ReaderMenuAction.questionReview:
        QuestionReviewPage.open(
          context,
          useEnglishBookNames: _englishBookNames,
          onNavigateToPassage: (book, chapter, verse) =>
              _navigateTo(book, chapter, verse: verse),
        );
      case _ReaderMenuAction.lexiconReview:
        HaqorLexiconReviewPage.open(
          context,
          onNavigateToPassage: (book, chapter, verse) =>
              _navigateTo(book, chapter, verse: verse),
          readerChapter: (
            book: _bookIndex + 1,
            chapter: _chapter,
            label:
                '${bookDisplayName(_bookIndex, useEnglish: _englishBookNames)} '
                '$_chapter',
          ),
        );
      case _ReaderMenuAction.reference:
        ReferencePage.open(
          context,
          onNavigateToPassage: (book, chapter, verse) =>
              _navigateTo(book, chapter, verse: verse),
        );
      case _ReaderMenuAction.tutor:
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const TutorEntryPage()));
      case _ReaderMenuAction.memorise:
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const MemorisePage()));
      case _ReaderMenuAction.reportIssue:
        _reportGeneralIssue();
      case _ReaderMenuAction.settings:
        _showAppSettings();
      case _ReaderMenuAction.wordSearch:
        _openWordSearch();
      case _ReaderMenuAction.about:
        showAbout(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // The session moves between the reader pages, the tiled workspace and
    // their layouts under its global key, and a page view or layout builder
    // adopts it during layout. An open tooltip then re-attaching to the app's
    // overlay, outside that layout, fails, so its tooltips move with it.
    return Overlay.wrap(child: _session(context));
  }

  Widget _session(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) =>
        _sessionScaffold(context, width: constraints.maxWidth),
  );

  Widget _sessionScaffold(BuildContext context, {required double width}) {
    final theme = Theme.of(context);
    final paged = _pagedColumns && _pagedFits(width);
    if (paged != _pagedLayout) {
      _pagedLayout = paged;
      // Scroll offsets mean something else in the other layout: start it
      // afresh at the verse being read.
      if (_sections.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          if (paged) widget.onScrollChromeChanged(false);
          _pendingVerse = _visibleVerse;
          _pendingVerseUnselected = true;
          _startAt(_bookIndex, _chapter);
        });
      }
    }
    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Flexible(
              child: GestureDetector(
                onTap: _showBookSelector,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      bookTitle(_bookIndex),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _bookTitleStyle,
                    ),
                    Text(
                      bookDisplayName(
                        _bookIndex,
                        useEnglish: _englishBookNames,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _selectChapter,
              child: Chip(
                label: Text('$_chapter', style: _chapterChipStyle),
                backgroundColor: theme.colorScheme.primaryContainer,
                padding: EdgeInsets.zero,
              ),
            ),
          ],
        ),
        centerTitle: true,
        actions: _barActions(width),
      ),
      bottomNavigationBar: _singingShown
          ? ChantPanel(
              player: _chant!,
              bookName: bookDisplayName(
                _chant!.book == 0 ? _bookIndex : _chant!.book - 1,
                useEnglish: _englishBookNames,
              ),
              onClose: _closeSinging,
              onSheet: () => unawaited(
                _openSheetMusic(
                  bookDisplayName(
                    _chant!.book == 0 ? _bookIndex : _chant!.book - 1,
                    useEnglish: _englishBookNames,
                  ),
                ),
              ),
            )
          : null,
      // The columns fill the screen; the scrolling text keeps to a readable
      // width.
      body: paged
          ? _readerSurface()
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: _readerSurface(),
              ),
            ),
    );
  }

  Widget _completePlanChapterControl(int bookIndex, int chapter) {
    final plan = _planForChapter(bookIndex, chapter);
    if (plan == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Center(
        child: FilledButton.icon(
          onPressed: () => _completePlanChapter(plan),
          icon: const Icon(Icons.check),
          label: Text('Complete chapter $chapter'),
        ),
      ),
    );
  }

  Widget _buildScrollView() {
    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom;
    // No scrollbar: the text has no fixed length for a thumb to measure, as
    // chapters join at either end while it scrolls.
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: CustomScrollView(
        key: _scrollViewKey,
        controller: _scrollController,
        // Anchoring on a zero-height center sliver lets sections above it grow
        // into negative scroll offsets: prepending a chapter extends
        // minScrollExtent instead of shifting the content the reader is looking
        // at, so no scroll-offset correction is ever needed.
        center: _centerKey,
        slivers: [
          for (int i = 0; i < _sections.length; i++) ...[
            if (i == _centerIndex)
              SliverToBoxAdapter(
                key: _centerKey,
                child: const SizedBox.shrink(),
              ),
            ..._sectionSlivers(
              _sections[i],
              reverseVerseOrder: i < _centerIndex,
            ),
          ],
          SliverToBoxAdapter(
            key: const ValueKey('reader-bottom-pad'),
            child: SizedBox(height: 88 + bottomPadding),
          ),
        ],
      ),
    );
  }

  /// The space between the paged columns, half of it at the window's
  /// edges.
  static const _pagedColumnGap = 8.0;

  /// Whether a reader [width] wide has room for two paged columns at the
  /// least, the fewest worth offering them for.
  bool _pagedFits(double width) =>
      pagedColumnCount(width, _readingSettings) >= 2;

  /// The text laid out down columns that fill the screen, turned a column at
  /// a time like the pages of a book. The columns run the way the text
  /// shown is read ([pagedColumnDirection]).
  ///
  /// The columns are filled from one place in the text, the start of the
  /// first ([_paged]), and only what they show is built. The chapters run on
  /// from one to the next down them.
  Widget _buildPagedView() => LayoutBuilder(
    builder: (context, constraints) {
      final columns = pagedColumnCount(constraints.maxWidth, _readingSettings);
      final start = _paged.place;
      final greek = _isGreek(
        (start == null ? null : _pagedItem(start.id))?.section.bookIndex ??
            _bookIndex,
      );
      final direction = pagedColumnDirection(
        _readingSettings,
        greek ? TextDirection.ltr : TextDirection.rtl,
      );
      _pagedColumnsShown = columns;
      _pagedRtl = direction == TextDirection.rtl;
      _pagedVerseBuilders.clear();
      return ColumnSwipeListener(
        textDirection: direction,
        onTurn: _turnColumns,
        onPointerSignal: _onPagedPointerSignal,
        child: Padding(
          padding: EdgeInsets.only(
            top: 4,
            bottom: 4 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: PagedColumns(
            key: _scrollViewKey,
            controller: _paged,
            columns: columns,
            gap: _pagedColumnGap,
            textDirection: direction,
            itemBuilder: _pagedItemWidget,
            after: _pagedAfter,
            before: _pagedBefore,
            // A chapter's heading does not end a column.
            keepWithNext: (id) => id % _pagedIdStride == 0,
            onLayout: _onPagedLayout,
          ),
        ),
      );
    },
  );

  // The paged view's items are numbered through the whole Bible: a
  // chapter's heading, its verses in order, then its closing control.
  static const _pagedIdStride = 1000;
  static final List<int> _chaptersBefore = () {
    var total = 0;
    return [
      for (final book in kBooks) (total += book.chapters) - book.chapters,
    ];
  }();

  int _pagedId(_Section section, int child) =>
      (_chaptersBefore[section.bookIndex] + section.chapter) * _pagedIdStride +
      child;

  /// The loaded chapter and the child of it an item is: its heading 0, its
  /// verses from 1, its closing control last.
  ({_Section section, int index, int child})? _pagedItem(int id) {
    final chapter = id ~/ _pagedIdStride;
    final child = id % _pagedIdStride;
    for (final (index, section) in _sections.indexed) {
      if (_chaptersBefore[section.bookIndex] + section.chapter != chapter) {
        continue;
      }
      if (child > section.verses.length + 1) return null;
      return (section: section, index: index, child: child);
    }
    return null;
  }

  int? _pagedAfter(int id) {
    final item = _pagedItem(id);
    if (item == null) return null;
    if (item.child <= item.section.verses.length) return id + 1;
    return item.index + 1 < _sections.length
        ? _pagedId(_sections[item.index + 1], 0)
        : null;
  }

  int? _pagedBefore(int id) {
    final item = _pagedItem(id);
    if (item == null) return null;
    if (item.child > 0) return id - 1;
    if (item.index == 0) return null;
    final previous = _sections[item.index - 1];
    return _pagedId(previous, previous.verses.length + 1);
  }

  // Each chapter's verse rows, worked out once a build.
  final Map<_Section, Widget Function(int verseIndex, {bool copy})>
  _pagedVerseBuilders = {};

  /// An item's row, or a copy of it for a later [part] of it running on
  /// into another column.
  Widget? _pagedItemWidget(int id, int part) {
    final item = _pagedItem(id);
    if (item == null) return null;
    final section = item.section;
    final copy = part > 0;
    if (item.child == 0) return _sectionDivider(section, copy: copy);
    if (item.child > section.verses.length) {
      return _completePlanChapterControl(section.bookIndex, section.chapter);
    }
    final verseItem = _pagedVerseBuilders[section] ??= _verseItemBuilder(
      section,
    );
    return verseItem(item.child - 1, copy: copy);
  }

  /// After the columns are laid out: follows the passage they open with,
  /// keeps as many chapters loaded either side as the columns show, so a
  /// turn of them all either way has its text at once, and drops the
  /// chapters further off.
  void _onPagedLayout() {
    if (!mounted || !_pagedLayout || _sections.isEmpty) return;
    _updateCurrentPassage();
    final start = _paged.place;
    var first = start == null ? null : _pagedItem(start.id)?.index;
    if (first == null) return;
    final lastId = _paged.lastId;
    var last = (lastId == null ? null : _pagedItem(lastId)?.index) ?? first;
    final keep = last - first + 1;
    while (first! > keep + 1) {
      _sections.removeAt(0);
      first--;
      last--;
    }
    while (_sections.length - 1 - last > keep + 1) {
      _sections.removeLast();
    }
    _centerIndex = math.min(first, _sections.length - 1);
    if (first < keep && !_loadingPrev) _maybeLoadPrev();
    if ((_paged.ranOut || _sections.length - 1 - last < keep) &&
        !_loadingNext) {
      _maybeLoadNext();
    }
  }

  /// Turns the paged view [columns] columns on, or back where negative.
  void _turnColumns(int columns) {
    if (_pagedLayout) _paged.turn(columns);
  }

  /// Turns a column towards the left of the screen, or towards the right:
  /// on where the columns run right to left, back where left to right.
  void _turnTowardsLeft() => _turnColumns(_pagedRtl ? 1 : -1);
  void _turnTowardsRight() => _turnColumns(_pagedRtl ? -1 : 1);

  /// A mouse wheel turns the paged view a column a notch; a touchpad's
  /// scroll, however small its steps, a column a swipe. Down, or sideways
  /// the way the text reads, reads on. A shifted wheel switches reader panels
  /// instead.
  void _onPagedPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    if (HardwareKeyboard.instance.isShiftPressed) return;
    final delta = event.scrollDelta;
    final along = delta.dy.abs() >= delta.dx.abs()
        ? delta.dy
        : (_pagedRtl ? -delta.dx : delta.dx);
    if (along == 0) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      final last = _wheelLast;
      _wheelLast = event.timeStamp;
      // A wheel's notch is a step of its own.
      if (along.abs() >= 50) {
        _wheelTravel = 0;
        _turnColumns(along > 0 ? 1 : -1);
        return;
      }
      // A touchpad sends a stream of small steps: the first of a swipe to
      // go far enough turns, and the rest of it, until a pause, is spent.
      final paused =
          last == null ||
          event.timeStamp - last > const Duration(milliseconds: 200);
      if (paused) {
        _wheelTravel = 0;
        _wheelSpent = false;
      }
      if (_wheelSpent) return;
      if (_wheelTravel != 0 && _wheelTravel.sign != along.sign) {
        _wheelTravel = 0;
      }
      _wheelTravel += along;
      if (_wheelTravel.abs() >= 24) {
        _wheelSpent = true;
        _turnColumns(_wheelTravel > 0 ? 1 : -1);
      }
    });
  }

  // A touchpad scroll's progress: when it last stepped, how far this swipe
  // has gone, and whether it has turned its column.
  Duration? _wheelLast;
  double _wheelTravel = 0;
  bool _wheelSpent = false;

  /// Starts the paged view's first column at [verse] of the chapter, if the
  /// chapter is loaded.
  bool _revealPagedVerse(int bookIndex, int chapter, int verse) {
    if (!_pagedLayout) return false;
    final section = _sections
        .where((s) => s.bookIndex == bookIndex && s.chapter == chapter)
        .firstOrNull;
    final index = section?.verses.indexWhere((v) => v.verse == verse) ?? -1;
    if (section == null || index < 0) return false;
    _paged.jumpTo((id: _pagedId(section, index + 1), offset: 0));
    return true;
  }

  /// How wide the reader must be to show commentary in its margin, and
  /// how wide that margin is.
  static const _commentaryMarginMinWidth = 860.0;
  static const _commentaryMarginWidth = 280.0;

  /// [row] with the commentary notes starting at its verse beside it, in a
  /// margin every verse of the chapter keeps so the text runs straight;
  /// [row] alone where the reader is too narrow.
  ///
  /// The verse sets the height: a note shows as much of its text as fits,
  /// several are shown one at a time with arrows between them
  /// ([CommentaryNoteGroup]), and a note opens whole when tapped.
  Widget _withCommentaryMargin(Widget row, List<CommentaryNote> notes) =>
      LayoutBuilder(
        builder: (context, constraints) {
          // The row keeps its place in the tree either side of the width, so
          // a reader narrowed or widened past it lays its verses out again
          // rather than building every one of them anew.
          final wide = constraints.maxWidth >= _commentaryMarginMinWidth;
          return Stack(
            children: [
              Padding(
                padding: EdgeInsetsDirectional.only(
                  end: wide ? _commentaryMarginWidth + 12 : 0,
                ),
                child: row,
              ),
              if (wide && notes.isNotEmpty)
                PositionedDirectional(
                  top: 2,
                  bottom: 2,
                  end: 0,
                  width: _commentaryMarginWidth,
                  child: CommentaryNoteGroup(
                    notes: notes,
                    onOpen: (note, notes) => showCommentaryNote(
                      context,
                      note: note,
                      group: notes,
                      useEnglishBookNames: _englishBookNames,
                      contextBook: _bookIndex,
                      onOpen: _openElement,
                      onAction: _onCommentaryAction,
                    ),
                  ),
                ),
            ],
          );
        },
      );

  List<Widget> _sectionSlivers(
    _Section section, {
    required bool reverseVerseOrder,
  }) {
    final b = section.bookIndex;
    final c = section.chapter;
    final verseItem = _verseItemBuilder(section);
    return [
      SliverToBoxAdapter(
        key: ValueKey('divider-$b-$c'),
        child: _sectionDivider(section),
      ),
      SliverPadding(
        key: ValueKey('verses-$b-$c'),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.builder(
          itemCount: section.verses.length,
          // Sliver children before CustomScrollView.center grow in reverse
          // order. Feed those lists from the end so every chapter still
          // reads from verse 1 through its final verse on screen.
          itemBuilder: (context, j) =>
              verseItem(reverseVerseOrder ? section.verses.length - 1 - j : j),
        ),
      ),
      SliverToBoxAdapter(
        key: ValueKey('plan-$b-$c'),
        child: _completePlanChapterControl(b, c),
      ),
    ];
  }

  /// The heading [section] opens with, marked when a study bookmarks the
  /// whole chapter.
  Widget _sectionDivider(_Section section, {bool copy = false}) {
    final b = section.bookIndex;
    final c = section.chapter;
    final workspace = _activeStudyWorkspace;
    final chapterBookmarks =
        workspace?.passages
            .where((p) => p.wholeChapter && p.bookIndex == b && p.chapter == c)
            .toList() ??
        const <StudyPassage>[];
    final chapterHighlight = (workspace?.highlightsEnabled ?? false)
        ? chapterBookmarks.where((p) => p.highlightEnabled).lastOrNull
        : null;
    return _ChapterDivider(
      key: copy ? null : section.key,
      bookIndex: b,
      chapter: c,
      highlightColor: chapterHighlight == null
          ? null
          : Color(chapterHighlight.colorValue),
      studyNote: chapterBookmarks.any((p) => p.note.isNotEmpty),
      useEnglishBookNames: _englishBookNames,
    );
  }

  /// Builds the row of each verse of [section] by its index there, with any
  /// study headings standing before it and commentary in its margin; what the
  /// rows share is worked out once.
  Widget Function(int verseIndex, {bool copy}) _verseItemBuilder(
    _Section section,
  ) {
    final b = section.bookIndex;
    final c = section.chapter;
    final workspace = _activeStudyWorkspace;
    // Commentary marked in the text: at the verse each note starts at here,
    // and in the margin where the reader is wide enough.
    final chapterCommentary = widget.commentaryInText
        ? widget.commentaryStore.notesInChapter(b, c)
        : const <CommentaryNote>[];
    final phraseCommentary = [
      for (final note in chapterCommentary)
        if (note.anchors.any((a) => a.isPhrase)) note,
    ];
    final selection = _wordSelection;
    // Each study heading stands before the first verse it covers here.
    final headingsBefore = <int, List<StudyReaderHeading>>{};
    for (final heading in workspace?.readerHeadings(b, c) ?? const []) {
      final index = section.verses.indexWhere(
        (entry) => entry.verse >= heading.section.verse,
      );
      if (index >= 0) (headingsBefore[index] ??= []).add(heading);
    }
    // A copy, for a paged verse running on into another column, is the same
    // row without its key, which the row itself keeps.
    return (verseIndex, {copy = false}) {
      final entry = section.verses[verseIndex];
      final isSelected =
          entry.verse == _selectedVerse &&
          b == _selectedBook &&
          c == _selectedChapter;
      final workspace = _activeStudyWorkspace;
      final studyPassages =
          workspace
              ?.passagesAt(b, c, entry.verse)
              .where((p) => !p.wholeChapter)
              .toList() ??
          const <StudyPassage>[];
      final studyPassage = studyPassages
          .where((p) => !p.isPhrase && p.highlightEnabled)
          .lastOrNull;
      final lexicalPositions = verseGlossPositions(
        entry.text.split(' ').where((w) => w.isNotEmpty).toList(),
      );
      final studyWordHighlightColors = <String, Color>{
        for (final word in workspace?.words ?? const <StudyWord>[])
          if ((workspace?.highlightsEnabled ?? false) &&
              word.highlightEnabled &&
              word.kind == StudyWordKind.root &&
              word.root.isNotEmpty)
            word.root: Color(word.colorValue),
      };
      final timelineEntries = workspace?.timelineMarkersEnabled ?? false
          ? workspace!.timelineEntriesAt(b, c, entry.verse)
          : const <StudyTimelineEntry>[];
      // A note is marked where each of its passages here starts, and
      // shown in the margin beside the first.
      final markedCommentary = chapterCommentary
          .where((note) => note.startVerses(b, c).contains(entry.verse))
          .length;
      final verseCommentary = [
        for (final note in chapterCommentary)
          if (note.marginVerse(b, c) == entry.verse) note,
      ];
      final apologetics = ApologeticsStore.instance.markedAt(
        b + 1,
        c,
        entry.verse,
      );
      final translation = _translationFor(b, c, entry.verse);
      final walkItems = walkItemsAt(b, c, entry.verse);
      final parallels = _gospelParallels.startingAt(b + 1, c, entry.verse);
      final verseRow = VerseRow(
        key: copy ? null : section.verseKeys[entry.verse],
        entry: entry,
        isSelected: isSelected,
        hebrewNumerals: _hebrewNumerals,
        onTap: () => _picking
            // Choosing a passage for a dialog, a verse tapped is chosen.
            ? _select(
                _selection?.tapVerse(b, c, entry.verse) ??
                    PassageSelection.verse(b, c, entry.verse),
              )
            : setState(() {
                if (isSelected) {
                  _selectedBook = null;
                  _selectedChapter = null;
                  _selectedVerse = null;
                } else {
                  _selectedBook = b;
                  _selectedChapter = c;
                  _selectedVerse = entry.verse;
                }
              }),
        onWordTap: (word, readerGloss, position, root) {
          if (_choice.active && position != null) {
            _tapSelectionWord(b, c, entry.verse, position);
            return;
          }
          if (_rapidReading) {
            if (position != null) {
              _toggleReveal(b, c, entry.verse, position);
            }
            return;
          }
          _showWordInfo(
            word,
            b,
            c,
            entry.verse,
            readerGloss: readerGloss,
            position: position,
            root: root,
          );
        },
        onWordMenu: (word, readerGloss, position, root, globalPosition) =>
            _showWordMenu(
              word,
              b,
              c,
              entry.verse,
              globalPosition: globalPosition,
              readerGloss: readerGloss,
              position: position,
              root: root,
            ),
        onCrossReferences: () =>
            widget.onCrossReferencesRequested(b, c, entry.verse),
        onVerseMenu: (globalPosition) =>
            _showVerseMenu(b, c, entry.verse, globalPosition),
        crossReferenceMinScore: _crossReferenceMinScore,
        fontSize: _fontSize,
        fontFamily: _fontFamily,
        sungWord: _sungVerse == (b, c, entry.verse) ? _chant?.word : null,
        sourceDirection: _isGreek(b) ? TextDirection.ltr : TextDirection.rtl,
        showCantillation: _showCantillation,
        glossInterlinear: _glossInterlinear,
        morphologyInterlinear: _morphologyInterlinear,
        interlinearPositions: _interlinearPositions(b, c, entry.verse),
        highlightProperNames: _highlightProperNames,
        studyHighlighted:
            (workspace?.highlightsEnabled ?? false) &&
            (studyPassage?.highlightEnabled ?? false),
        studyNote: studyPassages.any((p) => p.note.isNotEmpty),
        studyTimeline: timelineEntries.isEmpty
            ? null
            : timelineEntries.map((e) => e.title).join('\n'),
        onStudyTimeline: () => _showStudyTimelineEntriesAt(b, c, entry.verse),
        parallels: parallels.isEmpty
            ? null
            : parallels.map((e) => e.title).join('\n'),
        onParallels: () => _showParallels(
          '${bookDisplayName(b, useEnglish: _englishBookNames)} '
          '$c:${entry.verse}',
          b,
          parallels,
        ),
        walkItems: walkItems.isEmpty
            ? null
            : walkItems.map((i) => i.part.name).toSet().join('\n'),
        onWalkItems: () => openWalkItemsAt(
          context,
          walkItems,
          title:
              '${bookDisplayName(b, useEnglish: _englishBookNames)} '
              '$c:${entry.verse}',
          useEnglishBookNames: _englishBookNames,
          onNavigateToPassage: (book, chapter, verse) =>
              _navigateTo(book, chapter, verse: verse),
        ),
        apologetics: apologetics.isEmpty
            ? null
            : apologetics.map((e) => e.title).join('\n'),
        onApologetics: () => openApologeticsAt(
          context,
          apologetics,
          useEnglishBookNames: _englishBookNames,
          onNavigateToPassage: (book, chapter, verse) =>
              _navigateTo(book, chapter, verse: verse),
        ),
        markIdioms: _markIdioms,
        onIdioms: () => showVerseIdioms(
          context,
          title:
              '${bookDisplayName(b, useEnglish: _englishBookNames)} '
              '$c:${entry.verse}',
          idioms: entry.idioms,
          useEnglishBookNames: _englishBookNames,
          onNavigateToPassage: (book, chapter, verse) =>
              _navigateTo(book, chapter, verse: verse),
        ),
        commentaryCount: markedCommentary,
        selectedPositions: selection == null
            ? const {}
            : {
                for (final position in lexicalPositions.whereType<int>())
                  if (selection.containsWord(b, c, entry.verse, position))
                    position,
              },
        onSourceWordsSelected: (first, last) => _select(
          PassageSelection(
            anchor: (book: b, chapter: c, verse: entry.verse, position: first),
            focus: (book: b, chapter: c, verse: entry.verse, position: last),
          ),
        ),
        onTranslationWordsSelected: (words) {
          final points = [
            for (final word in words)
              (
                book: b,
                chapter: word.chapter,
                verse: word.verse,
                position: word.position,
              ),
          ]..sort(compareWordPoints);
          _select(PassageSelection(anchor: points.first, focus: points.last));
        },
        onTranslationVerseSelected: () =>
            _select(PassageSelection.verse(b, c, entry.verse)),
        translationVerseSelected:
            selection != null &&
            _selection?.scope != PassageScope.words &&
            selection.containsVerse(b, c, entry.verse),
        translationWordSelected: selection == null
            ? null
            : (word) => selection.containsWord(
                b,
                word.chapter,
                word.verse,
                word.position,
              ),
        translationCommentary: phraseCommentary.isEmpty
            ? null
            : (word) => phraseCommentary.any(
                (note) =>
                    note.onWord(b, word.chapter, word.verse, word.position),
              ),
        onCommentary: _showCommentary,
        commentaryPositions: {
          for (final note in phraseCommentary)
            for (final position in lexicalPositions.whereType<int>())
              if (note.onWord(b, c, entry.verse, position)) position,
        },
        studyPhraseHighlightColors: {
          if (workspace?.highlightsEnabled ?? false)
            for (final p in studyPassages)
              if (p.isPhrase && p.highlightEnabled)
                for (final position in lexicalPositions.whereType<int>())
                  if (p.containsWord(b, c, entry.verse, position))
                    position: Color(p.colorValue),
        },
        studyWordHighlightColors: studyWordHighlightColors,
        studyFormHighlightColors: {
          for (final word in workspace?.words ?? const <StudyWord>[])
            if ((workspace?.highlightsEnabled ?? false) &&
                word.highlightEnabled &&
                word.kind == StudyWordKind.form)
              StudyWord.formKey(word.root, word.surface): Color(
                word.colorValue,
              ),
        },
        studyPassageHighlightColor: studyPassage == null
            ? null
            : Color(studyPassage.colorValue),
        ketivDisplay: _ketivDisplay,
        syntaxMarks: _syntaxMarksFor(b, c, entry.verse),
        readerText: _readerText,
        translation: translation.spans,
        translationPending: translation.pending,
        onTranslationWordTap: (target) {
          if (_choice.active) {
            _tapSelectionWord(b, target.chapter, target.verse, target.position);
            return;
          }
          final word = _translatedWord(b, target);
          if (word == null) return;
          _showWordInfo(
            word.word,
            b,
            target.chapter,
            target.verse,
            readerGloss: word.gloss,
            position: target.position,
            root: word.root,
          );
        },
        onTranslationWordMenu: (target, globalPosition) {
          final word = _translatedWord(b, target);
          if (word == null) return;
          _showWordMenu(
            word.word,
            b,
            target.chapter,
            target.verse,
            globalPosition: globalPosition,
            readerGloss: word.gloss,
            position: target.position,
            root: word.root,
          );
        },
      );
      final row = chapterCommentary.isEmpty
          ? verseRow
          : _withCommentaryMargin(verseRow, verseCommentary);
      final headings = headingsBefore[verseIndex];
      if (headings == null) return row;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final heading in headings)
            _StudyHeading(
              key: ValueKey('study-heading-${heading.section.id}'),
              heading: heading,
              useEnglishBookNames: _englishBookNames,
              textSize: _fontSize,
              onAction: (action) => switch (action) {
                _StudyHeadingAction.edit => _editStudySection(heading.section),
                _StudyHeadingAction.addSubheading => _createStudySection(
                  heading.section.id,
                ),
                _StudyHeadingAction.delete => _deleteStudySection(
                  heading.section,
                ),
              },
            ),
          row,
        ],
      );
    };
  }
}

class _ReadingPlanSheet extends StatelessWidget {
  const _ReadingPlanSheet({
    required this.plans,
    required this.christadelphianReadings,
    required this.useEnglishBookNames,
    required this.onChooseBook,
    required this.onOpenNext,
    required this.onEdit,
    required this.onClear,
    required this.onOpenChristadelphianReading,
  });

  final List<_ReadingPlan> plans;
  final List<ChristadelphianReading> christadelphianReadings;
  final bool useEnglishBookNames;
  final VoidCallback onChooseBook;
  final ValueChanged<_ReadingPlan> onOpenNext;
  final ValueChanged<_ReadingPlan> onEdit;
  final ValueChanged<_ReadingPlan> onClear;
  final ValueChanged<ChristadelphianReading> onOpenChristadelphianReading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.7,
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          20 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 32,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('Passage reading plan', style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            if (plans.isEmpty)
              Text(
                'Add a book to start a reading plan.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            else
              for (final plan in plans)
                _PlanProgressRow(
                  plan: plan,
                  useEnglishBookNames: useEnglishBookNames,
                  onOpenNext: () => onOpenNext(plan),
                  onEdit: () => onEdit(plan),
                  onClear: () => onClear(plan),
                ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onChooseBook,
              icon: const Icon(Icons.add),
              label: const Text('Add book'),
            ),
            const SizedBox(height: 28),
            Text(
              'Christadelphian daily readings',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'Today’s Bible Companion readings',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            for (final reading in christadelphianReadings)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.menu_book_outlined),
                title: Text(reading.reference),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => onOpenChristadelphianReading(reading),
              ),
          ],
        ),
      ),
    );
  }
}

class _PlanProgressRow extends StatelessWidget {
  const _PlanProgressRow({
    required this.plan,
    required this.useEnglishBookNames,
    required this.onOpenNext,
    required this.onEdit,
    required this.onClear,
  });

  final _ReadingPlan plan;
  final bool useEnglishBookNames;
  final VoidCallback onOpenNext;
  final VoidCallback onEdit;
  final VoidCallback onClear;

  String _relativeDate(DateTime time) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(time.year, time.month, time.day);
    final days = today.difference(day).inDays;
    if (days <= 0) return 'today';
    if (days == 1) return 'yesterday';
    if (days < 7) return '$days days ago';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final year = time.year == now.year ? '' : ' ${time.year}';
    return '${time.day} ${months[time.month - 1]}$year';
  }

  /// Rough finish estimate from the pace between the first and last
  /// timestamped chapter completions; null when there is no usable pace.
  String? _estimate(int remaining) {
    if (remaining <= 0) return null;
    final times = plan.completionTimes;
    if (times.length < 2) return null;
    final spanDays = times.last.difference(times.first).inMinutes / (60 * 24);
    if (spanDays <= 0) return null;
    final perDay = (times.length - 1) / spanDays;
    final daysLeft = (remaining / perDay).ceil();
    if (daysLeft > 999) return null;
    return daysLeft == 1 ? '~1 day left' : '~$daysLeft days left';
  }

  @override
  Widget build(BuildContext context) {
    final book = kBooks[plan.bookIndex];
    final nextChapter = plan.nextChapter;
    final progress = plan.completedCount / book.chapters;
    final remaining = book.chapters - plan.completedCount;
    final lastRead = plan.completionTimes.lastOrNull;
    final stats = [
      if (nextChapter == null) 'Complete' else 'Next: chapter $nextChapter',
      if (lastRead != null) 'read ${_relativeDate(lastRead)}',
      ?_estimate(remaining),
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bookDisplayName(
                    plan.bookIndex,
                    useEnglish: useEnglishBookNames,
                  ),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(value: progress),
                const SizedBox(height: 4),
                Text(
                  '${plan.completedCount}/${book.chapters} chapters',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  stats,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit position',
          ),
          IconButton(
            onPressed: onClear,
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Remove plan',
          ),
          IconButton(
            onPressed: nextChapter == null ? null : onOpenNext,
            icon: const Icon(Icons.play_arrow),
            tooltip: nextChapter == null
                ? 'Plan complete'
                : 'Open chapter $nextChapter',
          ),
        ],
      ),
    );
  }
}

class _PlanChapterChip extends StatelessWidget {
  const _PlanChapterChip({
    required this.chapter,
    required this.isNext,
    required this.isCompleted,
    required this.onTap,
  });

  final int chapter;
  final bool isNext;
  final bool isCompleted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background = isNext
        ? scheme.primary
        : isCompleted
        ? scheme.primaryContainer
        : scheme.surfaceContainerHighest;
    final foreground = isNext
        ? scheme.onPrimary
        : isCompleted
        ? scheme.onPrimaryContainer
        : scheme.onSurfaceVariant;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        width: 40,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text('$chapter', style: TextStyle(color: foreground)),
      ),
    );
  }
}

/// A study summary's title, or one of its section headings, set inline
/// before the verse it starts at, with its note beneath. Tapping it offers
/// to edit it, add a subheading beneath it, or delete it.
class _StudyHeading extends StatelessWidget {
  const _StudyHeading({
    super.key,
    required this.heading,
    required this.useEnglishBookNames,
    required this.textSize,
    required this.onAction,
  });

  /// Title sizes by depth, as multiples of the verse text's size: a step
  /// smaller for each level down, never below the text itself, which the
  /// deepest levels share.
  static const _headingScales = [1.4, 1.3, 1.2, 1.1, 1.0];

  final StudyReaderHeading heading;
  final bool useEnglishBookNames;

  /// The reader's verse text size.
  final double textSize;
  final ValueChanged<_StudyHeadingAction> onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final section = heading.section;
    final isSummary = heading.depth == 0;
    final range = heading.summary.range!;
    final content = Padding(
      padding: EdgeInsetsDirectional.only(
        start: (heading.depth - 1).clamp(0, 6) * 16.0,
        top: isSummary ? 16 : 12,
        bottom: 4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            section.title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontSize:
                  textSize *
                  _headingScales[heading.depth.clamp(
                    0,
                    _headingScales.length - 1,
                  )],
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
          if (isSummary)
            Text(
              '${bookDisplayName(range.bookIndex, useEnglish: useEnglishBookNames)} '
              '${range.reference}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          if (section.note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: MarkdownNote(
                section.note,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
        ],
      ),
    );
    return PopupMenuButton<_StudyHeadingAction>(
      tooltip: 'Study heading options',
      position: PopupMenuPosition.under,
      onSelected: onAction,
      itemBuilder: (_) => [
        PopupMenuItem(
          value: _StudyHeadingAction.edit,
          child: ListTile(
            leading: const Icon(Icons.edit_note),
            title: Text(isSummary ? 'Edit summary' : 'Edit heading'),
          ),
        ),
        const PopupMenuItem(
          value: _StudyHeadingAction.addSubheading,
          child: ListTile(
            leading: Icon(Icons.subdirectory_arrow_right),
            title: Text('Add subheading'),
          ),
        ),
        PopupMenuItem(
          value: _StudyHeadingAction.delete,
          child: ListTile(
            leading: const Icon(Icons.delete_outline),
            title: Text(isSummary ? 'Delete summary' : 'Delete heading'),
          ),
        ),
      ],
      child: SizedBox(width: double.infinity, child: content),
    );
  }
}

class _ChapterDivider extends StatelessWidget {
  final int bookIndex;
  final int chapter;
  final bool useEnglishBookNames;
  final Color? highlightColor;
  final bool studyNote;

  const _ChapterDivider({
    super.key,
    required this.bookIndex,
    required this.chapter,
    required this.useEnglishBookNames,
    this.highlightColor,
    this.studyNote = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Row(
        children: [
          const Expanded(child: Divider()),
          // In a narrow paged column the heading shrinks to fit.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Container(
                key: ValueKey('chapter-heading-$bookIndex-$chapter'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: highlightColor == null
                      ? null
                      : theme.brightness == Brightness.dark
                      ? studyHighlightBackground(highlightColor!, theme)
                      : highlightColor!.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    if (studyNote)
                      const Icon(Icons.sticky_note_2_outlined, size: 12),
                    Text(
                      bookTitle(bookIndex),
                      style: TextStyle(
                        fontFamily: 'Cardo',
                        fontFamilyFallback: const ['Noto Serif Hebrew'],
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '${bookDisplayName(bookIndex, useEnglish: useEnglishBookNames)} '
                      '$chapter',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Expanded(child: Divider()),
        ],
      ),
    );
  }
}

/// A button down one edge of the paged columns that turns a column, shown
/// only while the mouse is over that edge; the text under it is otherwise
/// read and tapped as anywhere else.
class _PageEdgeButton extends StatefulWidget {
  const _PageEdgeButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  State<_PageEdgeButton> createState() => _PageEdgeButtonState();
}

class _PageEdgeButtonState extends State<_PageEdgeButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
    opaque: false,
    hitTestBehavior: HitTestBehavior.translucent,
    onEnter: (_) => setState(() => _hovered = true),
    onExit: (_) => setState(() => _hovered = false),
    child: SizedBox(
      width: 44,
      child: IgnorePointer(
        ignoring: !_hovered,
        child: AnimatedOpacity(
          opacity: _hovered ? 1 : 0,
          duration: const Duration(milliseconds: 120),
          child: Center(
            child: IconButton.filledTonal(
              icon: Icon(widget.icon),
              tooltip: widget.tooltip,
              onPressed: widget.onPressed,
            ),
          ),
        ),
      ),
    ),
  );
}
