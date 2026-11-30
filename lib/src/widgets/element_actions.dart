import 'package:flutter/material.dart';

import '../commentary.dart';
import '../element_hub.dart';
import '../element_link.dart';
import '../element_share.dart';
import 'commentary_view.dart';

/// The actions every element offers where it is shown, and the commentary
/// written on it: bookmark it in the study ([study]: left out where the page
/// has its own bookmark), add a commentary note on it, or link it to a note
/// already written. Shows nothing without a reader's [elementHub].
class ElementActions extends StatelessWidget {
  const ElementActions({
    super.key,
    required this.element,
    this.study = true,
    this.compact = false,
    this.padding = EdgeInsets.zero,
    this.notes = true,
    this.buttons = true,
    this.iconsOnly = false,
  });

  final ElementRef element;
  final bool study;

  /// Whether the notes on it are shown under the buttons: left out where
  /// the page shows them elsewhere (a name page's Commentary tab).
  final bool notes;

  /// Smaller buttons and notes, for a card among others.
  final bool compact;

  /// Whether the action buttons are shown: left out where a page shows them
  /// elsewhere, with a second instance showing only the notes.
  final bool buttons;

  /// Icon buttons with the labels as tooltips, for a header with no room for a
  /// row of labelled buttons. The buttons then lay out in a [Row], to sit
  /// among other icons.
  final bool iconsOnly;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ElementHub?>(
    valueListenable: elementHub,
    builder: (context, hub, _) {
      if (hub == null) return const SizedBox.shrink();
      return ListenableBuilder(
        listenable: hub.changes,
        builder: (context, _) => _build(context, hub),
      );
    },
  );

  Widget _build(BuildContext context, ElementHub hub) {
    final notes = this.notes ? hub.notesOn(element) : const <CommentaryNote>[];
    final inStudy = study && hub.isInStudy(element);
    final studyName = hub.studyName?.call();
    final dense = compact || iconsOnly
        ? const VisualDensity(horizontal: -2, vertical: -3)
        : VisualDensity.compact;
    final buttonStyle = ButtonStyle(
      visualDensity: dense,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    final english = hub.useEnglishBookNames();

    // One action, labelled or as an icon with its label as the tooltip. The
    // callback takes the button's own context: sharing anchors its popover
    // there.
    Widget action(
      String id,
      IconData icon,
      String label,
      void Function(BuildContext context) onPressed,
    ) => Builder(
      builder: (context) => iconsOnly
          ? IconButton(
              key: ValueKey('element-$id-${element.key}'),
              tooltip: label,
              style: buttonStyle,
              iconSize: 20,
              padding: const EdgeInsets.all(4),
              constraints: const BoxConstraints(),
              onPressed: () => onPressed(context),
              icon: Icon(icon),
            )
          : TextButton.icon(
              key: ValueKey('element-$id-${element.key}'),
              style: buttonStyle,
              onPressed: () => onPressed(context),
              icon: Icon(icon, size: 18),
              label: Text(label),
            ),
    );

    final actions = [
      if (study)
        action(
          'study',
          inStudy ? Icons.bookmark : Icons.bookmark_add_outlined,
          inStudy
              ? 'In ${studyName ?? 'study'}'
              : 'Add to ${studyName ?? 'study'}',
          (_) => hub.toggleStudy(element),
        ),
      action(
        'comment',
        Icons.add_comment_outlined,
        'Add commentary',
        (_) => hub.addCommentary(element),
      ),
      if (hub.commentary.notes.isNotEmpty)
        action(
          'link',
          Icons.add_link,
          'Link to a note',
          (_) => hub.linkCommentary(element),
        ),
      if (isShareable(element)) ...[
        if (element.knownKind == ElementKind.passage)
          action('copy', Icons.copy, 'Copy', (_) => copyElement(element)),
        action(
          'share',
          Icons.share,
          'Share',
          (context) => shareElement(context, element),
        ),
      ],
    ];
    // Buttons alone lay out at their own size, so a row of icons can sit in a
    // toolbar, which has no width to stretch them across.
    if (notes.isEmpty) {
      return Padding(
        key: ValueKey('element-actions-${element.key}'),
        padding: padding,
        child: !buttons
            ? const SizedBox.shrink()
            : iconsOnly
            ? Row(mainAxisSize: MainAxisSize.min, children: actions)
            : Wrap(spacing: 4, runSpacing: 0, children: actions),
      );
    }
    return Padding(
      key: ValueKey('element-actions-${element.key}'),
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (buttons)
            iconsOnly
                ? Row(mainAxisSize: MainAxisSize.min, children: actions)
                : Wrap(spacing: 4, runSpacing: 0, children: actions),
          for (final note in notes)
            CommentaryNoteCard(
              note: note,
              compact: compact,
              useEnglishBookNames: english,
              onAction: hub.onCommentaryAction,
              onOpen: (other) {
                if (other.key != element.key) hub.open(other);
              },
            ),
        ],
      ),
    );
  }
}

/// What a compact commentary menu does.
sealed class _CommentChoice {
  const _CommentChoice();
}

class _AddComment extends _CommentChoice {
  const _AddComment();
}

class _LinkComment extends _CommentChoice {
  const _LinkComment();
}

class _OpenComment extends _CommentChoice {
  const _OpenComment(this.note);

  final CommentaryNote note;
}

class _ToggleStudy extends _CommentChoice {
  const _ToggleStudy();
}

/// The commentary on an element, for a row too small for [ElementActions]:
/// an icon, filled with a count when there are notes, whose menu adds a
/// note, links the element to one, or opens one of those on it; and with
/// [study], bookmarks it in the study. Shows nothing without a reader's
/// [elementHub].
class ElementCommentButton extends StatelessWidget {
  const ElementCommentButton({
    super.key,
    required this.element,
    this.study = true,
  });

  final ElementRef element;

  /// Whether the menu bookmarks it too: left out where the row has its own
  /// bookmark.
  final bool study;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ElementHub?>(
    valueListenable: elementHub,
    builder: (context, hub, _) {
      if (hub == null) return const SizedBox.shrink();
      return ListenableBuilder(
        listenable: hub.changes,
        builder: (context, _) {
          final notes = hub.notesOn(element);
          final theme = Theme.of(context);
          return PopupMenuButton<_CommentChoice>(
            key: ValueKey('element-comment-menu-${element.key}'),
            tooltip: notes.isEmpty
                ? 'Commentary'
                : '${notes.length} commentary note${notes.length == 1 ? '' : 's'}',
            iconSize: 18,
            padding: const EdgeInsets.all(4),
            style: const ButtonStyle(
              minimumSize: WidgetStatePropertyAll(Size.square(28)),
              maximumSize: WidgetStatePropertyAll(Size.square(28)),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: Badge(
              isLabelVisible: notes.isNotEmpty,
              label: Text('${notes.length}'),
              child: Icon(
                notes.isEmpty ? Icons.add_comment_outlined : Icons.comment,
                color: notes.isEmpty ? null : theme.colorScheme.secondary,
              ),
            ),
            onSelected: (choice) => switch (choice) {
              _AddComment() => hub.addCommentary(element),
              _LinkComment() => hub.linkCommentary(element),
              _OpenComment(:final note) => hub.onCommentaryAction(
                note,
                CommentaryAction.edit,
              ),
              _ToggleStudy() => hub.toggleStudy(element),
            },
            itemBuilder: (_) => [
              for (final note in notes)
                PopupMenuItem(
                  value: _OpenComment(note),
                  child: ListTile(
                    leading: const Icon(Icons.comment_outlined),
                    title: Text(
                      commentaryNoteTitle(note),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              if (notes.isNotEmpty) const PopupMenuDivider(),
              const PopupMenuItem(
                value: _AddComment(),
                child: ListTile(
                  leading: Icon(Icons.add_comment_outlined),
                  title: Text('Add commentary'),
                ),
              ),
              if (hub.commentary.notes.isNotEmpty)
                const PopupMenuItem(
                  value: _LinkComment(),
                  child: ListTile(
                    leading: Icon(Icons.add_link),
                    title: Text('Link to a note'),
                  ),
                ),
              if (study)
                PopupMenuItem(
                  value: const _ToggleStudy(),
                  child: ListTile(
                    leading: Icon(
                      hub.isInStudy(element)
                          ? Icons.bookmark_remove_outlined
                          : Icons.bookmark_add_outlined,
                    ),
                    title: Text(
                      hub.isInStudy(element)
                          ? 'Remove from ${hub.studyName?.call() ?? 'study'}'
                          : 'Add to ${hub.studyName?.call() ?? 'study'}',
                    ),
                  ),
                ),
            ],
          );
        },
      );
    },
  );
}
