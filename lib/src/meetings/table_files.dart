import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// A table of text, with what is written over it.
typedef TextTable = ({String title, List<List<String>> rows});

/// The kinds of file [readTables] reads.
const tableFileExtensions = ['docx', 'xlsx', 'csv', 'tsv', 'txt'];

/// The tables in a file: each table of a Word document, each sheet of a
/// spreadsheet, or the one of a text file. Throws a [FormatException], in
/// words for the user, for a file it cannot read.
List<TextTable> readTables(String name, Uint8List bytes) {
  final extension = name.split('.').last.toLowerCase();
  final zipped = bytes.length > 1 && bytes[0] == 0x50 && bytes[1] == 0x4b;
  if (extension == 'pdf' || _startsWith(bytes, '%PDF')) {
    throw const FormatException(
      'A PDF does not keep its tables. Open it, copy the table and paste it '
      'here, or ask for the Word or spreadsheet file.',
    );
  }
  if (extension == 'doc' || extension == 'xls') {
    throw const FormatException(
      'This is the old Word or Excel format. Save it as .docx or .xlsx, or '
      'copy the table and paste it here.',
    );
  }
  if (!zipped) {
    return [(title: '', rows: tableFromText(_decode(bytes)))];
  }
  try {
    final archive = ZipDecoder().decodeBytes(bytes);
    if (archive.findFile('word/document.xml') != null) return _word(archive);
    if (archive.findFile('xl/workbook.xml') != null) return _sheets(archive);
  } on FormatException {
    rethrow;
  } catch (_) {
    throw const FormatException('This file is damaged and cannot be read.');
  }
  throw const FormatException('This is not a Word document or a spreadsheet.');
}

bool _startsWith(Uint8List bytes, String text) =>
    bytes.length >= text.length &&
    String.fromCharCodes(bytes.take(text.length)) == text;

String _decode(Uint8List bytes) {
  try {
    final text = utf8.decode(bytes);
    return text.startsWith('\uFEFF') ? text.substring(1) : text;
  } on FormatException {
    return latin1.decode(bytes);
  }
}

String _tidy(String cell) => cell
    .replaceAll('\u00a0', ' ')
    .split('\n')
    .map((line) => line.replaceAll(RegExp(r'[ \t\r]+'), ' ').trim())
    .where((line) => line.isNotEmpty)
    .join('\n');

/// The rows of pasted text: cells between tabs as a word processor, web page
/// or spreadsheet copies them, or commas, bars, or runs of spaces.
List<List<String>> tableFromText(String text) {
  final plain = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final lines = plain.split('\n').where((l) => l.trim().isNotEmpty).toList();
  if (lines.isEmpty) return [];
  int holding(Pattern p) => lines.where((l) => l.contains(p)).length;
  final most = (lines.length / 2).ceil();
  final List<List<String>> rows;
  if (plain.contains('\t')) {
    rows = _delimited(plain, '\t');
  } else if (holding('|') >= most) {
    rows = [
      for (final line in lines)
        if (!RegExp(r'^[\s|:+-]+$').hasMatch(line))
          line
              .trim()
              .replaceAll(RegExp(r'^\||\|$'), '')
              .split('|')
              .map(_tidy)
              .toList(),
    ];
  } else if (holding(RegExp(r'\S {2,}\S')) >= most) {
    rows =
        _spaced(lines) ??
        [
          for (final line in lines)
            line.trim().split(RegExp(r' {2,}')).map(_tidy).toList(),
        ];
  } else {
    rows = _delimited(plain, ',');
  }
  return rows.where((row) => row.any((cell) => cell.isNotEmpty)).toList();
}

/// The cells of [lines] whose tabs were each made the same number of spaces,
/// blank ones kept; null where the spaces only line the columns up.
List<List<String>>? _spaced(List<String> lines) {
  final gaps = [
    for (final line in lines)
      for (final m in RegExp(r' {2,}').allMatches(line)) m.group(0)!.length,
  ];
  final tab = gaps.reduce((a, b) => a < b ? a : b);
  if (gaps.any((g) => g % tab != 0)) return null;
  final rows = [
    for (final line in lines) line.split(' ' * tab).map(_tidy).toList(),
  ];
  return rows.every((r) => r.length == rows.first.length) ? rows : null;
}

List<List<String>> _delimited(String text, String delimiter) {
  final rows = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  var quoted = false;
  void endCell() {
    row.add(_tidy(cell.toString()));
    cell.clear();
  }

  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    if (quoted) {
      if (c != '"') {
        cell.write(c);
      } else if (i + 1 < text.length && text[i + 1] == '"') {
        cell.write('"');
        i++;
      } else {
        quoted = false;
      }
    } else if (c == '"' && cell.isEmpty) {
      quoted = true;
    } else if (c == delimiter) {
      endCell();
    } else if (c == '\n') {
      endCell();
      rows.add(row);
      row = [];
    } else {
      cell.write(c);
    }
  }
  endCell();
  rows.add(row);
  return rows;
}

XmlDocument _xml(Archive archive, String path) => XmlDocument.parse(
  utf8.decode(archive.findFile(path)!.readBytes() ?? const []),
);

Iterable<XmlElement> _all(XmlNode node, String name) =>
    node.descendants.whereType<XmlElement>().where((e) => e.localName == name);

Iterable<XmlElement> _children(XmlNode node, String name) =>
    node.childElements.where((e) => e.localName == name);

String? _attribute(XmlElement? element, String name) =>
    element?.attributes.where((a) => a.localName == name).firstOrNull?.value;

// --- Word ----------------------------------------------------------------------

String _paragraph(XmlElement paragraph) {
  final text = StringBuffer();
  for (final e in paragraph.descendants.whereType<XmlElement>()) {
    switch (e.localName) {
      case 't':
        text.write(e.innerText);
      case 'tab':
        // A tab stop of the paragraph's style is not a tab in its text.
        if (e.parentElement?.localName == 'r') text.write(' ');
      case 'br' || 'cr':
        text.write('\n');
    }
  }
  return text.toString();
}

List<TextTable> _word(Archive archive) {
  final document = _xml(archive, 'word/document.xml');
  final tables = <TextTable>[];
  var title = '';
  for (final block in _all(document, 'body').first.descendants) {
    if (block is! XmlElement) continue;
    final nested = block.ancestors.whereType<XmlElement>().any(
      (e) => e.localName == 'tbl',
    );
    if (nested) continue;
    if (block.localName == 'p') {
      final text = _tidy(_paragraph(block));
      if (text.isNotEmpty) title = text;
    } else if (block.localName == 'tbl') {
      final rows = <List<String>>[];
      for (final tr in _children(block, 'tr')) {
        final row = <String>[];
        for (final tc in _children(tr, 'tc')) {
          final properties = _children(tc, 'tcPr').firstOrNull;
          XmlElement? property(String name) => properties == null
              ? null
              : _children(properties, name).firstOrNull;
          final merge = property('vMerge');
          final continued =
              merge != null && _attribute(merge, 'val') != 'restart';
          row.add(
            continued && rows.isNotEmpty && row.length < rows.last.length
                ? rows.last[row.length]
                : _tidy(_all(tc, 'p').map(_paragraph).join('\n')),
          );
          final span =
              int.tryParse(_attribute(property('gridSpan'), 'val') ?? '') ?? 1;
          for (var i = 1; i < span && i < 100; i++) {
            row.add('');
          }
        }
        if (row.any((cell) => cell.isNotEmpty)) rows.add(row);
      }
      if (rows.isNotEmpty) tables.add((title: title, rows: rows));
      title = '';
    }
  }
  if (tables.isEmpty) {
    throw const FormatException('There is no table in this document.');
  }
  return tables;
}

// --- Excel ---------------------------------------------------------------------

/// A cell's column and row, from 0: `B3` is 1, 2.
(int, int)? _cell(String? reference) {
  final m = RegExp(r'^([A-Z]{1,3})(\d+)$').firstMatch(reference ?? '');
  if (m == null) return null;
  var column = 0;
  for (final letter in m.group(1)!.codeUnits) {
    column = column * 26 + letter - 64;
  }
  return (column - 1, int.parse(m.group(2)!) - 1);
}

List<TextTable> _sheets(Archive archive) {
  final strings = archive.findFile('xl/sharedStrings.xml') == null
      ? const <String>[]
      : [
          for (final si in _all(_xml(archive, 'xl/sharedStrings.xml'), 'si'))
            _all(si, 't')
                // A reading aid beside East Asian text is not the text.
                .where((t) => t.parentElement?.localName != 'rPh')
                .map((t) => t.innerText)
                .join(),
        ];
  final formats = <int, String>{};
  final styles = <int>[];
  if (archive.findFile('xl/styles.xml') != null) {
    final document = _xml(archive, 'xl/styles.xml');
    for (final f in _all(document, 'numFmt')) {
      final id = int.tryParse(_attribute(f, 'numFmtId') ?? '');
      if (id != null) formats[id] = _attribute(f, 'formatCode') ?? '';
    }
    for (final xfs in _all(document, 'cellXfs')) {
      for (final xf in _children(xfs, 'xf')) {
        styles.add(int.tryParse(_attribute(xf, 'numFmtId') ?? '') ?? 0);
      }
    }
  }
  final workbook = _xml(archive, 'xl/workbook.xml');
  final since1904 = _all(
    workbook,
    'workbookPr',
  ).any((e) => const {'1', 'true'}.contains(_attribute(e, 'date1904')));
  final targets = {
    for (final r in _all(
      _xml(archive, 'xl/_rels/workbook.xml.rels'),
      'Relationship',
    ))
      _attribute(r, 'Id'): _attribute(r, 'Target') ?? '',
  };

  String number(String value, int style) {
    final n = double.tryParse(value);
    final format = style < styles.length ? styles[style] : 0;
    if (n == null) return value;
    final code = (formats[format] ?? '')
        .replaceAll(RegExp(r'"[^"]*"|\[[^\]]*\]|\\.'), '')
        .toLowerCase();
    final date =
        (format >= 14 && format <= 17) ||
        format == 22 ||
        (code.contains('d') || code.contains('y') || code.contains('mmm'));
    final time =
        (format >= 18 && format <= 21) || code.contains(RegExp(r'h.*m'));
    if (date && n >= 1) {
      final day = DateTime(
        since1904 ? 1904 : 1899,
        since1904 ? 1 : 12,
        (since1904 ? 1 : 30) + n.floor(),
      );
      return '${day.year}-${'${day.month}'.padLeft(2, '0')}-'
          '${'${day.day}'.padLeft(2, '0')}';
    }
    if (time) {
      final minutes = ((n - n.floor()) * 24 * 60).round();
      return '${'${minutes ~/ 60}'.padLeft(2, '0')}:'
          '${'${minutes % 60}'.padLeft(2, '0')}';
    }
    return n == n.roundToDouble() ? '${n.toInt()}' : value;
  }

  final tables = <TextTable>[];
  for (final sheet in _all(workbook, 'sheet')) {
    final target = targets[_attribute(sheet, 'id')];
    if (target == null || _attribute(sheet, 'state') == 'hidden') continue;
    final path = target.startsWith('/') ? target.substring(1) : 'xl/$target';
    if (archive.findFile(path) == null) continue;
    final document = _xml(archive, path);
    final cells = <(int, int), String>{};
    var width = 0, height = 0;
    for (final c in _all(document, 'c')) {
      final at = _cell(_attribute(c, 'r'));
      if (at == null || at.$1 > 200 || at.$2 > 5000) continue;
      final value = _children(c, 'v').firstOrNull?.innerText ?? '';
      final text = _tidy(switch (_attribute(c, 't')) {
        's' => strings.elementAtOrNull(int.tryParse(value) ?? -1) ?? '',
        'inlineStr' => _all(c, 't').map((t) => t.innerText).join(),
        'str' || 'e' || 'b' => value,
        _ => number(value, int.tryParse(_attribute(c, 's') ?? '') ?? 0),
      });
      if (text.isEmpty) continue;
      cells[at] = text;
      if (at.$1 >= width) width = at.$1 + 1;
      if (at.$2 >= height) height = at.$2 + 1;
    }
    // A cell merged down its column stands for each row it covers.
    for (final merge in _all(document, 'mergeCell')) {
      final ends = (_attribute(merge, 'ref') ?? '').split(':');
      final from = _cell(ends.first), to = _cell(ends.last);
      final text = cells[from];
      if (from == null || to == null || text == null) continue;
      for (var row = from.$2 + 1; row <= to.$2 && row < height; row++) {
        cells[(from.$1, row)] = text;
      }
    }
    final rows = [
      for (var y = 0; y < height; y++)
        [for (var x = 0; x < width; x++) cells[(x, y)] ?? ''],
    ].where((row) => row.any((cell) => cell.isNotEmpty)).toList();
    if (rows.isNotEmpty) {
      tables.add((title: _attribute(sheet, 'name') ?? '', rows: rows));
    }
  }
  if (tables.isEmpty) {
    throw const FormatException('There is nothing in this spreadsheet.');
  }
  return tables;
}
