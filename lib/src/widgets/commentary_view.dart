import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../bible_data.dart';
import '../commentary.dart';
import '../commentary_links.dart';
import '../element_hub.dart';
import '../study_workspace.dart';
import 'element_icon.dart';
import 'markdown_note.dart';
import 'passage_picking.dart';

export '../element_hub.dart' show CommentaryAction;
export 'element_icon.dart';

/// A commentary note's reference, as "Genesis 1:3 · words 2–3".
String commentaryReference(
  StudyPassage anchor, {
  required bool useEnglishBookNames,
}) => passageReference(anchor, useEnglishBookNames: useEnglishBookNames);

/// A note's heading, to stand for it where the whole note does not show:
/// its title, or for a note written without one, the bold words it opens
/// with, or else its first line.
String commentaryNoteTitle(CommentaryNote note) {
  if (note.title.isNotEmpty) return markdownPlainText(note.title);
  final text = note.text.trim();
  final lead = RegExp(r'^\*\*(.+?)\*\*', dotAll: true).firstMatch(text);
  final title = markdownPlainText(lead?.group(1) ?? text.split('\n').first);
  // A heading closes with no stop: "Sinai repeats Eden", not "... Eden."
  return title.replaceFirst(RegExp(r'[.:]$'), '');
}

/// What a note is first on, as a label: its first passage, or the first
/// element it is on.
String commentaryNoteLabel(
  CommentaryNote note, {
  required bool useEnglishBookNames,
}) => note.elements.first.labelFor(useEnglishBookNames: useEnglishBookNames);

/// The elements a note is on, each opening its element: "Genesis 1:3 ·
/// 2:4 · נוח · Noah", a book named where it changes and not at all while it
/// is [contextBook]; elements other than passages show their icon.
class CommentaryReferences extends StatelessWidget {
  const CommentaryReferences({
    super.key,
    required this.elements,
    required this.useEnglishBookNames,
    this.contextBook,
    this.onOpen,
    this.style,
  });

  final List<ElementRef> elements;
  final bool useEnglishBookNames;
  final int? contextBook;
  final ValueChanged<ElementRef>? onOpen;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final open = onOpen;
    final linkStyle = (style ?? const TextStyle()).copyWith(
      fontWeight: FontWeight.bold,
      color: open == null ? null : theme.colorScheme.primary,
    );
    final labels = <String>[];
    var book = contextBook;
    for (final element in elements) {
      final passage = element.knownKind == ElementKind.passage
          ? element.passage
          : null;
      if (passage == null) {
        labels.add(element.labelFor(useEnglishBookNames: useEnglishBookNames));
        continue;
      }
      labels.add(
        passage.bookIndex == book
            ? passage.reference
            : commentaryReference(
                passage,
                useEnglishBookNames: useEnglishBookNames,
              ),
      );
      book = passage.bookIndex;
    }
    final iconSize = (style?.fontSize ?? 14) + 1;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final (i, element) in elements.indexed) ...[
          if (i > 0) Text(' · ', style: style),
          InkWell(
            onTap: open == null ? null : () => open(element),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (element.knownKind != ElementKind.passage)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 2),
                    child: Icon(
                      elementIcon(element),
                      size: iconSize,
                      color: linkStyle.color,
                    ),
                  ),
                Flexible(child: Text(labels[i], style: linkStyle)),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// One commentary note: what it is on (each opening its element), its text
/// and its menu.
class CommentaryNoteCard extends StatelessWidget {
  const CommentaryNoteCard({
    super.key,
    required this.note,
    required this.useEnglishBookNames,
    required this.onAction,
    this.onOpen,
    this.contextBook,
    this.compact = false,
  });

  final CommentaryNote note;
  final bool useEnglishBookNames;
  final void Function(CommentaryNote note, CommentaryAction action) onAction;
  final ValueChanged<ElementRef>? onOpen;

  /// The book the list is already in, whose name its passages leave out.
  final int? contextBook;

  /// Smaller, for the reader's margin.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textStyle = compact ? theme.textTheme.bodySmall : null;
    // What the text links to is left out of the line above: a note that
    // links all it is on has none.
    final linked = noteLinks(note.text);
    final heading = [
      for (final (i, element) in note.elements.indexed)
        if (!(linked.linked.contains(element.key) ||
            (i < note.anchors.length &&
                anchorLinked(note.anchors[i], linked.passages))))
          element,
    ];
    return Card(
      key: ValueKey('commentary-${note.id}'),
      margin: EdgeInsets.symmetric(vertical: compact ? 2 : 4),
      color: theme.colorScheme.surfaceContainerLow,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          compact ? 8 : 12,
          compact ? 2 : 4,
          0,
          compact ? 6 : 10,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.comment_outlined,
                  size: compact ? 14 : 16,
                  color: theme.colorScheme.secondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: CommentaryReferences(
                    elements: heading,
                    useEnglishBookNames: useEnglishBookNames,
                    contextBook: contextBook,
                    onOpen: onOpen,
                    style: compact
                        ? theme.textTheme.labelSmall
                        : theme.textTheme.labelLarge,
                  ),
                ),
                if (note.builtin)
                  Tooltip(
                    message: 'Haqor’s commentary, in every copy of the app',
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(start: 4),
                      child: Text(
                        'Haqor',
                        key: ValueKey('commentary-builtin-${note.id}'),
                        style:
                            (compact
                                    ? theme.textTheme.labelSmall
                                    : theme.textTheme.labelMedium)
                                ?.copyWith(color: theme.colorScheme.tertiary),
                      ),
                    ),
                  ),
                CommentaryMenuButton(
                  onSelected: (action) => onAction(note, action),
                  compact: compact,
                  builtin: note.builtin,
                ),
              ],
            ),
            if (note.title.isNotEmpty)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 12, bottom: 2),
                child: Text(
                  markdownPlainText(note.title),
                  key: ValueKey('commentary-title-${note.id}'),
                  style:
                      (compact
                              ? theme.textTheme.bodySmall
                              : theme.textTheme.titleSmall)
                          ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              // In the margin a long note is cut short; its menu edits it whole.
              child: compact
                  ? Text(
                      markdownPlainText(note.text),
                      style: textStyle,
                      maxLines: 6,
                      overflow: TextOverflow.ellipsis,
                    )
                  : MarkdownNote(
                      note.text,
                      elements: note.elements,
                      style: textStyle,
                      onOpenElement: onOpen,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A commentary note in the reader's margin: its text alone, as many lines
/// as fit the height it is given, the verse beside it. Tapping it opens the
/// whole note, with what it is on and its menu, by [showCommentaryNote].
class CommentaryNoteSummary extends StatelessWidget {
  const CommentaryNoteSummary({
    super.key,
    required this.note,
    required this.onTap,
  });

  final CommentaryNote note;
  final VoidCallback onTap;

  /// The space round the text: the edge's width and the padding.
  static const _padding = EdgeInsetsDirectional.fromSTEB(8, 3, 6, 3);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final style = theme.textTheme.bodySmall!.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final text = markdownPlainText(note.text).replaceAll(RegExp(r'\s+'), ' ');
    final edge = note.builtin ? scheme.tertiary : scheme.secondary;
    return Tooltip(
      message: 'Open the whole note',
      waitDuration: const Duration(milliseconds: 600),
      child: Material(
        key: ValueKey('commentary-${note.id}'),
        color: scheme.surfaceContainerLow,
        borderRadius: const BorderRadiusDirectional.horizontal(
          end: Radius.circular(6),
        ).resolve(Directionality.of(context)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: BorderDirectional(
                start: BorderSide(color: edge, width: 3),
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // As many whole lines as the height allows, and one at least:
                // a one-line verse still shows how its note begins.
                final line = (TextPainter(
                  text: TextSpan(text: 'A', style: style),
                  textDirection: TextDirection.ltr,
                  textScaler: MediaQuery.textScalerOf(context),
                )..layout()).height;
                final room = constraints.maxHeight - _padding.vertical;
                final lines = room.isFinite
                    ? math.max(1, (room / line).floor())
                    : 6;
                return Padding(
                  padding: _padding,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        if (note.title.isNotEmpty)
                          TextSpan(
                            text: '${markdownPlainText(note.title)}  ',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        TextSpan(text: text),
                      ],
                    ),
                    style: style,
                    maxLines: lines,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// The notes starting at one verse, in the verse's height: one alone, or
/// several shown one at a time, with arrows to step through them, so each
/// has the whole height rather than a sliver of it.
class CommentaryNoteGroup extends StatefulWidget {
  const CommentaryNoteGroup({
    super.key,
    required this.notes,
    required this.onOpen,
  });

  final List<CommentaryNote> notes;

  /// Open the whole of [note], one of [notes], stepping through them there
  /// too: completes with the note last shown, which the margin then shows.
  final Future<CommentaryNote?> Function(
    CommentaryNote note,
    List<CommentaryNote> notes,
  )
  onOpen;

  @override
  State<CommentaryNoteGroup> createState() => _CommentaryNoteGroupState();
}

class _CommentaryNoteGroupState extends State<CommentaryNoteGroup> {
  /// The note shown, by id, so it stays shown as notes come and go.
  String? _shown;

  int get _index {
    final i = widget.notes.indexWhere((n) => n.id == _shown);
    return i < 0 ? 0 : i;
  }

  void _step(int by) {
    final n = widget.notes.length;
    setState(() => _shown = widget.notes[(_index + by) % n].id);
  }

  Future<void> _open(CommentaryNote note) async {
    final last = await widget.onOpen(note, widget.notes);
    if (last != null && mounted) setState(() => _shown = last.id);
  }

  @override
  Widget build(BuildContext context) {
    final notes = widget.notes;
    if (notes.isEmpty) return const SizedBox.shrink();
    final note = notes[_index];
    final summary = CommentaryNoteSummary(note: note, onTap: () => _open(note));
    if (notes.length == 1) return summary;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: summary),
        Container(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          padding: const EdgeInsetsDirectional.only(start: 1, end: 2),
          alignment: AlignmentDirectional.topCenter,
          child: CommentaryStepper(
            index: _index,
            count: notes.length,
            onStep: _step,
            compact: true,
          ),
        ),
      ],
    );
  }
}

/// The whole of [note] in a dialog: what it is on, each opening its
/// element, its text as written and its menu. Opening an element or picking
/// from the menu closes the dialog first. With [group], the notes [note] is
/// one of (those starting at one verse), arrows step through them there as
/// in the margin. Completes with the note last shown.
Future<CommentaryNote> showCommentaryNote(
  BuildContext context, {
  required CommentaryNote note,
  required bool useEnglishBookNames,
  required void Function(CommentaryNote note, CommentaryAction action) onAction,
  ValueChanged<ElementRef>? onOpen,
  int? contextBook,
  List<CommentaryNote> group = const [],
}) async {
  final shown = ValueNotifier(note);
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ValueListenableBuilder(
          valueListenable: shown,
          builder: (context, note, _) {
            final i = group.indexWhere((n) => n.id == note.id);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (group.length > 1 && i >= 0)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(start: 8),
                        child: CommentaryStepper(
                          index: i,
                          count: group.length,
                          keyPrefix: 'commentary-popout',
                          onStep: (by) =>
                              shown.value = group[(i + by) % group.length],
                        ),
                      ),
                    const Spacer(),
                    IconButton(
                      key: const ValueKey('commentary-popout-close'),
                      tooltip: 'Close',
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(dialogContext).pop(),
                    ),
                  ],
                ),
                Flexible(
                  child: SingleChildScrollView(
                    key: ValueKey('commentary-popout-scroll-${note.id}'),
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: CommentaryNoteCard(
                      key: ValueKey('commentary-popout-${note.id}'),
                      note: note,
                      useEnglishBookNames: useEnglishBookNames,
                      contextBook: contextBook,
                      onOpen: onOpen == null
                          ? null
                          : (element) {
                              Navigator.of(dialogContext).pop();
                              onOpen(element);
                            },
                      onAction: (note, action) {
                        Navigator.of(dialogContext).pop();
                        onAction(note, action);
                      },
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
  final last = shown.value;
  shown.dispose();
  return last;
}

/// ‹ n/N › arrows stepping through a group of notes; [onStep] is given -1
/// or 1. Keys are [keyPrefix]-previous, -count and -next.
class CommentaryStepper extends StatelessWidget {
  const CommentaryStepper({
    super.key,
    required this.index,
    required this.count,
    required this.onStep,
    this.keyPrefix = 'commentary-group',
    this.compact = false,
  });

  final int index;
  final int count;
  final ValueChanged<int> onStep;
  final String keyPrefix;

  /// Small, for the margin.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Widget arrow(IconData icon, String tooltip, int by, String name) => Tooltip(
      message: tooltip,
      child: InkWell(
        key: ValueKey('$keyPrefix-$name'),
        onTap: () => onStep(by),
        customBorder: const CircleBorder(),
        child: Padding(
          padding: EdgeInsets.all(compact ? 1 : 6),
          child: Icon(icon, size: compact ? 16 : 22, color: scheme.secondary),
        ),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        arrow(Icons.chevron_left, 'Previous note', -1, 'previous'),
        Text(
          '${index + 1}/$count',
          key: ValueKey('$keyPrefix-count'),
          style:
              (compact
                      ? theme.textTheme.labelSmall
                      : theme.textTheme.labelLarge)
                  ?.copyWith(color: scheme.onSurfaceVariant),
        ),
        arrow(Icons.chevron_right, 'Next note', 1, 'next'),
      ],
    );
  }
}

class CommentaryMenuButton extends StatelessWidget {
  const CommentaryMenuButton({
    super.key,
    required this.onSelected,
    this.compact = false,
    this.builtin = false,
  });

  final ValueChanged<CommentaryAction> onSelected;
  final bool compact;

  /// Haqor's own note, which can be linked and added to a study but not
  /// edited or deleted.
  final bool builtin;

  @override
  Widget build(BuildContext context) => PopupMenuButton<CommentaryAction>(
    tooltip: 'Commentary options',
    iconSize: compact ? 16 : 18,
    padding: const EdgeInsets.all(4),
    style: ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size.square(compact ? 28 : 32)),
      maximumSize: WidgetStatePropertyAll(Size.square(compact ? 28 : 32)),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    onSelected: onSelected,
    itemBuilder: (_) => [
      if (!builtin)
        const PopupMenuItem(
          value: CommentaryAction.edit,
          child: ListTile(
            leading: Icon(Icons.edit_note),
            title: Text('Edit commentary'),
          ),
        ),
      const PopupMenuItem(
        value: CommentaryAction.linkNote,
        child: ListTile(
          leading: Icon(Icons.link),
          title: Text('Link to another note'),
        ),
      ),
      const PopupMenuItem(
        value: CommentaryAction.addToStudy,
        child: ListTile(
          leading: Icon(Icons.playlist_add),
          title: Text('Add to study'),
        ),
      ),
      if (!builtin)
        const PopupMenuItem(
          value: CommentaryAction.delete,
          child: ListTile(
            leading: Icon(Icons.delete_outline),
            title: Text('Delete'),
          ),
        ),
    ],
  );
}

/// The commentary on one chapter, for the reader's side panel or sheet.
class CommentaryPanel extends StatelessWidget {
  const CommentaryPanel({
    super.key,
    required this.store,
    required this.bookIndex,
    required this.chapter,
    required this.useEnglishBookNames,
    required this.onAdd,
    required this.onAction,
    required this.onOpen,
    required this.onBrowse,
    this.lastChapter,
    this.showTitle = true,
    this.onClose,
    this.scrollController,
  });

  final CommentaryStore store;
  final int bookIndex;
  final int chapter;

  /// The last of a run of chapters from [chapter], or none for [chapter]
  /// alone.
  final int? lastChapter;

  /// Whether it names its chapters, as it does standing alone; a tab of
  /// the chapter context leaves that to the tabs' own heading.
  final bool showTitle;
  final bool useEnglishBookNames;
  final VoidCallback onAdd;
  final void Function(CommentaryNote note, CommentaryAction action) onAction;
  final ValueChanged<ElementRef> onOpen;
  final VoidCallback onBrowse;

  /// Docked, hides the panel.
  final VoidCallback? onClose;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final theme = Theme.of(context);
      final last = lastChapter ?? chapter;
      final notes = store.notesInChapters(bookIndex, chapter, last);
      final book = bookDisplayName(bookIndex, useEnglish: useEnglishBookNames);
      final chapters = last == chapter ? '$chapter' : '$chapter–$last';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 0),
            child: Row(
              children: [
                Expanded(
                  child: showTitle
                      ? Text(
                          'Commentary · $book $chapters',
                          style: theme.textTheme.titleMedium,
                        )
                      : Text(
                          '${notes.length} note${notes.length == 1 ? '' : 's'}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                ),
                IconButton(
                  tooltip: 'All commentary',
                  icon: const Icon(Icons.list_alt),
                  onPressed: onBrowse,
                ),
                IconButton(
                  key: const ValueKey('commentary-add'),
                  tooltip: 'Add commentary',
                  icon: const Icon(Icons.add_comment_outlined),
                  onPressed: onAdd,
                ),
                if (onClose != null)
                  IconButton(
                    tooltip: 'Close commentary',
                    icon: const Icon(Icons.close),
                    onPressed: onClose,
                  ),
              ],
            ),
          ),
          Expanded(
            child: notes.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'No commentary on ${last == chapter ? 'this chapter' : 'these chapters'} yet. Add some here, '
                        'or from a verse number’s or a word’s menu.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                : ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                    children: [
                      for (final (chapter, verse, group) in _byVerse(
                        notes,
                        last,
                      ))
                        _VerseNotes(
                          key: ValueKey('commentary-verse-$chapter:$verse'),
                          label: last == this.chapter
                              ? 'Verse $verse'
                              : '$chapter:$verse',
                          keyPrefix: 'commentary-verse-$chapter:$verse',
                          notes: group,
                          useEnglishBookNames: useEnglishBookNames,
                          contextBook: bookIndex,
                          onAction: onAction,
                          onOpen: onOpen,
                        ),
                    ],
                  ),
          ),
        ],
      );
    },
  );

  /// The notes grouped by the verse each starts at (in the first of the
  /// chapters it is in), in Bible order: (chapter, verse, notes).
  List<(int, int, List<CommentaryNote>)> _byVerse(
    List<CommentaryNote> notes,
    int last,
  ) {
    final groups = <(int, int), List<CommentaryNote>>{};
    for (final note in notes) {
      for (var c = chapter; c <= last; c++) {
        if (!note.inChapter(bookIndex, c)) continue;
        (groups[(c, note.marginVerse(bookIndex, c))] ??= []).add(note);
        break;
      }
    }
    final keys = groups.keys.toList()
      ..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    return [for (final k in keys) (k.$1, k.$2, groups[k]!)];
  }
}

/// The notes starting at one verse in the chapter panel: the verse, and
/// its notes whole, one at a time with arrows where there are several.
class _VerseNotes extends StatefulWidget {
  const _VerseNotes({
    super.key,
    required this.label,
    required this.keyPrefix,
    required this.notes,
    required this.useEnglishBookNames,
    required this.contextBook,
    required this.onAction,
    required this.onOpen,
  });

  final String label;
  final String keyPrefix;
  final List<CommentaryNote> notes;
  final bool useEnglishBookNames;
  final int contextBook;
  final void Function(CommentaryNote note, CommentaryAction action) onAction;
  final ValueChanged<ElementRef> onOpen;

  @override
  State<_VerseNotes> createState() => _VerseNotesState();
}

class _VerseNotesState extends State<_VerseNotes> {
  /// The note shown, by id, so it stays shown as notes come and go.
  String? _shown;

  int get _index {
    final i = widget.notes.indexWhere((n) => n.id == _shown);
    return i < 0 ? 0 : i;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final notes = widget.notes;
    final note = notes[_index];
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 32,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    notes.length == 1
                        ? widget.label
                        : '${widget.label} · ${notes.length} notes',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                if (notes.length > 1)
                  CommentaryStepper(
                    index: _index,
                    count: notes.length,
                    keyPrefix: widget.keyPrefix,
                    onStep: (by) => setState(
                      () => _shown = notes[(_index + by) % notes.length].id,
                    ),
                  ),
              ],
            ),
          ),
          CommentaryNoteCard(
            note: note,
            useEnglishBookNames: widget.useEnglishBookNames,
            contextBook: widget.contextBook,
            onAction: widget.onAction,
            onOpen: widget.onOpen,
          ),
        ],
      ),
    );
  }
}

/// Every commentary note, in Bible order under its book, with a search.
class CommentaryPage extends StatefulWidget {
  const CommentaryPage({
    super.key,
    required this.store,
    required this.useEnglishBookNames,
    required this.onAction,
    required this.onOpen,
  });

  final CommentaryStore store;
  final bool useEnglishBookNames;
  final void Function(CommentaryNote note, CommentaryAction action) onAction;

  /// Open one of the elements a note is on; the page closes first.
  final ValueChanged<ElementRef> onOpen;

  @override
  State<CommentaryPage> createState() => _CommentaryPageState();
}

class _CommentaryPageState extends State<CommentaryPage> {
  final _search = TextEditingController();
  String _query = '';

  /// Whose notes are shown: null for both, true for Haqor's, false for the
  /// reader's own.
  bool? _builtin;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(CommentaryNote note) {
    if (_builtin != null && note.builtin != _builtin) return false;
    if (_query.isEmpty) return true;
    return note.elements.any(
          (element) =>
              element
                  .labelFor(useEnglishBookNames: widget.useEnglishBookNames)
                  .toLowerCase()
                  .contains(_query) ||
              element.detail.toLowerCase().contains(_query),
        ) ||
        markdownPlainText(
          '${note.title}\n${note.text}',
        ).toLowerCase().contains(_query);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Commentary')),
    body: ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final theme = Theme.of(context);
        final all = widget.store.notes;
        final notes = all.where(_matches).toList();
        final children = <Widget>[];
        String? heading;
        for (final note in notes) {
          // Under its book, or for a note on no passage, under the kind of
          // what it is first on.
          final book = note.bookIndex;
          final title = book != null
              ? bookDisplayName(book, useEnglish: widget.useEnglishBookNames)
              : note.refs.first.knownKind?.heading ?? 'Other';
          if (title != heading) {
            heading = title;
            children.add(
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
                child: Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            );
          }
          children.add(
            CommentaryNoteCard(
              note: note,
              useEnglishBookNames: widget.useEnglishBookNames,
              contextBook: note.bookIndex,
              onAction: widget.onAction,
              onOpen: (element) {
                Navigator.of(context).pop();
                widget.onOpen(element);
              },
            ),
          );
        }
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: TextField(
                controller: _search,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search commentary',
                ),
                onChanged: (value) =>
                    setState(() => _query = value.trim().toLowerCase()),
              ),
            ),
            if (all.any((n) => n.builtin))
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: SegmentedButton<bool?>(
                  key: const ValueKey('commentary-whose'),
                  segments: const [
                    ButtonSegment(value: null, label: Text('All')),
                    ButtonSegment(value: false, label: Text('Mine')),
                    ButtonSegment(value: true, label: Text('Haqor')),
                  ],
                  selected: {_builtin},
                  onSelectionChanged: (s) => setState(() => _builtin = s.first),
                ),
              ),
            Expanded(
              child: notes.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          all.isEmpty
                              ? 'No commentary yet. Add a note on a verse '
                                    'from its number’s menu, on a phrase '
                                    'from a word’s menu, or on a word, '
                                    'person, place, prophecy or find from '
                                    'its page.'
                              : 'No commentary matches.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 760),
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                          children: children,
                        ),
                      ),
                    ),
            ),
          ],
        );
      },
    ),
  );
}

/// Choose a note to link a passage to, the most recently written first,
/// with a search.
Future<CommentaryNote?> pickCommentaryNote(
  BuildContext context, {
  required CommentaryStore store,
  required bool useEnglishBookNames,
  required String title,
  String? except,
  bool ownOnly = false,
}) => showDialog<CommentaryNote>(
  context: context,
  builder: (_) => _CommentaryPicker(
    store: store,
    useEnglishBookNames: useEnglishBookNames,
    title: title,
    except: except,
    ownOnly: ownOnly,
  ),
);

class _CommentaryPicker extends StatefulWidget {
  const _CommentaryPicker({
    required this.store,
    required this.useEnglishBookNames,
    required this.title,
    this.except,
    this.ownOnly = false,
  });

  final CommentaryStore store;
  final bool useEnglishBookNames;
  final String title;

  /// A note not to offer: the one being linked.
  final String? except;

  /// Only the reader's own notes, for a change to the note chosen.
  final bool ownOnly;

  @override
  State<_CommentaryPicker> createState() => _CommentaryPickerState();
}

class _CommentaryPickerState extends State<_CommentaryPicker> {
  String _query = '';

  bool _matches(CommentaryNote note) =>
      _query.isEmpty ||
      markdownPlainText(
        '${note.title}\n${note.text}',
      ).toLowerCase().contains(_query) ||
      note.elements.any(
        (element) => element
            .labelFor(useEnglishBookNames: widget.useEnglishBookNames)
            .toLowerCase()
            .contains(_query),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final notes =
        widget.store.notes
            .where(
              (n) =>
                  n.id != widget.except &&
                  !(widget.ownOnly && n.builtin) &&
                  _matches(n),
            )
            .toList()
          ..sort((a, b) => b.updated.compareTo(a.updated));
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 540,
        height: 420,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search commentary',
              ),
              onChanged: (value) =>
                  setState(() => _query = value.trim().toLowerCase()),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: notes.isEmpty
                  ? const Center(child: Text('No commentary matches.'))
                  : ListView(
                      children: [
                        for (final note in notes)
                          ListTile(
                            key: ValueKey('pick-commentary-${note.id}'),
                            title: CommentaryReferences(
                              elements: note.elements,
                              useEnglishBookNames: widget.useEnglishBookNames,
                              style: theme.textTheme.labelLarge,
                            ),
                            subtitle: Text(
                              note.title.isEmpty
                                  ? markdownPlainText(note.text)
                                  : markdownPlainText(note.title),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () => Navigator.pop(context, note),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
