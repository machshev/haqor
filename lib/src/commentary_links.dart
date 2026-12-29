import 'bible_data.dart';
import 'element_link.dart';
import 'study_workspace.dart';
import 'verse_counts.dart';

/// Links to elements inside a note's Markdown: `haqor:/Gen.2.15`,
/// `haqor:/name/2aadaam@Gen.2.19?l=Adam`, the fragment of an element's share link
/// ([elementFragment]) after the scheme.
const elementLinkScheme = 'haqor';

/// The href of a link in a note that opens [element].
String elementHref(ElementRef element) =>
    // Parentheses would end a Markdown link's destination.
    '$elementLinkScheme:${elementFragment(element)}'
        .replaceAll('(', '%28')
        .replaceAll(')', '%29')
        .replaceAll(' ', '%20');

/// The element an href of [elementHref] opens, or null for any other href.
ElementRef? elementFromHref(String? href) {
  if (href == null || !href.startsWith('$elementLinkScheme:/')) return null;
  return elementFromFragment(href.substring(elementLinkScheme.length + 1));
}

// --- references typed --------------------------------------------------------

/// The names a reference may write a book by: its English name, its abbreviation
/// ("Exod"), its Hebrew name as the reader shows it ("Bereshit"), any
/// beginning of its English name of three letters or more that no other
/// book's begins with ("Exo", "Song"), and a few short forms in common use.
final Map<String, int> _bookNames = () {
  final names = <String, int>{};
  final prefixes = <String, Set<int>>{};
  for (final (i, name) in kEnglishBookNames.indexed) {
    names[name] = i;
    names[kEnglishBookAbbreviations[i]] = i;
    names[kBooks[i].transliteration] = i;
    // "1 Samuel" begins "1 Sam"; the number is not counted in the three.
    final numbered = RegExp(r'^[1-3] ').hasMatch(name);
    for (var n = (numbered ? 2 : 0) + 3; n < name.length; n++) {
      (prefixes[name.substring(0, n)] ??= {}).add(i);
    }
  }
  for (final MapEntry(:key, :value) in prefixes.entries) {
    if (value.length == 1 && !key.endsWith(' ')) names[key] ??= value.single;
  }
  const common = {
    'Psalm': 26,
    'Psa': 26,
    'Song of Solomon': 29,
    'Mt': 39,
    'Mk': 40,
    'Lk': 41,
    'Jn': 42,
  };
  for (final MapEntry(:key, :value) in common.entries) {
    names[key] ??= value;
  }
  // The codes Haqor's own data writes references with ("Ezk 16:10").
  for (final (i, code) in _dataBookCodes.indexed) {
    names[code] ??= i < 39 ? _tanakhOrder[i] - 1 : i;
  }
  return names;
}();

/// The book codes of Haqor's data (`Gen`, `1Sa`, `Mat`), in the English
/// Bible's order, and the Old Testament ones' book numbers in the reader's
/// order, the Tanakh's.
const _dataBookCodes = [
  'Gen', 'Exo', 'Lev', 'Num', 'Deu', 'Jos', 'Jdg', 'Rut', '1Sa', '2Sa', //
  '1Ki', '2Ki', '1Ch', '2Ch', 'Ezr', 'Neh', 'Est', 'Job', 'Psa', 'Pro', //
  'Ecc', 'Sng', 'Isa', 'Jer', 'Lam', 'Ezk', 'Dan', 'Hos', 'Jol', 'Amo', //
  'Oba', 'Jon', 'Mic', 'Nam', 'Hab', 'Zep', 'Hag', 'Zec', 'Mal', 'Mat', //
  'Mrk', 'Luk', 'Jhn', 'Act', 'Rom', '1Co', '2Co', 'Gal', 'Eph', 'Php', //
  'Col', '1Th', '2Th', '1Ti', '2Ti', 'Tit', 'Phm', 'Heb', 'Jas', '1Pe', //
  '2Pe', '1Jn', '2Jn', '3Jn', 'Jud', 'Rev',
];
const _tanakhOrder = [
  1,
  2,
  3,
  4,
  5,
  6,
  7,
  31,
  8,
  9,
  10,
  11,
  38,
  39,
  36,
  37,
  34,
  29,
  27,
  28,
  33,
  30, //
  12, 13, 32, 14, 35, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
];

/// A book's name, longest first so "1 John" is not read as "John", with an
/// optional full stop ("Gen."), before a chapter and verse.
final _bookAt = RegExp(
  '(?<![\\p{L}\\p{N}])(${(_bookNames.keys.toList()..sort((a, b) => b.length.compareTo(a.length))).map(RegExp.escape).join('|')})'
  r'\.? (?=\d+:\d)',
  unicode: true,
);

/// A chapter and verse, perhaps running on to a verse ("3:7–8") or to
/// another chapter's verse ("20:11–21:1").
final _chapterVerse = RegExp(r'(\d+):(\d+)(?:[–-](\d+)(?::(\d+))?)?(?!\d|:\d)');

/// A chapter and verse standing alone, in the note's own book: not part of
/// a longer number or a time of day's neighbour.
final _bare = RegExp(
  r'(?<![\p{L}\p{N}:.,])(\d+):(\d+)(?:[–-](\d+)(?::(\d+))?)?(?!\d|:\d|\p{L})',
  unicode: true,
);

/// A further verse of the same chapter after a reference (", 8").
final _verseOn = RegExp(r', (\d+)(?![\d:\p{L}])', unicode: true);

/// A passage written in running text, and where.
typedef TextReference = ({int start, int end, StudyPassage passage});

/// The passage a [_chapterVerse] or [_bare] match names in [bookIndex], or
/// null where the book has no such chapter or verse.
StudyPassage? _passage(int bookIndex, Match m) {
  final chapter = int.parse(m[1]!);
  final verse = int.parse(m[2]!);
  final (endChapter, endVerse) = switch ((m[3], m[4])) {
    (final c?, final v?) => (int.parse(c), int.parse(v)),
    (final v?, null) => (chapter, int.parse(v)),
    _ => (chapter, verse),
  };
  bool exists(int c, int v) {
    final count = verseCount(bookIndex, c);
    return count != null && v >= 1 && v <= count;
  }

  if (!exists(chapter, verse) || !exists(endChapter, endVerse)) return null;
  if (endChapter < chapter || (endChapter == chapter && endVerse < verse)) {
    return null;
  }
  return StudyPassage(
    bookIndex: bookIndex,
    chapter: chapter,
    verse: verse,
    endChapter: endChapter == chapter ? null : endChapter,
    endVerse: endChapter == chapter && endVerse == verse ? null : endVerse,
  );
}

/// The passages [text] names, in order: "Song 4:12", "Exod. 16:33",
/// "Num 3:7–8", "Matthew 4:5, 8", and, in [contextBook] where there is one,
/// a chapter and verse alone ("2:15"). A chapter or verse past its book's
/// end is not a reference.
List<TextReference> textReferences(String text, {int? contextBook}) {
  final found = <TextReference>[];
  for (final book in _bookAt.allMatches(text)) {
    final bookIndex = _bookNames[book[1]!]!;
    final m = _chapterVerse.matchAsPrefix(text, book.end);
    if (m == null) continue;
    final passage = _passage(bookIndex, m);
    if (passage == null) continue;
    found.add((start: book.start, end: m.end, passage: passage));
    var at = m.end;
    for (
      var more = _verseOn.matchAsPrefix(text, at);
      more != null;
      more = _verseOn.matchAsPrefix(text, at)
    ) {
      final verse = int.parse(more[1]!);
      final count = verseCount(bookIndex, passage.chapter);
      if (count == null || verse > count) break;
      found.add((
        start: more.start + 2,
        end: more.end,
        passage: StudyPassage(
          bookIndex: bookIndex,
          chapter: passage.chapter,
          verse: verse,
        ),
      ));
      at = more.end;
    }
  }
  if (contextBook != null) {
    for (final m in _bare.allMatches(text)) {
      if (found.any((r) => r.start < m.end && m.start < r.end)) continue;
      final passage = _passage(contextBook, m);
      if (passage != null) {
        found.add((start: m.start, end: m.end, passage: passage));
      }
    }
  }
  return found..sort((a, b) => a.start.compareTo(b.start));
}

/// The passages prose names, as [textReferences] finds them, where a
/// chapter and verse alone is of the book last named before it: "(Ezk
/// 16:8–13) … (16:15–18)", "Exo 28:39; 39:27–28".
List<TextReference> proseReferences(String text) {
  final named = textReferences(text);
  final found = [...named];
  for (final m in _bare.allMatches(text)) {
    if (named.any((r) => r.start < m.end && m.start < r.end)) continue;
    final before = named.where((r) => r.end <= m.start).lastOrNull;
    if (before == null) continue;
    final passage = _passage(before.passage.bookIndex, m);
    if (passage != null) {
      found.add((start: m.start, end: m.end, passage: passage));
    }
  }
  return found..sort((a, b) => a.start.compareTo(b.start));
}

/// A Markdown link or a run of code, which [linkProseReferences] leaves be.
final _linkedOrCode = RegExp(r'\[[^\]]*\]\([^)]*\)|`[^`]*`');

/// [markdown] with each passage its prose names ([proseReferences]) made a
/// link to it, for text written without links: a lexicon summary.
String linkProseReferences(String markdown) {
  final taken = _linkedOrCode.allMatches(markdown).toList();
  var linked = markdown;
  for (final ref in proseReferences(markdown).reversed) {
    if (taken.any((t) => t.start < ref.end && ref.start < t.end)) continue;
    linked = linked.replaceRange(
      ref.start,
      ref.end,
      elementLinkMarkdown(
        ElementRef.passage(ref.passage),
        reference: markdown.substring(ref.start, ref.end),
      ),
    );
  }
  return linked;
}

/// A run of Hebrew, points and all.
final _hebrewRun = RegExp('[\u0591-\u05BD\u05BF-\u05F4]+');

/// [markdown] with each of [roots] (`כון`), where it stands as a word of its
/// own, made a link to what [href] gives for it. A pointed word is a longer
/// run than its bare letters, so it is never taken for a root.
String linkProseRoots(
  String markdown,
  Set<String> roots,
  String Function(String root) href,
) {
  if (roots.isEmpty) return markdown;
  final taken = _linkedOrCode.allMatches(markdown).toList();
  return markdown.replaceAllMapped(_hebrewRun, (m) {
    final root = m[0]!;
    if (!roots.contains(root) ||
        markdown.substring(0, m.start).endsWith('written ') ||
        taken.any((t) => t.start < m.end && m.start < t.end)) {
      return root;
    }
    return '[$root](${href(root)})';
  });
}

// --- a note's links -----------------------------------------------------------

/// A link's destination in Markdown.
final _linkTarget = RegExp(r'\]\(([^)\s]*)\)');

/// What a note's text links to: the elements, by [ElementRef.key], and the
/// passages among them.
typedef NoteLinks = ({Set<String> linked, List<StudyPassage> passages});

/// The elements [markdown] links to, by [elementHref] or a share link. Only
/// what the writer linked counts: nothing is read into the plain text.
NoteLinks noteLinks(String markdown) {
  final linked = <String>{};
  final passages = <StudyPassage>[];
  for (final m in _linkTarget.allMatches(markdown)) {
    final href = m[1];
    final element = elementFromHref(href) ?? _shareLinkElement(href);
    if (element == null) continue;
    linked.add(element.key);
    final passage = element.passage;
    if (passage != null) passages.add(passage);
  }
  return (linked: linked, passages: passages);
}

/// The Markdown of a link to [element] reading [reference]: the reference
/// alone ("Gen 2:10"), or after [text] in brackets ("the river (Gen
/// 2:10)"), only the reference linked.
String elementLinkMarkdown(
  ElementRef element, {
  required String reference,
  String text = '',
}) {
  final link = '[${reference.replaceAll(']', r'\]')}](${elementHref(element)})';
  return text.trim().isEmpty ? link : '${text.trim()} ($link)';
}

ElementRef? _shareLinkElement(String? href) {
  final uri = href == null ? null : Uri.tryParse(href);
  return uri == null ? null : elementFromLink(uri);
}

/// Whether [anchor] is among the passages [linked] in a note's text: one
/// of them covers where it starts.
bool anchorLinked(StudyPassage anchor, Iterable<StudyPassage> linked) =>
    linked.any(
      (p) =>
          p.bookIndex == anchor.bookIndex &&
          _before(p.chapter, p.verse, anchor.chapter, anchor.verse) &&
          _before(anchor.chapter, anchor.verse, p.lastChapter, p.lastVerse),
    );

bool _before(int c1, int v1, int c2, int v2) =>
    c1 < c2 || (c1 == c2 && v1 <= v2);
