import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../bindings/bindings.dart';
import '../request_failure.dart' show requestTimeout;
import '../tutor/progress_sync.dart' show scheduleProgressSync;

/// A verse an entry cites, with its text, as the hub sends it.
@immutable
class LexiconVerse {
  const LexiconVerse({
    required this.reference,
    required this.book,
    required this.chapter,
    required this.verse,
    required this.original,
    required this.english,
    this.peshitta = '',
  });

  /// As the entry writes it: `Gen.2.7`.
  final String reference;

  /// Haqor's book number (1-based), chapter and verse.
  final int book;
  final int chapter;
  final int verse;

  /// The Hebrew, or in the New Testament the Greek.
  final String original;
  final String english;

  /// In the New Testament, the Peshitta in Hebrew letters; empty in the Old.
  final String peshitta;
}

/// One Haqor lexicon entry under review: its JSON as an ordered map, which
/// the editor changes in place and saves in the same order, and the verses it
/// cites.
class LexiconEntryDraft {
  LexiconEntryDraft({
    required this.id,
    required this.data,
    required this.verses,
    this.mobileSourceHash = '',
    this.mobileApprovedOn,
    List<Map<String, dynamic>> mobileNotes = const [],
    this.support = const [],
    this.uses = 0,
    this.names = const [],
    this.nameRoots = const [],
    this.proseRoots = const [],
  }) : mobileNotes = List.of(mobileNotes);

  factory LexiconEntryDraft.fromSignal(HaqorLexiconEntryText entry) {
    final data = _decode(entry.json);
    final mobile = _takeMobile(data);
    return LexiconEntryDraft(
      id: entry.id,
      data: data,
      verses: _verses(entry.verses),
      mobileSourceHash: mobile.$1,
      mobileApprovedOn: mobile.$2,
      mobileNotes: mobile.$3,
      support: _support(entry.support),
      uses: entry.uses,
      names: entry.names.map(LexiconEntryDraft.fromName).toList(),
      proseRoots: entry.proseRoots,
    );
  }

  /// A name entry (haqor-core `data/lexicon/names`).
  factory LexiconEntryDraft.fromName(HaqorLexiconNameText name) {
    final data = _decode(name.json);
    final mobile = _takeMobile(data);
    return LexiconEntryDraft(
      id: name.id,
      data: data,
      verses: _verses(name.verses),
      mobileSourceHash: mobile.$1,
      mobileApprovedOn: mobile.$2,
      mobileNotes: mobile.$3,
      uses: name.uses,
      nameRoots: name.roots,
      proseRoots: name.proseRoots,
    );
  }

  final String id;

  /// The entry, in the schema's shape (haqor-core `data/lexicon/README.md`).
  final Map<String, dynamic> data;
  final String mobileSourceHash;
  String? mobileApprovedOn;
  final List<Map<String, dynamic>> mobileNotes;

  /// The verses the entry cites, by reference.
  final Map<String, LexiconVerse> verses;

  /// Each word's evidence counted, in the order of its words (haqor-core's
  /// `WordSupport`): uses, verses, cognates for and against, kin. As the
  /// entry was when read; edits do not recount it.
  final List<Map<String, dynamic>> support;

  /// How often its words, or for a name the name, are used in the Hebrew
  /// Bible, as the entry was when read.
  final int uses;

  /// For a root entry, the name entries formed from it, which link back to it.
  final List<LexiconEntryDraft> names;

  /// For a name entry, every root it is formed from with the root entry each
  /// leads to, as the hub resolved them; empty where it only listed the name
  /// (see [needsDetail]).
  final List<HaqorLexiconNameRoot> nameRoots;

  /// The other roots its prose names, as written there, each with the root
  /// entry it links to, as the hub resolved them when the entry was read.
  final List<HaqorLexiconNameRoot> proseRoots;

  /// For a name entry, its roots in order (`root`, then `additional_roots`):
  /// [nameRoots] where the hub sent them, else read from the JSON, with only
  /// the first linked (to `entry`) and no glosses.
  List<HaqorLexiconNameRoot> get formedFrom {
    if (nameRoots.isNotEmpty) return nameRoots;
    final root = data['root'];
    if (root is! String || root.isEmpty) return const [];
    final entry = data['entry'];
    return [
      HaqorLexiconNameRoot(
        root: root,
        entryId: entry is String ? entry : '',
        gloss: '',
      ),
      for (final other in (data['additional_roots'] as List?) ?? const [])
        if (other is String)
          HaqorLexiconNameRoot(root: other, entryId: '', gloss: ''),
    ];
  }

  /// Whether this name entry came only as a listing under a root (no cited
  /// verses or resolved roots), so its own page must fetch the rest.
  bool get needsDetail =>
      isName &&
      (verses.isEmpty ||
          (nameRoots.isEmpty && ((data['root'] as String?) ?? '').isNotEmpty));

  /// Whether this is a name entry rather than a root's: it names people and
  /// has no words.
  bool get isName => data.containsKey('people') && !data.containsKey('words');

  /// Whether it has unsaved changes.
  bool dirty = false;

  /// How many words a root's entry has; a name entry has none.
  int get wordCount => switch (data['words']) {
    final List<dynamic> words => words.length,
    _ => 0,
  };

  /// How many doctrine entries it has, each a key passage to check with
  /// care; a name entry has none.
  int get doctrineCount => switch (data['doctrine']) {
    final List<dynamic> doctrine => doctrine.length,
    _ => 0,
  };

  /// How many cognates it lists in the other languages; for a name entry,
  /// the root's cognates it names (`cognate_ids`).
  int get cognateCount => switch (data[isName ? 'cognate_ids' : 'cognates']) {
    final List<dynamic> cognates => cognates.length,
    _ => 0,
  };

  /// How many older roots its one spelling stands for: its `origins` where
  /// it lists them, else one.
  int get originCount => switch (data['origins']) {
    final List<dynamic> origins when origins.isNotEmpty => origins.length,
    _ => 1,
  };

  /// The verses its words cite, counted once per word (from [support]).
  int get citedVerses => support.fold(
    0,
    (sum, word) => sum + ((word['cited'] as num?)?.toInt() ?? 0),
  );

  /// How well its words' meanings are supported, judged from [support] as
  /// the entry was read.
  LexiconEvidence get evidence {
    if (support.isEmpty) return LexiconEvidence.unknown;
    var strong = true;
    for (final word in support) {
      final defining = (word['defining'] as num?)?.toInt() ?? 0;
      final cognates = word['cognates'];
      final balance = cognates is Map
          ? (cognates['balance'] as num?)?.toInt() ?? 0
          : 0;
      if (defining == 0 || balance < 0) return LexiconEvidence.weak;
      if (balance == 0) strong = false;
    }
    return strong ? LexiconEvidence.strong : LexiconEvidence.mixed;
  }

  /// Where the entry stands in review: a draft, signed off, or signed off
  /// and changed since (`updated` later than the `reviewed` date).
  LexiconSignOff get signOff {
    if (mobileApprovedOn != null) return LexiconSignOff.signedOff;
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

  /// The day it was signed off, `YYYY-MM-DD`, if it has been.
  String? get signedOffOn =>
      mobileApprovedOn ??
      (data['status'] == 'reviewed' && data['reviewed'] is String
          ? data['reviewed'] as String
          : null);

  /// Sign the entry off on [day] (`YYYY-MM-DD`), or with [day] null put it
  /// back to draft. `reviewed` is kept straight after `status`, where the
  /// files have it.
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

  /// The JSON the editor saves: two-space indentation, keys in the order the
  /// file has them, as `jq .` writes it.
  String encode() => const JsonEncoder.withIndent('  ').convert(data);
}

/// What the review page was sent.
@immutable
class LexiconReview {
  const LexiconReview({
    required this.entries,
    required this.editable,
    required this.dir,
    required this.error,
  });

  final List<LexiconEntryDraft> entries;
  final bool editable;
  final String dir;
  final String error;
}

/// The ids of the entries bearing on one chapter, root entries and name
/// entries apart, as their ids can be the same.
@immutable
class LexiconChapterEntries {
  const LexiconChapterEntries({required this.roots, required this.names});

  final Set<String> roots;
  final Set<String> names;

  bool holds(LexiconEntryDraft entry) =>
      (entry.isName ? names : roots).contains(entry.id);
}

/// Asks the hub for the lexicon under review and saves entries back.
class HaqorLexiconStore {
  HaqorLexiconStore({
    void Function(GetHaqorLexicon)? send,
    void Function(SaveHaqorLexiconEntry)? save,
  }) : _send = send ?? ((r) => r.sendSignalToRust()),
       _save = save ?? ((r) => r.sendSignalToRust());

  final void Function(GetHaqorLexicon) _send;
  final void Function(SaveHaqorLexiconEntry) _save;
  static int _nextRequestId = 1;

  /// The entries, fresh from the review directory.
  Future<LexiconReview> load() async {
    final requestId = _nextRequestId++;
    final reply = HaqorLexicon.rustSignalStream
        .map((pack) => pack.message)
        .firstWhere((m) => m.requestId == requestId)
        .timeout(requestTimeout);
    _send(GetHaqorLexicon(requestId: requestId, entryId: '', isName: false));
    final message = await reply;
    return LexiconReview(
      entries: [
        ...message.entries.map(LexiconEntryDraft.fromSignal),
        ...message.names.map(LexiconEntryDraft.fromName),
      ],
      editable: message.editable,
      dir: message.dir,
      error: message.error,
    );
  }

  /// The entries bearing on [chapter] of Haqor's [book] (1-based): those
  /// whose words, or for a name entry the name, are used there, or that cite
  /// a verse of it.
  Future<LexiconChapterEntries> chapterEntries(int book, int chapter) async {
    final requestId = _nextRequestId++;
    final reply = HaqorLexiconChapter.rustSignalStream
        .map((pack) => pack.message)
        .firstWhere((m) => m.requestId == requestId)
        .timeout(requestTimeout);
    GetHaqorLexiconChapter(
      requestId: requestId,
      book: book,
      chapter: chapter,
    ).sendSignalToRust();
    final message = await reply;
    if (message.error.isNotEmpty) throw StateError(message.error);
    return LexiconChapterEntries(
      roots: message.entries.toSet(),
      names: message.names.toSet(),
    );
  }

  /// Fetch the selected entry's evidence and cited verses on demand.
  Future<LexiconEntryDraft> loadEntry(LexiconEntryDraft entry) async {
    final requestId = _nextRequestId++;
    final reply = HaqorLexicon.rustSignalStream
        .map((pack) => pack.message)
        .firstWhere((m) => m.requestId == requestId)
        .timeout(requestTimeout);
    _send(
      GetHaqorLexicon(
        requestId: requestId,
        entryId: entry.id,
        isName: entry.isName,
      ),
    );
    final message = await reply;
    if (message.error.isNotEmpty) throw StateError(message.error);
    if (entry.isName && message.names.isNotEmpty) {
      return LexiconEntryDraft.fromName(message.names.single);
    }
    if (!entry.isName && message.entries.isNotEmpty) {
      return LexiconEntryDraft.fromSignal(message.entries.single);
    }
    throw StateError('No details returned for ${entry.id}');
  }

  /// Save [entry]; the reply says whether the whole lexicon still checks
  /// clean with it, and if not, why.
  Future<HaqorLexiconSaveStatus> save(LexiconEntryDraft entry) async {
    final reply = HaqorLexiconSaveStatus.rustSignalStream
        .map((pack) => pack.message)
        .firstWhere((m) => m.id == entry.id)
        .timeout(requestTimeout);
    _save(SaveHaqorLexiconEntry(id: entry.id, json: entry.encode()));
    return reply;
  }

  /// Record a decision against the exact bundled entry shown on the phone.
  Future<HaqorLexiconSaveStatus> saveMobileReview(
    LexiconEntryDraft entry, {
    required String targetKind,
    String targetKey = '',
    String note = '',
    bool approved = false,
  }) async {
    if (entry.mobileSourceHash.isEmpty) {
      throw StateError('This entry is not available for mobile review');
    }
    final id = 'mobile-review:${entry.id}';
    final reply = HaqorLexiconSaveStatus.rustSignalStream
        .map((pack) => pack.message)
        .firstWhere((message) => message.id == id)
        .timeout(requestTimeout);
    _save(
      SaveHaqorLexiconEntry(
        id: id,
        json: jsonEncode({
          'entryId': entry.id,
          'isName': entry.isName,
          'sourceHash': entry.mobileSourceHash,
          'targetKind': targetKind,
          'targetKey': targetKey,
          'note': note,
          'approved': approved,
        }),
      ),
    );
    final result = await reply;
    if (result.success) scheduleProgressSync();
    return result;
  }
}

Map<String, dynamic> _decode(String json) {
  final decoded = jsonDecode(json);
  return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
}

(String, String?, List<Map<String, dynamic>>) _takeMobile(
  Map<String, dynamic> data,
) {
  final hash = data.remove('_mobileSourceHash');
  final approved = data.remove('_mobileApprovedOn');
  final notes = data.remove('_mobileNotes');
  return (
    hash is String ? hash : '',
    approved is String ? approved : null,
    notes is List ? notes.whereType<Map<String, dynamic>>().toList() : [],
  );
}

Map<String, LexiconVerse> _verses(List<HaqorLexiconVerse> verses) => {
  for (final v in verses)
    v.reference: LexiconVerse(
      reference: v.reference,
      book: v.book,
      chapter: v.chapter,
      verse: v.verse,
      original: v.original,
      english: v.english,
      peshitta: v.peshitta,
    ),
};

List<Map<String, dynamic>> _support(String json) {
  if (json.isEmpty) return const [];
  final decoded = jsonDecode(json);
  if (decoded is! List) return const [];
  return [
    for (final word in decoded)
      if (word is Map<String, dynamic>) word,
  ];
}

/// How well an entry's words are supported, over all its words.
enum LexiconEvidence {
  /// Every word has a verse fixing its meaning and cognates on balance
  /// sharing it.
  strong,

  /// Every word has a verse fixing its meaning and no cognates against it,
  /// but some have none for it either.
  mixed,

  /// Some word has no verse fixing its meaning, or cognates on balance
  /// against it.
  weak,

  /// Not counted: a name entry, or one whose evidence was not sent.
  unknown,
}

/// Where a lexicon entry stands in review.
enum LexiconSignOff {
  /// Not signed off.
  draft,

  /// Signed off, and unchanged since.
  signedOff,

  /// Signed off, then changed: to be looked at again.
  changed;

  /// Whether the entry still wants a reviewer's sign-off.
  bool get toReview => this != signedOff;
}
