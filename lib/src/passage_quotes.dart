/// Passages quoted in a note: as a paragraph of their own,
///
///     > **Gen 1:14** And Elohim said, Let there be lights
///
/// or within a sentence, as the studies' Markdown marks scripture,
///
///     He came as [“a worm and no man”]{.verse}{Psa 22:6}.
///
/// or only named, as Lev 23:2 is here, which needs no marking.
library;

import 'package:markdown/markdown.dart' as md;

import 'commentary_links.dart';
import 'element_share.dart';
import 'study_workspace.dart';

/// The tag an inline quotation is parsed to, for its style.
const verseTag = 'verse';

/// Text in square brackets, which may hold others with attributes.
const _bracketed = r'\[((?:[^\[\]]|\[[^\[\]]*\])+)\]';

/// `[“…”]{.verse}{Psa 22:6}`, or `{.v}`, or with `ref="Psa 22:6"`: the
/// quotation, and its reference in brackets after it as a link.
class InlineQuotationSyntax extends md.InlineSyntax {
  InlineQuotationSyntax()
    : super(
        '$_bracketed'
        r'\{\.(?:verse|v)(?:[ \t]+ref="([^"]*)")?[^{}]*\}(?:\{([^{}]+)\})?',
        startCharacter: 0x5b,
      );

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    parser.addNode(
      md.Element(verseTag, parser.document.parseInline(match[1]!)),
    );
    final reference = (match[2] ?? match[3])
        ?.replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (reference == null || reference.isEmpty) return true;
    final named = textReferences(reference).firstOrNull;
    parser
      ..addNode(md.Text(' ('))
      ..addNode(
        named == null
            ? md.Element('strong', [md.Text(reference)])
            : (md.Element('a', [md.Text(reference)])
                ..attributes['href'] = elementHref(
                  ElementRef.passage(named.passage),
                )),
      )
      ..addNode(md.Text(')'));
    return true;
  }
}

/// `[צבאות]{lang=he dir=rtl}`: the words, without the attributes, which are
/// for the printed page.
class SpanAttributesSyntax extends md.InlineSyntax {
  SpanAttributesSyntax()
    : super(
        '$_bracketed'
        r'\{lang=[^{}]*\}',
        startCharacter: 0x5b,
      );

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    parser.document.parseInline(match[1]!).forEach(parser.addNode);
    return true;
  }
}

/// The Markdown for [word] among other words, as the studies mark it for the
/// printed page: `[קֹדֶשׁ]{lang=he dir=rtl}`.
String wordMarkdown(String word) =>
    '[$word]${switch (StudyWordLanguage.of(word)) {
      StudyWordLanguage.greek => '{lang=el}',
      StudyWordLanguage.aramaic => '{lang=syc dir=rtl}',
      StudyWordLanguage.hebrew => '{lang=he dir=rtl}',
    }}';

/// [word] as it is written outside its verse: pointed, but without its
/// accents, or the maqaf or sof pasuq after it.
String wordInProse(String word) =>
    word.replaceAll(RegExp(r'[\u0591-\u05AF]|[\u05BE\u05C0\u05C3\s]+$'), '');

List<md.InlineSyntax> noteInlineSyntaxes() => [
  InlineQuotationSyntax(),
  SpanAttributesSyntax(),
];

/// Code, links, and the attributes and references in braces after a span.
final _notProse = RegExp(
  r'```[\s\S]*?(?:```|$)|`[^`]*`|!?\[[^\[\]]*\]\([^)]*\)|<[^<>\s]+>|\{[^{}]*\}'
  r'|https?://\S+',
);

final _linked = <String, String>{};

/// [markdown] with each passage it names, as a plain `Lev 23:2`, made a link
/// to it. Only for showing: the note itself is left as it was written.
String linkReferences(String markdown) {
  if (_linked[markdown] case final linked?) return linked;
  final taken = _notProse.allMatches(markdown).toList();
  var linked = markdown;
  for (final (:start, :end, :passage) in textReferences(markdown).reversed) {
    if (taken.any((t) => t.start < end && start < t.end)) continue;
    linked = linked.replaceRange(
      start,
      end,
      '[${markdown.substring(start, end)}]'
      '(${elementHref(ElementRef.passage(passage))})',
    );
  }
  // Notes are shown again at each change of the page.
  if (_linked.length >= 500) _linked.clear();
  return _linked[markdown] = linked;
}

/// How a passage is quoted in a note.
enum QuotationForm { paragraph, inline, reference }

/// The English of [passage] from the core, each verse after the first led by
/// its number.
Future<String> fetchPassageText(StudyPassage passage) async {
  final verses = await fetchSharedVerses(
    passage.bookIndex,
    passageVerses(passage),
  );
  return [
    for (final (i, verse) in verses.indexed)
      if (verse.english.trim().isNotEmpty)
        '${i == 0 ? '' : '**${verse.verse}** '}'
            '${_escaped(verse.english.trim())}',
  ].join('\n\n');
}

/// Translations mark words supplied with brackets, which are not a link here.
String _escaped(String text) => text
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAllMapped(RegExp(r'[\\`*_\[\]{}<>]'), (m) => '\\${m[0]}');

/// The Markdown that quotes [passage] as [text].
String quotationMarkdown(
  StudyPassage passage,
  String text,
  QuotationForm form,
) {
  final reference = passage.englishReference;
  if (form == QuotationForm.reference) return reference;
  final words = text.trim();
  if (form == QuotationForm.inline) {
    final line = words
        // Within a sentence the verses run on, without their numbers.
        .replaceAll(RegExp(r'\n\s*\n\*\*\d+\*\* '), ' ')
        .replaceAll(RegExp(r'\s+'), ' ');
    final quoted = RegExp('^[“"].*[”"]\$').hasMatch(line) ? line : '“$line”';
    return '[$quoted]{.verse}{$reference}';
  }
  return '**$reference** $words'
      .split('\n')
      .map((line) => line.trim().isEmpty ? '>' : '> $line')
      .join('\n');
}
