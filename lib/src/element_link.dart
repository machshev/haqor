import 'dart:convert';

import 'bible_data.dart';
import 'element_ref.dart';
import 'study_workspace.dart';

/// Where shared links point: the official web app. The Android app claims
/// these links (App Links, verified by
/// https://machshev.github.io/.well-known/assetlinks.json), so a phone with
/// Haqor installed opens them there and any other device opens the web app.
final kShareBase = Uri.parse('https://machshev.github.io/haqor/');

/// The link that opens [element]: in the app where it is installed, in the
/// web app elsewhere.
///
/// The element is carried in the fragment, so GitHub Pages serves the web
/// app's one page whatever the element, and the web app reads it from there.
/// A passage reads as its reference (`#/Gen.1.1-3`, `#/Ps.23`); any other
/// element as its kind and id, with the label to show and the data the kind
/// needs to open it (`#/name/1234?l=Shiphrah&d={...}`).
Uri elementLink(ElementRef element) =>
    kShareBase.replace(fragment: elementFragment(element));

/// The fragment of [elementLink], without its `#`.
String elementFragment(ElementRef element) {
  final passage = element.knownKind == ElementKind.passage
      ? element.passage
      : null;
  if (passage != null) return '/${passageLinkPath(passage)}';
  final query = <String, String>{
    if (element.label != element.id) 'l': element.label,
    if (element.detail.isNotEmpty) 't': element.detail,
    if (element.data.isNotEmpty) 'd': jsonEncode(element.data),
  };
  final path =
      '/${Uri.encodeComponent(element.kind)}/${Uri.encodeComponent(element.id)}';
  return query.isEmpty
      ? path
      : '$path?${Uri(queryParameters: query).query}';
}

/// The element a link made by [elementLink] opens, or null when [uri] is not
/// one: another site, another page of this one, or a fragment this version
/// cannot read. The web app's own address with no element is not a link to
/// anything either.
ElementRef? elementFromLink(Uri uri) {
  if (uri.scheme != 'https' && uri.scheme != 'http') return null;
  if (uri.host != kShareBase.host) return null;
  final path = uri.path.endsWith('/') ? uri.path : '${uri.path}/';
  if (path != kShareBase.path) return null;
  return elementFromFragment(uri.fragment);
}

/// The element a fragment of [elementFragment] names; [fragment] without its
/// `#`.
ElementRef? elementFromFragment(String fragment) {
  if (!fragment.startsWith('/')) return null;
  final queryAt = fragment.indexOf('?');
  final path = queryAt < 0 ? fragment.substring(1) : fragment.substring(1, queryAt);
  final query = queryAt < 0
      ? const <String, String>{}
      : _queryParameters(fragment.substring(queryAt + 1));
  if (path.isEmpty) return null;
  final parts = path.split('/');
  if (parts.length == 1) {
    final passage = passageFromLinkPath(_decode(parts.single) ?? '');
    return passage == null ? null : ElementRef.passage(passage);
  }
  if (parts.length != 2) return null;
  final kind = _decode(parts[0]), id = _decode(parts[1]);
  if (kind == null || kind.isEmpty || id == null || id.isEmpty) return null;
  Map<String, Object?> data = const {};
  final encoded = query['d'];
  if (encoded != null) {
    try {
      final decoded = jsonDecode(encoded);
      if (decoded is! Map) return null;
      data = {
        for (final e in decoded.entries)
          if (e.key is String) e.key as String: e.value,
      };
    } on FormatException {
      return null;
    }
  }
  return ElementRef.fromJson({
    'kind': kind,
    'id': id,
    'label': query['l'] ?? id,
    'detail': query['t'] ?? '',
    'data': data,
  });
}

// --- passages ---------------------------------------------------------------

/// A passage as it reads in a link: `Gen.1.3`, `Gen.1.1-3`, `Gen.1.31-2.3`,
/// `Ps.23` for a whole chapter, and `Gen.1.3@2-4` for words 2–4 of a verse
/// (`@` with the passage's word indices, from 0).
String passageLinkPath(StudyPassage passage) {
  final book = kEnglishBookAbbreviations[passage.bookIndex];
  if (passage.wholeChapter) return '$book.${passage.chapter}';
  final buffer = StringBuffer('$book.${passage.chapter}.${passage.verse}');
  if (passage.lastChapter != passage.chapter) {
    buffer.write('-${passage.lastChapter}.${passage.lastVerse}');
  } else if (passage.lastVerse != passage.verse) {
    buffer.write('-${passage.lastVerse}');
  }
  if (passage.isPhrase) {
    buffer.write('@${passage.startWord}-${passage.endWord}');
  }
  return buffer.toString();
}

final _passagePath = RegExp(
  r'^([1-3]?[A-Za-z]+)\.(\d+)(?:\.(\d+)(?:-(\d+)(?:\.(\d+))?)?)?(?:@(\d+)-(\d+))?$',
);

/// The passage [passageLinkPath] wrote, or null for anything else, a book
/// this version does not know, or a chapter or verse past its end.
StudyPassage? passageFromLinkPath(String path) {
  final m = _passagePath.firstMatch(path);
  if (m == null) return null;
  final bookIndex = _bookByAbbreviation[m[1]!.toLowerCase()];
  if (bookIndex == null) return null;
  final chapter = int.parse(m[2]!);
  if (chapter < 1 || chapter > kBooks[bookIndex].chapters) return null;
  if (m[3] == null) {
    if (m[6] != null) return null;
    return StudyPassage(
      bookIndex: bookIndex,
      chapter: chapter,
      verse: 1,
      wholeChapter: true,
    );
  }
  final verse = int.parse(m[3]!);
  // `-N` alone ends in the same chapter; `-C.V` in another.
  final (endChapter, endVerse) = m[5] != null
      ? (int.parse(m[4]!), int.parse(m[5]!))
      : m[4] != null
      ? (chapter, int.parse(m[4]!))
      : (chapter, verse);
  if (verse < 1 || endVerse < 1) return null;
  if (endChapter < chapter || endChapter > kBooks[bookIndex].chapters) {
    return null;
  }
  if (endChapter == chapter && endVerse < verse) return null;
  final passage = StudyPassage(
    bookIndex: bookIndex,
    chapter: chapter,
    verse: verse,
    endChapter: endChapter == chapter ? null : endChapter,
    endVerse: endChapter == chapter && endVerse == verse ? null : endVerse,
    startWord: m[6] == null ? null : int.parse(m[6]!),
    endWord: m[7] == null ? null : int.parse(m[7]!),
  );
  return passage.isValid ? passage : null;
}

final Map<String, int> _bookByAbbreviation = {
  for (final (i, abbreviation) in kEnglishBookAbbreviations.indexed)
    abbreviation.toLowerCase(): i,
};

String? _decode(String part) {
  try {
    return Uri.decodeComponent(part);
  } on ArgumentError {
    return null;
  }
}

Map<String, String> _queryParameters(String query) {
  try {
    return Uri.splitQueryString(query);
  } on ArgumentError {
    return const {};
  }
}
