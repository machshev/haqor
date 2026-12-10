import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../bible_data.dart';
import '../lexicon/haqor_lexicon_store.dart' show LexiconSignOff;
import '../lexicon/haqor_lexicon_view.dart' show LexiconNavigate, foreignStyle;
import 'question_review_store.dart';

/// Review the chapter quiz questions as they are played, with the text of
/// their verses. A source checkout allows checked edits and sign-off; the
/// bundled database allows version-bound approval and notes that sync with
/// progress, as the lexicon review does.
class QuestionReviewPage extends StatefulWidget {
  const QuestionReviewPage({
    super.key,
    this.store,
    this.onNavigateToPassage,
    this.today,
    this.useEnglishBookNames = true,
  });

  final QuestionReviewStore? store;
  final LexiconNavigate? onNavigateToPassage;

  /// The day a save or sign-off is dated, `YYYY-MM-DD`; today if null.
  final String Function()? today;
  final bool useEnglishBookNames;

  static Future<void> open(
    BuildContext context, {
    LexiconNavigate? onNavigateToPassage,
    bool useEnglishBookNames = true,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => QuestionReviewPage(
        onNavigateToPassage: onNavigateToPassage,
        useEnglishBookNames: useEnglishBookNames,
      ),
    ),
  );

  @override
  State<QuestionReviewPage> createState() => _QuestionReviewPageState();
}

/// Which questions the list shows.
enum _ListFilter {
  toReview('To review'),
  signedOff('Signed off'),
  all('All');

  const _ListFilter(this.label);
  final String label;

  bool shows(QuestionDraft q) => switch (this) {
    toReview => q.signOff.toReview,
    signedOff => !q.signOff.toReview,
    all => true,
  };
}

/// The grades, youngest first, as `games.json` names them.
const _grades = ['little', 'junior', 'teen', 'adult'];

class _QuestionReviewPageState extends State<QuestionReviewPage> {
  late final QuestionReviewStore _store = widget.store ?? QuestionReviewStore();
  QuestionReviewData? _review;
  Object? _loadError;
  int _selected = 0;
  bool _editing = false;
  bool _saving = false;
  _ListFilter? _filter;

  /// The grade the list keeps to; null for every grade.
  String? _grade;
  String _query = '';
  final TextEditingController _searchController = TextEditingController();
  int _loadVersion = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _today() =>
      widget.today?.call() ?? DateTime.now().toIso8601String().substring(0, 10);

  QuestionDraft? get _question {
    final questions = _review?.questions ?? const [];
    return questions.isEmpty ? null : questions[_selected];
  }

  Future<void> _load() async {
    final version = ++_loadVersion;
    setState(() {
      _review = null;
      _loadError = null;
    });
    try {
      final review = await _store.load();
      if (!mounted || version != _loadVersion) return;
      setState(() {
        _review = review;
        if (review.questions.isEmpty) return;
        _filter ??= review.questions.any((q) => q.signOff.toReview)
            ? _ListFilter.toReview
            : _ListFilter.all;
        _selected = _selected.clamp(0, review.questions.length - 1);
        if (!_visible(review).any((row) => row.$1 == _selected)) {
          final first = _visible(review).firstOrNull;
          if (first != null) _selected = first.$1;
        }
      });
    } catch (error) {
      if (mounted && version == _loadVersion) {
        setState(() => _loadError = error);
      }
    }
  }

  /// The questions the list shows, with their index among all of them, in
  /// the Bible's order.
  List<(int, QuestionDraft)> _visible(QuestionReviewData review) {
    final filter = _filter ?? _ListFilter.all;
    final query = _query.trim().toLowerCase();
    return [
      for (final (i, q) in review.questions.indexed)
        if (filter.shows(q) &&
            (_grade == null || q.grade == _grade) &&
            (query.isEmpty || _matches(q, query)))
          (i, q),
    ];
  }

  bool _matches(QuestionDraft q, String query) =>
      q.id.contains(query) ||
      q.question.toLowerCase().contains(query) ||
      q.answer.toLowerCase().contains(query) ||
      _chapterTitle(q).toLowerCase().contains(query);

  String _chapterTitle(QuestionDraft q) =>
      '${bookDisplayName(q.book - 1, useEnglish: widget.useEnglishBookNames)} '
      '${q.chapter}';

  void _keepSelectionVisible() {
    final review = _review;
    if (review == null || _question?.dirty == true) return;
    final visible = _visible(review);
    if (visible.isEmpty || visible.any((row) => row.$1 == _selected)) return;
    setState(() => _selected = visible.first.$1);
  }

  Future<bool> _confirmDiscard() async {
    final q = _question;
    if (q == null || !q.dirty) return true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard changes?'),
        content: Text('"${q.id}" has unsaved changes.'),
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

  Future<void> _select(int index) async {
    if (index == _selected) return;
    if (!await _confirmDiscard() || !mounted) return;
    if (_question?.dirty ?? false) await _load();
    if (mounted) setState(() => _selected = index);
  }

  /// The question after the selected one in the list as shown, wrapping
  /// round; null when there is no other.
  int? _next() {
    final visible = _visible(_review!);
    final at = visible.indexWhere((row) => row.$1 == _selected);
    return [
      ...visible.skip(at + 1),
      ...visible.take(at < 0 ? 0 : at),
    ].where((row) => row.$1 != _selected).firstOrNull?.$1;
  }

  void _say(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  /// Edit one text field of the selected question.
  Future<void> _edit(
    String key,
    String label,
    String value, {
    bool multiline = false,
  }) async {
    var text = value;
    final edited = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit $label'),
        content: SizedBox(
          width: 560,
          child: TextFormField(
            key: const ValueKey('question-edit-field'),
            initialValue: value,
            onChanged: (v) => text = v,
            autofocus: true,
            minLines: multiline ? 3 : 1,
            maxLines: multiline ? 10 : 1,
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              helperText: switch (key) {
                'wrong' => 'One wrong answer a line',
                'refs' => 'One reference a line: Rom.3.23 or Rom.3.21-26',
                _ => null,
              },
            ),
            onFieldSubmitted: multiline
                ? null
                : (v) => Navigator.of(context).pop(v),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(text),
            child: const Text('Done'),
          ),
        ],
      ),
    );
    final q = _question;
    if (edited == null || q == null || !mounted) return;
    final trimmed = edited.trim();
    if (trimmed == value.trim()) return;
    setState(() {
      if (key == 'wrong' || key == 'refs') {
        q.set(key, [
          for (final line in trimmed.split('\n'))
            if (line.trim().isNotEmpty) line.trim(),
        ]);
      } else {
        q.set(key, trimmed);
      }
    });
  }

  /// Save the question: the core's message if saved, or null if not (the
  /// refusal is shown in full).
  Future<String?> _persist(QuestionDraft q) async {
    setState(() => _saving = true);
    try {
      final status = await _store.save(q);
      if (!mounted) return status.success ? status.message : null;
      if (status.success) {
        setState(() => q.dirty = false);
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
      _say('No reply from the core; not saved.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    return null;
  }

  Future<void> _save() async {
    final q = _question;
    if (q == null) return;
    final before = Map<String, dynamic>.of(q.data);
    q.data['updated'] = _today();
    final message = await _persist(q);
    if (message == null) {
      setState(() {
        q.data
          ..clear()
          ..addAll(before);
      });
    } else {
      _say(message);
      // Fetch the text of any references changed.
      await _load();
    }
  }

  /// Sign the question off today and save it, with any unsaved edits; with
  /// [withdraw], put it back to draft. On a phone, approve it for sync.
  Future<void> _signOff({bool withdraw = false}) async {
    final q = _question;
    if (q == null) return;
    final advance = withdraw ? null : _next();
    if (q.onPhone) {
      if (withdraw) return;
      setState(() => _saving = true);
      try {
        final result = await _store.review(q);
        if (!result.success) throw StateError(result.message);
        if (!mounted) return;
        setState(() => q.approvedOn = _today());
        if (advance != null) {
          setState(() => _selected = advance);
        } else {
          _say('${q.id}: approval saved for sync');
        }
      } catch (error) {
        _say('Could not approve: $error');
      } finally {
        if (mounted) setState(() => _saving = false);
      }
      return;
    }
    final before = Map<String, dynamic>.of(q.data);
    final wasDirty = q.dirty;
    final today = _today();
    setState(() {
      if (q.dirty) q.data['updated'] = today;
      q.setSignOff(withdraw ? null : today);
    });
    final saved = await _persist(q) != null;
    if (!mounted) return;
    if (!saved) {
      setState(() {
        q.data
          ..clear()
          ..addAll(before);
        q.dirty = wasDirty;
      });
      return;
    }
    if (advance != null) {
      setState(() => _selected = advance);
    } else {
      _say(withdraw ? '${q.id}: sign-off withdrawn' : '${q.id}: signed off');
    }
  }

  Future<void> _note() async {
    final q = _question;
    if (q == null || !q.onPhone) return;
    var text = '';
    final note = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Review note'),
        content: TextFormField(
          key: const ValueKey('question-note-field'),
          onChanged: (v) => text = v,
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
            onPressed: () => Navigator.of(context).pop(text.trim()),
            child: const Text('Save note'),
          ),
        ],
      ),
    );
    if (note == null || note.isEmpty || !mounted) return;
    setState(() => _saving = true);
    try {
      final result = await _store.review(q, note: note);
      if (!result.success) throw StateError(result.message);
      if (!mounted) return;
      setState(() {
        q.approvedOn = null;
        q.notes.add(note);
      });
      _say('Review note saved for sync');
    } catch (error) {
      _say('Could not save note: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final review = _review;
    final q = _question;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return PopScope(
      canPop: !(q?.dirty ?? false),
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmDiscard() && context.mounted) {
          q?.dirty = false;
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: q == null
              ? const Text('Question review')
              : Tooltip(
                  message: 'Copy id',
                  child: InkWell(
                    key: const ValueKey('question-copy-id'),
                    onTap: () async {
                      await Clipboard.setData(ClipboardData(text: q.id));
                      _say('Copied ${q.id}');
                    },
                    child: Text(
                      '${q.id}${q.dirty ? ' •' : ''}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
          actions: [
            if (q != null && (review?.editable ?? false)) ...[
              _signOffButton(q),
              const SizedBox(width: 8),
              const Text('Edit'),
              Switch(
                key: const ValueKey('question-edit'),
                value: _editing,
                onChanged: (v) => setState(() => _editing = v),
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
                onPressed: q.dirty && !_saving ? _save : null,
              ),
            ],
            if (q != null && q.onPhone) ...[
              _signOffButton(q),
              IconButton(
                tooltip: 'Review note',
                icon: const Icon(Icons.rate_review_outlined),
                onPressed: _saving ? null : _note,
              ),
            ],
            IconButton(
              tooltip: 'Reload',
              icon: const Icon(Icons.refresh),
              onPressed: () async {
                if (await _confirmDiscard()) await _load();
              },
            ),
          ],
        ),
        drawer: wide || review == null || review.questions.length < 2
            ? null
            : Drawer(child: _list(review, closeDrawer: true)),
        body: _body(review, q, wide),
      ),
    );
  }

  Widget _signOffButton(QuestionDraft q) {
    if (q.onPhone) {
      return OutlinedButton.icon(
        key: const ValueKey('question-approve'),
        icon: Icon(
          q.approvedOn == null ? Icons.verified_outlined : Icons.verified,
        ),
        label: Text(q.approvedOn == null ? 'Approve' : 'Approved'),
        onPressed: _saving || q.approvedOn != null || q.notes.isNotEmpty
            ? null
            : _signOff,
      );
    }
    if (q.signOff == LexiconSignOff.signedOff && !q.dirty) {
      return OutlinedButton.icon(
        key: const ValueKey('question-withdraw'),
        icon: const Icon(Icons.undo, size: 18),
        label: const Text('Withdraw sign-off'),
        onPressed: _saving ? null : () => _signOff(withdraw: true),
      );
    }
    return FilledButton.icon(
      key: const ValueKey('question-sign-off'),
      icon: const Icon(Icons.verified_outlined, size: 18),
      label: Text(q.dirty ? 'Save & sign off' : 'Sign off'),
      onPressed: _saving ? null : _signOff,
    );
  }

  Widget _message(String text) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: _load, child: const Text('Retry')),
        ],
      ),
    ),
  );

  Widget _body(QuestionReviewData? review, QuestionDraft? q, bool wide) {
    if (_loadError != null) {
      return _message('Could not load the questions: $_loadError');
    }
    if (review == null) return const Center(child: CircularProgressIndicator());
    if (review.error.isNotEmpty && review.questions.isEmpty) {
      return _message(review.error);
    }
    if (q == null) return _message('No chapter questions in ${review.dir}.');
    final detail = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: _detail(review, q),
      ),
    );
    if (!wide || review.questions.length < 2) return detail;
    return Row(
      children: [
        SizedBox(width: 320, child: _list(review)),
        const VerticalDivider(width: 1),
        Expanded(child: detail),
      ],
    );
  }

  Widget _list(QuestionReviewData review, {bool closeDrawer = false}) {
    final theme = Theme.of(context);
    final visible = _visible(review);
    final rows = <Widget>[];
    String? heading;
    for (final (i, q) in visible) {
      final title = _chapterTitle(q);
      if (title != heading) {
        heading = title;
        rows.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(title, style: theme.textTheme.titleSmall),
          ),
        );
      }
      rows.add(
        ListTile(
          key: ValueKey('question-row-${q.id}'),
          dense: true,
          selected: i == _selected,
          leading: _statusIcon(q),
          title: Text(q.question, maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: Text(q.grade),
          onTap: () async {
            if (closeDrawer) Navigator.of(context).pop();
            await _select(i);
          },
        ),
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: TextField(
            key: const ValueKey('question-review-search'),
            controller: _searchController,
            decoration: InputDecoration(
              isDense: true,
              prefixIcon: const Icon(Icons.search, size: 20),
              hintText: 'Chapter, id or words',
              border: const OutlineInputBorder(),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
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
                  key: ValueKey('question-filter-${f.name}'),
                  visualDensity: VisualDensity.compact,
                  label: Text(
                    '${f.label} ${review.questions.where(f.shows).length}',
                  ),
                  selected: _filter == f,
                  onSelected: (_) {
                    setState(() => _filter = f);
                    _keepSelectionVisible();
                  },
                ),
              DropdownButton<String?>(
                key: const ValueKey('question-grade-filter'),
                value: _grade,
                underline: const SizedBox.shrink(),
                onChanged: (g) {
                  setState(() => _grade = g);
                  _keepSelectionVisible();
                },
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('All grades'),
                  ),
                  for (final g in _grades)
                    DropdownMenuItem(value: g, child: Text(g)),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: visible.isEmpty
              ? const Center(child: Text('Nothing to show.'))
              : ListView(children: rows),
        ),
      ],
    );
  }

  Widget _statusIcon(QuestionDraft q) => switch (q.signOff) {
    LexiconSignOff.signedOff => const Tooltip(
      message: 'Signed off',
      child: Icon(Icons.verified, color: Colors.green, size: 20),
    ),
    LexiconSignOff.changed => const Tooltip(
      message: 'Changed since sign-off',
      child: Icon(Icons.change_circle_outlined, color: Colors.orange, size: 20),
    ),
    LexiconSignOff.draft => const Tooltip(
      message: 'Draft',
      child: Icon(Icons.radio_button_unchecked, size: 20),
    ),
  };

  Widget _detail(QuestionReviewData review, QuestionDraft q) {
    final theme = Theme.of(context);
    final editing = _editing && review.editable;
    Widget editable(
      Widget child,
      String key,
      String label,
      String value, {
      bool multiline = false,
    }) => editing
        ? InkWell(
            key: ValueKey('question-edit-$key'),
            onTap: () => _edit(key, label, value, multiline: multiline),
            child: Row(
              children: [
                Expanded(child: child),
                const Icon(Icons.edit_outlined, size: 18),
              ],
            ),
          )
        : child;
    final status = switch (q.signOff) {
      LexiconSignOff.signedOff => 'Signed off ${q.signedOffOn ?? ''}',
      LexiconSignOff.changed =>
        'Changed since sign-off on ${q.signedOffOn ?? ''}',
      LexiconSignOff.draft => 'Draft',
    };
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Chip(label: Text(_chapterTitle(q))),
            if (editing)
              DropdownButton<String>(
                key: const ValueKey('question-grade'),
                value: _grades.contains(q.grade) ? q.grade : null,
                onChanged: (g) {
                  if (g != null && g != q.grade) {
                    setState(() => q.set('grade', g));
                  }
                },
                items: [
                  for (final g in _grades)
                    DropdownMenuItem(value: g, child: Text(g)),
                ],
              )
            else
              Chip(label: Text(q.grade)),
            Chip(avatar: _statusIcon(q), label: Text(status)),
          ],
        ),
        const SizedBox(height: 16),
        editable(
          Text(q.question, style: theme.textTheme.headlineSmall),
          'question',
          'question',
          q.question,
          multiline: true,
        ),
        const SizedBox(height: 16),
        editable(
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.check_circle, color: Colors.green),
            title: Text(q.answer, style: theme.textTheme.titleMedium),
          ),
          'answer',
          'answer',
          q.answer,
        ),
        editable(
          Column(
            children: [
              for (final w in q.wrong)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.cancel_outlined,
                    color: theme.colorScheme.error,
                  ),
                  title: Text(w),
                ),
            ],
          ),
          'wrong',
          'wrong answers',
          q.wrong.join('\n'),
          multiline: true,
        ),
        if (q.note.isNotEmpty || editing) ...[
          const SizedBox(height: 8),
          editable(
            Text(
              q.note.isEmpty ? '(No note)' : q.note,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontStyle: FontStyle.italic,
              ),
            ),
            'note',
            'note',
            q.note,
            multiline: true,
          ),
        ],
        if (q.notes.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Review notes', style: theme.textTheme.titleSmall),
                  for (final n in q.notes)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(n),
                    ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),
        editable(
          Text(
            'Verses: ${q.refs.join(', ')}',
            style: theme.textTheme.titleSmall,
          ),
          'refs',
          'references',
          q.refs.join('\n'),
          multiline: true,
        ),
        if (q.dirty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Save to see the text of changed references.',
              style: theme.textTheme.bodySmall,
            ),
          ),
        for (final v in q.verses)
          Card(
            key: ValueKey('question-verse-${v.reference}'),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${bookDisplayName(v.book - 1, useEnglish: widget.useEnglishBookNames)} '
                          '${v.chapter}:${v.verse}',
                          style: theme.textTheme.labelLarge,
                        ),
                      ),
                      if (widget.onNavigateToPassage != null)
                        IconButton(
                          tooltip: 'Go to passage',
                          icon: const Icon(Icons.open_in_new, size: 18),
                          onPressed: () async {
                            if (!await _confirmDiscard() || !mounted) return;
                            Navigator.of(context).pop();
                            widget.onNavigateToPassage!(
                              v.book - 1,
                              v.chapter,
                              v.verse,
                            );
                          },
                        ),
                    ],
                  ),
                  if (v.original.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        v.original,
                        style: foreignStyle(v.original, size: 18),
                      ),
                    ),
                  Text(v.english),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
