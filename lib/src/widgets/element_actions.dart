import 'package:flutter/material.dart';

import '../element_hub.dart';
import '../element_ref.dart';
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
  });

  final ElementRef element;
  final bool study;

  /// Smaller buttons and notes, for a card among others.
  final bool compact;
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
    final notes = hub.notesOn(element);
    final inStudy = study && hub.isInStudy(element);
    final studyName = hub.studyName?.call();
    final dense = compact
        ? const VisualDensity(horizontal: -2, vertical: -3)
        : VisualDensity.compact;
    final buttonStyle = ButtonStyle(
      visualDensity: dense,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    final english = hub.useEnglishBookNames();
    return Padding(
      key: ValueKey('element-actions-${element.key}'),
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: 4,
            runSpacing: 0,
            children: [
              if (study)
                TextButton.icon(
                  key: ValueKey('element-study-${element.key}'),
                  style: buttonStyle,
                  onPressed: () => hub.toggleStudy(element),
                  icon: Icon(
                    inStudy ? Icons.bookmark : Icons.bookmark_add_outlined,
                    size: 18,
                  ),
                  label: Text(
                    inStudy
                        ? 'In ${studyName ?? 'study'}'
                        : 'Add to ${studyName ?? 'study'}',
                  ),
                ),
              TextButton.icon(
                key: ValueKey('element-comment-${element.key}'),
                style: buttonStyle,
                onPressed: () => hub.addCommentary(element),
                icon: const Icon(Icons.add_comment_outlined, size: 18),
                label: const Text('Add commentary'),
              ),
              if (hub.commentary.notes.isNotEmpty)
                TextButton.icon(
                  key: ValueKey('element-link-${element.key}'),
                  style: buttonStyle,
                  onPressed: () => hub.linkCommentary(element),
                  icon: const Icon(Icons.add_link, size: 18),
                  label: const Text('Link to a note'),
                ),
            ],
          ),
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
