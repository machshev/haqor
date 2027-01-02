/// The Markdown of a talk, as paragraphs the app and the file can share.
///
/// A talk's file is Pandoc Markdown, its lines wrapped at [talkWidth]: a
/// newline is a space, and a backslash before one breaks the line. A note in
/// the app is not wrapped, and a newline breaks the line. A *block* here is
/// one heading, paragraph, list or quotation in the app's form, without the
/// wrapping, which is how the two are compared.
library;

/// The width a changed paragraph is wrapped to in the file.
const talkWidth = 80;

final _heading = RegExp(r'^(#{1,6})[ \t]+(.*?)(?:[ \t]+#+)*[ \t]*$');
final _fence = RegExp(r'^(`{3,}|~{3,})');
final _divOpen = RegExp(r'^:{3,}[ \t]*[^ \t:]');
final _divClose = RegExp(r'^:{3,}[ \t]*$');
final _marker = RegExp(r'^([ \t]*(?:[-*+]|\(?\d{1,3}[.)])[ \t]+)[^ \t]');
final _rule = RegExp(r'^[-=*_+|: \t]*(?:---|===|\*\*\*|___)[-=*_+|: \t]*$');
final _special = RegExp(r'^(?:[ \t]|[<|]|:[ \t]|\[[^\]]+\]:)');

/// A line that would start something other than more of a paragraph.
final _interrupts = RegExp(
  r'^(?:[ \t]*(?:[-*+]|\(?\d{1,3}[.)])[ \t]+[^ \t]|>|#{1,6}[ \t]+[^ \t])',
);

enum _Kind { heading, paragraph, quote, list, verbatim }

/// The level of [block] if it is a heading, else 0.
int headingLevel(String block) =>
    block.contains('\n') ? 0 : _heading.firstMatch(block)?[1]!.length ?? 0;

/// The words of a heading block.
String headingTitle(String block) => _heading.firstMatch(block)?[2] ?? block;

String headingBlock(int level, String title) =>
    '${'#' * level.clamp(1, 6)} $title';

/// Whether [block] is ordinary words, which can follow others on a line.
bool isParagraph(String block) => _kind(block.split('\n')) == _Kind.paragraph;

_Kind _kind(List<String> lines) {
  final first = lines.first;
  if (lines.length == 1 && headingLevel(first) > 0) return _Kind.heading;
  if (_fence.hasMatch(first) || _divOpen.hasMatch(first)) return _Kind.verbatim;
  if (lines.any((line) => _fence.hasMatch(line.trimLeft()))) {
    return _Kind.verbatim;
  }
  if (first.startsWith('>')) {
    if (!lines.every((line) => line.startsWith('>'))) return _Kind.verbatim;
    final inner = _paragraphs([for (final line in lines) _unquote(line)]);
    return inner.isNotEmpty &&
            inner.every((lines) => _kind(lines) == _Kind.paragraph)
        ? _Kind.quote
        : _Kind.verbatim;
  }
  // A rule or a table, or a break with no words to break.
  if (lines.any((line) => _rule.hasMatch(line) || line.trim() == r'\')) {
    return _Kind.verbatim;
  }
  if (_marker.hasMatch(first)) return _Kind.list;
  return _special.hasMatch(first) ? _Kind.verbatim : _Kind.paragraph;
}

bool _isBlank(String line) => line.trim().isEmpty;

String _unquote(String line) {
  final rest = line.substring(1);
  return rest.startsWith(' ') ? rest.substring(1) : rest;
}

List<List<String>> _paragraphs(List<String> lines) {
  final result = <List<String>>[];
  var open = false;
  for (final line in lines) {
    if (_isBlank(line)) {
      open = false;
    } else if (open) {
      result.last.add(line);
    } else {
      result.add([line]);
      open = true;
    }
  }
  return result;
}

/// [lines] parted at blank lines, except inside code, divisions and comments,
/// with each heading on its own.
List<List<String>> _chunks(List<String> lines) {
  final result = <List<String>>[];
  var i = 0;
  while (i < lines.length) {
    final line = lines[i];
    if (_isBlank(line)) {
      i++;
      continue;
    }
    final start = i++;
    if (_heading.firstMatch(line) case final match? when match[2]!.isEmpty) {
      // A lone `#` heads nothing: words like any other.
    } else if (_heading.hasMatch(line)) {
      result.add([line]);
      continue;
    }
    if (_fence.firstMatch(line) case final fence?) {
      while (i < lines.length &&
          !lines[i++].trimRight().startsWith(fence[1]!)) {}
    } else if (_divOpen.hasMatch(line)) {
      for (var depth = 1; i < lines.length && depth > 0; i++) {
        if (_divOpen.hasMatch(lines[i])) depth++;
        if (_divClose.hasMatch(lines[i])) depth--;
      }
    } else if (line.startsWith('<!--')) {
      if (!line.contains('-->')) {
        while (i < lines.length && !lines[i++].contains('-->')) {}
      }
    } else {
      while (i < lines.length &&
          !_isBlank(lines[i]) &&
          !_fence.hasMatch(lines[i])) {
        i++;
      }
    }
    result.add(lines.sublist(start, i));
  }
  return result;
}

final _edgeSpace = RegExp(r'^[ \t]+|[ \t]+$');
final _spaces = RegExp(r'[ \t]{2,}');

/// One paragraph's [lines] in the app's form. In a [wrapped] file a newline
/// is a space unless the line before it is broken.
String _joined(List<String> lines, bool wrapped) {
  final out = StringBuffer();
  var broken = false;
  for (final (i, line) in lines.indexed) {
    final last = i == lines.length - 1;
    final slash = !last && line.endsWith(r'\') && !line.endsWith(r'\\');
    final text = (slash ? line.substring(0, line.length - 1) : line).replaceAll(
      _edgeSpace,
      '',
    );
    if (i > 0) out.write(broken || !wrapped ? '\n' : ' ');
    out.write(text);
    broken = slash || line.endsWith('  ');
  }
  final text = out.toString();
  return text.contains('`') ? text : text.replaceAll(_spaces, ' ');
}

/// The blocks [lines], one chunk, makes in the app's form.
List<String> _appForm(List<String> lines, bool wrapped) {
  switch (_kind(lines)) {
    case _Kind.heading:
      final heading = lines.single;
      return [headingBlock(headingLevel(heading), headingTitle(heading))];
    case _Kind.verbatim:
      return [lines.join('\n')];
    case _Kind.quote:
      return [
        _paragraphs([for (final line in lines) _unquote(line)])
            .map(
              (inner) => _joined(
                inner,
                wrapped,
              ).split('\n').map((line) => '> $line').join('\n'),
            )
            .join('\n>\n'),
      ];
    case _Kind.list:
      final out = <String>[];
      var broken = false;
      for (final line in lines) {
        final slash = line.endsWith(r'\') && !line.endsWith(r'\\');
        final text = (slash ? line.substring(0, line.length - 1) : line)
            .trimRight();
        if (out.isEmpty || _marker.hasMatch(line) || broken || !wrapped) {
          out.add(text);
        } else {
          out.last += ' ${text.trimLeft()}';
        }
        broken = slash || line.endsWith('  ');
      }
      return [out.join('\n')];
    case _Kind.paragraph:
      // What the app shows as a list or quotation straight after a line of
      // words, Pandoc reads as more of the words: part them.
      final text = _joined(lines, wrapped).split('\n');
      final next = text.indexWhere(_interrupts.hasMatch, 1);
      if (next < 0) return [text.join('\n')];
      return [
        text.sublist(0, next).join('\n'),
        for (final chunk in _chunks(text.sublist(next)))
          ..._appForm(chunk, false),
      ];
  }
}

/// A note of the app's as blocks.
List<String> noteBlocks(String note) => [
  for (final chunk in _chunks(note.replaceAll('\r\n', '\n').split('\n')))
    ..._appForm(chunk, false),
];

int _width(String text) =>
    text.runes.where((rune) => rune < 0x591 || rune > 0x5c7).length;

/// [line] wrapped, [first] before its first line and [rest] before others.
String _wrap(String line, {String first = '', String rest = ''}) {
  final lines = <String>[];
  var current = StringBuffer(first);
  var width = _width(first);
  String? previous;
  for (final word in line.split(' ')) {
    final size = _width(word);
    if (previous != null) {
      final mayBreak =
          previous.isNotEmpty &&
          word.isNotEmpty &&
          !previous.endsWith(r'\') &&
          // Nothing may begin a line that would there begin something else.
          !_interrupts.hasMatch('$word x') &&
          !_special.hasMatch(word) &&
          !_fence.hasMatch(word) &&
          !_rule.hasMatch(word) &&
          !word.startsWith(':');
      if (mayBreak && width + 1 + size > talkWidth) {
        lines.add(current.toString());
        current = StringBuffer(rest);
        width = _width(rest);
      } else {
        current.write(' ');
        width++;
      }
    }
    current.write(word);
    width += size;
    previous = word;
  }
  lines.add(current.toString());
  return lines.join('\n');
}

/// [block] as a talk's file holds it.
String fileForm(String block) {
  final lines = block.split('\n');
  switch (_kind(lines)) {
    case _Kind.heading || _Kind.verbatim:
      return block;
    case _Kind.paragraph:
      return lines.map(_wrap).join('\\\n');
    case _Kind.quote:
      return [
        for (final (i, line) in lines.indexed)
          if (_isBlank(_unquote(line)))
            '>'
          else
            _wrap(_unquote(line), first: '> ', rest: '> ') +
                (i + 1 < lines.length && !_isBlank(_unquote(lines[i + 1]))
                    ? r'\'
                    : ''),
      ].join('\n');
    case _Kind.list:
      final out = <String>[];
      for (final (i, line) in lines.indexed) {
        final marker =
            _marker.firstMatch(line)?[1] ??
            RegExp(r'^[ \t]*').stringMatch(line)!;
        final broken = i + 1 < lines.length && !_marker.hasMatch(lines[i + 1]);
        out.add(
          _wrap(
                line.substring(marker.length),
                first: marker,
                rest: ' ' * marker.length,
              ) +
              (broken ? r'\' : ''),
        );
      }
      return out.join('\n');
  }
}

/// A talk read from its file, or to be written to it.
class TalkDocument {
  const TalkDocument({
    this.front = '',
    this.blocks = const [],
    this.written = const {},
  });

  factory TalkDocument.parse(String text) {
    var lines = (text.startsWith('\ufeff') ? text.substring(1) : text)
        .replaceAll('\r\n', '\n')
        .split('\n');
    var front = '';
    if (lines.first.trimRight() == '---') {
      final end = lines.indexWhere(
        (line) => line.trimRight() == '---' || line.trimRight() == '...',
        1,
      );
      if (end > 0) {
        front = lines.sublist(0, end + 1).join('\n');
        lines = lines.sublist(end + 1);
      }
    }
    final blocks = <String>[];
    final written = <String, String>{};
    for (final chunk in _chunks(lines)) {
      final made = _appForm(chunk, true);
      blocks.addAll(made);
      if (made.length == 1) {
        written.putIfAbsent(made.single, () => chunk.join('\n'));
      }
    }
    return TalkDocument(front: front, blocks: blocks, written: written);
  }

  /// The YAML front matter with its `---` lines, or empty.
  final String front;
  final List<String> blocks;

  /// How blocks were laid out where they were read from.
  final Map<String, String> written;

  /// The file's text. A block [written] before keeps its layout.
  String get text =>
      '${[if (front.isNotEmpty) front, for (final block in blocks) written[block] ?? fileForm(block)].join('\n\n')}\n';
}

/// The pairs of places where [a] and [b] hold the same, in order, as many as
/// there can be.
List<(int, int)> commonPlaces(List<String> a, List<String> b) {
  final lengths = List.generate(
    a.length + 1,
    (_) => List.filled(b.length + 1, 0),
  );
  for (var i = a.length - 1; i >= 0; i--) {
    for (var j = b.length - 1; j >= 0; j--) {
      lengths[i][j] = a[i] == b[j]
          ? lengths[i + 1][j + 1] + 1
          : lengths[i + 1][j] >= lengths[i][j + 1]
          ? lengths[i + 1][j]
          : lengths[i][j + 1];
    }
  }
  final pairs = <(int, int)>[];
  for (var i = 0, j = 0; i < a.length && j < b.length;) {
    if (a[i] == b[j]) {
      pairs.add((i++, j++));
    } else if (lengths[i + 1][j] >= lengths[i][j + 1]) {
      i++;
    } else {
      j++;
    }
  }
  return pairs;
}

bool sameBlocks(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

enum TalkChoice { app, file, both }

/// A place the app and the file have both changed, each in its own way.
class TalkConflict {
  TalkConflict({
    required this.app,
    required this.file,
    this.heading = '',
    this.isFront = false,
    this.added = false,
  });

  final List<String> app;
  final List<String> file;

  /// The heading it is under, or empty.
  final String heading;

  /// Whether it is the front matter, of which only one can be kept.
  final bool isFront;

  /// Whether each side only added words here, so that both can well be kept.
  final bool added;

  TalkChoice? choice;

  List<String> get chosen => switch (choice) {
    TalkChoice.app => app,
    TalkChoice.file => file,
    TalkChoice.both => [...app, ...file],
    null => throw StateError('A conflict has not been settled.'),
  };
}

/// A merge of blocks: each part settled, or a conflict still to be chosen.
class TalkMerge {
  TalkMerge(this._parts);

  final List<Object> _parts;

  Iterable<TalkConflict> get conflicts => _parts.whereType<TalkConflict>();

  List<String> get blocks => [
    for (final part in _parts)
      if (part is TalkConflict) ...part.chosen else part as String,
  ];
}

/// Brings together what [app] and [file] have each changed since [base].
/// Without a base nothing can be told to have been deleted, so what only one
/// has is kept.
TalkMerge mergeBlocks(List<String>? base, List<String> app, List<String> file) {
  final from = base ?? [for (final (i, _) in commonPlaces(app, file)) app[i]];
  final inApp = {for (final (b, a) in commonPlaces(from, app)) b: a};
  final inFile = {for (final (b, f) in commonPlaces(from, file)) b: f};
  final parts = <Object>[];
  var heading = '';
  void settle(List<String> blocks) {
    for (final block in blocks) {
      if (headingLevel(block) > 0) heading = headingTitle(block);
      parts.add(block);
    }
  }

  void part(List<String> b, List<String> a, List<String> f) {
    if (sameBlocks(a, f) || sameBlocks(b, f)) return settle(a);
    if (sameBlocks(a, b)) return settle(f);
    if (b.length > 1 && a.length == b.length && f.length == b.length) {
      for (var i = 0; i < b.length; i++) {
        part([b[i]], [a[i]], [f[i]]);
      }
      return;
    }
    parts.add(
      TalkConflict(
        app: a,
        file: f,
        heading: heading,
        added: base != null && b.isEmpty,
      ),
    );
    for (final block in f) {
      if (headingLevel(block) > 0) heading = headingTitle(block);
    }
  }

  var b0 = 0, a0 = 0, f0 = 0;
  for (var b = 0; b < from.length; b++) {
    final a = inApp[b];
    final f = inFile[b];
    if (a == null || f == null) continue;
    part(from.sublist(b0, b), app.sublist(a0, a), file.sublist(f0, f));
    settle([from[b]]);
    b0 = b + 1;
    a0 = a + 1;
    f0 = f + 1;
  }
  part(from.sublist(b0), app.sublist(a0), file.sublist(f0));
  return TalkMerge(parts);
}
