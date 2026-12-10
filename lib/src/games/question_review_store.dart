import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../bindings/bindings.dart';
import '../lexicon/haqor_lexicon_store.dart' show LexiconSignOff;
import '../request_failure.dart' show requestTimeout;
import '../tutor/progress_sync.dart' show scheduleProgressSync;

/// One chapter question under review (haqor-core `chapter_quiz`): its JSON
/// as an ordered map, which the editor changes in place and saves in the
/// same order, the chapter it is on, and the text of the verses it cites.
class QuestionDraft {
  QuestionDraft({
    required this.bookName,
    required this.book,
    required this.chapter,
    required this.data,
    required this.verses,
    this.sourceHash = '',
    this.approvedOn,
    List<String> notes = const [],
  }) : notes = List.of(notes);

  factory QuestionDraft.fromSignal(ReviewQuestionText q) => QuestionDraft(
    bookName: q.bookName,
    book: q.book,
    chapter: q.chapter,
    data: _decode(q.json),
    verses: q.verses,
    sourceHash: q.sourceHash,
    approvedOn: q.approvedOn.isEmpty ? null : q.approvedOn,
    notes: q.notes,
  );

  /// The book's abbreviation (`Rom`) and Haqor's number of it.
  final String bookName;
  final int book;
  final int chapter;

  /// The question, in the file's shape (haqor-core `data/GAMES.md`).
  final Map<String, dynamic> data;

  /// The verses it cites, each verse of a run on its own.
  final List<HaqorLexiconVerse> verses;

  /// From the bundled database only: the version a phone review is bound
  /// to, the day this phone approved it, and its review notes.
  final String sourceHash;
  String? approvedOn;
  final List<String> notes;

  /// Whether it has unsaved changes.
  bool dirty = false;

  String get id => data['id'] as String? ?? '';
  String get grade => data['grade'] as String? ?? '';
  String get question => data['question'] as String? ?? '';
  String get answer => data['answer'] as String? ?? '';
  String get note => data['note'] as String? ?? '';
  List<String> get wrong => [
    for (final w in (data['wrong'] as List?) ?? const []) '$w',
  ];
  List<String> get refs => [
    for (final r in (data['refs'] as List?) ?? const []) '$r',
  ];

  /// Whether it is reviewed on a phone, against the bundled database.
  bool get onPhone => sourceHash.isNotEmpty;

  /// Where it stands: a draft, signed off, or signed off and changed since
  /// (`updated` later than `reviewed`).
  LexiconSignOff get signOff {
    if (approvedOn != null) return LexiconSignOff.signedOff;
    if (data['status'] != 'reviewed') return LexiconSignOff.draft;
    final reviewed = data['reviewed'];
    final updated = data['updated'];
    if (reviewed is String &&
        updated is String &&
        updated.compareTo(reviewed) > 0) {
      return LexiconSignOff.changed;
    }
    return LexiconSignOff.signedOff;
  }

  /// The day it was signed off, if it has been.
  String? get signedOffOn =>
      approvedOn ??
      (data['status'] == 'reviewed' && data['reviewed'] is String
          ? data['reviewed'] as String
          : null);

  /// Sign it off on [day] (`YYYY-MM-DD`), or with [day] null put it back to
  /// draft; `reviewed` is kept straight after `status`, where the files have
  /// it.
  void setSignOff(String? day) {
    final entries = data.entries.toList();
    data.clear();
    for (final e in entries) {
      if (e.key == 'reviewed') continue;
      if (e.key == 'status') {
        data['status'] = day == null ? 'draft' : 'reviewed';
        if (day != null) data['reviewed'] = day;
      } else {
        data[e.key] = e.value;
      }
    }
  }

  /// A field set, or the note left out when emptied. A new note goes last,
  /// where the files keep it.
  void set(String key, Object value) {
    if (key == 'note' && value == '') {
      data.remove(key);
    } else {
      data[key] = value;
    }
    dirty = true;
  }

  String encode() => jsonEncode(data);
}

/// What the review page was sent.
@immutable
class QuestionReviewData {
  const QuestionReviewData({
    required this.questions,
    required this.editable,
    required this.dir,
    required this.error,
  });

  final List<QuestionDraft> questions;
  final bool editable;
  final String dir;
  final String error;
}

/// Asks the hub for the chapter questions under review and saves them back.
class QuestionReviewStore {
  QuestionReviewStore({
    void Function(GetQuestionReview)? send,
    void Function(SaveChapterQuestion)? save,
  }) : _send = send ?? ((r) => r.sendSignalToRust()),
       _save = save ?? ((r) => r.sendSignalToRust());

  final void Function(GetQuestionReview) _send;
  final void Function(SaveChapterQuestion) _save;
  static int _nextRequestId = 1;

  Future<QuestionReviewData> load() async {
    final requestId = _nextRequestId++;
    final reply = QuestionReview.rustSignalStream
        .map((pack) => pack.message)
        .firstWhere((m) => m.requestId == requestId)
        .timeout(requestTimeout);
    _send(GetQuestionReview(requestId: requestId));
    final message = await reply;
    return QuestionReviewData(
      questions: message.questions.map(QuestionDraft.fromSignal).toList(),
      editable: message.editable,
      dir: message.dir,
      error: message.error,
    );
  }

  Future<ChapterQuestionSaveStatus> _request(SaveChapterQuestion request) {
    final reply = ChapterQuestionSaveStatus.rustSignalStream
        .map((pack) => pack.message)
        .firstWhere((m) => m.requestId == request.requestId)
        .timeout(requestTimeout);
    _save(request);
    return reply;
  }

  /// Save [q] into its chapter file; the reply says whether every chapter
  /// still checks clean with it, and if not, why.
  Future<ChapterQuestionSaveStatus> save(QuestionDraft q) => _request(
    SaveChapterQuestion(
      requestId: _nextRequestId++,
      action: 'save',
      bookName: q.bookName,
      chapter: q.chapter,
      key: q.id,
      json: q.encode(),
      sourceHash: '',
      note: '',
    ),
  );

  /// On a phone: approve [q] as shown, or with [note] record a review note
  /// on it. Either syncs with progress.
  Future<ChapterQuestionSaveStatus> review(
    QuestionDraft q, {
    String note = '',
  }) async {
    final result = await _request(
      SaveChapterQuestion(
        requestId: _nextRequestId++,
        action: note.isEmpty ? 'approve' : 'note',
        bookName: q.bookName,
        chapter: q.chapter,
        key: q.id,
        json: '',
        sourceHash: q.sourceHash,
        note: note,
      ),
    );
    if (result.success) scheduleProgressSync();
    return result;
  }
}

Map<String, dynamic> _decode(String json) {
  final decoded = jsonDecode(json);
  return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
}
