import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:rinf/rinf.dart';

import '../bible_data.dart';
import '../bindings/bindings.dart';
import '../commentary.dart';
import '../cross_history.dart';
import '../element_hub.dart';
import '../lexicon/early_alphabet_page.dart' show petrovichLetters;
import '../lexicon/haqor_lexicon_view.dart' show cognateLanguages;
import '../remphan_star_history.dart';
import '../request_failure.dart' show requestTimeout;
import '../study_workspace.dart';
import '../tutor/pronunciation_data.dart' show soundSignFor;
import 'bible_timeline_page.dart' show bibleTimeline, bibleTimelineEntries;
import 'idioms_page.dart' show idiomElement;
import 'markdown_note.dart' show markdownPlainText;
import 'prophecy_card.dart' show prophecyElement;
import 'name_details.dart'
    show mentionsLabel, nameEntityRequest, nameKindIcon, nameRelationLabel;
import 'timeline_chart.dart' show timelineEntryTime;
import 'walk_item_page.dart' show walkSummary;

/// What a preview says of an element that is not a passage: what kind of
/// thing it is ([kind]), what it is in a line ([lead]), a paragraph or two
/// on it ([body]), a few facts ([facts], label and value) and the passages
/// it is on ([passages], as references).
@immutable
class ElementSummary {
  const ElementSummary({
    this.kind = '',
    this.lead = '',
    this.body = '',
    this.facts = const [],
    this.passages = const [],
    this.hebrew = '',
    this.icon,
    this.picture,
  });

  final String kind;
  final String lead;
  final String body;
  final List<(String, String)> facts;
  final List<String> passages;

  /// A Hebrew (or other right-to-left) word set large above the lead: a
  /// root, a letter.
  final String hebrew;

  /// The icon the element is shown with, where the record knows better
  /// than the link (a person or a place).
  final IconData? icon;

  /// A picture of it shown above the rest: a still of a walkthrough.
  final Widget? picture;

  bool get isEmpty =>
      kind.isEmpty &&
      lead.isEmpty &&
      body.isEmpty &&
      facts.isEmpty &&
      passages.isEmpty &&
      hebrew.isEmpty &&
      picture == null;
}

/// How a preview fetches an element's summary: by default from the core
/// ([fetchElementSummary]); a test passes its own.
typedef ElementSummaryFetch = Future<ElementSummary?> Function(ElementRef);

/// The fetch previews use when given none; a test replaces it, as the core
/// is not there to answer.
ElementSummaryFetch defaultElementSummaryFetch = fetchElementSummary;

/// The longest a summary's [ElementSummary.body] runs before "…".
const _bodyLength = 700;

/// Shows [summary]: its kind, lead, body, facts and passages.
class ElementSummaryView extends StatelessWidget {
  const ElementSummaryView({super.key, required this.summary});

  final ElementSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final rtl = RegExp(r'[֐-׿܀-ݏ]');
    TextDirection dir(String s) =>
        rtl.hasMatch(s) && !RegExp('[A-Za-z]').hasMatch(s)
        ? TextDirection.rtl
        : TextDirection.ltr;
    final body = summary.body.length > _bodyLength
        ? '${summary.body.substring(0, _bodyLength).trimRight()}…'
        : summary.body;
    return Column(
      key: const ValueKey('element-summary'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (summary.picture != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(height: 180, child: summary.picture),
            ),
          ),
        if (summary.kind.isNotEmpty) Text(summary.kind, style: muted),
        if (summary.hebrew.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              summary.hebrew,
              textDirection: dir(summary.hebrew),
              style: const TextStyle(
                fontFamily: 'Cardo',
                fontFamilyFallback: ['Noto Serif Hebrew'],
                fontSize: 28,
              ),
            ),
          ),
        if (summary.lead.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(summary.lead, style: theme.textTheme.titleMedium),
          ),
        if (body.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              body,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
            ),
          ),
        if (summary.facts.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (label, value) in summary.facts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '$label  ',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          TextSpan(text: value),
                        ],
                      ),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
              ],
            ),
          ),
        if (summary.passages.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final p in summary.passages)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: const Icon(Icons.menu_book_outlined, size: 16),
                    label: Text(p),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

// --- fetching ----------------------------------------------------------------

/// Request ids of the summaries' own, far from the pages' (which count from
/// 1), so a page open beneath never takes a summary's reply for its own.
int _nextRequestId = 1 << 30;

Future<T> _ask<T>(
  Stream<RustSignalPack<T>> replies,
  bool Function(T reply) mine,
  void Function() send,
) {
  final reply = replies
      .map((pack) => pack.message)
      .firstWhere(mine)
      .timeout(requestTimeout);
  send();
  return reply;
}

/// The whole lists a summary picks one element out of, fetched once.
Future<Artifacts>? _artifacts;
Future<Prophecies>? _prophecies;
Future<BibleEvents>? _events;
Future<Journeys>? _journeys;
Future<Outlines>? _outlines;
Future<Apologetics>? _apologetics;
Future<Idioms>? _idioms;

/// [list], or fetched by [fetch] and kept, unless it fails.
Future<T> _kept<T>(
  Future<T>? list,
  Future<T> Function() fetch,
  void Function(Future<T>?) keep,
) {
  if (list != null) return list;
  final fetched = fetch();
  keep(fetched);
  fetched.catchError((Object _) {
    keep(null);
    return fetched;
  });
  return fetched;
}

Future<Artifacts> _allArtifacts() => _kept(_artifacts, () {
  final id = _nextRequestId++;
  return _ask(
    Artifacts.rustSignalStream,
    (r) => r.requestId == id,
    () => GetArtifacts(requestId: id).sendSignalToRust(),
  );
}, (f) => _artifacts = f);

Future<Prophecies> _allProphecies() => _kept(_prophecies, () {
  final id = _nextRequestId++;
  return _ask(
    Prophecies.rustSignalStream,
    (r) => r.requestId == id,
    () => GetProphecies(
      requestId: id,
      book: 0,
      firstChapter: 0,
      lastChapter: 0,
      theme: '',
      messianic: 0,
      limit: 10000,
      offset: 0,
    ).sendSignalToRust(),
  );
}, (f) => _prophecies = f);

Future<BibleEvents> _allEvents() => _kept(_events, () {
  final id = _nextRequestId++;
  return _ask(
    BibleEvents.rustSignalStream,
    (r) => r.requestId == id,
    () => GetBibleEvents(requestId: id).sendSignalToRust(),
  );
}, (f) => _events = f);

Future<Journeys> _allJourneys() => _kept(_journeys, () {
  final id = _nextRequestId++;
  return _ask(
    Journeys.rustSignalStream,
    (r) => r.requestId == id,
    () => GetJourneys(requestId: id).sendSignalToRust(),
  );
}, (f) => _journeys = f);

Future<Outlines> _allOutlines() => _kept(_outlines, () {
  final id = _nextRequestId++;
  return _ask(
    Outlines.rustSignalStream,
    (r) => r.requestId == id,
    () => GetOutlines(requestId: id).sendSignalToRust(),
  );
}, (f) => _outlines = f);

Future<Apologetics> _allApologetics() => _kept(_apologetics, () {
  final id = _nextRequestId++;
  return _ask(
    Apologetics.rustSignalStream,
    (r) => r.requestId == id,
    () => GetApologetics(requestId: id).sendSignalToRust(),
  );
}, (f) => _apologetics = f);

Future<Idioms> _allIdioms() => _kept(_idioms, () {
  final id = _nextRequestId++;
  return _ask(
    Idioms.rustSignalStream,
    (r) => r.requestId == id,
    () => GetIdioms(
      requestId: id,
      query: '',
      book: 0,
      byFrequency: false,
      limit: 100000,
      offset: 0,
    ).sendSignalToRust(),
  );
}, (f) => _idioms = f);

/// What the core knows of [element], as a preview shows it; null where
/// there is nothing more than its label and detail.
Future<ElementSummary?> fetchElementSummary(ElementRef element) async {
  switch (element.knownKind) {
    case ElementKind.name:
      final record = element.nameRecord;
      return record == null ? null : _name(record);
    case ElementKind.find:
      final all = await _allArtifacts();
      final find = all.entries.where((a) => a.key == element.id).firstOrNull;
      return find == null ? null : findSummary(find);
    case ElementKind.prophecy:
      final all = await _allProphecies();
      final p = all.entries
          .where((p) => prophecyElement(p).id == element.id)
          .firstOrNull;
      return p == null ? null : prophecySummary(p);
    case ElementKind.event:
      if (element.id.contains(':')) return null; // A study's own timeline.
      final all = await _allEvents();
      final e = all.events
          .where((e) => elementSlug(e.title) == element.id)
          .firstOrNull;
      return e == null ? null : eventSummary(e);
    case ElementKind.sequence:
      final all = await _allEvents();
      final s = all.sequences.where((s) => s.key == element.id).firstOrNull;
      return s == null ? null : sequenceSummary(s, all.events);
    case ElementKind.journey:
      final all = await _allJourneys();
      final j = all.journeys
          .where((j) => elementSlug(j.name) == element.id)
          .firstOrNull;
      return j == null ? null : journeySummary(j);
    case ElementKind.outline:
      return _outline(element);
    case ElementKind.apologetics:
      final all = await _allApologetics();
      final a = all.entries.where((a) => a.key == element.id).firstOrNull;
      if (a == null) return null;
      final subject = all.subjects
          .where((s) => s.key == a.subject)
          .map((s) => s.title)
          .firstOrNull;
      return apologeticsSummary(a, subject: subject);
    case ElementKind.walkthrough || ElementKind.walkItem:
      return walkSummary(element);
    case ElementKind.idiom:
      final all = await _allIdioms();
      final idiom = all.entries
          .where((i) => idiomElement(i).id == element.id)
          .firstOrNull;
      return idiom == null ? null : idiomSummary(idiom);
    case ElementKind.word:
      final word = element.word;
      return word == null ? null : _word(word);
    case ElementKind.doctrine || ElementKind.cognate:
      return _lexiconPart(element);
    case ElementKind.reference:
      return _reference(element);
    case ElementKind.commentary:
      final note = elementHub.value?.commentary.byId(element.id);
      return note == null ? null : commentarySummary(note);
    case ElementKind.study:
      return const ElementSummary(
        kind: 'Study',
        body:
            'One of your studies, with its passages, words, notes and '
            'the elements gathered in it. Open it to work in it.',
      );
    case ElementKind.passage || ElementKind.link || ElementKind.parallel:
    case null:
      return null;
  }
}

String _spanLabel(
  int book,
  int chapter,
  int verse,
  int lastChapter,
  int lastVerse,
) {
  final name = bookDisplayName(book - 1, useEnglish: true);
  if (verse == 0) {
    return lastChapter > chapter
        ? '$name $chapter–$lastChapter'
        : '$name $chapter';
  }
  final end = lastChapter > chapter
      ? '–$lastChapter:$lastVerse'
      : lastVerse > verse
      ? '–$lastVerse'
      : '';
  return '$name $chapter:$verse$end';
}

String _passageSpan(PassageSpan p) =>
    _spanLabel(p.book, p.chapter, p.verse, p.lastChapter, p.lastVerse);

String _target(ThematicTarget t) =>
    _spanLabel(t.book, t.chapter, t.verse, t.lastChapter, t.lastVerse);

/// [names] in a line, the first [most] of them and a count of the rest.
String _list(Iterable<String> names, {int most = 6}) {
  final all = names.toList();
  if (all.length <= most) return all.join(', ');
  return '${all.take(most).join(', ')} and ${all.length - most} more';
}

String _plural(int n, String one, [String? many]) =>
    '$n ${n == 1 ? one : (many ?? '${one}s')}';

Map<String, dynamic> _json(String text) {
  try {
    final data = jsonDecode(text);
    return data is Map<String, dynamic> ? data : const {};
  } on FormatException {
    return const {};
  }
}

String _str(Map<String, dynamic> data, String key) =>
    data[key] is String ? (data[key] as String).trim() : '';

// --- people and places -------------------------------------------------------

Future<ElementSummary?> _name(String record) async {
  final id = _nextRequestId++;
  final info = await _ask(
    NameEntityInfo.rustSignalStream,
    (r) => r.requestId == id,
    () => nameEntityRequest(id, record).sendSignalToRust(),
  );
  return info.found ? nameSummary(info) : null;
}

/// A person or place as a preview shows it: what they are, what the text
/// says of them, their family or links, where a place was, the finds that
/// attest them and how often they are named.
ElementSummary nameSummary(NameEntityInfo info) {
  final s = info.summary;
  final groups = <String, List<String>>{};
  for (final link in info.links) {
    (groups[link.relation] ??= []).add(link.other.name);
  }
  // What the name the record goes by means.
  final meaning = info.haqorNames.isEmpty
      ? ''
      : _str(_json(info.haqorNames.first.json), 'gloss');
  final text = info.text
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .take(3)
      .join('\n');
  final newTestament = info.verses.where((v) => v.book >= 40).length;
  return ElementSummary(
    icon: nameKindIcon(s.kind),
    kind: [
      if (info.category.isNotEmpty) info.category else _capital(s.kind),
      if (s.origin.isNotEmpty) s.origin,
    ].join(' · '),
    lead: s.description,
    body: text,
    facts: [
      if (meaning.isNotEmpty) ('Name means', meaning),
      if (info.locations.isNotEmpty && info.locations.first.label.isNotEmpty)
        ('Where', info.locations.first.label),
      for (final MapEntry(:key, :value) in groups.entries)
        (nameRelationLabel(key), _list(value)),
      if (info.artifacts.isNotEmpty)
        ('Attested by', _list(info.artifacts.map((a) => a.name), most: 3)),
      if (info.events.isNotEmpty)
        ('Events', _list(info.events.map((e) => e.title), most: 3)),
      (
        'Named',
        [
          if (s.occurrences > 0 || newTestament == 0)
            mentionsLabel(s.occurrences).replaceFirst('Named ', ''),
          if (newTestament > 0) _plural(newTestament, 'New Testament verse'),
        ].join(', '),
      ),
    ],
  );
}

String _capital(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

// --- finds, prophecies, events ----------------------------------------------

ElementSummary findSummary(ArtifactEntry a) => ElementSummary(
  kind: [
    if (a.kind.isNotEmpty) _capital(a.kind),
    if (a.date.isNotEmpty) a.date,
    if (a.script.isNotEmpty) a.script,
  ].join(' · '),
  lead: a.otherNames.isEmpty ? '' : 'Also ${a.otherNames.join(', ')}',
  body: a.summary,
  facts: [
    if (a.foundSite.isNotEmpty || a.foundPlace.name.isNotEmpty)
      (
        'Found',
        [
          a.foundSite.isNotEmpty ? a.foundSite : a.foundPlace.name,
          if (a.foundYear != 0) '${a.foundYear}',
        ].join(', '),
      ),
    if (a.museum.isNotEmpty) ('Kept at', a.museum),
    if (a.attestations.isNotEmpty)
      ('Names', _list(a.attestations.map((t) => t.person.name))),
  ],
  passages: [for (final p in a.passages.take(6)) _passageSpan(p.passage)],
);

ElementSummary prophecySummary(ProphecyEntry p) => ElementSummary(
  kind: [
    'Prophecy',
    if (p.theme.isNotEmpty) p.theme,
    if (p.messianic) 'Messianic',
  ].join(' · '),
  lead: _passageSpan(p.passage),
  body: p.note,
  facts: [
    if (p.stages.isNotEmpty) ('Stages', p.stages.join(', ')),
    if (p.fulfilments.isNotEmpty)
      (
        'Fulfilled in',
        _list(p.fulfilments.map((f) => _passageSpan(f.passage)).toSet()),
      ),
    if (p.patterns.isNotEmpty)
      ('Part of', _plural(p.patterns.length, 'pattern')),
  ],
);

ElementSummary eventSummary(BibleEventEntry e) {
  final entry = bibleTimelineEntries([e]).firstOrNull;
  return ElementSummary(
    kind: [
      'Event',
      if (entry != null) timelineEntryTime(bibleTimeline, entry),
    ].join(' · '),
    body: e.note,
    facts: [
      if (e.people.isNotEmpty) ('People', _list(e.people.map((p) => p.name))),
      if (e.places.isNotEmpty) ('Places', _list(e.places.map((p) => p.name))),
    ],
    passages: [for (final p in e.passages.take(6)) _target(p)],
  );
}

ElementSummary sequenceSummary(
  EventSequenceEntry s,
  List<BibleEventEntry> events,
) {
  final byId = {for (final e in events) e.id: e};
  final titles = [
    for (final id in s.events)
      if (byId[id] case final e?) e.title,
  ];
  return ElementSummary(
    kind: 'Event sequence · ${_plural(s.events.length, 'event')}',
    body: s.note,
    facts: [
      if (titles.isNotEmpty) ('Begins', _list(titles, most: 4)),
      if (s.milestones.isNotEmpty)
        ('Milestones', _plural(s.milestones.length, 'milestone')),
    ],
  );
}

ElementSummary journeySummary(JourneyEntry j) {
  final stops = <String>[];
  for (final stop in j.stops) {
    final name = stop.place.name.isNotEmpty ? stop.place.name : stop.label;
    if (name.isNotEmpty && (stops.isEmpty || stops.last != name)) {
      stops.add(name);
    }
  }
  return ElementSummary(
    kind: 'Journey · ${_plural(stops.length, 'stop')}',
    body: j.summary,
    facts: [
      if (stops.isNotEmpty)
        (
          'Route',
          stops.length <= 8
              ? stops.join(' → ')
              : '${stops.take(4).join(' → ')} → … → '
                    '${stops.skip(stops.length - 2).join(' → ')}',
        ),
    ],
  );
}

Future<ElementSummary?> _outline(ElementRef element) async {
  final at = element.id.lastIndexOf('@');
  if (at <= 0) return null;
  final key = element.id.substring(0, at);
  final start = passageFromLocationKey(element.id.substring(at + 1));
  final all = await _allOutlines();
  final outline = all.outlines.where((o) => o.key == key).firstOrNull;
  if (outline == null) return null;
  final section = start == null
      ? null
      : outline.sections
            .where(
              (s) =>
                  s.book - 1 == start.bookIndex &&
                  s.chapter == start.chapter &&
                  s.verse == start.verse,
            )
            .firstOrNull;
  if (section == null) {
    return ElementSummary(
      kind: 'Outline',
      lead: outline.title,
      body: outline.note,
    );
  }
  return ElementSummary(
    kind: 'Outline · ${outline.title}',
    lead: section.subtitle,
    body: [
      if (section.superscription.isNotEmpty) section.superscription,
      if (section.note.isNotEmpty) section.note,
    ].join('\n'),
    facts: [
      for (final f in section.facts)
        if (f.values.isNotEmpty) (_capital(f.facet), f.values.join(', ')),
    ],
    passages: [
      _spanLabel(
        section.book,
        section.chapter,
        section.verse,
        section.lastChapter,
        section.lastVerse,
      ),
    ],
  );
}

ElementSummary apologeticsSummary(ApologeticEntry a, {String? subject}) =>
    ElementSummary(
      kind: [
        'Apologetics',
        if (subject != null && subject.isNotEmpty) subject,
        if (a.kind.isNotEmpty) _capital(a.kind),
      ].join(' · '),
      body: a.summary,
      facts: [
        if (a.points.isNotEmpty) ('Points', _plural(a.points.length, 'point')),
        if (a.objections.isNotEmpty)
          ('Objections answered', '${a.objections.length}'),
        if (a.topics.isNotEmpty) ('Topics', _list(a.topics)),
      ],
      passages: [for (final p in a.passages.take(6)) _passageSpan(p)],
    );

/// An idiom: what it means in its places, its Hebrew, and the first of them.
ElementSummary idiomSummary(IdiomEntry idiom) {
  final meanings = [
    ...{for (final o in idiom.occurrences) o.meaning},
  ];
  final hebrew = [
    ...{for (final o in idiom.occurrences) o.hebrew},
  ];
  return ElementSummary(
    kind: 'Idiom',
    lead: idiom.expression,
    body: _list(meanings),
    hebrew: hebrew.isEmpty ? '' : hebrew.first,
    facts: [
      ('Places', _plural(idiom.occurrences.length, 'place')),
      if (hebrew.length > 1) ('Hebrew', _list(hebrew, most: 4)),
    ],
    passages: [
      for (final o in idiom.occurrences.take(6))
        _spanLabel(o.book, o.chapter, o.verse, o.chapter, o.verse),
    ],
  );
}

// --- words and the lexicon ----------------------------------------------------

Future<ElementSummary?> _word(StudyWord word) async {
  final id = _nextRequestId++;
  if (word.language == StudyWordLanguage.greek) {
    final info = await _ask(
      GreekWordInfo.rustSignalStream,
      (r) => r.requestId == id,
      () => GetGreekWord(
        requestId: id,
        book: 0,
        chapter: 0,
        verse: 0,
        position: 0,
        root: word.kind == StudyWordKind.root ? word.root : '',
        lemma: '',
        word: word.surface,
      ).sendSignalToRust(),
    );
    if (!info.found) return null;
    return ElementSummary(
      kind: [
        'Greek ${word.kind == StudyWordKind.form ? 'form' : 'root'}',
        if (info.grammarDescription.isNotEmpty) info.grammarDescription,
      ].join(' · '),
      hebrew: word.kind == StudyWordKind.form ? info.word : info.lemma,
      lead: info.gloss,
      facts: [
        if (info.lemma.isNotEmpty) ('Lemma', info.lemma),
        if (info.root.isNotEmpty) ('Root', info.root),
        if (info.lexemes.isNotEmpty)
          (
            'Uses',
            _plural(
              info.lexemes.fold(0, (n, l) => n + l.occurrences),
              'occurrence',
            ),
          ),
      ],
    );
  }
  final form = word.kind == StudyWordKind.form || word.root.isEmpty;
  final info = await _ask(
    WordInfo.rustSignalStream,
    (r) => r.requestId == id,
    () => GetWordInfo(
      requestId: id,
      word: word.surface,
      syriac: word.language == StudyWordLanguage.aramaic,
      root: form ? null : word.root,
    ).sendSignalToRust(),
  );
  if (!info.found) return null;
  final entry = info.haqorLexicon == null
      ? const <String, dynamic>{}
      : _json(info.haqorLexicon!.json);
  final gloss = _str(entry, 'gloss').isNotEmpty
      ? _str(entry, 'gloss')
      : (info.sense?.gloss.isNotEmpty ?? false)
      ? info.sense!.gloss
      : info.gloss;
  final language = switch (word.language) {
    StudyWordLanguage.aramaic => 'Peshitta',
    _ => 'Hebrew',
  };
  return ElementSummary(
    kind: [
      '$language ${form ? 'form' : 'root'}',
      if (form && (info.partOfSpeech ?? '').isNotEmpty) info.partOfSpeech!,
    ].join(' · '),
    hebrew: form
        ? word.surface
        : (info.root.isNotEmpty ? info.root : word.root),
    lead: gloss,
    body: markdownPlainText(_str(entry, 'summary')),
    facts: [
      if (form && info.root.isNotEmpty) ('Root', info.root),
      if (info.name case final name?) ('Name of', name.name),
      if (info.haqorLexicon case final lexicon? when lexicon.uses > 0)
        ('Uses', _plural(lexicon.uses, 'use')),
    ],
  );
}

Future<ElementSummary?> _lexiconPart(ElementRef element) async {
  final entryId = element.lexiconEntry;
  if (entryId == null) return null;
  final id = _nextRequestId++;
  final reply = await _ask(
    HaqorLexicon.rustSignalStream,
    (r) => r.requestId == id,
    () => GetHaqorLexicon(
      requestId: id,
      entryId: entryId,
      isName: false,
    ).sendSignalToRust(),
  );
  final entry = reply.entries.firstOrNull;
  if (entry == null) return null;
  final data = _json(entry.json);
  final root = _str(data, 'root');
  final part = element.id.substring(element.id.indexOf('#') + 1);
  List<Map<String, dynamic>> items(String key) => [
    if (data[key] is List)
      for (final item in data[key] as List)
        if (item is Map<String, dynamic>) item,
  ];
  if (element.knownKind == ElementKind.doctrine) {
    final item = items(
      'doctrine',
    ).where((d) => elementSlug(_str(d, 'topic')) == part).firstOrNull;
    return ElementSummary(
      kind: 'Doctrine · Haqor lexicon',
      hebrew: root,
      lead: _str(data, 'gloss'),
      body: item == null
          ? markdownPlainText(_str(data, 'summary'))
          : markdownPlainText(_str(item, 'statement')),
      facts: [
        if (item != null && _verses(item).isNotEmpty)
          ('Passages', _list(_verses(item), most: 8)),
      ],
    );
  }
  final cognate = items('cognates').where((c) {
    final lang = _str(c, 'lang');
    final language = cognateLanguages[lang] ?? lang;
    return '${elementSlug(language)}:${_str(c, 'form')}' == part;
  }).firstOrNull;
  if (cognate == null) {
    return ElementSummary(
      kind: 'Cognate · Haqor lexicon',
      hebrew: root,
      lead: _str(data, 'gloss'),
      body: markdownPlainText(_str(data, 'summary')),
    );
  }
  final lang = _str(cognate, 'lang');
  return ElementSummary(
    kind: '${cognateLanguages[lang] ?? lang} cognate · of $root',
    hebrew: _str(cognate, 'form'),
    lead: _str(cognate, 'gloss'),
    body: _str(cognate, 'note'),
    facts: [
      if (_str(cognate, 'translit').isNotEmpty)
        ('Read', _str(cognate, 'translit')),
      if (_str(cognate, 'relation').isNotEmpty)
        ('Relation', _str(cognate, 'relation')),
      ('Root', '$root · ${_str(data, 'gloss')}'),
    ],
  );
}

/// The verses an evidence list cites.
List<String> _verses(Map<String, dynamic> item) => [
  if (item['evidence'] is List)
    for (final c in item['evidence'] as List)
      if (c is Map && c['ref'] is String) c['ref'] as String,
];

// --- reference pages ---------------------------------------------------------

Future<ElementSummary?> _reference(ElementRef element) async {
  final page = element.data['page'] ?? element.id.split(':').first;
  final card = element.data['card'] is String
      ? element.data['card'] as String
      : (element.id.contains(':')
            ? element.id.substring(element.id.indexOf(':') + 1)
            : '');
  switch (page) {
    case 'alphabet':
      if (card.isEmpty) {
        return const ElementSummary(
          kind: 'Reference',
          body:
              'The earliest alphabetic inscriptions, from Serabit el-Khadim '
              'in Sinai and Wadi el-Hol in Egypt, read with Douglas Petrovich '
              'as Hebrew: 22 letters, each a hieroglyph given the first sound '
              'of a Hebrew word for the thing pictured.',
        );
      }
      final letter = petrovichLetters
          .where((l) => l.letter == card)
          .firstOrNull;
      if (letter == null) return null;
      return ElementSummary(
        kind: 'The earliest alphabet',
        hebrew: '${letter.letter}  ${letter.ironAge}',
        lead: letter.name,
        facts: [
          (
            'Pictured',
            letter.signs
                .map((s) => '${s.glyph} ${s.description} (${s.gardiner})')
                .join('; '),
          ),
          (
            'Named from',
            letter.acrophones
                .map((a) => '${a.hebrew} ${a.translit}, ${a.meaning}')
                .join('; '),
          ),
        ],
      );
    case 'sounds':
      return const ElementSummary(
        kind: 'Reference',
        body:
            'How the sounds of Hebrew answer to those of Aramaic, Syriac, '
            'Arabic, Ugaritic and Akkadian: the letters Hebrew merged (ע for '
            'both ʿ and ġ, ח for ḥ and ḫ, ש for š and ṯ, and so on), so a '
            'cognate can be matched to its Hebrew root.',
      );
    case 'winter-feasts':
      return const ElementSummary(
        kind: 'Reference',
        body:
            'Where Christmas and Chanukkah come from: what the oldest sources '
            'say of each, and how firmly each is tied to the midwinter feasts '
            'of the nations.',
      );
    case 'cross-symbol':
      return ElementSummary(kind: 'Reference', body: crossHistory.summary);
    case 'remphan-star':
      return ElementSummary(
        kind: 'Reference',
        body: remphanStarHistory.summary,
      );
    case 'pronunciation':
      final sign = card.isEmpty ? null : soundSignFor(card);
      if (sign == null) {
        return const ElementSummary(
          kind: 'Reference',
          body:
              'Where in the mouth each Hebrew letter and vowel is made, '
              'shown on a side view of the head, with a recording of each '
              'sound.',
        );
      }
      return ElementSummary(
        kind: 'Pronunciation',
        lead: '${sign.glyph} ${sign.name}',
        facts: [
          for (final r in sign.readings)
            (
              r.label,
              '[${r.sound.ipa}] ${r.sound.summary.toLowerCase()}. '
                  '${r.sound.hint}',
            ),
        ],
      );
    case 'concept':
      return _concept(card);
    default:
      return null;
  }
}

Future<ElementSummary?> _concept(String card) async {
  final colon = card.indexOf(':');
  if (colon <= 0) return null;
  final kind = card.substring(0, colon), key = card.substring(colon + 1);
  final reply = await _ask(
    SeenConcepts.rustSignalStream,
    (_) => true,
    () => GetSeenConcepts().sendSignalToRust(),
  );
  final concept = reply.cards
      .where((c) => c.kind == kind && c.key == key)
      .firstOrNull;
  if (concept == null) return null;
  return ElementSummary(
    kind: 'Tutor reference',
    hebrew: concept.formula,
    body: concept.explanation,
    facts: [
      if (concept.examples.isNotEmpty)
        ('Examples', _list(concept.examples, most: 4)),
    ],
  );
}

// --- the reader's own --------------------------------------------------------

/// A commentary note: its text with its links read as their words.
ElementSummary commentarySummary(CommentaryNote note) => ElementSummary(
  kind: note.builtin ? 'Commentary · Haqor' : 'Commentary · yours',
  lead: note.title.replaceAll(RegExp(r'[*_]'), ''),
  body: note.text
      .replaceAllMapped(RegExp(r'\[([^\]]*)\]\([^)]*\)'), (m) => m[1]!)
      .replaceAll(RegExp(r'[*_#>`]'), '')
      .trim(),
);
