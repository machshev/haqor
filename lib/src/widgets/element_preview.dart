import 'package:flutter/material.dart';

import '../bible_data.dart';
import '../element_ref.dart';
import '../element_share.dart';
import 'element_icon.dart';
import 'element_summary.dart';

/// The most verses a passage's preview shows; a longer one ends in "…".
const _previewVerses = 8;

/// How [ElementPreviewDialog] fetches a passage's verses: by default from
/// the core ([fetchSharedVerses]); a test passes its own.
typedef PreviewVerseFetch =
    Future<List<SharedVerse>> Function(int bookIndex, List<(int, int)> verses);

/// A preview of [element] over what is open, so a link can be looked at
/// without leaving the page it is on: a passage's verses, or anything
/// else's name and description. With [onOpen], a button goes to it.
Future<void> showElementPreview(
  BuildContext context,
  ElementRef element, {
  ValueChanged<ElementRef>? onOpen,
  bool useEnglishBookNames = true,
  PreviewVerseFetch? fetchVerses,
  ElementSummaryFetch? fetchSummary,
}) => showDialog<void>(
  context: context,
  builder: (_) => ElementPreviewDialog(
    element: element,
    onOpen: onOpen,
    useEnglishBookNames: useEnglishBookNames,
    fetchVerses: fetchVerses,
    fetchSummary: fetchSummary,
  ),
);

class ElementPreviewDialog extends StatefulWidget {
  const ElementPreviewDialog({
    super.key,
    required this.element,
    this.onOpen,
    this.useEnglishBookNames = true,
    this.fetchVerses,
    this.fetchSummary,
  });

  final ElementRef element;
  final ValueChanged<ElementRef>? onOpen;
  final bool useEnglishBookNames;
  final PreviewVerseFetch? fetchVerses;

  /// How the summary of anything but a passage or a link is fetched: by
  /// default [fetchElementSummary].
  final ElementSummaryFetch? fetchSummary;

  @override
  State<ElementPreviewDialog> createState() => _ElementPreviewDialogState();
}

class _ElementPreviewDialogState extends State<ElementPreviewDialog> {
  late final _passage = widget.element.knownKind == ElementKind.passage
      ? widget.element.passage
      : null;

  late final List<(int, int)> _allVerses = _passage == null
      ? const []
      : passageVerses(_passage);

  late final Future<List<SharedVerse>>? _verses = _passage == null
      ? null
      : (widget.fetchVerses ?? fetchSharedVerses)(
          _passage.bookIndex,
          _allVerses.take(_previewVerses).toList(),
        );

  /// A link's two verses, each under its reference.
  late final Future<List<(String, List<SharedVerse>)>>? _linkVerses = () {
    final ends = widget.element.linkVerses;
    if (ends == null) return null;
    final fetch = widget.fetchVerses ?? fetchSharedVerses;
    return Future.wait([
      for (final v in [ends.$1, ends.$2])
        fetch(v.bookIndex, [(v.chapter, v.verse)]).then(
          (verses) => (
            '${bookDisplayName(v.bookIndex, useEnglish: widget.useEnglishBookNames)} '
                '${v.chapter}:${v.verse}',
            verses,
          ),
        ),
    ]);
  }();

  /// What is known of anything else; null when the core has nothing more
  /// than its label and detail, or could not be asked.
  late final Future<ElementSummary?>? _summary =
      _passage != null || _linkVerses != null
      ? null
      : _safely(
          () => (widget.fetchSummary ?? defaultElementSummaryFetch)(
            widget.element,
          ),
        );

  static Future<ElementSummary?> _safely(
    Future<ElementSummary?> Function() fetch,
  ) async {
    try {
      return await fetch();
    } catch (_) {
      return null;
    }
  }

  /// Whether a run of verses crosses chapters, so each is numbered with its
  /// chapter.
  bool get _chapters =>
      _allVerses.isNotEmpty && _allVerses.first.$1 != _allVerses.last.$1;

  Widget _passageText(BuildContext context, List<SharedVerse> verses) {
    final theme = Theme.of(context);
    final rtl = RegExp(r'[֐-׿܀-ݏ]');
    String number(SharedVerse v) =>
        _chapters ? '${v.chapter}:${v.verse}' : '${v.verse}';
    final numberStyle = theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.primary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final v in verses) ...[
          if (v.source.trim().isNotEmpty)
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${number(v)} ', style: numberStyle),
                  TextSpan(text: v.source.trim()),
                ],
              ),
              textDirection: rtl.hasMatch(v.source)
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              style: TextStyle(
                fontFamily: 'Cardo',
                fontFamilyFallback: const ['Noto Serif Hebrew'],
                fontSize: 18,
                height: 1.5,
                color: theme.colorScheme.onSurface,
              ),
            ),
          if (v.english.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                v.source.trim().isEmpty
                    ? '${number(v)} ${v.english.trim()}'
                    : v.english.trim(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
        if (_allVerses.length > _previewVerses) const Text('…'),
      ],
    );
  }

  static const _loading = SizedBox(
    height: 60,
    child: Center(child: CircularProgressIndicator()),
  );

  /// A link's two verses, or anything else's summary, with its detail
  /// standing in while it comes and where nothing more is known.
  Widget _other(BuildContext context) {
    final theme = Theme.of(context);
    final detail = widget.element.detail;
    final fallback = Text(
      detail.isEmpty ? 'Open it to see more.' : detail,
      style: theme.textTheme.bodyMedium,
    );
    if (_linkVerses case final link?) {
      return FutureBuilder(
        future: link,
        builder: (context, snapshot) => switch (snapshot) {
          AsyncSnapshot(:final data?) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (detail.isNotEmpty) ...[fallback, const SizedBox(height: 12)],
              for (final (label, verses) in data) ...[
                Text(
                  label,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                _passageText(context, verses),
              ],
            ],
          ),
          AsyncSnapshot(hasError: true) => const Text(
            'Could not load the verses.',
          ),
          _ => _loading,
        },
      );
    }
    return FutureBuilder<ElementSummary?>(
      future: _summary,
      builder: (context, snapshot) => switch (snapshot) {
        AsyncSnapshot(connectionState: ConnectionState.done, :final data)
            when data != null && !data.isEmpty =>
          ElementSummaryView(summary: data),
        AsyncSnapshot(connectionState: ConnectionState.done) => fallback,
        _ => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [if (detail.isNotEmpty) fallback, _loading],
        ),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final element = widget.element;
    final open = widget.onOpen;
    final verses = _verses;
    return AlertDialog(
      key: const ValueKey('element-preview'),
      title: Row(
        children: [
          // The record's own icon once it comes: a link to a name does not
          // say whether it is a person or a place.
          FutureBuilder<ElementSummary?>(
            future: _summary,
            builder: (context, snapshot) => Icon(
              snapshot.data?.icon ?? elementIcon(element),
              key: const ValueKey('element-preview-icon'),
              color: theme.colorScheme.secondary,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              element.labelFor(useEnglishBookNames: widget.useEnglishBookNames),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: verses == null
              ? _other(context)
              : FutureBuilder<List<SharedVerse>>(
                  future: verses,
                  builder: (context, snapshot) => switch (snapshot) {
                    AsyncSnapshot(:final data?) => _passageText(context, data),
                    AsyncSnapshot(hasError: true) => const Text(
                      'Could not load the verses.',
                    ),
                    _ => const SizedBox(
                      height: 60,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  },
                ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        if (open != null)
          FilledButton.tonal(
            key: const ValueKey('element-preview-open'),
            onPressed: () {
              Navigator.pop(context);
              open(element);
            },
            child: Text(
              element.knownKind == ElementKind.passage
                  ? 'Go to passage'
                  : 'Open',
            ),
          ),
      ],
    );
  }
}
