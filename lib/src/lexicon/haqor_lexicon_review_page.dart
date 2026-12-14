import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'haqor_lexicon_store.dart';
import 'haqor_lexicon_view.dart';
import 'semitic_sounds_page.dart';

/// Review entries in the form the reader sees them. A source checkout allows
/// validated edits and sign-off; the bundled database allows version-bound
/// approval and targeted notes that sync with progress.
class HaqorLexiconReviewPage extends StatefulWidget {
  const HaqorLexiconReviewPage({
    super.key,
    this.store,
    this.onNavigateToPassage,
    this.today,
    this.initialEntry,
    this.readerChapter,
  });

  final HaqorLexiconStore? store;

  /// The chapter being read (Haqor's book number, 1-based), with its name:
  /// the list can be narrowed to the entries bearing on it.
  final LexiconReaderChapter? readerChapter;
  final LexiconNavigate? onNavigateToPassage;

  /// The day a save or sign-off is dated, `YYYY-MM-DD`; today if null.
  final String Function()? today;

  /// The entry to open on, as the reader's "not yet reviewed" mark links
  /// to it; the list widens to every entry if its filter would hide it.
  final LexiconEntryDraft? initialEntry;

  static Future<void> open(
    BuildContext context, {
    LexiconNavigate? onNavigateToPassage,
    LexiconEntryDraft? initialEntry,
    LexiconReaderChapter? readerChapter,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => HaqorLexiconReviewPage(
        onNavigateToPassage: onNavigateToPassage,
        initialEntry: initialEntry,
        readerChapter: readerChapter,
      ),
    ),
  );

  @override
  State<HaqorLexiconReviewPage> createState() => _HaqorLexiconReviewPageState();
}

/// A chapter the review list can be narrowed to: Haqor's book number
/// (1-based), the chapter, and how the reader names it (`Genesis 2`).
typedef LexiconReaderChapter = ({int book, int chapter, String label});

/// Which entries the review list shows.
enum _ListFilter {
  toReview('To review'),
  signedOff('Signed off'),
  all('All');

  const _ListFilter(this.label);
  final String label;

  bool shows(LexiconEntryDraft entry) => switch (this) {
    toReview => entry.signOff.toReview,
    signedOff => !entry.signOff.toReview,
    all => true,
  };
}

enum _EntryTypeFilter {
  all('All types'),
  root('Roots'),
  name('Names');

  const _EntryTypeFilter(this.label);
  final String label;

  bool shows(LexiconEntryDraft entry) => switch (this) {
    all => true,
    root => !entry.isName,
    name => entry.isName,
  };
}

/// A narrower look at the entries, on top of the review and type filters.
enum _ShowOnly {
  any('Any entry'),
  changed('Changed since sign-off'),
  notes('With review notes'),
  unsaved('Unsaved edits'),
  unused('Not used in scripture');

  const _ShowOnly(this.label);
  final String label;

  bool shows(LexiconEntryDraft entry) => switch (this) {
    any => true,
    changed => entry.signOff == LexiconSignOff.changed,
    notes => entry.mobileNotes.isNotEmpty,
    unsaved => entry.dirty,
    unused => entry.uses == 0,
  };
}

/// How much there is to review in an entry: its words (a name entry counts
/// as one).
enum _SizeFilter {
  any('Any size'),
  one('1 word'),
  few('2–4 words'),
  many('5+ words');

  const _SizeFilter(this.label);
  final String label;

  bool shows(LexiconEntryDraft entry) {
    final words = entry.isName ? 1 : entry.wordCount;
    return switch (this) {
      any => true,
      one => words <= 1,
      few => words >= 2 && words <= 4,
      many => words >= 5,
    };
  }
}

enum _EvidenceFilter {
  any('Any evidence'),
  strong('Strong'),
  mixed('Mixed'),
  weak('Weak');

  const _EvidenceFilter(this.label);
  final String label;

  bool shows(LexiconEntryDraft entry) => switch (this) {
    any => true,
    strong => entry.evidence == LexiconEvidence.strong,
    mixed => entry.evidence == LexiconEvidence.mixed,
    weak => entry.evidence == LexiconEvidence.weak,
  };
}

/// How many doctrine entries an entry has: each is a key passage to weigh
/// with care, so they are slower to review.
enum _DoctrineFilter {
  any('Any doctrine'),
  none('No doctrine'),
  few('1–2'),
  some('3–4'),
  many('5+');

  const _DoctrineFilter(this.label);
  final String label;

  bool shows(LexiconEntryDraft entry) {
    final n = entry.doctrineCount;
    return switch (this) {
      any => true,
      none => n == 0,
      few => n >= 1 && n <= 2,
      some => n >= 3 && n <= 4,
      many => n >= 5,
    };
  }
}

/// How many older roots an entry's one spelling stands for (its `origins`).
enum _OriginFilter {
  any('Any'),
  one('One root'),
  two('2 roots'),
  many('3+ roots');

  const _OriginFilter(this.label);
  final String label;

  bool shows(LexiconEntryDraft entry) {
    final n = entry.originCount;
    return switch (this) {
      any => true,
      one => n <= 1,
      two => n == 2,
      many => n >= 3,
    };
  }
}

/// How many cognates an entry lists: the more, the firmer its root's sense.
enum _CognateFilter {
  any('Any cognates'),
  none('No cognates'),
  few('1–2'),
  some('3–5'),
  several('6–9'),
  many('10+');

  const _CognateFilter(this.label);
  final String label;

  bool shows(LexiconEntryDraft entry) {
    final n = entry.cognateCount;
    return switch (this) {
      any => true,
      none => n == 0,
      few => n >= 1 && n <= 2,
      some => n >= 3 && n <= 5,
      several => n >= 6 && n <= 9,
      many => n >= 10,
    };
  }
}

enum _SortOrder {
  uses('Most used'),
  quickest('Quickest to review'),
  alphabetical('Alphabetical'),
  created('Date created'),
  updated('Last updated');

  const _SortOrder(this.label);
  final String label;
}

/// The most name marks a root's row in the list shows one by one; more are
/// summed up in one [_NameMarksSummary].
const _maxNameMarks = 4;

/// A root's names' sign-off, summed up in its list row: how many of them are
/// signed off, behind the mark of the furthest from it (a draft before a
/// changed one), with the counts of each in the tooltip.
class _NameMarksSummary extends StatelessWidget {
  const _NameMarksSummary({super.key, required this.names});

  final List<LexiconEntryDraft> names;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    int count(LexiconSignOff s) => names.where((n) => n.signOff == s).length;
    final signed = count(LexiconSignOff.signedOff);
    final changed = count(LexiconSignOff.changed);
    final draft = count(LexiconSignOff.draft);
    final (icon, color) = draft > 0
        ? (Icons.radio_button_unchecked, scheme.outline)
        : changed > 0
        ? (Icons.history, scheme.tertiary)
        : (Icons.verified, scheme.primary);
    return Tooltip(
      message:
          '${names.length} names: $signed signed off'
          '${changed == 0 ? '' : ', $changed changed since'}'
          '${draft == 0 ? '' : ', $draft draft'}',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 2),
          Text(
            '$signed/${names.length}',
            style: theme.textTheme.labelSmall?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class _HaqorLexiconReviewPageState extends State<HaqorLexiconReviewPage> {
  late final HaqorLexiconStore _store = widget.store ?? HaqorLexiconStore();
  LexiconReview? _review;
  Object? _loadError;
  int _selected = 0;

  /// The root entry the selected name entry was opened from, which the
  /// name's root link goes back to.
  int? _nameFrom;

  /// The entries looked at before this one, latest last, each with the
  /// [_nameFrom] it was shown with: the app bar's back arrow steps through
  /// them, and only its close button leaves the review.
  final List<(int, int?)> _history = [];
  bool _editing = false;
  bool _saving = false;
  final Set<String> _detailsLoaded = {};
  String? _detailLoading;
  Object? _detailError;
  int _loadVersion = 0;

  String _detailKey(LexiconEntryDraft entry) =>
      '${entry.isName ? 'name' : 'root'}:${entry.id}';

  /// Which entries the list shows: on the first load, those still to review
  /// if there are any.
  _ListFilter? _filter;
  _EntryTypeFilter _entryType = _EntryTypeFilter.all;
  _ShowOnly _showOnly = _ShowOnly.any;
  _SizeFilter _size = _SizeFilter.any;
  _EvidenceFilter _evidence = _EvidenceFilter.any;
  _DoctrineFilter _doctrine = _DoctrineFilter.any;
  _CognateFilter _cognates = _CognateFilter.any;
  _OriginFilter _origins = _OriginFilter.any;
  _SortOrder _sortOrder = _SortOrder.uses;
  String _query = '';
  final TextEditingController _searchController = TextEditingController();

  /// Whether the list shows only the entries bearing on the reader's chapter
  /// ([_chapterEntries], once they are fetched).
  bool _inChapter = false;
  LexiconChapterEntries? _chapterEntries;
  Object? _chapterError;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    unawaited(_loadChapter());
  }

  Future<void> _loadChapter() async {
    final chapter = widget.readerChapter;
    if (chapter == null) return;
    try {
      final entries = await _store.chapterEntries(
        chapter.book,
        chapter.chapter,
      );
      if (mounted) setState(() => _chapterEntries = entries);
    } catch (error) {
      if (mounted) setState(() => _chapterError = error);
    }
  }

  bool _showsInChapter(LexiconEntryDraft entry) =>
      !_inChapter || (_chapterEntries?.holds(entry) ?? false);

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _today() =>
      widget.today?.call() ?? DateTime.now().toIso8601String().substring(0, 10);

  Future<void> _load() async {
    final version = ++_loadVersion;
    setState(() {
      _review = null;
      _loadError = null;
      _detailsLoaded.clear();
      _detailLoading = null;
      _detailError = null;
    });
    try {
      final review = await _store.load();
      if (!mounted || version != _loadVersion) return;
      setState(() {
        _review = review;
        if (review.entries.isEmpty) return;
        _filter ??= review.entries.any((e) => e.signOff.toReview)
            ? _ListFilter.toReview
            : _ListFilter.all;
        _selected = _selected.clamp(0, review.entries.length - 1);
        // The entry the page was opened on, on the first load only: a
        // reload keeps whatever is selected by then.
        final initial = widget.initialEntry;
        final initialIndex = initial == null || version != 1
            ? -1
            : review.entries.indexWhere(
                (e) => e.isName == initial.isName && e.id == initial.id,
              );
        if (initialIndex >= 0) {
          _selected = initialIndex;
          if (!_visible(review).any((row) => row.$1 == _selected)) {
            _filter = _ListFilter.all;
          }
        }
        if (!_visible(review).any((row) => row.$1 == _selected)) {
          final first = _visible(review).firstOrNull;
          if (first != null) _selected = first.$1;
        }
      });
      unawaited(_loadDetails());
    } catch (error) {
      if (mounted && version == _loadVersion) {
        setState(() => _loadError = error);
      }
    }
  }

  Future<void> _loadDetails() async {
    final entry = _entry;
    if (entry == null) return;
    final key = _detailKey(entry);
    if (_detailsLoaded.contains(key)) return;
    final version = _loadVersion;
    setState(() {
      _detailLoading = key;
      _detailError = null;
    });
    try {
      final detail = await _store.loadEntry(entry);
      if (!mounted || version != _loadVersion) return;
      final entries = _review?.entries;
      if (entries == null) return;
      final index = entries.indexWhere((e) => _detailKey(e) == key);
      if (index < 0 || entries[index].dirty) return;
      setState(() {
        entries[index] = detail;
        _detailsLoaded.add(key);
        if (_detailLoading == key) _detailLoading = null;
      });
    } catch (error) {
      if (mounted && version == _loadVersion && _detailLoading == key) {
        setState(() {
          _detailLoading = null;
          _detailError = error;
        });
      }
    }
  }

  LexiconEntryDraft? get _entry {
    final entries = _review?.entries ?? const [];
    return entries.isEmpty ? null : entries[_selected];
  }

  /// For each name entry whose root has an entry in [review], the index of
  /// that root's entry, by the name's index.
  static Map<int, int> _nameRoots(LexiconReview review) {
    final roots = {
      for (final (i, e) in review.entries.indexed)
        if (!e.isName) e.id: i,
    };
    return {
      for (final (i, e) in review.entries.indexed)
        if (e.isName && roots[e.data['entry']] != null)
          i: roots[e.data['entry']]!,
    };
  }

  /// The entries the list shows, with their index among all of them: in the
  /// order chosen, but with each name after the root it is formed from, the
  /// root and its names placed where the first of them falls.
  List<(int, LexiconEntryDraft)> _visible(LexiconReview review) {
    final sorted = _sorted(review);
    final rootOf = _nameRoots(review);
    final names = <int, List<(int, LexiconEntryDraft)>>{};
    final groupOf = <int, int>{};
    for (final row in sorted) {
      final root = rootOf[row.$1];
      groupOf[row.$1] = root ?? row.$1;
      if (root != null) (names[root] ??= []).add(row);
    }
    final grouped = <(int, LexiconEntryDraft)>[];
    final placed = <int>{};
    for (final row in sorted) {
      final group = groupOf[row.$1]!;
      if (!placed.add(group)) continue;
      if (groupOf[group] == group) grouped.add((group, review.entries[group]));
      grouped.addAll(names[group] ?? const []);
    }
    return grouped;
  }

  /// The entries the list shows, in the order chosen.
  List<(int, LexiconEntryDraft)> _sorted(LexiconReview review) {
    final filter = _filter ?? _ListFilter.all;
    final query = _query.trim().toLowerCase();
    final entries = [
      for (final (i, e) in review.entries.indexed)
        if (filter.shows(e) &&
            _entryType.shows(e) &&
            _showOnly.shows(e) &&
            _size.shows(e) &&
            _evidence.shows(e) &&
            _doctrine.shows(e) &&
            _cognates.shows(e) &&
            _origins.shows(e) &&
            _showsInChapter(e) &&
            (query.isEmpty || _matches(e, query)))
          (i, e),
    ];
    entries.sort((a, b) {
      if (_sortOrder == _SortOrder.uses) {
        final usesOrder = b.$2.uses.compareTo(a.$2.uses);
        if (usesOrder != 0) return usesOrder;
      } else if (_sortOrder == _SortOrder.quickest) {
        final quickOrder = _effort(a.$2).compareTo(_effort(b.$2));
        if (quickOrder != 0) return quickOrder;
        // Of two as quick, the more used first.
        final usesOrder = b.$2.uses.compareTo(a.$2.uses);
        if (usesOrder != 0) return usesOrder;
      } else if (_sortOrder != _SortOrder.alphabetical) {
        final field = _sortOrder == _SortOrder.created ? 'created' : 'updated';
        final left = a.$2.data[field] as String? ?? '';
        final right = b.$2.data[field] as String? ?? '';
        final dateOrder = right.compareTo(left);
        if (dateOrder != 0) return dateOrder;
      }
      return a.$2.id.toLowerCase().compareTo(b.$2.id.toLowerCase());
    });
    return entries;
  }

  /// A rough measure of the work in reviewing [entry]: its words, the
  /// verses they cite to check, its doctrine entries, each weighed with care
  /// like a word, and a weak case to weigh, which takes longer. A name entry
  /// counts as one word.
  static int _effort(LexiconEntryDraft entry) =>
      10 * (entry.isName ? 1 : entry.wordCount) +
      entry.citedVerses +
      10 * entry.doctrineCount +
      (entry.evidence == LexiconEvidence.weak ? 10 : 0);

  void _keepSelectionVisible() {
    final review = _review;
    if (review == null || _entry?.dirty == true) return;
    final visible = _visible(review);
    if (visible.isEmpty || visible.any((row) => row.$1 == _selected)) return;
    setState(() => _selected = visible.first.$1);
    unawaited(_loadDetails());
  }

  /// How the list names an entry: a name entry by the name, a root's by its
  /// root.
  static String _title(LexiconEntryDraft entry) =>
      (entry.data[entry.isName ? 'name' : 'root'] as String?) ?? entry.id;

  static bool _matches(LexiconEntryDraft entry, String query) {
    final root = (entry.data['root'] as String?) ?? '';
    final gloss = ((entry.data['gloss'] as String?) ?? '').toLowerCase();
    final english = ((entry.data['english'] as String?) ?? '').toLowerCase();
    return entry.id.contains(query) ||
        root.contains(query) ||
        english.contains(query) ||
        gloss.contains(query);
  }

  Future<void> _edit(
    Map<String, dynamic> node,
    String key, {
    required String label,
    bool multiline = false,
  }) async {
    var editedText = node[key] is String ? node[key] as String : '';
    final edited = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit $label'),
        content: SizedBox(
          width: 560,
          child: TextFormField(
            initialValue: editedText,
            onChanged: (value) => editedText = value,
            autofocus: true,
            minLines: multiline ? 4 : 1,
            maxLines: multiline ? 12 : 1,
            style: foreignStyle(editedText, size: 17),
            // Every field edited here is English, even one opening on a
            // Hebrew word.
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            onFieldSubmitted: multiline
                ? null
                : (value) => Navigator.of(context).pop(value),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(editedText),
            child: const Text('Done'),
          ),
        ],
      ),
    );
    if (edited == null || !mounted) return;
    final text = edited.trim();
    final entry = _entry;
    if (entry == null || text == (node[key] ?? '')) return;
    setState(() {
      if (text.isEmpty && key != 'gloss') {
        node.remove(key);
      } else {
        node[key] = text;
      }
      entry.dirty = true;
    });
  }

  Future<void> _save() async {
    final entry = _entry;
    if (entry == null) return;
    entry.data['updated'] = _today();
    final message = await _persist(entry);
    if (message != null && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  /// Sign the entry off today and save it, with any unsaved edits (which
  /// date it `updated` today too); with [withdraw], put it back to draft.
  /// Nothing changes if the save is refused.
  Future<void> _signOff({bool withdraw = false}) async {
    final entry = _entry;
    if (entry == null) return;
    // Where to go once it is signed off, taken before the sign-off can drop
    // it from the filter.
    final advance = withdraw ? null : _nextAfterSignOff();
    if (entry.mobileSourceHash.isNotEmpty) {
      if (withdraw) return;
      setState(() => _saving = true);
      try {
        final result = await _store.saveMobileReview(
          entry,
          targetKind: 'entry',
          approved: true,
        );
        if (!mounted) return;
        if (!result.success) throw StateError(result.message);
        setState(() => entry.mobileApprovedOn = _today());
        if (advance != null) {
          unawaited(_select(advance.index, from: advance.from));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${entry.id}: approval saved for sync')),
          );
        }
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Could not approve: $error')));
        }
      } finally {
        if (mounted) setState(() => _saving = false);
      }
      return;
    }
    final before = Map<String, dynamic>.of(entry.data);
    final wasDirty = entry.dirty;
    final today = _today();
    setState(() {
      if (entry.dirty) entry.data['updated'] = today;
      entry.setSignOff(withdraw ? null : today);
    });
    final saved = await _persist(entry) != null;
    if (!mounted) return;
    if (!saved) {
      setState(() {
        entry.data
          ..clear()
          ..addAll(before);
        entry.dirty = wasDirty;
      });
      return;
    }
    if (advance != null) {
      await _select(advance.index, from: advance.from);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          withdraw
              ? '${entry.id}: sign-off withdrawn'
              : '${entry.id}: signed off',
        ),
      ),
    );
  }

  /// The entry to move to once the selected one is signed off: the root
  /// entry a name was opened from, else the next entry in the list as shown
  /// (wrapping round); null when there is no other.
  ({int index, int? from})? _nextAfterSignOff() {
    final selected = _selected;
    final nameFrom = _nameFrom;
    if (nameFrom != null && nameFrom != selected) {
      return (index: nameFrom, from: null);
    }
    final visible = _visible(_review!);
    final at = visible.indexWhere((row) => row.$1 == selected);
    final next = [
      ...visible.skip(at + 1),
      ...visible.take(at < 0 ? 0 : at),
    ].where((row) => row.$1 != selected).firstOrNull;
    return next == null ? null : (index: next.$1, from: null);
  }

  Future<void> _note(String targetKind, String targetKey) async {
    final entry = _entry;
    if (entry == null || entry.mobileSourceHash.isEmpty) return;
    var noteText = '';
    final label = targetKind == 'entry'
        ? 'whole entry'
        : targetKey.startsWith('/')
        ? 'selected $targetKind'
        : '$targetKind $targetKey';
    final note = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Review note on $label'),
        content: TextFormField(
          onChanged: (value) => noteText = value,
          autofocus: true,
          minLines: 4,
          maxLines: 10,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'What should be checked or changed?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(noteText.trim()),
            child: const Text('Save note'),
          ),
        ],
      ),
    );
    if (note == null || note.isEmpty || !mounted) return;
    setState(() => _saving = true);
    try {
      final result = await _store.saveMobileReview(
        entry,
        targetKind: targetKind,
        targetKey: targetKey,
        note: note,
      );
      if (!mounted) return;
      if (!result.success) throw StateError(result.message);
      setState(() {
        entry.mobileApprovedOn = null;
        entry.mobileNotes.add({
          'targetKind': targetKind,
          'targetKey': targetKey,
          'note': note,
          'sourceHash': entry.mobileSourceHash,
        });
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Review note saved for sync')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not save note: $error')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Save [entry]: the core's message if it was saved, or null if not (the
  /// refusal is shown in full).
  Future<String?> _persist(LexiconEntryDraft entry) async {
    setState(() => _saving = true);
    try {
      final status = await _store.save(entry);
      if (!mounted) return status.success ? status.message : null;
      if (status.success) {
        setState(() => entry.dirty = false);
        return status.message;
      }
      setState(() => _saving = false);
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Not saved'),
          content: SizedBox(
            width: 640,
            child: SingleChildScrollView(child: SelectableText(status.message)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } on TimeoutException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No reply from the core; not saved.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    return null;
  }

  Future<bool> _confirmDiscard() async {
    final entry = _entry;
    if (entry == null || !entry.dirty) return true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard changes?'),
        content: Text('"${entry.id}" has unsaved changes.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    return discard ?? false;
  }

  /// Select the entry at [index]; [from] is the root entry a name entry is
  /// opened from. The entry left is kept in [_history] unless [record] is
  /// false. False if the entry was not changed.
  Future<bool> _select(int index, {int? from, bool record = true}) async {
    if (index == _selected) return false;
    if (!await _confirmDiscard()) return false;
    if (!mounted) return false;
    final entry = _entry;
    if (entry != null && entry.dirty) {
      await _load();
    }
    if (!mounted) return false;
    setState(() {
      if (record) {
        _history.add((_selected, _nameFrom));
        if (_history.length > 100) _history.removeAt(0);
      }
      _selected = index;
      _nameFrom = from;
      _detailError = null;
    });
    unawaited(_loadDetails());
    return true;
  }

  /// The entry [_back] returns to, if there is one.
  LexiconEntryDraft? get _behind {
    final entries = _review?.entries;
    if (entries == null) return null;
    while (_history.isNotEmpty &&
        (_history.last.$1 >= entries.length || _history.last.$1 == _selected)) {
      _history.removeLast();
    }
    return _history.isEmpty ? null : entries[_history.last.$1];
  }

  /// Go back to the entry looked at before this one.
  Future<void> _back() async {
    if (_behind == null) return;
    final (index, from) = _history.last;
    final entries = _review!.entries;
    if (await _select(
          index,
          from: from != null && from < entries.length ? from : null,
          record: false,
        ) &&
        mounted) {
      setState(_history.removeLast);
    }
  }

  /// Leave the review, asking first if there are unsaved changes.
  Future<void> _close() async {
    if (await _confirmDiscard() && mounted) {
      _entry?.dirty = false;
      Navigator.of(context).pop();
    }
  }

  /// Open a name from a root entry's overview as its own entry in review, so
  /// it can be signed off; on a page of its own if the review lacks it.
  void _openName(LexiconEntryDraft name, LexiconNavigate? navigate) {
    final entries = _review?.entries ?? const [];
    final index = entries.indexWhere((e) => e.isName && e.id == name.id);
    if (index < 0) {
      unawaited(
        HaqorLexiconNamePage.open(
          context,
          name: name,
          rootBehind: entries[_selected].id,
          onNavigateToPassage: navigate,
        ),
      );
      return;
    }
    unawaited(_select(index, from: _selected));
  }

  @override
  Widget build(BuildContext context) {
    final review = _review;
    final entry = _entry;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final behind = _behind;
    final canClose = Navigator.of(context).canPop();
    // A narrow screen keeps the entry list in a drawer, opened from the side
    // it slides out of.
    final listInDrawer = !wide && review != null && review.entries.length > 1;
    final leadingCount =
        (canClose && (wide || behind == null) ? 1 : 0) +
        (behind != null ? 1 : 0) +
        (listInDrawer ? 1 : 0);
    return PopScope(
      // The system back steps through the entries looked at, as the back
      // arrow does, before it leaves the review.
      canPop: behind == null && !(entry?.dirty ?? false),
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await (behind == null ? _close() : _back());
      },
      child: Scaffold(
        appBar: AppBar(
          // Closing the review is a cross, apart from the arrow that goes
          // back an entry, so neither is taken for the other. A phone has
          // room for one: with an entry to go back to, closing is in its
          // menu.
          leadingWidth: leadingCount > 1 ? 48.0 * leadingCount : null,
          leading: leadingCount == 0
              ? null
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (canClose && (wide || behind == null))
                      IconButton(
                        key: const ValueKey('lexicon-close'),
                        tooltip: 'Close the review',
                        icon: const Icon(Icons.close),
                        onPressed: _close,
                      ),
                    if (behind != null)
                      IconButton(
                        key: const ValueKey('lexicon-back'),
                        tooltip: 'Back to ${behind.id}',
                        icon: const Icon(Icons.arrow_back),
                        onPressed: _back,
                      ),
                    if (listInDrawer)
                      Builder(
                        builder: (context) => IconButton(
                          key: const ValueKey('lexicon-entry-list'),
                          tooltip: 'Entries',
                          icon: const Icon(Icons.list),
                          onPressed: () => Scaffold.of(context).openDrawer(),
                        ),
                      ),
                  ],
                ),
          automaticallyImplyLeading: false,
          title: entry == null
              ? const Text('Lexicon review')
              : Tooltip(
                  message: 'Copy id',
                  child: InkWell(
                    key: const ValueKey('lexicon-copy-id'),
                    onTap: () async {
                      await Clipboard.setData(ClipboardData(text: entry.id));
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Copied ${entry.id}')),
                      );
                    },
                    child: Text(
                      'Lexicon: ${entry.id}${entry.dirty ? ' •' : ''}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
          actions: [
            if ((review?.editable ?? false) &&
                entry != null &&
                _detailsLoaded.contains(_detailKey(entry))) ...[
              _signOffButton(entry),
              const SizedBox(width: 8),
              if (wide)
                Row(
                  children: [
                    const Text('Edit'),
                    Switch(
                      value: _editing,
                      onChanged: (v) => setState(() => _editing = v),
                    ),
                  ],
                ),
              IconButton(
                tooltip: 'Save (checked first)',
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                onPressed: entry.dirty && !_saving ? _save : null,
              ),
            ],
            if (entry != null &&
                entry.mobileSourceHash.isNotEmpty &&
                _detailsLoaded.contains(_detailKey(entry))) ...[
              _signOffButton(entry),
              IconButton(
                tooltip: 'Note on whole entry',
                icon: const Icon(Icons.rate_review_outlined),
                onPressed: _saving ? null : () => _note('entry', ''),
              ),
            ],
            if (wide) ...[
              IconButton(
                tooltip: 'Semitic sounds',
                icon: const Icon(Icons.record_voice_over_outlined),
                onPressed: _openSemiticSounds,
              ),
              IconButton(
                tooltip: 'Reload from disk',
                icon: const Icon(Icons.refresh),
                onPressed: _reload,
              ),
            ] else
              // A phone has no room for these beside the sign-off button.
              PopupMenuButton<String>(
                key: const ValueKey('lexicon-more'),
                onSelected: (choice) {
                  switch (choice) {
                    case 'edit':
                      setState(() => _editing = !_editing);
                    case 'sounds':
                      _openSemiticSounds();
                    case 'reload':
                      _reload();
                    case 'close':
                      _close();
                  }
                },
                itemBuilder: (_) => [
                  if ((review?.editable ?? false) &&
                      entry != null &&
                      _detailsLoaded.contains(_detailKey(entry)))
                    CheckedPopupMenuItem(
                      value: 'edit',
                      checked: _editing,
                      child: const Text('Edit'),
                    ),
                  const PopupMenuItem(
                    value: 'sounds',
                    child: Text('Semitic sounds'),
                  ),
                  const PopupMenuItem(
                    value: 'reload',
                    child: Text('Reload from disk'),
                  ),
                  if (canClose && behind != null)
                    const PopupMenuItem(
                      value: 'close',
                      child: Text('Close the review'),
                    ),
                ],
              ),
          ],
        ),
        drawer: wide || review == null || review.entries.length < 2
            ? null
            : Drawer(child: _entryList(review, closeDrawer: true)),
        body: _body(review, entry, wide),
      ),
    );
  }

  void _openSemiticSounds() => SemiticSoundsPage.open(
    context,
    onNavigateToPassage: widget.onNavigateToPassage,
  );

  Future<void> _reload() async {
    if (await _confirmDiscard()) await _load();
  }

  Widget _signOffButton(LexiconEntryDraft entry) {
    if (entry.mobileSourceHash.isNotEmpty) {
      final hasCurrentNotes = entry.mobileNotes.any(
        (note) => note['sourceHash'] == entry.mobileSourceHash,
      );
      return OutlinedButton.icon(
        key: const ValueKey('lexicon-mobile-approve'),
        icon: Icon(
          entry.mobileApprovedOn == null
              ? Icons.verified_outlined
              : Icons.verified,
        ),
        label: Text(entry.mobileApprovedOn == null ? 'Approve' : 'Approved'),
        onPressed: _saving || entry.mobileApprovedOn != null || hasCurrentNotes
            ? null
            : _signOff,
      );
    }
    if (entry.signOff == LexiconSignOff.signedOff && !entry.dirty) {
      return OutlinedButton.icon(
        key: const ValueKey('lexicon-withdraw-sign-off'),
        icon: const Icon(Icons.undo, size: 18),
        label: const Text('Withdraw sign-off'),
        onPressed: _saving ? null : () => _signOff(withdraw: true),
      );
    }
    return FilledButton.icon(
      key: const ValueKey('lexicon-sign-off'),
      icon: const Icon(Icons.verified_outlined, size: 18),
      label: Text(entry.dirty ? 'Save & sign off' : 'Sign off'),
      onPressed: _saving ? null : _signOff,
    );
  }

  Widget _body(LexiconReview? review, LexiconEntryDraft? entry, bool wide) {
    if (_loadError != null) {
      return _message('Could not load the lexicon: $_loadError', retry: true);
    }
    if (review == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (review.error.isNotEmpty && review.entries.isEmpty) {
      return _message(review.error, retry: true);
    }
    if (entry == null) {
      return _message('No entries in ${review.dir}.', retry: true);
    }
    if (!_detailsLoaded.contains(_detailKey(entry))) {
      if (_detailError != null && _detailLoading == null) {
        return _message(
          'Could not load ${entry.id}: $_detailError',
          retry: true,
        );
      }
      return const Center(child: CircularProgressIndicator());
    }
    final LexiconNavigate? navigate = widget.onNavigateToPassage == null
        ? null
        : (book, chapter, verse) {
            Navigator.of(context).pop();
            widget.onNavigateToPassage!(book, chapter, verse);
          };
    final nameFrom = _nameFrom;
    final view = HaqorLexiconEntryView(
      key: ValueKey(_detailKey(entry)),
      entry: entry,
      editing: _editing && review.editable,
      onEdit: _edit,
      onReviewNote: entry.mobileSourceHash.isEmpty ? null : _note,
      showSignOff: true,
      onNavigateToPassage: navigate,
      onOpenName: (name) => _openName(name, navigate),
      currentName: (name) => review.entries.firstWhere(
        (e) => e.isName && e.id == name.id,
        orElse: () => name,
      ),
      onOpenRoot: entry.isName && nameFrom != null
          ? () => unawaited(_select(nameFrom))
          : null,
      rootBehind: nameFrom == null ? null : review.entries[nameFrom].id,
      // A compound name's every root selects its entry, to review it.
      onOpenRootEntry: (id) {
        final index = review.entries.indexWhere((e) => !e.isName && e.id == id);
        if (index >= 0) unawaited(_select(index, from: null));
      },
    );
    if (!wide || review.entries.length < 2) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            children: [
              if (entry.mobileNotes.isNotEmpty) _mobileNotes(entry),
              Expanded(child: view),
            ],
          ),
        ),
      );
    }
    return Row(
      children: [
        SizedBox(width: 280, child: _entryList(review)),
        const VerticalDivider(width: 1),
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                children: [
                  if (entry.mobileNotes.isNotEmpty) _mobileNotes(entry),
                  Expanded(child: view),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _mobileNotes(LexiconEntryDraft entry) => ExpansionTile(
    title: Text('Review notes (${entry.mobileNotes.length})'),
    children: [
      for (final note in entry.mobileNotes)
        ListTile(
          title: Text('${note['targetKind']} ${note['targetKey']}'.trim()),
          subtitle: Text('${note['note']}'),
        ),
    ],
  );

  Widget _entryList(LexiconReview review, {bool closeDrawer = false}) {
    final visible = _visible(review);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: TextField(
            key: const ValueKey('lexicon-review-search'),
            controller: _searchController,
            decoration: InputDecoration(
              isDense: true,
              prefixIcon: const Icon(Icons.search, size: 20),
              hintText: 'id, root or gloss',
              border: const OutlineInputBorder(),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      key: const ValueKey('lexicon-review-clear-search'),
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                        _keepSelectionVisible();
                      },
                    ),
            ),
            onChanged: (v) {
              setState(() => _query = v);
              _keepSelectionVisible();
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Wrap(
            spacing: 6,
            children: [
              for (final f in _ListFilter.values)
                ChoiceChip(
                  key: ValueKey('lexicon-filter-${f.name}'),
                  visualDensity: VisualDensity.compact,
                  label: Text(
                    '${f.label} ${review.entries.where(f.shows).length}',
                  ),
                  selected: _filter == f,
                  onSelected: (_) {
                    setState(() => _filter = f);
                    _keepSelectionVisible();
                  },
                ),
            ],
          ),
        ),
        if (widget.readerChapter case final chapter?)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Tooltip(
                message: _chapterError != null
                    ? 'Could not find the entries in ${chapter.label}: '
                          '$_chapterError'
                    : 'Only the entries whose words are used in '
                          '${chapter.label}, or that cite it',
                child: FilterChip(
                  key: const ValueKey('lexicon-filter-chapter'),
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.menu_book_outlined, size: 18),
                  label: Text(switch (_chapterEntries) {
                    final found? =>
                      'In ${chapter.label} '
                          '${review.entries.where(found.holds).length}',
                    null => 'In ${chapter.label}',
                  }),
                  selected: _inChapter,
                  onSelected: _chapterEntries == null
                      ? null
                      : (selected) {
                          setState(() => _inChapter = selected);
                          _keepSelectionVisible();
                        },
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<_EntryTypeFilter>(
                      key: const ValueKey('lexicon-entry-type'),
                      initialValue: _entryType,
                      isExpanded: true,
                      isDense: true,
                      decoration: const InputDecoration(
                        labelText: 'Entry type',
                      ),
                      items: [
                        for (final type in _EntryTypeFilter.values)
                          DropdownMenuItem(
                            value: type,
                            child: Text(type.label),
                          ),
                      ],
                      onChanged: (type) {
                        if (type != null) {
                          setState(() => _entryType = type);
                          _keepSelectionVisible();
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<_OriginFilter>(
                      key: const ValueKey('lexicon-origins'),
                      initialValue: _origins,
                      isExpanded: true,
                      isDense: true,
                      decoration: const InputDecoration(
                        labelText: 'Roots in spelling',
                      ),
                      items: [
                        for (final origins in _OriginFilter.values)
                          DropdownMenuItem(
                            value: origins,
                            child: Text(origins.label),
                          ),
                      ],
                      onChanged: (origins) {
                        if (origins != null) {
                          setState(() => _origins = origins);
                          _keepSelectionVisible();
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              DropdownButtonFormField<_ShowOnly>(
                key: const ValueKey('lexicon-show-only'),
                initialValue: _showOnly,
                isExpanded: true,
                isDense: true,
                decoration: const InputDecoration(labelText: 'Show only'),
                items: [
                  for (final only in _ShowOnly.values)
                    DropdownMenuItem(value: only, child: Text(only.label)),
                ],
                onChanged: (only) {
                  if (only != null) {
                    setState(() => _showOnly = only);
                    _keepSelectionVisible();
                  }
                },
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<_SizeFilter>(
                      key: const ValueKey('lexicon-size'),
                      initialValue: _size,
                      isExpanded: true,
                      isDense: true,
                      decoration: const InputDecoration(labelText: 'Words'),
                      items: [
                        for (final size in _SizeFilter.values)
                          DropdownMenuItem(
                            value: size,
                            child: Text(size.label),
                          ),
                      ],
                      onChanged: (size) {
                        if (size != null) {
                          setState(() => _size = size);
                          _keepSelectionVisible();
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<_EvidenceFilter>(
                      key: const ValueKey('lexicon-evidence'),
                      initialValue: _evidence,
                      isExpanded: true,
                      isDense: true,
                      decoration: const InputDecoration(labelText: 'Evidence'),
                      items: [
                        for (final evidence in _EvidenceFilter.values)
                          DropdownMenuItem(
                            value: evidence,
                            child: Text(evidence.label),
                          ),
                      ],
                      onChanged: (evidence) {
                        if (evidence != null) {
                          setState(() => _evidence = evidence);
                          _keepSelectionVisible();
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<_DoctrineFilter>(
                      key: const ValueKey('lexicon-doctrine'),
                      initialValue: _doctrine,
                      isExpanded: true,
                      isDense: true,
                      decoration: const InputDecoration(labelText: 'Doctrine'),
                      items: [
                        for (final doctrine in _DoctrineFilter.values)
                          DropdownMenuItem(
                            value: doctrine,
                            child: Text(doctrine.label),
                          ),
                      ],
                      onChanged: (doctrine) {
                        if (doctrine != null) {
                          setState(() => _doctrine = doctrine);
                          _keepSelectionVisible();
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<_CognateFilter>(
                      key: const ValueKey('lexicon-cognates'),
                      initialValue: _cognates,
                      isExpanded: true,
                      isDense: true,
                      decoration: const InputDecoration(labelText: 'Cognates'),
                      items: [
                        for (final cognates in _CognateFilter.values)
                          DropdownMenuItem(
                            value: cognates,
                            child: Text(cognates.label),
                          ),
                      ],
                      onChanged: (cognates) {
                        if (cognates != null) {
                          setState(() => _cognates = cognates);
                          _keepSelectionVisible();
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              DropdownButtonFormField<_SortOrder>(
                key: const ValueKey('lexicon-sort-order'),
                initialValue: _sortOrder,
                isExpanded: true,
                isDense: true,
                decoration: const InputDecoration(labelText: 'Sort by'),
                items: [
                  for (final order in _SortOrder.values)
                    DropdownMenuItem(value: order, child: Text(order.label)),
                ],
                onChanged: (order) {
                  if (order != null) setState(() => _sortOrder = order);
                },
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              '${visible.length} of ${review.entries.length} '
              '${review.entries.length == 1 ? 'entry' : 'entries'}',
              key: const ValueKey('lexicon-review-count'),
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ),
        ),
        const Divider(height: 12),
        Expanded(
          child: visible.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      _filter == _ListFilter.toReview &&
                              _query.isEmpty &&
                              _entryType == _EntryTypeFilter.all &&
                              _showOnly == _ShowOnly.any &&
                              _size == _SizeFilter.any &&
                              _evidence == _EvidenceFilter.any &&
                              _doctrine == _DoctrineFilter.any &&
                              _cognates == _CognateFilter.any &&
                              _origins == _OriginFilter.any &&
                              !_inChapter
                          ? 'Every entry is signed off.'
                          : 'No entries match.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView(children: _listRows(review, visible, closeDrawer)),
        ),
      ],
    );
  }

  /// The list's rows: each name indented under the root it is formed from,
  /// with the root shown faintly above its names when the list leaves it out.
  List<Widget> _listRows(
    LexiconReview review,
    List<(int, LexiconEntryDraft)> visible,
    bool closeDrawer,
  ) {
    final rootOf = _nameRoots(review);
    final namesOf = <int, List<LexiconEntryDraft>>{};
    for (final MapEntry(key: name, value: root) in rootOf.entries) {
      (namesOf[root] ??= []).add(review.entries[name]);
    }
    final shown = {for (final (i, _) in visible) i};
    final rows = <Widget>[];
    int? group;
    for (final (i, e) in visible) {
      final root = rootOf[i];
      if (root != null && root != group && !shown.contains(root)) {
        rows.add(
          _listRow(
            root,
            review.entries[root],
            closeDrawer,
            outside: true,
            names: namesOf[root] ?? const [],
          ),
        );
      }
      group = root ?? i;
      rows.add(
        _listRow(
          i,
          e,
          closeDrawer,
          indented: root != null,
          names: namesOf[i] ?? const [],
        ),
      );
    }
    return rows;
  }

  /// A row of the list; a root's row marks where each of its [names] stands
  /// in review too, small, before its own mark.
  Widget _listRow(
    int index,
    LexiconEntryDraft entry,
    bool closeDrawer, {
    bool indented = false,
    bool outside = false,
    List<LexiconEntryDraft> names = const [],
  }) {
    final theme = Theme.of(context);
    final faint = outside ? theme.colorScheme.onSurfaceVariant : null;
    final title = _title(entry);
    return ListTile(
      key: ValueKey(
        outside
            ? 'lexicon-group-${_detailKey(entry)}'
            : 'lexicon-entry-${_detailKey(entry)}',
      ),
      selected: index == _selected,
      dense: indented,
      contentPadding: EdgeInsetsDirectional.only(
        start: indented ? 40 : 16,
        end: 16,
      ),
      leading: indented
          ? Icon(
              Icons.subdirectory_arrow_right,
              size: 18,
              color: theme.colorScheme.outline,
            )
          : null,
      minLeadingWidth: 0,
      title: Text(
        title,
        textDirection: TextDirection.rtl,
        style: foreignStyle(
          title,
          size: indented ? 18 : 20,
        ).copyWith(color: faint),
      ),
      subtitle: Text(
        '${entry.id}${entry.dirty ? ' •' : ''} · '
        '${switch (_sortOrder) {
          _SortOrder.uses => '${entry.uses} uses · ',
          _SortOrder.quickest when !entry.isName => '${entry.wordCount} '
              '${entry.wordCount == 1 ? 'word' : 'words'}'
              '${entry.evidence == LexiconEvidence.unknown ? '' : ', ${entry.evidence.name}'} · ',
          _ => '',
        }}'
        '${entry.doctrineCount == 0 ? '' : '${entry.doctrineCount} doctrine · '}'
        '${entry.cognateCount == 0 ? '' : '${entry.cognateCount} '
                  '${entry.cognateCount == 1 ? 'cognate' : 'cognates'} · '}'
        '${(entry.data['gloss'] as String?) ?? ''}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: faint == null ? null : TextStyle(color: faint),
      ),
      trailing: names.isEmpty
          ? LexiconSignOffIcon(entry: entry)
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // A root with many names (בית has forty) would push its row
                // past the list's width; past a few, one summary mark.
                if (names.length <= _maxNameMarks)
                  for (final name in names)
                    LexiconSignOffIcon(
                      key: ValueKey('lexicon-name-mark-${entry.id}-${name.id}'),
                      entry: name,
                      size: 14,
                      label: _title(name),
                    )
                else
                  _NameMarksSummary(
                    key: ValueKey('lexicon-name-marks-${entry.id}'),
                    names: names,
                  ),
                const SizedBox(width: 6),
                LexiconSignOffIcon(entry: entry),
              ],
            ),
      onTap: () async {
        if (closeDrawer) Navigator.of(context).pop();
        await _select(index);
      },
    );
  }

  Widget _message(String text, {bool retry = false}) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, textAlign: TextAlign.center),
          if (retry) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _load, child: const Text('Retry')),
          ],
        ],
      ),
    ),
  );
}
