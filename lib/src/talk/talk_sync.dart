/// Keeping a study's outline and a Markdown talk as one.
///
/// A heading of the talk is a group or section of the outline, and the words
/// beneath it that container's notes. A bookmarked passage is written as a
/// paragraph led by its reference in bold, and a word, link, name or element
/// with a note as one led by its name; without a note they are study material
/// only, and stay in the app. So do timelines, and links to commentary.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../bible_data.dart';
import '../commentary_links.dart' show textReferences;
import '../study_workspace.dart';
import 'talk_markdown.dart';

export 'talk_markdown.dart' show TalkChoice, TalkConflict;

part 'talk_annotations.dart';

/// A sync that would have lost or changed something it should not have, and
/// so was not made.
class TalkSyncException implements Exception {
  const TalkSyncException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// A study and its file brought together.
@immutable
class TalkResult {
  const TalkResult({
    required this.workspace,
    required this.text,
    required this.appChanged,
    required this.fileChanged,
  });

  final StudyWorkspace workspace;

  /// The file's whole text.
  final String text;
  final bool appChanged;
  final bool fileChanged;
}

/// A sync worked out but not yet made: [finish] it once each of [conflicts]
/// has a choice.
class TalkPlan {
  TalkPlan._(this.conflicts, this._finish, {this.joining = false});

  final List<TalkConflict> conflicts;
  final TalkResult Function() _finish;

  /// Whether a study is being joined for the first time to a file already
  /// written.
  final bool joining;

  TalkResult finish() => _finish();
}

/// Works out how to sync [workspace] with its file's text, or with null, how
/// to write it out as a new file.
///
/// [base] is the file's text as this device last synced it, which tells what
/// each side has changed since; null if it never has.
TalkPlan planTalkSync(
  StudyWorkspace workspace, {
  String? fileText,
  String? base,
  String Function()? newId,
}) {
  final read = fileText == null ? null : _Annotated.read(fileText);
  final last = base == null ? null : _Annotated.read(base);
  final sync = _TalkSync(
    newId ?? _uniqueIds(),
    hints: read?.hints ?? const {},
    loose: read == null ? const {} : _looseIn(workspace, read, last),
  );
  TalkResult result(StudyWorkspace made) {
    final updated = read == null
        ? made
        : _annotate(workspace, made, read, last);
    _checkWords(updated, made.talk!.text);
    final text = _annotatedText(updated);
    return TalkResult(
      workspace: updated,
      text: text,
      // A quotation in a note may have become a passage, in the same words.
      appChanged:
          workspace.passages.length != updated.passages.length ||
          _annotatedText(workspace) != text,
      fileChanged: text != fileText,
    );
  }

  if (fileText == null) {
    return TalkPlan._(const [], () => result(sync.write(workspace)));
  }
  final file = read!.document;
  if (workspace.talk == null) {
    return TalkPlan._(
      const [],
      () => result(sync.join(workspace, file)),
      joining: true,
    );
  }
  final app = _render(workspace);
  final old = last?.document;
  final merge = mergeBlocks(old?.blocks, app.blocks, file.blocks);
  final TalkConflict? front;
  final String settled;
  if (app.front == file.front || old?.front == app.front) {
    (front, settled) = (null, file.front);
  } else if (old?.front == file.front) {
    (front, settled) = (null, app.front);
  } else {
    front = TalkConflict(app: [app.front], file: [file.front], isFront: true);
    settled = '';
  }
  return TalkPlan._([?front, ...merge.conflicts], () {
    final document = TalkDocument(
      front: front?.chosen.single ?? settled,
      blocks: merge.blocks,
      written: {...app.written, ...file.written},
    );
    return result(sync.take(workspace, document));
  });
}

/// A new study of the whole of a talk's [text], whoever wrote it: named by its
/// title, or [name] where it has none.
StudyWorkspace importTalk(
  String text, {
  required String id,
  required String name,
  String Function()? newId,
}) => planTalkSync(
  StudyWorkspace(id: id, name: _titleIn(text) ?? name),
  fileText: text,
  newId: newId,
).finish().workspace;

String? _titleIn(String text) {
  final front = TalkDocument.parse(text).front;
  final title = RegExp(
    r'^title:[ \t]*(.+?)[ \t]*$',
    multiLine: true,
  ).firstMatch(front)?[1];
  if (title == null) return null;
  if (title.startsWith('"')) {
    try {
      if (jsonDecode(title) case final String read
          when read.trim().isNotEmpty) {
        return read;
      }
    } on FormatException {
      // As it is written, then.
    }
  }
  if (RegExp(r"^'.+'$").hasMatch(title)) {
    return title.substring(1, title.length - 1).replaceAll("''", "'");
  }
  return title;
}

/// [workspace] with the group or section [id], and all within it, left out
/// of its talk or taken back in.
StudyWorkspace setInTalk(StudyWorkspace workspace, String id, bool include) {
  final talk = workspace.talk;
  if (talk == null) return workspace;
  final ids = <String>{id};
  void within(String parent) {
    for (final child in _containersIn(workspace, parent)) {
      if (ids.add(child)) within(child);
    }
  }

  within(id);
  if (include) {
    // A heading has no place in the talk without those above it.
    var parent = workspace.containerParent(id);
    while (parent != null && ids.add(parent)) {
      parent = workspace.containerParent(parent);
    }
  }
  return workspace.copyWith(
    talk: StudyTalk(
      text: talk.text,
      headings: talk.headings,
      omitted: include ? talk.omitted.difference(ids) : talk.omitted.union(ids),
    ),
  );
}

/// [workspace] with each passage the note [noteId] quotes as a paragraph made
/// an item of its own, and the note parted where they stood.
StudyWorkspace embedQuotations(
  StudyWorkspace workspace,
  String noteId, {
  String Function()? newId,
}) {
  final note = workspace.notes.where((n) => n.id == noteId).firstOrNull;
  if (note == null || note.commentaryId != null) return workspace;
  final blocks = noteBlocks(note.text);
  if (!blocks.any((block) => _passageQuoted(block) != null)) return workspace;
  final id = newId ?? _uniqueIds();
  final made = <Object>[];
  var open = false;
  for (final block in blocks) {
    if (_passageQuoted(block) case final quoted?) {
      made.add(_asItem(quoted, id(), note.groupId));
      open = false;
    } else if (open) {
      final last = made.last as StudyNote;
      made.last = last.copyWith(text: '${last.text}\n\n$block');
    } else {
      final first = !made.any((item) => item is StudyNote);
      made.add(
        StudyNote(
          id: first ? note.id : id(),
          text: block,
          groupId: note.groupId,
          extra: first ? note.extra : const {},
        ),
      );
      open = true;
    }
  }
  final items = workspace.itemsIn(note.groupId);
  final at = items.indexWhere((item) => item.key == StudyItem.of(note).key);
  return workspace
      .copyWith(
        notes: [
          for (final other in workspace.notes)
            if (other.id != note.id) other,
          ...made.whereType<StudyNote>(),
        ],
        passages: [...workspace.passages, ...made.whereType<StudyPassage>()],
      )
      .arrangeItems(note.groupId, [
        ...items.take(at),
        ...made.map(StudyItem.of),
        ...items.skip(at + 1),
      ]);
}

/// [quoted] as an item: a quotation has an id, as a bookmark does not.
StudyPassage _asItem(StudyPassage quoted, String id, String? groupId) =>
    StudyPassage.fromJson({...quoted.toJson(), 'id': id, 'group': ?groupId})!;

String Function() _uniqueIds() {
  var next = DateTime.now().microsecondsSinceEpoch;
  return () => '${next++}';
}

// --- the outline as a talk ---------------------------------------------------

String _verseReference(StudyLinkVerse verse) =>
    '${kEnglishBookAbbreviations[verse.bookIndex]} '
    '${verse.chapter}:${verse.verse}';

final _reference = RegExp(
  r'^\*\*((?:[1-3] )?[A-Za-z ]+?) (\d+)(?::(\d+)(?:-(?:(\d+):)?(\d+))?)?\*\*(?= |$)',
);

/// The passage [block] is led by, if it is written just as one is here.
StudyPassage? _passageLed(String block) {
  final match = _reference.firstMatch(block);
  if (match == null) return null;
  final book = kEnglishBookAbbreviations.indexOf(match[1]!);
  if (book < 0) return null;
  int? number(int group) =>
      match[group] == null ? null : int.tryParse(match[group]!);
  final chapter = number(2) ?? 0;
  final verse = number(3);
  final end = number(5);
  final passage = StudyPassage(
    bookIndex: book,
    chapter: chapter,
    verse: verse ?? 1,
    wholeChapter: verse == null,
    endChapter: end == null ? null : number(4) ?? chapter,
    endVerse: end,
  );
  return passage.isValid && _lead(passage) == match[0] ? passage : null;
}

/// The passage [block] quotes, if it is a quotation led by a reference in bold,
/// perhaps with its version: `> **Gen 1:14** And Elohim said`.
StudyPassage? _passageQuoted(String block) {
  final lines = block.split('\n');
  if (!lines.every((line) => line.startsWith('>'))) return null;
  final inner = [
    for (final line in lines)
      line.startsWith('> ') ? line.substring(2) : line.substring(1),
  ].join('\n');
  final lead = RegExp(r'^\*\*([^*\n]+)\*\*(?=\s*\S)').firstMatch(inner)?[1];
  if (lead == null) return null;
  final references = textReferences(lead);
  if (references.length != 1) return null;
  final (:start, :end, :passage) = references.single;
  final rest = lead.substring(end);
  if (start != 0 || !RegExp(r'^\s*(?:\([^)]*\))?[\s:–-]*$').hasMatch(rest)) {
    return null;
  }
  final quoted = passage.copyWith(quotation: inner, highlightEnabled: false);
  return sameBlocks([_quotationBlock(quoted)], [block]) ? quoted : null;
}

String _quotationBlock(StudyPassage passage) => passage.quotation!
    .split('\n')
    .map((line) => line.trim().isEmpty ? '>' : '> $line')
    .join('\n');

/// What leads the paragraph of an item that is not itself a note.
String? _lead(Object item) => switch (item) {
  StudyPassage(isQuoted: false) => '**${item.englishReference}**',
  StudyWord() =>
    '[${item.surface}]${switch (item.language) {
      StudyWordLanguage.greek => '{lang=el}',
      StudyWordLanguage.aramaic when StudyWordLanguage.of(item.surface) == StudyWordLanguage.aramaic => '{lang=syc dir=rtl}',
      _ => '{lang=he dir=rtl}',
    }}',
  StudyLink() =>
    '**${_verseReference(item.earlier)} ↔ ${_verseReference(item.later)}**',
  StudyName() => '**${item.name}**',
  StudyElement() => '**${item.ref.label}**',
  _ => null,
};

String _noteOf(Object item) => switch (item) {
  StudyPassage(:final note) ||
  StudyWord(:final note) ||
  StudyLink(:final note) ||
  StudyName(:final note) ||
  StudyElement(:final note) => note,
  StudyNote(:final text) => text,
  _ => '',
};

Object _withNote(Object item, String note) => switch (item) {
  StudyPassage() => item.copyWith(note: note),
  StudyWord() => item.copyWith(note: note),
  StudyLink() => item.copyWith(note: note),
  StudyName() => item.copyWith(note: note),
  StudyElement() => item.copyWith(note: note),
  // Commentary written over here is the study's own from then on.
  StudyNote(commentaryId: _?) => StudyNote(
    id: item.id,
    text: note,
    groupId: item.groupId,
    order: item.order,
    extra: item.extra,
  ),
  StudyNote() => item.copyWith(text: note),
  _ => throw ArgumentError.value(item, 'item', 'has no note'),
};

List<String> _ledBlocks(String lead, String note) {
  final blocks = noteBlocks(note);
  return blocks.isNotEmpty && isParagraph(blocks.first)
      ? ['$lead ${blocks.first}', ...blocks.skip(1)]
      : [lead, ...blocks];
}

/// The paragraphs [item] has in a talk: none if it is study material only.
List<String> _itemBlocks(Object item) {
  if (item is StudyNote) {
    // Commentary is not the talk's own words, and is carried in a comment.
    return item.commentaryId == null ? noteBlocks(item.text) : const [];
  }
  if (item is StudyPassage && item.isQuoted) {
    return [...noteBlocks(_quotationBlock(item)), ...noteBlocks(item.note)];
  }
  final lead = _lead(item);
  if (lead == null) return const [];
  final note = _noteOf(item);
  if (note.trim().isEmpty && item is! StudyPassage) return const [];
  return _ledBlocks(lead, note);
}

bool _isContainer(StudyItem item) =>
    item.type == StudyItemType.group || item.type == StudyItemType.section;

List<String> _containersIn(StudyWorkspace workspace, String? parent) => [
  for (final item in workspace.itemsIn(parent))
    if (item.value case StudyGroup(:final id) || StudySection(:final id)) id,
];

/// A paragraph, and whose it is: an item's key, or [_ownNote] for the note a
/// section itself has.
typedef _Block = ({String text, String owner});

const _ownNote = 'own';

class _Heading {
  _Heading(this.id, this.level);

  /// Null for a heading written inside a note, which has no container yet.
  final String? id;
  final int level;
}

class _Rendered {
  _Rendered(this.front, this.written);

  final String front;
  final Map<String, String> written;
  final List<String> blocks = [];

  /// Each heading among [blocks], in order.
  final List<_Heading> headings = [];

  /// Each container's paragraphs, the top level's under null.
  final Map<String?, List<_Block>> owned = {};
}

/// The front matter a new talk starts with.
String _newFront(StudyWorkspace workspace) {
  final reading = workspace
      .itemsIn(null)
      .map((item) => item.value)
      .whereType<StudyPassage>()
      .firstOrNull;
  return [
    '---',
    'title: ${_yaml(workspace.name)}',
    'lang: en-GB',
    if (reading != null) 'reading: ${reading.englishReference}',
    'toc: true',
    'toc-depth: 2',
    'toc-title: Contents',
    '---',
  ].join('\n');
}

String _yaml(String text) {
  final plain =
      RegExp(r'^[A-Za-z][^\n]*[^\s:]$').hasMatch(text) &&
      !text.contains(': ') &&
      !text.contains(' #') &&
      !RegExp(
        r'^(?:true|false|yes|no|on|off|null)$',
        caseSensitive: false,
      ).hasMatch(text);
  return plain ? text : jsonEncode(text);
}

/// The passages at the top level that [front] already gives as the reading.
Set<String> _readingIn(StudyWorkspace workspace, String front) {
  final reading = RegExp(
    r'''^reading:[ \t]*["']?(.*?)["']?[ \t]*$''',
    multiLine: true,
  ).firstMatch(front)?[1];
  return {
    for (final item in workspace.itemsIn(null))
      if (item.value case final StudyPassage passage
          when !passage.isQuoted &&
              passage.note.trim().isEmpty &&
              passage.englishReference == reading)
        item.key,
  };
}

/// The containers of the talk in its order, with their levels.
List<({String id, int level})> _layout(StudyWorkspace workspace) {
  final talk = workspace.talk;
  final omitted = talk?.omitted ?? const <String>{};
  // Every group and section not in a timeline, by what holds it.
  final children = <String?, List<String>>{};
  final parents = <String, String?>{};
  void gather(String? parent) {
    final here = children[parent] = _containersIn(workspace, parent);
    for (final id in here) {
      if (parents.containsKey(id)) continue;
      parents[id] = parent;
      gather(id);
    }
  }

  gather(null);

  // One moved in the outline is placed anew, with all it holds: one put in
  // another container, or out of the order its neighbours keep.
  final headings = {for (final h in talk?.headings ?? const []) h.id: h};
  final moved = <String>{
    for (final h in headings.values)
      if (parents.containsKey(h.id) && parents[h.id] != h.parentId) h.id,
  };
  for (final siblings in children.values) {
    final kept = [
      for (final id in siblings)
        if (headings.containsKey(id) && !moved.contains(id)) id,
    ];
    final before = [...kept]
      ..sort((a, b) => headings[a]!.index.compareTo(headings[b]!.index));
    final steady = {for (final (i, _) in commonPlaces(kept, before)) kept[i]};
    moved.addAll(kept.where((id) => !steady.contains(id)));
  }
  bool isMoved(String id) {
    for (String? at = id; at != null; at = parents[at]) {
      if (moved.contains(at)) return true;
    }
    return false;
  }

  final layout = [
    for (final h in headings.values)
      if (parents.containsKey(h.id) &&
          !omitted.contains(h.id) &&
          !isMoved(h.id))
        (id: h.id as String, level: h.level as int),
  ];

  int find(String? id) => layout.indexWhere((entry) => entry.id == id);
  int endOf(int at) {
    var end = at + 1;
    while (end < layout.length && layout[end].level > layout[at].level) {
      end++;
    }
    return end;
  }

  String? above(int at) {
    for (var i = at - 1; i >= 0; i--) {
      if (layout[i].level < layout[at].level) return layout[i].id;
    }
    return null;
  }

  // The rest go beside their neighbours in the outline.
  void place(String? parent, bool allowed) {
    final siblings = children[parent]!;
    for (final (n, id) in siblings.indexed) {
      if (!omitted.contains(id) && find(id) < 0 && allowed) {
        final level = parent == null ? 1 : layout[find(parent)].level + 1;
        bool beside(String other) => switch (find(other)) {
          -1 => false,
          final at => above(at) == parent,
        };
        final previous = siblings.take(n).where(beside).lastOrNull;
        final next = siblings.skip(n + 1).where(beside).firstOrNull;
        final at = previous != null
            ? endOf(find(previous))
            : next != null
            ? find(next)
            : parent == null
            ? layout.length
            : endOf(find(parent));
        layout.insert(at, (id: id, level: level.clamp(1, 6)));
      }
      place(id, find(id) >= 0);
    }
  }

  place(null, true);
  return layout;
}

_Rendered _render(StudyWorkspace workspace) {
  final talk = workspace.talk;
  final last = talk == null ? null : TalkDocument.parse(talk.text);
  final result = _Rendered(
    last?.front ?? _newFront(workspace),
    last?.written ?? const {},
  );
  final omitted = talk?.omitted ?? _readingIn(workspace, result.front);

  void words(String? container, int level) {
    final owned = result.owned[container] = [
      for (final text in noteBlocks(
        workspace.sectionById(container)?.note ?? '',
      ))
        (text: text, owner: _ownNote),
      for (final item in workspace.itemsIn(container))
        if (!_isContainer(item) &&
            (!omitted.contains(item.key) ||
                _noteOf(item.value).trim().isNotEmpty))
          for (final text in _itemBlocks(item.value))
            (text: text, owner: item.key),
    ];
    for (final (:text, owner: _) in owned) {
      final inner = headingLevel(text);
      if (inner == 0) {
        result.blocks.add(text);
      } else {
        // A heading written in a note stands beneath the one it is under.
        final at = (level + inner).clamp(1, 6);
        result.headings.add(_Heading(null, at));
        result.blocks.add(headingBlock(at, headingTitle(text)));
      }
    }
  }

  words(null, 0);
  for (final (:id, :level) in _layout(workspace)) {
    // As it would be read back from a heading.
    final title = _titleOf(workspace, id);
    result.headings.add(_Heading(id, level));
    result.blocks.add(headingBlock(level, title));
    words(id, level);
  }
  return result;
}

// --- a talk taken into the outline -------------------------------------------

/// A heading of a document with the paragraphs under it.
class _Part {
  _Part(this.level, this.title, this.blocks);

  final int level;
  final String title;
  final List<String> blocks;
  String? id;
}

/// [blocks] by heading; the first part is what comes before any.
List<_Part> _parts(List<String> blocks) {
  final parts = [_Part(0, '', [])];
  for (final block in blocks) {
    final level = headingLevel(block);
    if (level == 0) {
      parts.last.blocks.add(block);
    } else {
      parts.add(_Part(level, headingTitle(block), []));
    }
  }
  return parts;
}

List<String> _flatten(List<_Part> parts) => [
  for (final part in parts) ...[
    if (part.level > 0) headingBlock(part.level, part.title),
    ...part.blocks,
  ],
];

Set<String> _wordsOf(String title) => title
    .toLowerCase()
    .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
    .where((word) => word.length > 2)
    .toSet();

/// The container each heading of [parts] has in [parts], for the part at each
/// place: that of the nearest above it of a lower level.
String? _above(List<_Part> parts, int at) {
  for (var i = at - 1; i > 0; i--) {
    if (parts[i].level < parts[at].level) return parts[i].id;
  }
  return null;
}

/// [workspace] with the headings [inTalk] in the talk's order wherever they
/// are held. One left out of the talk keeps its place among them;
/// when [joining], one only the outline has comes after the file's.
StudyWorkspace _arranged(
  StudyWorkspace workspace,
  List<String> inTalk, {
  bool joining = false,
}) {
  var updated = workspace;
  for (final parent in {for (final id in inTalk) updated.containerParent(id)}) {
    final items = updated.itemsIn(parent);
    final here = {
      for (final item in items) ?_TalkSync._containerId(item): item,
    };
    final order = [
      for (final id in inTalk) ?here[id],
      if (joining)
        for (final MapEntry(key: id, value: item) in here.entries)
          if (!inTalk.contains(id)) item,
    ].iterator;
    updated = updated.arrangeItems(parent, [
      for (final item in items)
        if (joining
            ? _isContainer(item)
            : inTalk.contains(_TalkSync._containerId(item)))
          (order..moveNext()).current
        else
          item,
    ]);
  }
  return updated;
}

void _checkWords(StudyWorkspace workspace, String text) {
  final said = _render(workspace);
  final meant = TalkDocument.parse(text);
  if (!sameBlocks(said.blocks, meant.blocks) || said.front != meant.front) {
    throw const TalkSyncException(
      'The outline could not be made to match the talk, so neither was '
      'changed.',
    );
  }
}

class _TalkSync {
  _TalkSync(this.newId, {this.hints = const {}, this.loose = const {}});

  final String Function() newId;

  /// What the file's comments say of its paragraphs, by [_hintKey].
  final Map<String, _Hint> hints;

  /// Bookmarks the file has that the study has not yet, by key.
  final Map<String, Object> loose;

  /// [workspace] written out as a new talk.
  StudyWorkspace write(StudyWorkspace workspace) {
    final app = _render(workspace);
    return take(
      workspace.talk != null
          ? workspace
          : workspace.copyWith(
              talk: StudyTalk(omitted: _readingIn(workspace, app.front)),
            ),
      TalkDocument(front: app.front, blocks: app.blocks, written: app.written),
    );
  }

  /// [workspace] and a [file] written apart from it: headings of the same
  /// name are one, with the words of both, and the rest of each is kept.
  StudyWorkspace join(StudyWorkspace workspace, TalkDocument file) {
    final omitted = _readingIn(workspace, file.front);
    final started = workspace.copyWith(talk: StudyTalk(omitted: omitted));
    final app = _render(started);
    final ours = _identified(app);
    final parts = _parts(file.blocks);
    String plain(String title) => _plainTitle(title);
    final used = <String>{};
    for (final part in parts.skip(1)) {
      part.id = ours
          .skip(1)
          .where(
            (our) =>
                our.id != null &&
                !used.contains(our.id) &&
                plain(our.title) == plain(part.title),
          )
          .firstOrNull
          ?.id;
      if (part.id case final id?) used.add(id);
    }
    for (final (i, part) in parts.indexed) {
      if (i > 0 && part.id == null) continue;
      final own = app.owned[part.id] ?? const <_Block>[];
      final theirs = part.blocks.toSet();
      final rest = [
        for (final block in own)
          if (!theirs.contains(block.text)) block,
      ];
      final joined = [
        for (final block in rest)
          if (block.owner == _ownNote) block.text,
        ...part.blocks,
        for (final block in rest)
          if (block.owner != _ownNote) block.text,
      ];
      part.blocks
        ..clear()
        ..addAll(joined);
    }
    final joined = _apply(
      started,
      parts,
      app,
      front: file.front,
      written: file.written,
      joining: true,
    );
    // Taken once more as a whole, with the headings only the outline has.
    final whole = _render(joined);
    return take(
      joined,
      TalkDocument(
        front: whole.front,
        blocks: whole.blocks,
        written: file.written,
      ),
    );
  }

  /// [workspace] changed to say what [document] does.
  StudyWorkspace take(StudyWorkspace workspace, TalkDocument document) {
    final app = _render(workspace);
    final parts = _parts(document.blocks);
    _match(app, _identified(app), parts);
    final updated = _apply(
      workspace,
      parts,
      app,
      front: document.front,
      written: document.written,
    );
    // The study must say the whole of the talk, and no more, or a later sync
    // would take the difference for an edit.
    _checkWords(updated, updated.talk!.text);
    return updated;
  }

  static String _plainTitle(String title) => title
      .toLowerCase()
      .replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true), ' ')
      .trim();

  List<_Part> _identified(_Rendered app) {
    final parts = _parts(app.blocks);
    for (final (i, heading) in app.headings.indexed) {
      parts[i + 1].id = heading.id;
    }
    return parts;
  }

  /// Gives each of [parts] the container it had in [ours]: one kept, then one
  /// moved, then one renamed where it stood.
  void _match(_Rendered app, List<_Part> ours, List<_Part> parts) {
    final a = ours.sublist(1);
    final b = parts.sublist(1);
    final ofB = <int, int>{
      for (final (i, j) in commonPlaces(
        [for (final part in a) part.title],
        [for (final part in b) part.title],
      ))
        j: i,
    };
    final kept = {...ofB};
    final free = {
      for (var i = 0; i < a.length; i++)
        if (!ofB.containsValue(i) && a[i].id != null) i,
    };
    for (var j = 0; j < b.length; j++) {
      if (ofB.containsKey(j)) continue;
      final same = free.where((i) => a[i].title == b[j].title).firstOrNull;
      if (same == null) continue;
      ofB[j] = same;
      free.remove(same);
    }
    // Between two headings kept, as many gone as new are the same renamed,
    // unless nothing about them is alike.
    final edges = [
      (-1, -1),
      for (final j in kept.keys.toList()..sort()) (kept[j]!, j),
      (a.length, b.length),
    ];
    for (var e = 0; e + 1 < edges.length; e++) {
      final gone = [
        for (var i = edges[e].$1 + 1; i < edges[e + 1].$1; i++)
          if (free.contains(i)) i,
      ];
      final fresh = [
        for (var j = edges[e].$2 + 1; j < edges[e + 1].$2; j++)
          if (!ofB.containsKey(j)) j,
      ];
      if (gone.length != fresh.length) continue;
      for (final (n, i) in gone.indexed) {
        final (was, now) = (a[i], b[fresh[n]]);
        final alike =
            was.blocks.isEmpty ||
            was.blocks.any(now.blocks.contains) ||
            _wordsOf(was.title).intersection(_wordsOf(now.title)).isNotEmpty;
        if (alike) ofB[fresh[n]] = i;
      }
    }
    for (final MapEntry(key: j, value: i) in ofB.entries) {
      b[j].id = a[i].id;
    }
  }

  StudyWorkspace _apply(
    StudyWorkspace workspace,
    List<_Part> parts,
    _Rendered app, {
    required String front,
    required Map<String, String> written,
    bool joining = false,
  }) {
    var updated = workspace;
    final ours = _identified(app);
    final wasUnder = {
      for (var i = 1; i < ours.length; i++) ?ours[i].id: _above(ours, i),
    };

    // Headings: new ones as groups, the rest renamed, and moved where the
    // talk has moved them and the outline allows.
    for (var i = 1; i < parts.length; i++) {
      final part = parts[i];
      final under = _above(parts, i);
      final id = part.id;
      if (id == null) {
        part.id = newId();
        updated = updated.putGroup(
          StudyGroup(id: part.id!, name: part.title, parentId: under),
        );
        continue;
      }
      if (updated.containerName(id) != part.title && !joining) {
        final group = updated.groupById(id);
        updated = group != null
            ? updated.putGroup(group.copyWith(name: part.title))
            : updated.putSection(
                updated.sectionById(id)!.copyWith(title: part.title),
              );
      }
      if (!joining &&
          wasUnder[id] != under &&
          updated.containerParent(id) != under) {
        final item = updated
            .itemsIn(updated.containerParent(id))
            .firstWhere((item) => _containerId(item) == id);
        updated = updated.moveItem(item, under);
      }
    }
    final inTalk = [for (final part in parts.skip(1)) part.id!];
    updated = _arranged(updated, inTalk, joining: joining);
    updated = _words(updated, parts, app, joining: joining);

    // Headings gone from the talk: a group goes, and what it still holds
    // moves up; a section heads verses in the reader too, so it stays, only
    // left out of the talk.
    final omitted = {...?workspace.talk?.omitted};
    if (!joining) {
      for (final id in wasUnder.keys) {
        if (inTalk.contains(id)) continue;
        final group = updated.groupById(id);
        if (group != null) {
          updated = updated.removeGroup(group);
        } else {
          omitted.add(id);
        }
      }
      // What was in a group that went is now among its neighbours.
      updated = _arranged(updated, inTalk);
    }

    final places = <String, int>{
      for (final parent in {
        for (final id in inTalk) updated.containerParent(id),
      })
        for (final (n, id) in _containersIn(updated, parent).indexed) id: n,
    };
    return updated.copyWith(
      talk: StudyTalk(
        text: TalkDocument(
          front: front,
          blocks: _flatten(parts),
          written: written,
        ).text,
        headings: [
          for (final part in parts.skip(1))
            StudyTalkHeading(
              id: part.id!,
              level: part.level,
              parentId: updated.containerParent(part.id!),
              index: places[part.id!]!,
            ),
        ],
        omitted: omitted,
      ),
    );
  }

  static String? _containerId(StudyItem item) => switch (item.value) {
    StudyGroup(:final id) || StudySection(:final id) => id,
    _ => null,
  };

  /// Gives each container the paragraphs its heading has in [parts]. Each
  /// paragraph stays with the item it was of where it can be told, so that
  /// notes keep their identity and bookmarks their place.
  StudyWorkspace _words(
    StudyWorkspace workspace,
    List<_Part> parts,
    _Rendered app, {
    required bool joining,
  }) {
    final items = <String, Object>{
      ...loose,
      for (final item in [
        ...workspace.passages,
        ...workspace.words,
        ...workspace.notes,
        ...workspace.links,
        ...workspace.names,
        ...workspace.elements,
      ])
        StudyItem.of(item).key: item,
    };
    final rendered = {
      for (final blocks in app.owned.values)
        for (final block in blocks)
          if (block.owner != _ownNote) block.owner,
    };
    final locations = {
      for (final p in items.values.whereType<StudyPassage>()) p.locationKey,
    };
    final created = <String, Object>{};
    String noteFor(String? container) {
      final note = StudyNote(id: newId(), text: '-', groupId: container);
      final key = StudyItem.of(note).key;
      created[key] = note;
      return key;
    }

    // Whether an item is a note of the study's own, and not commentary.
    bool writes(Object? item) => item is StudyNote && item.commentaryId == null;

    // First the paragraphs unchanged, everywhere, then those changed.
    final owners = <_Part, List<String?>>{};
    final kept = <_Part, List<(int, int)>>{};
    final claimed = <String>{};
    for (final part in parts) {
      final own = app.owned[part.id] ?? const <_Block>[];
      final of = owners[part] = List.filled(part.blocks.length, null);
      kept[part] = commonPlaces([
        for (final block in own) block.text,
      ], part.blocks);
      // A passage quoted in a note becomes an item of its own, and what the
      // note went on to say after it another note.
      kept[part]!.removeWhere((pair) {
        final owner = own[pair.$1].owner;
        return (owner == _ownNote || writes(items[owner])) &&
            _passageQuoted(part.blocks[pair.$2]) != null;
      });
      for (final (o, n) in kept[part]!) {
        of[n] = own[o].owner;
        if (own[o].owner != _ownNote) claimed.add(own[o].owner);
      }
    }
    // Each container's items in the talk's order, with their paragraphs.
    final sequences = <_Part, List<(String, List<String>)>>{};
    for (final part in parts) {
      final own = app.owned[part.id] ?? const <_Block>[];
      final of = owners[part]!;
      final edges = [(-1, -1), ...kept[part]!, (own.length, of.length)];
      for (var e = 0; e + 1 < edges.length; e++) {
        final firstOld = edges[e].$1 + 1;
        final firstNew = edges[e].$2 + 1;
        for (var n = firstNew; n < edges[e + 1].$2; n++) {
          final text = part.blocks[n];
          final hint = hints[_hintKey(part.title, text)];
          final quoted = _passageQuoted(text);
          // What the file says outright goes before what a paragraph looks
          // like, save that a quotation is never part of a note.
          if (hint != null) {
            final before = n == 0 ? null : of[n - 1];
            final inNote =
                before == null ||
                before == _ownNote ||
                (items[before] ?? created[before]) is StudyNote;
            if (!inNote && hint.more) {
              of[n] = before;
              continue;
            }
            if (quoted == null) {
              final own =
                  before == _ownNote ||
                  writes(items[before] ?? created[before]);
              of[n] = hint.more && own ? before : noteFor(part.id);
              continue;
            }
          }
          // Led by something bookmarked, here or under another heading.
          final led = {...rendered, ...loose.keys}.where((key) {
            if (claimed.contains(key)) return false;
            if (items[key] case StudyPassage(isQuoted: true, :final placeKey)) {
              return quoted?.placeKey == placeKey;
            }
            final lead = _lead(items[key]!);
            return lead != null && (text == lead || text.startsWith('$lead '));
          }).firstOrNull;
          if (led != null) {
            claimed.add(led);
            of[n] = led;
            continue;
          }
          if (quoted != null) {
            final passage = _asItem(quoted, newId(), part.id);
            final key = StudyItem.of(passage).key;
            created[key] = passage;
            of[n] = key;
            continue;
          }
          final passage = _passageLed(text);
          if (passage != null && locations.add(passage.locationKey)) {
            final key = StudyItem.of(passage).key;
            created[key] = passage.copyWith(groupId: () => part.id);
            of[n] = key;
            continue;
          }
          // In place of a paragraph of a note: still that note's.
          final old = firstOld + n - firstNew;
          if (!joining && old < edges[e + 1].$1) {
            final owner = own[old].owner;
            final startsItem = old == 0 || own[old - 1].owner != owner;
            if (owner == _ownNote ||
                writes(items[owner]) ||
                (!startsItem && items[owner] is! StudyNote)) {
              of[n] = owner;
              claimed.add(owner);
              continue;
            }
          }
          // Otherwise more of the note before it, or of the one after.
          final before = n == 0 ? null : of[n - 1];
          if (before != null &&
              (writes(created[before]) ||
                  (!joining && writes(items[before])))) {
            of[n] = before;
            continue;
          }
          final after = n + 1 < of.length ? of[n + 1] : null;
          if (!joining &&
              before == null &&
              after != null &&
              (after == _ownNote || writes(items[after]))) {
            of[n] = after;
            continue;
          }
          of[n] = noteFor(part.id);
        }
      }

      final sequence = sequences[part] = [];
      for (final (n, text) in part.blocks.indexed) {
        var owner = of[n]!;
        if (sequence.isNotEmpty && sequence.last.$1 == owner) {
          sequence.last.$2.add(text);
          continue;
        }
        // One note cannot be in two places, nor a section's own anywhere but
        // first.
        if (owner == _ownNote
            ? sequence.isNotEmpty
            : sequence.any((run) => run.$1 == owner)) {
          final fresh = noteFor(part.id);
          for (var m = n; m < of.length && of[m] == owner; m++) {
            of[m] = fresh;
          }
          owner = fresh;
        }
        sequence.add((owner, [text]));
      }
      // What an item could not itself say is a note after it.
      for (var i = 0; i < sequence.length; i++) {
        final (owner, blocks) = sequence[i];
        final item = items[owner] ?? created[owner];
        final quoted = item is StudyPassage && item.isQuoted;
        final lead = item == null ? null : _lead(item);
        if (lead == null && !quoted) continue;
        var length = blocks.length;
        if (quoted && _passageQuoted(blocks.first)?.placeKey != item.placeKey) {
          length = 0;
        }
        while (lead != null &&
            length > 0 &&
            !sameBlocks(
              _ledBlocks(lead, _ledNote(lead, blocks.sublist(0, length))),
              blocks.sublist(0, length),
            )) {
          length--;
        }
        if (length == blocks.length) continue;
        final rest = (noteFor(part.id), blocks.sublist(length));
        if (length == 0) {
          claimed.remove(owner);
          created.remove(owner);
          sequence[i] = rest;
        } else {
          sequence[i] = (owner, blocks.sublist(0, length));
          sequence.insert(i + 1, rest);
        }
      }
      // A quotation is always an item, however a note came to have it.
      for (var i = 0; i < sequence.length; i++) {
        final (owner, blocks) = sequence[i];
        if (owner != _ownNote && !writes(items[owner] ?? created[owner])) {
          continue;
        }
        final at = blocks.indexWhere((block) => _passageQuoted(block) != null);
        if (at < 0) continue;
        final passage = _asItem(_passageQuoted(blocks[at])!, newId(), part.id);
        final key = StudyItem.of(passage).key;
        created[key] = passage;
        sequence.replaceRange(i, i + 1, [
          if (at > 0) (owner, blocks.sublist(0, at)),
          (key, [blocks[at]]),
          if (at + 1 < blocks.length)
            (noteFor(part.id), blocks.sublist(at + 1)),
        ]);
      }
    }

    // Which items the talk still has, before any is changed.
    final placed = {
      for (final sequence in sequences.values)
        for (final (owner, _) in sequence)
          if (owner != _ownNote) owner,
    };
    var updated = workspace;
    final before = {for (final part in parts) part: updated.itemsIn(part.id)};

    for (final part in parts) {
      final sequence = sequences[part]!;
      if (updated.sectionById(part.id) case final section?) {
        final own = sequence.firstOrNull?.$1 == _ownNote
            ? sequence.first.$2
            : const <String>[];
        if (!sameBlocks(noteBlocks(section.note), own)) {
          updated = updated.putSection(
            section.copyWith(note: own.join('\n\n')),
          );
        }
      }
      for (final (owner, blocks) in sequence) {
        if (owner == _ownNote) continue;
        final item = items[owner];
        if (item != null &&
            !loose.containsKey(owner) &&
            sameBlocks(_itemBlocks(item), blocks)) {
          continue;
        }
        final target = item ?? created[owner]!;
        final lead = _lead(target);
        updated = _put(
          updated,
          target is StudyPassage && target.isQuoted
              ? target.copyWith(
                  quotation: _passageQuoted(blocks.first)!.quotation,
                  note: blocks.skip(1).join('\n\n'),
                )
              : _withNote(
                  target,
                  lead == null ? blocks.join('\n\n') : _ledNote(lead, blocks),
                ),
        );
      }
    }
    if (!joining) {
      for (final key in rendered.difference(placed)) {
        final item = items[key]!;
        updated = switch (item) {
          StudyNote() => updated.removeNote(item),
          StudyPassage() => updated.removePassage(item),
          // A word, link or name is still bookmarked; its note is gone.
          _ => _put(updated, _withNote(item, '')),
        };
      }
    }

    final now = <String, StudyItem>{
      for (final item in [
        ...updated.passages,
        ...updated.words,
        ...updated.notes,
        ...updated.links,
        ...updated.names,
        ...updated.elements,
      ])
        StudyItem.of(item).key: StudyItem.of(item),
    };
    for (final part in parts) {
      final sequence = [
        for (final (owner, _) in sequences[part]!)
          if (owner != _ownNote) owner,
      ];
      // Study material stays after what it was after; the containers of one
      // that had no words come after the words it now has.
      final following = <String?, List<StudyItem>>{};
      String? last;
      for (final item in before[part]!) {
        if (sequence.contains(item.key)) {
          last = item.key;
        } else if (!placed.contains(item.key) &&
            (_containerId(item) != null ||
                item.type == StudyItemType.timeline ||
                item.type == StudyItemType.timelineEntry ||
                now.containsKey(item.key))) {
          (following[last] ??= []).add(now[item.key] ?? item);
        }
      }
      final first = following[null] ?? const <StudyItem>[];
      final mixed = [
        ...first.where((item) => !_isContainer(item)),
        for (final key in sequence) ...[now[key]!, ...?following[key]],
        ...first.where(_isContainer),
      ];
      // The headings keep the order they were put in above.
      final headings = before[part]!.where(_isContainer).iterator;
      final order = [
        for (final item in mixed)
          if (_isContainer(item)) (headings..moveNext()).current else item,
      ];
      final current = updated.itemsIn(part.id);
      if (order.length == current.length &&
          order.indexed.every(
            (entry) => entry.$2.key == current[entry.$1].key,
          )) {
        continue;
      }
      updated = updated.arrangeItems(part.id, order);
    }
    return updated;
  }

  /// The note of an item whose [blocks] are led by [lead].
  static String _ledNote(String lead, List<String> blocks) {
    final first = blocks.first.length <= lead.length
        ? ''
        : blocks.first.substring(lead.length + 1);
    return [if (first.isNotEmpty) first, ...blocks.skip(1)].join('\n\n');
  }

  static StudyWorkspace _put(StudyWorkspace workspace, Object item) =>
      switch (item) {
        StudyPassage() => workspace.putPassage(item),
        StudyWord() => workspace.putWord(item),
        StudyLink() => workspace.putLink(item),
        StudyName() => workspace.putName(item),
        StudyElement() => workspace.putStudyElement(item),
        StudyNote() => workspace.putNote(item),
        _ => throw ArgumentError.value(item, 'item'),
      };
}
