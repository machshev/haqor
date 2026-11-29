import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:rinf/rinf.dart';

import 'bindings/bindings.dart';
import 'request_failure.dart';
import 'study_workspace.dart';
import 'tutor/progress_sync.dart';

export 'element_ref.dart';

/// A note of the reader's own on one or more elements, kept apart from any
/// study: passages (verses, a range of them, a chapter or a phrase), and any
/// other element the app shows ([ElementRef]: a word, a person or place, a
/// prophecy, a find, a doctrine, a quotation, a reference card…). Written on
/// one, and perhaps linked to others it bears on. A study can hold a live
/// link to one (a [StudyNote] with its [StudyNote.commentaryId]).
@immutable
class CommentaryNote {
  const CommentaryNote({
    required this.id,
    required this.anchors,
    required this.text,
    required this.created,
    required this.updated,
    this.title = '',
    this.refs = const [],
    this.extra = const {},
    this.builtin = false,
  });

  final String id;

  /// Haqor's own, built into the app ([builtinCommentaryPrefix] on its id):
  /// every reader sees it and none can change it.
  final bool builtin;

  /// The passages the note is on; only their references count, not their
  /// note, colour, group or order. Kept apart from [refs] (and under the
  /// JSON key versions before elements read) so those versions still show
  /// the note on its passages.
  final List<StudyPassage> anchors;

  /// The other elements the note is on: never passages. A note has at least
  /// one passage or one of these.
  final List<ElementRef> refs;

  /// Every element the note is on, its passages first.
  List<ElementRef> get elements => [
    for (final a in anchors) ElementRef.passage(a),
    ...refs,
  ];

  /// The first passage the note is on, if it is on any.
  StudyPassage? get anchor => anchors.firstOrNull;

  /// The note's heading, shown above its text and wherever it is listed
  /// (a study's outline); empty for a note written without one, which is
  /// then headed by its first words ([commentaryNoteTitle]).
  final String title;

  /// Markdown.
  final String text;
  final DateTime created;
  final DateTime updated;

  /// Keys this version does not know, kept so that saving does not erase
  /// fields a newer version wrote.
  final Map<String, Object?> extra;

  /// The book the note is first on, or null when it is on no passage.
  int? get bookIndex => anchor?.bookIndex;

  bool onVerse(int book, int chapter, int verse) =>
      anchors.any((a) => a.containsVerse(book, chapter, verse));

  /// Whether the note is on [element]: the same passage, or the same
  /// element of another kind.
  bool onElement(ElementRef element) {
    final passage = element.knownKind == ElementKind.passage
        ? element.passage
        : null;
    if (passage != null) {
      return anchors.any((a) => a.locationKey == passage.locationKey);
    }
    return refs.any((r) => r.key == element.key);
  }

  /// Whether the note is on a word shown in the text: its root, or that
  /// form of it.
  bool onWordOf({
    required String root,
    required String surface,
    required StudyWordLanguage language,
  }) => refs.any(
    (r) => r.isWord(root: root, surface: surface, language: language),
  );

  /// The note's passages that overlap the chapter.
  Iterable<StudyPassage> anchorsIn(int book, int chapter) => anchors.where(
    (a) =>
        a.bookIndex == book && a.chapter <= chapter && a.lastChapter >= chapter,
  );

  /// Whether one of the note's passages overlaps the chapter at all.
  bool inChapter(int book, int chapter) => anchorsIn(book, chapter).isNotEmpty;

  /// The verses of [chapter] where the note's passages start (verse 1 for
  /// one begun in an earlier chapter, or on the whole chapter).
  Iterable<int> startVerses(int book, int chapter) => anchorsIn(
    book,
    chapter,
  ).map((a) => a.wholeChapter || a.chapter < chapter ? 1 : a.verse);

  /// The verse of [chapter] where the note shows in the margin: the first
  /// where one of its passages starts.
  int marginVerse(int book, int chapter) =>
      startVerses(book, chapter).fold(1 << 30, math.min);

  /// Whether a word is in one of the note's phrases.
  bool onWord(int book, int chapter, int verse, int position) => anchors.any(
    (a) => a.isPhrase && a.containsWord(book, chapter, verse, position),
  );

  /// The note with [anchor] added, unless it already has that passage.
  CommentaryNote linkedTo(StudyPassage anchor) =>
      anchors.any((a) => a.locationKey == anchor.locationKey)
      ? this
      : copyWith(anchors: [...anchors, anchor]);

  /// The note with [element] added, unless it is already on it: a passage
  /// among its passages, anything else among its [refs].
  CommentaryNote linkedToElement(ElementRef element) {
    if (onElement(element)) return this;
    final passage = element.knownKind == ElementKind.passage
        ? element.passage
        : null;
    return passage != null
        ? linkedTo(passage)
        : copyWith(refs: [...refs, element]);
  }

  /// Whether the note would still be on something without [element].
  bool canUnlink(ElementRef element) =>
      elements.where((e) => e.key != element.key).isNotEmpty;

  CommentaryNote copyWith({
    List<StudyPassage>? anchors,
    List<ElementRef>? refs,
    String? text,
    String? title,
  }) => CommentaryNote(
    id: id,
    anchors: anchors ?? this.anchors,
    refs: refs ?? this.refs,
    title: title ?? this.title,
    text: text ?? this.text,
    created: created,
    updated: DateTime.now(),
    extra: extra,
    builtin: builtin,
  );

  /// The note on [elements], its passages among [anchors] and the rest
  /// among [refs].
  CommentaryNote withElements(List<ElementRef> elements, {String? text}) {
    final passages = <StudyPassage>[];
    final others = <ElementRef>[];
    for (final e in elements) {
      final p = e.knownKind == ElementKind.passage ? e.passage : null;
      if (p != null) {
        passages.add(p);
      } else {
        others.add(e);
      }
    }
    return copyWith(anchors: passages, refs: others, text: text);
  }

  Map<String, Object?> toJson() => {
    ...extra,
    'anchors': [for (final a in anchors) commentaryAnchorJson(a)],
    if (refs.isNotEmpty) 'refs': [for (final r in refs) r.toJson()],
    if (title.isNotEmpty) 'title': title,
    'text': text,
    'created': created.millisecondsSinceEpoch,
    'updated': updated.millisecondsSinceEpoch,
  };

  static CommentaryNote? fromJson(
    String id,
    Object? value, {
    bool builtin = false,
  }) {
    if (id.isEmpty || value is! Map) return null;
    final stored = value['anchors'];
    final anchors = [
      for (final a in stored is List ? stored : [value['anchor']])
        ?StudyPassage.fromJson(a),
    ];
    final storedRefs = value['refs'];
    final refs = [
      if (storedRefs is List)
        for (final r in storedRefs)
          // A passage is kept among the anchors, never here.
          if (ElementRef.fromJson(r) case final ref?
              when ref.knownKind != ElementKind.passage)
            ref,
    ];
    final text = value['text'];
    if ((anchors.isEmpty && refs.isEmpty) ||
        text is! String ||
        text.trim().isEmpty) {
      return null;
    }
    DateTime time(Object? ms) => ms is int
        ? DateTime.fromMillisecondsSinceEpoch(ms)
        : DateTime.fromMillisecondsSinceEpoch(0);
    return CommentaryNote(
      id: id,
      builtin: builtin,
      anchors: anchors,
      title: value['title'] is String ? (value['title'] as String).trim() : '',
      refs: refs,
      text: text,
      created: time(value['created']),
      updated: time(value['updated'] ?? value['created']),
      extra: {
        for (final entry in value.entries)
          if (entry.key is String &&
              !const {
                'anchor',
                'anchors',
                'refs',
                'text',
                'title',
                'created',
                'updated',
              }.contains(entry.key))
            entry.key as String: entry.value,
      },
    );
  }
}

/// What Haqor's own notes' ids begin with, apart from the reader's.
const builtinCommentaryPrefix = 'haqor:';

/// Only the reference of [anchor], without the study's own fields.
Map<String, Object?> commentaryAnchorJson(StudyPassage anchor) =>
    passageJson(anchor);

/// Bible order, then the first word, then the oldest first; notes on no
/// passage after those, by the kind and label of what they are on.
int compareCommentaryNotes(CommentaryNote a, CommentaryNote b) {
  final x = a.anchor, y = b.anchor;
  if (x == null || y == null) {
    if (x != null) return -1;
    if (y != null) return 1;
    final r = a.refs.first, s = b.refs.first;
    final kinds = (r.knownKind?.index ?? 1 << 20).compareTo(
      s.knownKind?.index ?? 1 << 20,
    );
    if (kinds != 0) return kinds;
    final labels = r.label.compareTo(s.label);
    if (labels != 0) return labels;
  } else {
    for (final (p, q) in [
      (x.bookIndex, y.bookIndex),
      (x.chapter, y.chapter),
      (x.wholeChapter ? 0 : x.verse, y.wholeChapter ? 0 : y.verse),
      (x.startWord ?? -1, y.startWord ?? -1),
    ]) {
      if (p != q) return p.compareTo(q);
    }
  }
  final byCreated = a.created.compareTo(b.created);
  return byCreated != 0 ? byCreated : a.id.compareTo(b.id);
}

/// The commentary notes, shared by every reader tab. Rust keeps them, one
/// row per note, and syncs them; this keeps the copy the app shows, saving
/// each edit at once.
class CommentaryStore extends ChangeNotifier {
  /// [sendRequest], [save] and [delete] let tests replace the native signals.
  CommentaryStore({this.sendRequest, this.save, this.delete});

  final void Function(GetCommentaryNotes request)? sendRequest;
  final void Function(SaveCommentaryNote request)? save;
  final void Function(DeleteCommentaryNote request)? delete;

  final Map<String, CommentaryNote> _notes = {};
  List<CommentaryNote>? _sorted;
  StreamSubscription<RustSignalPack<CommentaryNotes>>? _sub;
  StreamSubscription<RequestFailed>? _failureSub;
  bool _disposed = false;

  // Edits made before Rust's first answer, which that answer predates.
  final Map<String, CommentaryNote?> _early = {};
  bool _answered = false;

  /// Whether Rust has answered with the notes, or failed to: until then
  /// an empty chapter may only be unanswered.
  bool get loaded => _answered;

  /// Every note, in Bible order.
  List<CommentaryNote> get notes => _sorted ??= List.unmodifiable(
    _notes.values.toList()..sort(compareCommentaryNotes),
  );

  CommentaryNote? byId(String? id) => id == null ? null : _notes[id];

  /// The notes on a verse, in order.
  List<CommentaryNote> notesOn(int book, int chapter, int verse) => [
    for (final note in notes)
      if (note.onVerse(book, chapter, verse)) note,
  ];

  /// The notes anywhere in a chapter, in order.
  List<CommentaryNote> notesInChapter(int book, int chapter) => [
    for (final note in notes)
      if (note.inChapter(book, chapter)) note,
  ];

  /// The notes anywhere in the chapters [first] to [last], in order, each
  /// once.
  List<CommentaryNote> notesInChapters(int book, int first, int last) => [
    for (final note in notes)
      if ([
        for (var c = first; c <= last; c++) c,
      ].any((chapter) => note.inChapter(book, chapter)))
        note,
  ];

  /// The notes on an element, in order.
  List<CommentaryNote> notesOnElement(ElementRef element) => [
    for (final note in notes)
      if (note.onElement(element)) note,
  ];

  /// The notes on a word shown in the text: on its root, or on that form.
  List<CommentaryNote> notesOnWord({
    required String root,
    required String surface,
    required StudyWordLanguage language,
  }) => [
    for (final note in notes)
      if (note.onWordOf(root: root, surface: surface, language: language)) note,
  ];

  void start() {
    _sub = CommentaryNotes.rustSignalStream.listen((pack) {
      receive(pack.message.notes, builtin: pack.message.builtin);
    });
    _failureSub = listenForFailure(requestCommentaryNotes, (_) {
      _answered = true;
      _early.clear();
    });
    final request = GetCommentaryNotes();
    final send = sendRequest;
    if (send != null) {
      send(request);
    } else {
      request.sendSignalToRust();
    }
  }

  /// Take Rust's notes in place of the copy kept here.
  @visibleForTesting
  void receive(
    List<CommentaryNoteEntry> entries, {
    List<CommentaryNoteEntry> builtin = const [],
  }) {
    if (_disposed) return;
    _notes.clear();
    for (final (entry, isBuiltin) in [
      for (final e in builtin) (e, true),
      for (final e in entries) (e, false),
    ]) {
      final Object? json;
      try {
        json = jsonDecode(entry.noteJson);
      } on FormatException {
        continue;
      }
      final note = CommentaryNote.fromJson(
        isBuiltin ? '$builtinCommentaryPrefix${entry.id}' : entry.id,
        json,
        builtin: isBuiltin,
      );
      if (note != null) _notes[note.id] = note;
    }
    if (!_answered) {
      _answered = true;
      // Already saved and sent, and newer than this answer.
      for (final MapEntry(:key, :value) in _early.entries) {
        if (value == null) {
          _notes.remove(key);
        } else {
          _notes[key] = value;
        }
      }
      _early.clear();
    }
    _sorted = null;
    notifyListeners();
  }

  /// Add or replace [note]: one of the reader's own, never Haqor's.
  void put(CommentaryNote note) {
    if (note.builtin || note.id.startsWith(builtinCommentaryPrefix)) return;
    _notes[note.id] = note;
    if (!_answered) _early[note.id] = note;
    _sorted = null;
    notifyListeners();
    final request = SaveCommentaryNote(
      id: note.id,
      noteJson: jsonEncode(note.toJson()),
    );
    final save = this.save;
    if (save != null) {
      save(request);
    } else {
      request.sendSignalToRust();
      scheduleProgressSync();
    }
  }

  void remove(String id) {
    if (id.startsWith(builtinCommentaryPrefix)) return;
    if (_notes.remove(id) == null) return;
    if (!_answered) _early[id] = null;
    _sorted = null;
    notifyListeners();
    final request = DeleteCommentaryNote(id: id);
    final delete = this.delete;
    if (delete != null) {
      delete(request);
    } else {
      request.sendSignalToRust();
      scheduleProgressSync();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    _failureSub?.cancel();
    super.dispose();
  }
}

/// A fresh id for a commentary note.
String newCommentaryId() =>
    'c${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';
