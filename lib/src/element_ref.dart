import 'package:flutter/foundation.dart';

import 'bible_data.dart';
import 'study_workspace.dart';

/// The kinds of element the app shows. An [ElementRef] keeps its kind as a
/// string, so a kind a newer version adds survives being read and saved by
/// this one; this enum is what this version knows how to show and open.
enum ElementKind {
  /// Verses, a range, a chapter or a phrase.
  passage('Passages'),

  /// A root, or one form of it, in the Hebrew, Aramaic or Greek text.
  word('Words'),

  /// A person, place or other named record.
  name('People and places'),
  prophecy('Prophecies'),

  /// An archaeological find.
  find('Archaeology'),

  /// One doctrine item of a lexicon entry.
  doctrine('Doctrine'),

  /// One cognate of a lexicon entry.
  cognate('Cognates'),

  /// A quotation, echo or thematic reference between two verses.
  link('Quotations and references'),

  /// One of the reference pages: a tutor concept card, the Semitic sounds,
  /// the early alphabet.
  reference('Reference'),

  /// An event of a timeline.
  event('Events'),
  journey('Journeys'),

  /// A sequence of events (the order of a book's events, a life's).
  sequence('Event sequences'),

  /// A section of a book outline.
  outline('Outlines'),
  apologetics('Apologetics'),

  /// An Old Testament idiom: a literal expression the translation explains.
  idiom('Idioms'),

  /// A 3D walkthrough, a station on its way, or a view of the reader's own
  /// (lib/src/walkthrough/walk_refs.dart).
  walkthrough('Walkthroughs'),

  /// One thing of a walkthrough's model seen on its own, or a view of it.
  walkItem('Walkthrough items'),

  /// A pericope of the gospel parallels.
  parallel('Gospel parallels'),

  /// A commentary note of the reader's own.
  commentary('Commentary'),

  /// One of the reader's studies.
  study('Studies');

  const ElementKind(this.heading);

  /// What a list of this kind is headed.
  final String heading;

  static ElementKind? of(String name) => values.asNameMap()[name];
}

/// A reference to one element of the app: a passage, a word, a person or
/// place, a prophecy, a find, a doctrine, a quotation, a reference page and
/// so on. Studies and commentary both hold these, so whatever can be shown
/// can be bookmarked in a study and written on in commentary.
///
/// [id] is the element's identity within its [kind]: two references to the
/// same element have the same [key] however they were made. [label] and
/// [detail] are kept with it so it can be shown without asking the core.
/// [data] holds what a kind needs to open the element or match it against
/// what the reader shows (a passage's verses, a word's root and language).
@immutable
class ElementRef {
  const ElementRef({
    required this.kind,
    required this.id,
    required this.label,
    this.detail = '',
    this.data = const {},
  });

  /// An [ElementKind]'s name, or a kind this version does not know.
  final String kind;
  final String id;
  final String label;
  final String detail;
  final Map<String, Object?> data;

  ElementKind? get knownKind => ElementKind.of(kind);

  String get key => '$kind:$id';

  // --- making them ------------------------------------------------------------

  factory ElementRef.passage(StudyPassage passage) => ElementRef(
    kind: ElementKind.passage.name,
    id: passage.locationKey,
    label: passageLabel(passage, useEnglishBookNames: true),
    data: passageJson(passage),
  );

  factory ElementRef.word({
    required String root,
    required String surface,
    StudyWordKind wordKind = StudyWordKind.root,
    StudyWordLanguage? language,
    String detail = '',
  }) {
    final lang = language ?? StudyWordLanguage.of(surface);
    final form = wordKind == StudyWordKind.form || root.isEmpty;
    return ElementRef(
      kind: ElementKind.word.name,
      id: form
          ? '${lang.name}:form:${studyFormKey(surface)}'
          : '${lang.name}:root:$root',
      label: form ? surface : root,
      detail: detail,
      data: {
        'root': root,
        'surface': surface,
        if (form) 'form': true,
        'language': lang.name,
      },
    );
  }

  factory ElementRef.studyWord(StudyWord word) => ElementRef.word(
    root: word.root,
    surface: word.surface,
    wordKind: word.kind,
    language: word.language,
  );

  /// A person, place or other named record, by its Haqor key
  /// (`no7a@Gen.5.29`), which no new database changes. A ref kept before
  /// records had keys holds the record's number instead, which is read as
  /// it was.
  factory ElementRef.name({
    required String record,
    required String name,
    String nameKind = 'person',
    String description = '',
  }) => ElementRef(
    kind: ElementKind.name.name,
    id: record,
    label: name,
    detail: description,
    data: {'record': record, 'nameKind': nameKind},
  );

  factory ElementRef.studyName(StudyName name) => ElementRef.name(
    record: name.record,
    name: name.name,
    nameKind: name.kind,
    description: name.description,
  );

  /// A prophecy, known by its title: its row id is renumbered by each build.
  /// One with no title of its own (a passage the New Testament quotes as
  /// fulfilled) is known by its passage.
  factory ElementRef.prophecy({
    required String title,
    required StudyPassage passage,
  }) => ElementRef(
    kind: ElementKind.prophecy.name,
    id: title.trim().isEmpty ? 'at-${passage.locationKey}' : _slug(title),
    label: title.trim().isEmpty
        ? 'Prophecy at ${passageLabel(passage, useEnglishBookNames: true)}'
        : title,
    detail: passageLabel(passage, useEnglishBookNames: true),
    data: {'passage': passageJson(passage)},
  );

  factory ElementRef.find({
    required String findKey,
    required String name,
    String detail = '',
  }) => ElementRef(
    kind: ElementKind.find.name,
    id: findKey,
    label: name,
    detail: detail,
  );

  /// A doctrine item of the lexicon entry [entry] (the root [root]), known
  /// by its topic.
  factory ElementRef.doctrine({
    required String entry,
    required String root,
    required String topic,
  }) => ElementRef(
    kind: ElementKind.doctrine.name,
    id: '$entry#${_slug(topic)}',
    label: topic,
    detail: root,
    data: {'entry': entry, 'root': root},
  );

  factory ElementRef.cognate({
    required String entry,
    required String root,
    required String language,
    required String word,
    String gloss = '',
  }) => ElementRef(
    kind: ElementKind.cognate.name,
    id: '$entry#${_slug(language)}:$word',
    label: '$language $word',
    detail: gloss.isEmpty ? root : '$root · $gloss',
    data: {'entry': entry, 'root': root},
  );

  /// A link between two verses, in canonical order whichever end it was
  /// made from.
  factory ElementRef.link(
    StudyLinkVerse a,
    StudyLinkVerse b, {
    String detail = '',
  }) {
    // StudyLink keeps the order given; put it in Bible order here.
    final (earlier, later) = _compareVerse(a, b) <= 0 ? (a, b) : (b, a);
    String verseKey(StudyLinkVerse v) =>
        '${v.bookIndex}:${v.chapter}:${v.verse}';
    return ElementRef(
      kind: ElementKind.link.name,
      id: '${verseKey(earlier)}-${verseKey(later)}',
      label:
          '${_verseLabel(earlier)} ↔ '
          '${earlier.bookIndex == later.bookIndex ? '${later.chapter}:${later.verse}' : _verseLabel(later)}',
      detail: detail,
      data: {
        'earlier': [earlier.bookIndex, earlier.chapter, earlier.verse],
        'later': [later.bookIndex, later.chapter, later.verse],
      },
    );
  }

  factory ElementRef.studyLink(StudyLink link) =>
      ElementRef.link(link.earlier, link.later);

  /// A reference page, or one card of one (`concept`, `sounds`, `alphabet`,
  /// with the card's id).
  factory ElementRef.reference({
    required String page,
    String card = '',
    required String label,
    String detail = '',
  }) => ElementRef(
    kind: ElementKind.reference.name,
    id: card.isEmpty ? page : '$page:$card',
    label: label,
    detail: detail,
    data: {'page': page, if (card.isNotEmpty) 'card': card},
  );

  /// One of the Bible's events, known by its title (the same on the Bible
  /// timeline and among the gospel parallels; its row id is renumbered by
  /// each build), with the passage it is first told in.
  factory ElementRef.event({
    required String title,
    String detail = '',
    StudyPassage? passage,
  }) => ElementRef(
    kind: ElementKind.event.name,
    id: _slug(title),
    label: title,
    detail: detail,
    data: {'passage': ?(passage == null ? null : passageJson(passage))},
  );

  /// An entry of [timeline]: an event of the Bible timeline (or one of its
  /// sub-timelines) is the Bible's event of that title; any other is the
  /// entry of its own timeline, or of the standard timeline it comes from.
  factory ElementRef.timelineEntry(
    StudyTimeline timeline,
    StudyTimelineEntry entry,
  ) {
    final passage = entry.verses.firstOrNull;
    if (entry.timelineId.startsWith('bible')) {
      return ElementRef.event(
        title: entry.title,
        detail: 'Bible timeline',
        passage: passage,
      );
    }
    final owner = timeline.isStandard && entry.timelineId == timeline.id
        ? timeline.standardId!
        : entry.timelineId;
    return ElementRef(
      kind: ElementKind.event.name,
      id: '$owner:${entry.id}',
      label: entry.title,
      detail: timeline.title,
      data: {'passage': ?(passage == null ? null : passageJson(passage))},
    );
  }

  /// A journey, known by its name.
  factory ElementRef.journey({required String name, String detail = ''}) =>
      ElementRef(
        kind: ElementKind.journey.name,
        id: _slug(name),
        label: name,
        detail: detail,
      );

  /// An event sequence, known by its key.
  factory ElementRef.sequence({
    required String key,
    required String title,
    String detail = '',
  }) => ElementRef(
    kind: ElementKind.sequence.name,
    id: key,
    label: title,
    detail: detail,
  );

  /// A section of the book outline [outline], known by where it starts.
  factory ElementRef.outline({
    required String outline,
    required StudyPassage start,
    required String title,
    String detail = '',
  }) => ElementRef(
    kind: ElementKind.outline.name,
    id: '$outline@${start.locationKey}',
    label: title,
    detail: detail,
    data: {'outline': outline, 'passage': passageJson(start)},
  );

  /// An apologetics article, known by its key.
  factory ElementRef.apologetics({
    required String key,
    required String title,
    String detail = '',
  }) => ElementRef(
    kind: ElementKind.apologetics.name,
    id: key,
    label: title,
    detail: detail,
  );

  /// An Old Testament idiom, known by its expression (as the core files it:
  /// case, apostrophes and punctuation aside), since its row id is renumbered
  /// by each build.
  factory ElementRef.idiom({required String expression, String detail = ''}) =>
      ElementRef(
        kind: ElementKind.idiom.name,
        id: _slug(expression),
        label: expression,
        detail: detail,
      );

  /// One of the reader's studies, by its id.
  factory ElementRef.study(String id, {required String name}) => ElementRef(
    kind: ElementKind.study.name,
    id: id,
    label: name,
    detail: 'Study',
  );

  factory ElementRef.commentary(String id, {required String label}) =>
      ElementRef(kind: ElementKind.commentary.name, id: id, label: label);

  /// The element of [kind] and [id] (its [key]), rebuilt from them alone, as
  /// a link to it carries them: what a kind needs to open is read back out
  /// of its id where the id holds it (a passage's or a link's verses, a word's
  /// root or form, a name's record). [label] and [detail] are shown until
  /// the element's page says more; a doctrine or cognate opens by the root
  /// its [detail] begins with. Null when the id cannot be read.
  static ElementRef? fromKey(
    String kind,
    String id, {
    String label = '',
    String detail = '',
  }) {
    if (kind.isEmpty || id.isEmpty) return null;
    ElementRef plain([Map<String, Object?> data = const {}]) => ElementRef(
      kind: kind,
      id: id,
      label: label.isEmpty ? id : label,
      detail: detail,
      data: data,
    );
    switch (ElementKind.of(kind)) {
      case ElementKind.passage:
        final passage = passageFromLocationKey(id);
        return passage == null ? null : ElementRef.passage(passage);
      case ElementKind.link:
        final [a, b] = [...id.split('-'), ''].take(2).toList();
        final earlier = _verse(_ints(a)), later = _verse(_ints(b));
        return earlier == null || later == null
            ? null
            : ElementRef.link(earlier, later, detail: detail);
      case ElementKind.word:
        final parts = id.split(':');
        if (parts.length < 3) return null;
        final language = StudyWordLanguage.values.asNameMap()[parts[0]];
        final text = parts.sublist(2).join(':');
        if (language == null || text.isEmpty) return null;
        return parts[1] == 'form'
            ? ElementRef.word(
                root: '',
                surface: text,
                wordKind: StudyWordKind.form,
                language: language,
                detail: detail,
              )
            : ElementRef.word(
                root: text,
                surface: text,
                language: language,
                detail: detail,
              );
      case ElementKind.name:
        if (!isNameRecord(id)) return null;
        return ElementRef.name(
          record: id,
          name: label.isEmpty ? id : label,
          // A link does not say whether it is a person or a place.
          nameKind: '',
          description: detail,
        );
      case ElementKind.prophecy:
        final passage = id.startsWith('at-')
            ? passageFromLocationKey(id.substring(3))
            : null;
        return plain({
          'passage': ?(passage == null ? null : passageJson(passage)),
        });
      case ElementKind.doctrine || ElementKind.cognate:
        final hash = id.indexOf('#');
        if (hash <= 0) return null;
        return plain({
          'entry': id.substring(0, hash),
          if (detail.isNotEmpty) 'root': detail.split(' · ').first,
        });
      case ElementKind.reference:
        final colon = id.indexOf(':');
        return plain({
          'page': colon < 0 ? id : id.substring(0, colon),
          if (colon >= 0) 'card': id.substring(colon + 1),
        });
      default:
        return plain();
    }
  }

  // --- what it is -------------------------------------------------------------

  /// A passage's verses, or the passage another kind is on (a prophecy's,
  /// an outline section's start).
  StudyPassage? get passage => kind == ElementKind.passage.name
      ? StudyPassage.fromJson(data)
      : data['passage'] != null
      ? StudyPassage.fromJson(data['passage'])
      : null;

  /// A link's two verses, for [ElementKind.link].
  (StudyLinkVerse, StudyLinkVerse)? get linkVerses {
    if (kind != ElementKind.link.name) return null;
    final a = _verse(data['earlier']), b = _verse(data['later']);
    return a == null || b == null ? null : (a, b);
  }

  /// A word's bookmark, for [ElementKind.word].
  StudyWord? get word {
    if (kind != ElementKind.word.name) return null;
    final surface = data['surface'];
    if (surface is! String || surface.isEmpty) return null;
    final root = data['root'];
    return StudyWord(
      root: root is String ? root : '',
      surface: surface,
      kind: data['form'] == true ? StudyWordKind.form : StudyWordKind.root,
      language:
          StudyWordLanguage.values.asNameMap()[data['language']] ??
          StudyWordLanguage.of(surface),
    );
  }

  /// A word linked by [text] (a link's words, as a note shows them). A link
  /// to a root names it by its id alone ([fromKey]), its surface then the
  /// bare root, which is no word of the text; the link's words, where they
  /// are one word of its language, stand for it instead, so it is looked up
  /// as it is written there.
  ElementRef withLinkedSurface(String text) {
    final word = this.word;
    final surface = text.trim();
    if (word == null ||
        surface.isEmpty ||
        surface == word.surface ||
        surface.contains(RegExp(r'\s')) ||
        !surface.contains(RegExp(r'[א-תܐ-ܯͰ-Ͽἀ-῿]')) ||
        StudyWordLanguage.of(surface) != word.language) {
      return this;
    }
    // A form's id keeps its pointing; only a bare root gives way.
    if (word.kind == StudyWordKind.form || word.surface != word.root) {
      return this;
    }
    return ElementRef(
      kind: kind,
      id: id,
      label: label,
      detail: detail,
      data: {...data, 'surface': surface},
    );
  }

  /// Whether [record] can name a person or place: a Haqor key
  /// (`no7a@Gen.5.29`), or the number a ref kept before keys holds.
  static bool isNameRecord(String record) =>
      RegExp(r'^\d+$').hasMatch(record) ||
      RegExp(
        r'^[a-z0-9-]+@[1-3A-Z][A-Za-z]{2}\.\d+\.\d+[a-z]?$',
      ).hasMatch(record);

  /// A person or place's record, for [ElementKind.name]: its key, or the
  /// number a ref kept before keys holds.
  String? get nameRecord => kind == ElementKind.name.name ? id : null;

  /// The root of a doctrine or cognate's lexicon entry.
  String? get lexiconRoot => data['root'] is String
      ? data['root'] as String
      : detail.isEmpty
      ? null
      : detail.split(' · ').first;

  /// The lexicon entry a doctrine or cognate belongs to.
  String? get lexiconEntry =>
      data['entry'] is String ? data['entry'] as String : null;

  /// Whether a word shown in the text — [root], the form [surface], in
  /// [language] — is this word: the same root for a root, the same form for
  /// a form.
  bool isWord({
    required String root,
    required String surface,
    required StudyWordLanguage language,
  }) {
    final w = word;
    if (w == null || w.language != language) return false;
    return w.kind == StudyWordKind.form || w.root.isEmpty
        ? studyFormKey(w.surface) == studyFormKey(surface)
        : w.root == root;
  }

  /// Whether the element touches the verse: a passage containing it, or a
  /// link or prophecy beginning there.
  bool onVerse(int book, int chapter, int verse) {
    final p = passage;
    if (p != null) return p.containsVerse(book, chapter, verse);
    final link = linkVerses;
    if (link == null) return false;
    return [link.$1, link.$2].any(
      (v) => v.bookIndex == book && v.chapter == chapter && v.verse == verse,
    );
  }

  /// The label with its book names as the reader asks, for kinds whose
  /// label names verses.
  String labelFor({required bool useEnglishBookNames}) {
    if (useEnglishBookNames) return label;
    final p = kind == ElementKind.passage.name ? passage : null;
    if (p != null) {
      return passageLabel(p, useEnglishBookNames: useEnglishBookNames);
    }
    final link = linkVerses;
    if (link != null) {
      final (a, b) = link;
      String verse(StudyLinkVerse v) =>
          '${bookDisplayName(v.bookIndex, useEnglish: false)} '
          '${v.chapter}:${v.verse}';
      return '${verse(a)} ↔ '
          '${a.bookIndex == b.bookIndex ? '${b.chapter}:${b.verse}' : verse(b)}';
    }
    return label;
  }

  // --- storing them -----------------------------------------------------------

  Map<String, Object?> toJson() => {
    'kind': kind,
    'id': id,
    'label': label,
    if (detail.isNotEmpty) 'detail': detail,
    if (data.isNotEmpty) 'data': data,
  };

  static ElementRef? fromJson(Object? value) {
    if (value is! Map) return null;
    final kind = value['kind'], id = value['id'], label = value['label'];
    if (kind is! String || kind.isEmpty || id is! String || id.isEmpty) {
      return null;
    }
    final data = value['data'];
    return ElementRef(
      kind: kind,
      id: id,
      label: label is String && label.isNotEmpty ? label : id,
      detail: value['detail'] is String ? value['detail'] as String : '',
      data: data is Map
          ? {
              for (final e in data.entries)
                if (e.key is String) e.key as String: e.value,
            }
          : const {},
    );
  }

  /// The same element with what it shows brought up to date.
  ElementRef relabelled({String? label, String? detail}) => ElementRef(
    kind: kind,
    id: id,
    label: label ?? this.label,
    detail: detail ?? this.detail,
    data: data,
  );

  @override
  bool operator ==(Object other) => other is ElementRef && other.key == key;

  @override
  int get hashCode => key.hashCode;

  @override
  String toString() => 'ElementRef($key, $label)';
}

/// Only the reference of [passage], without a study's own fields.
Map<String, Object?> passageJson(StudyPassage passage) => {
  'book': passage.bookIndex,
  'chapter': passage.chapter,
  'verse': passage.verse,
  if (passage.wholeChapter) 'wholeChapter': true,
  // A range ending where it starts is the one verse, however the editor
  // put it.
  if (passage.lastChapter != passage.chapter) 'endChapter': passage.lastChapter,
  if (passage.lastChapter != passage.chapter ||
      passage.lastVerse != passage.verse)
    'endVerse': passage.lastVerse,
  if (passage.startWord != null) 'startWord': passage.startWord,
  if (passage.endWord != null) 'endWord': passage.endWord,
};

/// The passage a [StudyPassage.locationKey] names: `0:1` (a chapter),
/// `0:1:3`, `0:1:3-2:4`, any of the verse forms with `@1-2` for a phrase.
StudyPassage? passageFromLocationKey(String key) {
  final at = key.indexOf('@');
  final range = at < 0 ? key : key.substring(0, at);
  final words = at < 0 ? null : _ints(key.substring(at + 1), '-');
  if (words != null && words.length != 2) return null;
  final [start, end] = [...range.split('-'), ''].take(2).toList();
  final s = _ints(start);
  if (s == null) return null;
  if (s.length == 2) {
    if (end.isNotEmpty || words != null) return null;
    final p = StudyPassage(
      bookIndex: s[0],
      chapter: s[1],
      verse: 1,
      wholeChapter: true,
    );
    return p.isValid ? p : null;
  }
  if (s.length != 3) return null;
  final e = end.isEmpty ? null : _ints(end);
  if (end.isNotEmpty && (e == null || e.length != 2)) return null;
  final p = StudyPassage(
    bookIndex: s[0],
    chapter: s[1],
    verse: s[2],
    endChapter: e?[0],
    endVerse: e?[1],
    startWord: words?[0],
    endWord: words?[1],
  );
  return p.isValid ? p : null;
}

List<int>? _ints(String text, [String separator = ':']) {
  final parts = text.split(separator).map(int.tryParse).toList();
  return parts.isEmpty || parts.any((p) => p == null)
      ? null
      : parts.cast<int>();
}

/// "Genesis 1:3", "Genesis 1:3 · words 2–3".
String passageLabel(
  StudyPassage passage, {
  required bool useEnglishBookNames,
}) =>
    '${bookDisplayName(passage.bookIndex, useEnglish: useEnglishBookNames)} '
    '${passage.reference}';

String _verseLabel(StudyLinkVerse v) =>
    '${bookDisplayName(v.bookIndex, useEnglish: true)} ${v.chapter}:${v.verse}';

int _compareVerse(StudyLinkVerse a, StudyLinkVerse b) {
  for (final (p, q) in [
    (a.bookIndex, b.bookIndex),
    (a.chapter, b.chapter),
    (a.verse, b.verse),
  ]) {
    if (p != q) return p.compareTo(q);
  }
  return 0;
}

StudyLinkVerse? _verse(Object? value) {
  if (value is! List || value.length != 3 || value.any((v) => v is! int)) {
    return null;
  }
  final [bookIndex, chapter, verse] = value.cast<int>();
  if (bookIndex < 0 || bookIndex >= kBooks.length) return null;
  return (bookIndex: bookIndex, chapter: chapter, verse: verse);
}

/// A title as an element id, as events, journeys and prophecies are known.
String elementSlug(String title) => _slug(title);

/// A title as an id: lower case, its words joined by hyphens.
String _slug(String title) => title
    .toLowerCase()
    .replaceAll(RegExp(r"[’']"), '')
    .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '-')
    .replaceAll(RegExp(r'^-+|-+$'), '');
