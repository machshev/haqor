import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown/markdown.dart' as md;

import '../commentary_links.dart';
import '../element_hub.dart';
import '../element_link.dart';
import '../element_ref.dart';
import '../external_link.dart';
import 'element_preview.dart';
import 'side_scroll.dart';

/// A study note written in Markdown, rendered in [style] (the ambient text
/// style by default). Web and email links open outside the app. A link to
/// an element ([elementHref], or a share link) previews it over the note
/// ([showElementPreview]), from where it can be opened by [onOpenElement]
/// or else the reader's [elementHub], so the note is not left by a tap.
class MarkdownNote extends StatelessWidget {
  const MarkdownNote(
    this.data, {
    super.key,
    this.style,
    this.onOpenElement,
    this.openElements = true,
    this.elements = const [],
    this.onTapHref,
  });

  final String data;
  final TextStyle? style;
  final ValueChanged<ElementRef>? onOpenElement;

  /// Offered each tapped link first; true when it was the caller's own to
  /// follow.
  final bool Function(String href)? onTapHref;

  /// What the note is on: a link to one of them previews it as the note
  /// holds it, with all it knows (a word's pointed form and root), rather
  /// than as the bare link names it.
  final List<ElementRef> elements;

  /// Whether a preview offers to open its element: not while the note is
  /// being written.
  final bool openElements;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = DefaultTextStyle.of(context).style.merge(style);
    final size = base.fontSize ?? 14;
    TextStyle heading(double scale) =>
        base.copyWith(fontSize: size * scale, fontWeight: FontWeight.bold);
    return MarkdownBody(
      data: data,
      softLineBreak: true,
      onTapLink: (text, href, _) {
        if (href != null && (onTapHref?.call(href) ?? false)) return;
        final linked =
            elementFromHref(href) ??
            switch (href == null ? null : Uri.tryParse(href)) {
              final uri? => elementFromLink(uri),
              null => null,
            };
        if (linked == null) {
          _openLink(context, href);
          return;
        }
        final element =
            elements.where((e) => e.key == linked.key).firstOrNull ??
            linked.withLinkedSurface(text);
        final hub = elementHub.value;
        showElementPreview(
          context,
          element,
          onOpen: openElements ? onOpenElement ?? hub?.open : null,
          useEnglishBookNames: hub?.useEnglishBookNames() ?? true,
        );
      },
      styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
        p: base,
        listBullet: base,
        tableBody: base,
        tableHead: base.copyWith(fontWeight: FontWeight.bold),
        h1: heading(1.4),
        h2: heading(1.25),
        h3: heading(1.1),
        h4: heading(1),
        h5: heading(1),
        h6: heading(1),
        a: base.copyWith(
          color: theme.colorScheme.primary,
          decoration: TextDecoration.underline,
        ),
        code: base.copyWith(
          fontFamily: 'monospace',
          backgroundColor: theme.colorScheme.surfaceContainerHighest,
        ),
        blockquote: base.copyWith(color: theme.colorScheme.onSurfaceVariant),
        blockquoteDecoration: BoxDecoration(
          border: Border(
            left: BorderSide(color: theme.colorScheme.outlineVariant, width: 3),
          ),
        ),
        blockquotePadding: const EdgeInsets.only(left: 8),
        codeblockDecoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(4),
        ),
        pPadding: EdgeInsets.zero,
        blockSpacing: size * 0.5,
      ),
    );
  }
}

/// The link schemes a note may open; anything else is ignored.
const _openableSchemes = {'http', 'https', 'mailto'};

Future<void> _openLink(BuildContext context, String? href) async {
  final uri = href == null ? null : Uri.tryParse(href);
  if (uri == null || !_openableSchemes.contains(uri.scheme.toLowerCase())) {
    return;
  }
  final messenger = ScaffoldMessenger.maybeOf(context);
  var opened = false;
  try {
    opened = await openExternalLink(uri);
  } catch (_) {}
  if (!opened) {
    messenger?.showSnackBar(SnackBar(content: Text('Could not open $href')));
  }
}

/// [markdown] as plain text on one line, for labels too small to render it.
String markdownPlainText(String markdown) {
  final text = StringBuffer();
  void visit(md.Node node) {
    if (node is md.Element) {
      node.children?.forEach(visit);
      if (_blockTags.contains(node.tag)) text.write(' ');
    } else {
      text.write(node.textContent);
    }
  }

  // Plain text, not HTML: quotes and ampersands stay as written.
  md.Document(
    extensionSet: md.ExtensionSet.gitHubFlavored,
    encodeHtml: false,
  ).parse(markdown).forEach(visit);
  return text.toString().replaceAll(RegExp(r"\s+"), ' ').trim();
}

const _blockTags = {
  'p',
  'li',
  'h1',
  'h2',
  'h3',
  'h4',
  'h5',
  'h6',
  'blockquote',
  'pre',
  'br',
  'tr',
  'td',
  'th',
};

/// A Markdown text field with a formatting toolbar, keyboard shortcuts
/// (Ctrl/Cmd+B, Ctrl/Cmd+I) and a preview of the rendered note.
class MarkdownNoteField extends StatefulWidget {
  const MarkdownNoteField({
    super.key,
    required this.controller,
    required this.label,
    this.minLines = 3,
    this.maxLines = 8,
    this.autofocus = false,
    this.linkTargets,
    this.contextBook,
  });

  final TextEditingController controller;
  final String label;
  final int minLines, maxLines;
  final bool autofocus;

  /// Where links to elements are offered, the elements first offered: the
  /// note's own passages, words, names and so on. Null for a field whose
  /// links are only to the web.
  final List<ElementRef>? linkTargets;

  /// The book a chapter and verse written alone ("2:15") is in.
  final int? contextBook;

  @override
  State<MarkdownNoteField> createState() => _MarkdownNoteFieldState();
}

class _MarkdownNoteFieldState extends State<MarkdownNoteField> {
  final _focus = FocusNode();
  bool _preview = false;

  TextEditingController get _controller => widget.controller;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  /// Wraps the selection in [marker] (or unwraps it when already wrapped);
  /// with nothing selected, inserts a pair of markers around the cursor.
  void _wrap(String marker) {
    final value = _controller.value;
    final text = value.text;
    var selection = value.selection;
    if (!selection.isValid) {
      selection = TextSelection.collapsed(offset: text.length);
    }
    final start = selection.start, end = selection.end;
    final n = marker.length;
    final wrapped =
        start >= n &&
        end + n <= text.length &&
        text.substring(start - n, start) == marker &&
        text.substring(end, end + n) == marker;
    if (wrapped) {
      _controller.value = TextEditingValue(
        text:
            text.substring(0, start - n) +
            text.substring(start, end) +
            text.substring(end + n),
        selection: TextSelection(baseOffset: start - n, extentOffset: end - n),
      );
    } else {
      _controller.value = TextEditingValue(
        text:
            text.substring(0, start) +
            marker +
            text.substring(start, end) +
            marker +
            text.substring(end),
        selection: TextSelection(baseOffset: start + n, extentOffset: end + n),
      );
    }
    _focus.requestFocus();
  }

  /// Turns the selection into a link's text, leaving the cursor where the
  /// address goes; with nothing selected, selects placeholder link text.
  void _link() {
    final value = _controller.value;
    final text = value.text;
    var selection = value.selection;
    if (!selection.isValid) {
      selection = TextSelection.collapsed(offset: text.length);
    }
    final start = selection.start, end = selection.end;
    final label = start == end ? 'link text' : text.substring(start, end);
    const address = 'https://';
    _controller.value = TextEditingValue(
      text:
          '${text.substring(0, start)}[$label]($address)${text.substring(end)}',
      selection: start == end
          ? TextSelection(
              baseOffset: start + 1,
              extentOffset: start + 1 + label.length,
            )
          : TextSelection.collapsed(
              offset: start + label.length + 3 + address.length,
            ),
    );
    _focus.requestFocus();
  }

  /// Puts a link to a passage or an element, made in [ElementLinkDialog],
  /// in place of the selection, which it offers as the link's text.
  Future<void> _linkElement() async {
    final value = _controller.value;
    final text = value.text;
    var selection = value.selection;
    if (!selection.isValid) {
      selection = TextSelection.collapsed(offset: text.length);
    }
    final start = selection.start, end = selection.end;
    final link = await showDialog<String>(
      context: context,
      builder: (_) => ElementLinkDialog(
        targets: widget.linkTargets ?? const [],
        contextBook: widget.contextBook,
        text: text.substring(start, end),
      ),
    );
    if (link == null || !mounted) return;
    _controller.value = TextEditingValue(
      text: text.substring(0, start) + link + text.substring(end),
      selection: TextSelection.collapsed(offset: start + link.length),
    );
    _focus.requestFocus();
  }

  /// Toggles [prefix] at the start of each line the selection touches;
  /// [numbered] numbers the lines instead ("1. ", "2. ", …).
  void _prefixLines(String prefix, {bool numbered = false}) {
    final value = _controller.value;
    final text = value.text;
    var selection = value.selection;
    if (!selection.isValid) {
      selection = TextSelection.collapsed(offset: text.length);
    }
    final lineStart = selection.start == 0
        ? 0
        : text.lastIndexOf('\n', selection.start - 1) + 1;
    var lineEnd = text.indexOf('\n', selection.end);
    if (lineEnd < 0) lineEnd = text.length;
    final lines = text.substring(lineStart, lineEnd).split('\n');
    final numberPattern = RegExp(r'^\d+\. ');
    bool has(String line) =>
        numbered ? numberPattern.hasMatch(line) : line.startsWith(prefix);
    final remove = lines.every(has);
    final edited = [
      for (var i = 0; i < lines.length; i++)
        remove
            ? lines[i].replaceFirst(
                numbered ? numberPattern : RegExp(RegExp.escape(prefix)),
                '',
              )
            : '${numbered ? '${i + 1}. ' : prefix}${lines[i]}',
    ].join('\n');
    _controller.value = TextEditingValue(
      text: text.substring(0, lineStart) + edited + text.substring(lineEnd),
      selection: TextSelection(
        baseOffset: lineStart,
        extentOffset: lineStart + edited.length,
      ),
    );
    _focus.requestFocus();
  }

  Widget _button(String tooltip, IconData icon, VoidCallback onPressed) =>
      IconButton(
        tooltip: tooltip,
        icon: Icon(icon, size: 20),
        visualDensity: VisualDensity.compact,
        onPressed: _preview ? null : onPressed,
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: SideScroll(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    _button('Bold', Icons.format_bold, () => _wrap('**')),
                    _button('Italic', Icons.format_italic, () => _wrap('*')),
                    _button('Heading', Icons.title, () => _prefixLines('### ')),
                    _button(
                      'Bulleted list',
                      Icons.format_list_bulleted,
                      () => _prefixLines('- '),
                    ),
                    _button(
                      'Numbered list',
                      Icons.format_list_numbered,
                      () => _prefixLines('', numbered: true),
                    ),
                    _button(
                      'Quote',
                      Icons.format_quote,
                      () => _prefixLines('> '),
                    ),
                    _button('Code', Icons.code, () => _wrap('`')),
                    _button('Link', Icons.link, _link),
                    if (widget.linkTargets != null)
                      _button(
                        'Link to a verse or element',
                        Icons.add_link,
                        _linkElement,
                      ),
                  ],
                ),
              ),
            ),
            IconButton(
              key: const ValueKey('markdown-preview-toggle'),
              tooltip: _preview ? 'Edit' : 'Preview',
              isSelected: _preview,
              icon: const Icon(Icons.visibility_outlined, size: 20),
              selectedIcon: const Icon(Icons.edit_outlined, size: 20),
              visualDensity: VisualDensity.compact,
              onPressed: () => setState(() => _preview = !_preview),
            ),
          ],
        ),
        if (_preview)
          InputDecorator(
            decoration: InputDecoration(
              labelText: widget.label,
              border: const OutlineInputBorder(),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: widget.minLines * 20.0,
                maxHeight: widget.maxLines * 24.0,
              ),
              child: SingleChildScrollView(
                child: _controller.text.trim().isEmpty
                    ? Text(
                        'Nothing to preview',
                        style: TextStyle(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      )
                    : MarkdownNote(
                        _controller.text,
                        // Its links are previewed, not followed, while
                        // writing.
                        openElements: false,
                        elements: widget.linkTargets ?? const [],
                      ),
              ),
            ),
          )
        else
          CallbackShortcuts(
            bindings: {
              const SingleActivator(
                LogicalKeyboardKey.keyB,
                control: true,
              ): () =>
                  _wrap('**'),
              const SingleActivator(LogicalKeyboardKey.keyB, meta: true): () =>
                  _wrap('**'),
              const SingleActivator(
                LogicalKeyboardKey.keyI,
                control: true,
              ): () =>
                  _wrap('*'),
              const SingleActivator(LogicalKeyboardKey.keyI, meta: true): () =>
                  _wrap('*'),
            },
            child: TextField(
              controller: _controller,
              focusNode: _focus,
              autofocus: widget.autofocus,
              minLines: widget.minLines,
              maxLines: widget.maxLines,
              keyboardType: TextInputType.multiline,
              decoration: InputDecoration(
                labelText: widget.label,
                helperText: widget.linkTargets == null
                    ? 'Markdown: **bold**, *italic*, - list, > quote'
                    : 'Markdown: **bold**, *italic*, - list, > quote. '
                          'Link a verse or element with the second link '
                          'button.',
                helperMaxLines: 2,
                border: const OutlineInputBorder(),
              ),
            ),
          ),
      ],
    );
  }
}

/// Asks for a Markdown note in a dialog, returning it trimmed, or null
/// when cancelled.
Future<String?> showMarkdownNoteDialog(
  BuildContext context, {
  required String title,
  required String initialValue,
  required String label,
  String confirmLabel = 'Save',
}) => showDialog<String>(
  context: context,
  builder: (_) => _MarkdownNoteDialog(
    title: title,
    initialValue: initialValue,
    label: label,
    confirmLabel: confirmLabel,
  ),
);

class _MarkdownNoteDialog extends StatefulWidget {
  const _MarkdownNoteDialog({
    required this.title,
    required this.initialValue,
    required this.label,
    required this.confirmLabel,
  });

  final String title, initialValue, label, confirmLabel;

  @override
  State<_MarkdownNoteDialog> createState() => _MarkdownNoteDialogState();
}

class _MarkdownNoteDialogState extends State<_MarkdownNoteDialog> {
  late final _controller = TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SizedBox(
      width: 540,
      child: MarkdownNoteField(
        controller: _controller,
        label: widget.label,
        autofocus: true,
        maxLines: 12,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _controller.text.trim()),
        child: Text(widget.confirmLabel),
      ),
    ],
  );
}

/// Makes a link to a passage or element, returning its Markdown: the
/// passage typed as a reference ("Gen 2:15", or "2:15" in [contextBook]),
/// or one of [targets], the note's own passages and elements. The reference
/// reads as typed, or as the element's name; with text (the selection, to
/// begin with) it follows the text in brackets, "the river (Gen 2:10)", and
/// only the reference is the link.
class ElementLinkDialog extends StatefulWidget {
  const ElementLinkDialog({
    super.key,
    required this.targets,
    this.contextBook,
    this.text = '',
  });

  final List<ElementRef> targets;
  final int? contextBook;
  final String text;

  @override
  State<ElementLinkDialog> createState() => _ElementLinkDialogState();
}

class _ElementLinkDialogState extends State<ElementLinkDialog> {
  late final _text = TextEditingController(text: widget.text);
  final _reference = TextEditingController();

  /// One of [ElementLinkDialog.targets] picked, until a reference is typed.
  ElementRef? _picked;

  @override
  void dispose() {
    _text.dispose();
    _reference.dispose();
    super.dispose();
  }

  /// The passage the whole of what is typed names, if it names one.
  /// The element of a link pasted whole as the reference: an element's share
  /// link, or the href of one in a note.
  ElementRef? get _pasted {
    final text = _reference.text.trim();
    final uri = Uri.tryParse(text);
    return uri == null ? null : elementFromLink(uri) ?? elementFromHref(text);
  }

  ElementRef? get _typed {
    final text = _reference.text.trim();
    final linked = _pasted;
    if (linked != null) return linked;
    final found = textReferences(text, contextBook: widget.contextBook);
    if (found.length != 1) return null;
    final ref = found.single;
    return ref.start == 0 && ref.end == text.length
        ? ElementRef.passage(ref.passage)
        : null;
  }

  /// The link as it will be written, or null with nothing to link to.
  String? get _markdown {
    final typed = _typed;
    final element = typed ?? _picked;
    if (element == null) return null;
    return elementLinkMarkdown(
      element,
      reference: typed != null && _pasted == null
          ? _reference.text.trim()
          : element.labelFor(useEnglishBookNames: true),
      text: _text.text,
    );
  }

  /// [_markdown] as it reads, without the link's address.
  String _reads(String markdown) =>
      markdown.replaceAllMapped(RegExp(r'\[([^\]]*)\]\([^)]*\)'), (m) => m[1]!);

  void _done() {
    final markdown = _markdown;
    if (markdown != null) Navigator.pop(context, markdown);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final typing = _reference.text.trim().isNotEmpty;
    final typed = _typed;
    final markdown = _markdown;
    return AlertDialog(
      title: const Text('Link to a verse or element'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const ValueKey('element-link-text'),
              controller: _text,
              decoration: const InputDecoration(
                labelText: 'Text (optional)',
                helperText: 'Leave empty to write the reference alone',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('element-link-reference'),
              controller: _reference,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Reference',
                hintText: widget.contextBook == null
                    ? 'Gen 2:15'
                    : 'Gen 2:15, or 2:15 in this book',
                helperText: !typing
                    ? null
                    : typed == null
                    ? 'Not a reference this can read'
                    : typed.labelFor(useEnglishBookNames: true),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _done(),
            ),
            if (widget.targets.isNotEmpty && !typing) ...[
              const SizedBox(height: 16),
              Text(
                'Or what the note is on',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final element in widget.targets)
                      ListTile(
                        key: ValueKey('element-link-${element.key}'),
                        dense: true,
                        selected: _picked?.key == element.key,
                        title: Text(
                          element.labelFor(useEnglishBookNames: true),
                        ),
                        subtitle: element.detail.isEmpty
                            ? null
                            : Text(element.detail),
                        onTap: () => setState(() => _picked = element),
                      ),
                  ],
                ),
              ),
            ],
            if (markdown != null) ...[
              const SizedBox(height: 12),
              Text(
                'Reads: ${_reads(markdown)}',
                key: const ValueKey('element-link-reads'),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('element-link-confirm'),
          onPressed: markdown == null ? null : _done,
          child: const Text('Link'),
        ),
      ],
    );
  }
}
