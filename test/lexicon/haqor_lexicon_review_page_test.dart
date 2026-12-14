import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/lexicon/haqor_lexicon_review_page.dart';
import 'package:haqor/src/lexicon/haqor_lexicon_store.dart';

String _json(String id, String root, String gloss, String status) =>
    '''
{
  "id": "$id",
  "root": "$root",
  "status": "$status",
  ${status == 'reviewed' ? '"reviewed": "2026-11-01",' : ''}
  "created": "${id == 'amar'
        ? '2026-11-01'
        : id == 'changed'
        ? '2026-11-02'
        : '2026-11-03'}",
  "updated": "${id == 'changed' ? '2026-11-05' : '2026-11-01'}",
  "gloss": "$gloss",
  "summary": "A summary.",
  ${id == 'amar' ? '"doctrine": [{}, {}, {}], "cognates": [${List.filled(12, '{}').join(', ')}],' : ''}
  ${id == 'changed' ? '"origins": [{}, {}],' : ''}
  "words": []
}
''';

/// The entries' evidence counted: amar's is weak (no verse fixes its
/// meaning) and the most to check, ashar's strong and the least, changed's
/// mixed (no cognates either way).
const _support = <String, List<Map<String, dynamic>>>{
  'amar': [
    {
      'cited': 9,
      'defining': 0,
      'cognates': {'balance': 1},
    },
  ],
  'ashar': [
    {
      'cited': 1,
      'defining': 1,
      'cognates': {'balance': 1},
    },
  ],
  'changed': [
    {
      'cited': 4,
      'defining': 2,
      'cognates': {'balance': 0},
    },
  ],
};

/// Serves three entries (one draft, one signed off, one changed since its
/// sign-off) and records what is saved.
class _FakeStore extends HaqorLexiconStore {
  _FakeStore({
    this.accept = true,
    this.includeName = false,
    this.includeSharedName = false,
    this.extraNames = 0,
  });

  final bool accept;
  final bool includeName;

  /// How many more names `changed` has, besides Shiphrah; every other one
  /// signed off.
  final int extraNames;

  /// Adds a name entry with the same id as the `amar` root entry.
  final bool includeSharedName;
  final saved = <String, Map<String, dynamic>>{};
  final loaded = <String>[];

  /// A name entry, formed from the root of `changed`.
  LexiconEntryDraft _shifrah() => LexiconEntryDraft(
    id: 'shifrah',
    data: {
      'id': 'shifrah',
      'name': 'שִׁפְרָה',
      'english': 'Shiphrah',
      'root': 'דבר',
      'entry': 'changed',
      'people': <String>[],
      'status': 'draft',
      'created': '2026-11-04',
      'updated': '2026-11-02',
      'gloss': 'midwife',
      'summary': 'A summary.',
    },
    verses: const {},
  );

  /// One of the [extraNames], also formed from the root of `changed`.
  LexiconEntryDraft _extraName(int i) => LexiconEntryDraft(
    id: 'name$i',
    data: {
      'id': 'name$i',
      'name': 'שֵׁם',
      'english': 'Name $i',
      'root': 'דבר',
      'entry': 'changed',
      'people': <String>[],
      'status': i.isEven ? 'reviewed' : 'draft',
      if (i.isEven) 'reviewed': '2026-11-03',
      'created': '2026-11-01',
      'updated': '2026-11-02',
      'gloss': 'a name',
      'summary': 'A summary.',
    },
    verses: const {},
  );

  @override
  Future<LexiconReview> load() async => LexiconReview(
    entries: [
      for (final (id, root, gloss, status) in [
        ('amar', 'אמר', 'say, speak', 'draft'),
        ('ashar', 'אשׁר', 'right path', 'reviewed'),
        ('changed', 'דבר', 'word', 'reviewed'),
      ])
        LexiconEntryDraft(
          id: id,
          data:
              jsonDecode(
                    saved[id] == null
                        ? _json(id, root, gloss, status)
                        : jsonEncode(saved[id]),
                  )
                  as Map<String, dynamic>,
          verses: const {},
          uses: const {'amar': 5000, 'changed': 1000}[id] ?? 100,
          support: _support[id]!,
          names: includeName && id == 'changed'
              ? [_shifrah(), for (var i = 0; i < extraNames; i++) _extraName(i)]
              : const [],
        ),
      if (includeName) _shifrah(),
      if (includeName)
        for (var i = 0; i < extraNames; i++) _extraName(i),
      if (includeSharedName)
        LexiconEntryDraft(
          id: 'amar',
          data: {
            'id': 'amar',
            'name': 'אִמֵּר',
            'people': <String>[],
            'status': 'draft',
            'created': '2026-11-04',
            'updated': '2026-11-02',
            'gloss': 'Immer',
            'summary': 'A summary.',
          },
          verses: const {},
        ),
    ],
    editable: true,
    dir: '/lexicon',
    error: '',
  );

  /// The chapters asked about, as (book, chapter).
  final chapters = <(int, int)>[];

  /// Genesis 2 bears on `ashar` and `changed`, and on the name Shiphrah.
  @override
  Future<LexiconChapterEntries> chapterEntries(int book, int chapter) async {
    chapters.add((book, chapter));
    return const LexiconChapterEntries(
      roots: {'ashar', 'changed'},
      names: {'shifrah'},
    );
  }

  @override
  Future<LexiconEntryDraft> loadEntry(LexiconEntryDraft entry) async {
    loaded.add(entry.id);
    return entry;
  }

  @override
  Future<HaqorLexiconSaveStatus> save(LexiconEntryDraft entry) async {
    if (accept) saved[entry.id] = jsonDecode(entry.encode());
    return HaqorLexiconSaveStatus(
      id: entry.id,
      success: accept,
      message: accept ? 'Saved' : 'Refused: bad entry',
    );
  }
}

class _MobileStore extends HaqorLexiconStore {
  final decisions = <(String, String, String, bool)>[];

  LexiconEntryDraft entry() => LexiconEntryDraft(
    id: 'anan',
    data: {
      'id': 'anan',
      'root': 'עננ',
      'status': 'draft',
      'updated': '2026-11-01',
      'gloss': 'cloud',
      'summary': 'A cloud.',
      'words': [
        {
          'lemma': 'עָנָן',
          'pos': 'noun',
          'gloss': 'cloud',
          'senses': [
            {
              'gloss': 'cloud',
              'definition': 'A cloud in the sky.',
              'evidence': [],
            },
          ],
        },
      ],
      'doctrine': [],
    },
    verses: const {},
    mobileSourceHash: 'a' * 64,
  );

  @override
  Future<LexiconReview> load() async => LexiconReview(
    entries: [entry()],
    editable: false,
    dir: 'bundled database',
    error: '',
  );

  @override
  Future<LexiconEntryDraft> loadEntry(LexiconEntryDraft entry) async => entry;

  @override
  Future<HaqorLexiconSaveStatus> saveMobileReview(
    LexiconEntryDraft entry, {
    required String targetKind,
    String targetKey = '',
    String note = '',
    bool approved = false,
  }) async {
    decisions.add((targetKind, targetKey, note, approved));
    return HaqorLexiconSaveStatus(
      id: 'mobile-review:${entry.id}',
      success: true,
      message: 'Saved',
    );
  }
}

Future<void> _pump(
  WidgetTester tester,
  HaqorLexiconStore store, {
  LexiconEntryDraft? initialEntry,
  LexiconReaderChapter? readerChapter,
}) async {
  tester.view.physicalSize = const Size(1400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: HaqorLexiconReviewPage(
        store: store,
        today: () => '2026-11-08',
        initialEntry: initialEntry,
        readerChapter: readerChapter,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _listed(String id, {bool name = false}) =>
    find.byKey(ValueKey('lexicon-entry-${name ? 'name' : 'root'}:$id'));

void main() {
  testWidgets('phone approval records a decision without editing entry JSON', (
    tester,
  ) async {
    final store = _MobileStore();
    await _pump(tester, store);
    expect(
      find.byKey(const ValueKey('lexicon-mobile-approve')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('lexicon-mobile-approve')));
    await tester.pumpAndSettle();
    expect(store.decisions, [('entry', '', '', true)]);
    expect(find.text('Approved'), findsOneWidget);
  });

  testWidgets('phone note on an unnamed sense is attached to that sense', (
    tester,
  ) async {
    final store = _MobileStore();
    await _pump(tester, store);
    await tester.tap(find.text('Words (1)'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Note on sense'));
    await tester.tap(find.text('Note on sense'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Check the verse');
    await tester.tap(find.text('Save note'));
    await tester.pumpAndSettle();
    expect(store.decisions, [
      ('sense', '/words/0/senses/0', 'Check the verse', false),
    ]);
    expect(find.text('Review notes (1)'), findsOneWidget);
  });

  testWidgets('loads details for the selected entry once', (tester) async {
    final store = _FakeStore();
    await _pump(tester, store);
    expect(store.loaded, ['amar']);

    await tester.tap(_listed('changed'));
    await tester.pumpAndSettle();
    await tester.tap(_listed('amar'));
    await tester.pumpAndSettle();
    expect(store.loaded, ['amar', 'changed']);
  });

  testWidgets('opens on the entries still to review, and filters', (
    tester,
  ) async {
    await _pump(tester, _FakeStore());

    expect(find.text('To review 2'), findsOneWidget);
    expect(find.text('Signed off 1'), findsOneWidget);
    expect(find.text('All 3'), findsOneWidget);
    expect(_listed('amar'), findsOneWidget);
    expect(_listed('changed'), findsOneWidget);
    expect(_listed('ashar'), findsNothing);
    expect(find.text('Changed since sign-off'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('lexicon-filter-signedOff')));
    await tester.pumpAndSettle();
    expect(_listed('ashar'), findsOneWidget);
    expect(_listed('amar'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('lexicon-filter-all')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('lexicon-review-search')),
      'path',
    );
    await tester.pumpAndSettle();
    expect(_listed('ashar'), findsOneWidget);
    expect(_listed('amar'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('lexicon-review-clear-search')));
    await tester.pumpAndSettle();
    expect(_listed('ashar'), findsOneWidget);
    expect(_listed('amar'), findsOneWidget);
    expect(_listed('changed'), findsOneWidget);
  });

  testWidgets('opens on the entry it was linked from, widening the list', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeStore(),
      initialEntry: LexiconEntryDraft(
        id: 'ashar',
        data: const {},
        verses: const {},
      ),
    );
    // ashar is signed off, so the list opens on every entry, not those to
    // review, and the page on ashar.
    expect(_listed('ashar'), findsOneWidget);
    expect(_listed('amar'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('lexicon-sign-off-chip')),
        matching: find.text('Signed off 2026-11-01'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('filters by entry type and sorts by creation and update date', (
    tester,
  ) async {
    await _pump(tester, _FakeStore(includeName: true));
    await tester.tap(find.byKey(const ValueKey('lexicon-filter-all')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('lexicon-entry-type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Names').last);
    await tester.pumpAndSettle();
    expect(_listed('shifrah', name: true), findsOneWidget);
    expect(_listed('amar'), findsNothing);
    expect(find.text('Lexicon: shifrah'), findsOneWidget);
    // The name's root, which the filter leaves out, heads it faintly.
    expect(_listed('changed'), findsNothing);
    expect(
      find.byKey(const ValueKey('lexicon-group-root:changed')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('lexicon-entry-type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All types').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('lexicon-sort-order')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Date created').last);
    await tester.pumpAndSettle();
    // The newest, shifrah, brings its root up with it, just above it.
    expect(
      find.byKey(const ValueKey('lexicon-group-root:changed')),
      findsNothing,
    );
    expect(
      tester.getTopLeft(_listed('changed')).dy,
      lessThan(tester.getTopLeft(_listed('shifrah', name: true)).dy),
    );
    expect(
      tester.getTopLeft(_listed('shifrah', name: true)).dy,
      lessThan(tester.getTopLeft(_listed('ashar')).dy),
    );
    expect(
      tester.getTopLeft(_listed('ashar')).dy,
      lessThan(tester.getTopLeft(_listed('amar')).dy),
    );

    await tester.tap(find.byKey(const ValueKey('lexicon-sort-order')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Last updated').last);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(_listed('changed')).dy,
      lessThan(tester.getTopLeft(_listed('shifrah', name: true)).dy),
    );
  });

  testWidgets('sorts by how often the entries are used, by default', (
    tester,
  ) async {
    await _pump(tester, _FakeStore());
    await tester.tap(find.byKey(const ValueKey('lexicon-filter-all')));
    await tester.pumpAndSettle();

    double top(String id) => tester.getTopLeft(_listed(id)).dy;
    expect(top('amar'), lessThan(top('changed')));
    expect(top('changed'), lessThan(top('ashar')));
    expect(find.textContaining('5000 uses'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('lexicon-sort-order')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alphabetical').last);
    await tester.pumpAndSettle();
    expect(top('amar'), lessThan(top('ashar')));
    expect(top('ashar'), lessThan(top('changed')));
    expect(find.textContaining('5000 uses'), findsNothing);
  });

  testWidgets('filters by evidence and size, and sorts quickest first', (
    tester,
  ) async {
    await _pump(tester, _FakeStore());
    await tester.tap(find.byKey(const ValueKey('lexicon-filter-all')));
    await tester.pumpAndSettle();
    double top(String id) => tester.getTopLeft(_listed(id)).dy;

    await tester.tap(find.byKey(const ValueKey('lexicon-sort-order')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quickest to review').last);
    await tester.pumpAndSettle();
    expect(top('ashar'), lessThan(top('changed')));
    expect(top('changed'), lessThan(top('amar')));
    expect(find.textContaining('0 words, strong'), findsOneWidget);

    for (final (label, id) in [
      ('Strong', 'ashar'),
      ('Mixed', 'changed'),
      ('Weak', 'amar'),
    ]) {
      await tester.tap(find.byKey(const ValueKey('lexicon-evidence')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      expect(_listed(id), findsOneWidget, reason: label);
      expect(
        find.byKey(const ValueKey('lexicon-review-count')),
        findsOneWidget,
      );
      expect(find.text('1 of 3 entries'), findsOneWidget, reason: label);
    }

    await tester.tap(find.byKey(const ValueKey('lexicon-evidence')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Any evidence').last);
    await tester.pumpAndSettle();
    // None of the fake entries has words, so each counts as small.
    await tester.tap(find.byKey(const ValueKey('lexicon-size')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5+ words').last);
    await tester.pumpAndSettle();
    expect(find.text('0 of 3 entries'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('lexicon-size')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 word').last);
    await tester.pumpAndSettle();
    expect(find.text('3 of 3 entries'), findsOneWidget);
  });

  testWidgets('filters by how many doctrine entries and cognates', (
    tester,
  ) async {
    await _pump(tester, _FakeStore());
    await tester.tap(find.byKey(const ValueKey('lexicon-filter-all')));
    await tester.pumpAndSettle();

    Future<void> pick(String key, String label) async {
      await tester.tap(find.byKey(ValueKey(key)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    // amar has three doctrine entries and twelve cognates; the rest none.
    expect(
      find.textContaining('3 doctrine · 12 cognates · say, speak'),
      findsOneWidget,
    );
    expect(find.textContaining('doctrine ·'), findsOneWidget);
    await pick('lexicon-doctrine', '3–4');
    expect(find.text('1 of 3 entries'), findsOneWidget);
    expect(_listed('amar'), findsOneWidget);
    await pick('lexicon-doctrine', '5+');
    expect(find.text('0 of 3 entries'), findsOneWidget);
    await pick('lexicon-doctrine', 'No doctrine');
    expect(find.text('2 of 3 entries'), findsOneWidget);
    expect(_listed('amar'), findsNothing);
    await pick('lexicon-doctrine', 'Any doctrine');

    await pick('lexicon-cognates', '10+');
    expect(find.text('1 of 3 entries'), findsOneWidget);
    expect(_listed('amar'), findsOneWidget);
    await pick('lexicon-cognates', 'No cognates');
    expect(find.text('2 of 3 entries'), findsOneWidget);
    await pick('lexicon-cognates', 'Any cognates');

    // changed's spelling stands for two older roots; the rest for one.
    await pick('lexicon-origins', '2 roots');
    expect(find.text('1 of 3 entries'), findsOneWidget);
    expect(_listed('changed'), findsOneWidget);
    await pick('lexicon-origins', '3+ roots');
    expect(find.text('0 of 3 entries'), findsOneWidget);
    await pick('lexicon-origins', 'One root');
    expect(find.text('2 of 3 entries'), findsOneWidget);
  });

  test('counts an entry\'s doctrine and cognates', () {
    final root = LexiconEntryDraft(
      id: 'x',
      data: {
        'words': [{}],
        'doctrine': [{}, {}],
        'cognates': [{}, {}, {}],
      },
      verses: const {},
    );
    expect(root.doctrineCount, 2);
    expect(root.cognateCount, 3);
    final name = LexiconEntryDraft(
      id: 'n',
      data: {
        'people': <String>[],
        'cognate_ids': ['a'],
      },
      verses: const {},
    );
    expect(name.doctrineCount, 0);
    expect(name.cognateCount, 1);
  });

  test('counts an entry\'s words and judges its evidence', () {
    LexiconEntryDraft draft(List<Map<String, dynamic>> support) =>
        LexiconEntryDraft(
          id: 'x',
          data: {
            'words': [{}, {}],
          },
          verses: const {},
          support: support,
        );
    Map<String, dynamic> word(int defining, int balance) => {
      'cited': 3,
      'defining': defining,
      'cognates': {'balance': balance},
    };
    expect(draft(const []).wordCount, 2);
    expect(draft(const []).evidence, LexiconEvidence.unknown);
    expect(draft([word(1, 1), word(2, 2)]).evidence, LexiconEvidence.strong);
    expect(draft([word(1, 1), word(2, 0)]).evidence, LexiconEvidence.mixed);
    expect(draft([word(1, 1), word(0, 2)]).evidence, LexiconEvidence.weak);
    expect(draft([word(1, -1), word(1, 2)]).evidence, LexiconEvidence.weak);
    expect(draft([word(1, 1), word(1, 1)]).citedVerses, 6);
  });

  testWidgets('counts the entries the filters leave, and narrows them', (
    tester,
  ) async {
    await _pump(tester, _FakeStore(includeName: true));
    String count() => tester
        .widget<Text>(find.byKey(const ValueKey('lexicon-review-count')))
        .data!;
    expect(count(), '3 of 4 entries');

    await tester.tap(find.byKey(const ValueKey('lexicon-filter-all')));
    await tester.pumpAndSettle();
    expect(count(), '4 of 4 entries');

    await tester.tap(find.byKey(const ValueKey('lexicon-show-only')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Changed since sign-off').last);
    await tester.pumpAndSettle();
    expect(count(), '1 of 4 entries');
    expect(_listed('changed'), findsOneWidget);
    expect(_listed('amar'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('lexicon-show-only')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not used in scripture').last);
    await tester.pumpAndSettle();
    expect(count(), '1 of 4 entries');
    expect(_listed('shifrah', name: true), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('lexicon-review-search')),
      'nothing like this',
    );
    await tester.pumpAndSettle();
    expect(count(), '0 of 4 entries');
    expect(find.text('No entries match.'), findsOneWidget);
  });

  testWidgets('narrows the list to the entries in the reader\'s chapter', (
    tester,
  ) async {
    final store = _FakeStore(includeName: true);
    await _pump(tester, store);
    expect(store.chapters, isEmpty);
    expect(find.byKey(const ValueKey('lexicon-filter-chapter')), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await _pump(
      tester,
      store,
      readerChapter: (book: 1, chapter: 2, label: 'Genesis 2'),
    );
    expect(store.chapters, [(1, 2)]);
    expect(find.text('In Genesis 2 3'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('lexicon-filter-all')));
    await tester.pumpAndSettle();
    expect(_listed('amar'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('lexicon-filter-chapter')));
    await tester.pumpAndSettle();
    expect(_listed('amar'), findsNothing);
    expect(_listed('ashar'), findsOneWidget);
    expect(_listed('changed'), findsOneWidget);
    expect(_listed('shifrah', name: true), findsOneWidget);

    // With the other filters: only the chapter's entries still to review.
    await tester.tap(find.byKey(const ValueKey('lexicon-filter-toReview')));
    await tester.pumpAndSettle();
    expect(_listed('ashar'), findsNothing);
    expect(_listed('changed'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('lexicon-filter-chapter')));
    await tester.pumpAndSettle();
    expect(_listed('amar'), findsOneWidget);
  });

  testWidgets('tapping the id in the title copies it', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await _pump(tester, _FakeStore());
    await tester.tap(find.byKey(const ValueKey('lexicon-copy-id')));
    await tester.pumpAndSettle();
    expect(copied, 'amar');
    expect(find.text('Copied amar'), findsOneWidget);
  });

  testWidgets('a name and a root entry may share an id', (tester) async {
    await _pump(tester, _FakeStore(includeSharedName: true));
    await tester.tap(find.byKey(const ValueKey('lexicon-filter-all')));
    await tester.pumpAndSettle();
    expect(_listed('amar'), findsOneWidget);
    expect(_listed('amar', name: true), findsOneWidget);

    await tester.tap(_listed('amar', name: true));
    await tester.pumpAndSettle();
    await tester.tap(_listed('amar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('lexicon-sort-order')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Last updated').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a changed entry is marked as changed since sign-off', (
    tester,
  ) async {
    await _pump(tester, _FakeStore());
    await tester.tap(_listed('changed'));
    await tester.pumpAndSettle();
    expect(find.text('Changed since sign-off'), findsOneWidget);
    expect(find.byKey(const ValueKey('lexicon-sign-off')), findsOneWidget);
  });

  testWidgets('signs an entry off and saves it, dated, in place', (
    tester,
  ) async {
    final store = _FakeStore();
    await _pump(tester, store);

    expect(find.text('Draft'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('lexicon-sign-off')));
    await tester.pumpAndSettle();

    final saved = store.saved['amar']!;
    expect(saved['status'], 'reviewed');
    expect(saved['reviewed'], '2026-11-08');
    expect(saved['updated'], '2026-11-01', reason: 'no edit, no new date');
    expect(saved.keys.take(6).toList(), [
      'id',
      'root',
      'status',
      'reviewed',
      'created',
      'updated',
    ]);
    expect(find.text('To review 1'), findsOneWidget);
    // It moves straight on to the next entry; back to amar to withdraw.
    expect(find.text('Lexicon: changed'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('lexicon-filter-all')));
    await tester.pumpAndSettle();
    await tester.tap(_listed('amar'));
    await tester.pumpAndSettle();
    expect(find.text('Signed off 2026-11-08'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('lexicon-withdraw-sign-off')));
    await tester.pumpAndSettle();
    expect(store.saved['amar']!['status'], 'draft');
    expect(store.saved['amar']!.containsKey('reviewed'), isFalse);
    expect(find.text('To review 2'), findsOneWidget);
    expect(
      find.text('Lexicon: amar'),
      findsOneWidget,
      reason: 'withdrawing stays put',
    );
  });

  testWidgets('signing off moves on to the next entry in the filtered list', (
    tester,
  ) async {
    await _pump(tester, _FakeStore(includeName: true));
    await tester.tap(_listed('changed'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('lexicon-sign-off')));
    await tester.pumpAndSettle();
    expect(find.text('Lexicon: shifrah'), findsOneWidget);

    // From the end of the list it wraps round to the start.
    await tester.tap(find.byKey(const ValueKey('lexicon-sign-off')));
    await tester.pumpAndSettle();
    expect(find.text('Lexicon: amar'), findsOneWidget);
    expect(find.textContaining('Next:'), findsNothing);
  });

  testWidgets('a name in a root overview opens its entry for review', (
    tester,
  ) async {
    final store = _FakeStore(includeName: true);
    await _pump(tester, store);
    await tester.tap(_listed('changed'));
    await tester.pumpAndSettle();

    // Each name carries its sign-off mark, as the review list does.
    Icon mark() => tester.widget<Icon>(
      find.descendant(
        of: find.byKey(const ValueKey('haqor-name-sign-off-shifrah')),
        matching: find.byType(Icon),
      ),
    );
    expect(mark().icon, Icons.radio_button_unchecked);

    await tester.tap(find.byKey(const ValueKey('haqor-name-row-shifrah')));
    await tester.pumpAndSettle();
    expect(find.text('Lexicon: shifrah'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('lexicon-sign-off')));
    await tester.pumpAndSettle();
    expect(store.saved['shifrah']!['status'], 'reviewed');
    // Signing off a name opened from its root goes back to the root.
    expect(find.text('Lexicon: changed'), findsOneWidget);
    expect(mark().icon, Icons.verified);
    // The root's row in the list marks its name too.
    final listMark = tester.widget<Icon>(
      find.descendant(
        of: find.byKey(const ValueKey('lexicon-name-mark-changed-shifrah')),
        matching: find.byType(Icon),
      ),
    );
    expect(listMark.icon, Icons.verified);
  });

  testWidgets('a refused sign-off leaves the entry as it was', (tester) async {
    await _pump(tester, _FakeStore(accept: false));
    await tester.tap(find.byKey(const ValueKey('lexicon-sign-off')));
    await tester.pumpAndSettle();
    expect(find.text('Refused: bad entry'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Draft'), findsOneWidget);
    expect(find.text('To review 2'), findsOneWidget);
  });

  testWidgets('a root with many names sums up their marks in its row', (
    tester,
  ) async {
    // Forty name marks overflowed the 280-wide list (בית has forty names).
    await _pump(tester, _FakeStore(includeName: true, extraNames: 39));
    expect(tester.takeException(), isNull);
    expect(
      find.byKey(const ValueKey('lexicon-name-marks-changed')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('lexicon-name-mark-changed-shifrah')),
      findsNothing,
    );
    // Shiphrah and the odd ones are drafts: 20 of the 40 signed off.
    expect(find.text('20/40'), findsOneWidget);
    expect(find.byTooltip('40 names: 20 signed off, 20 draft'), findsOneWidget);
  });

  testWidgets('a narrow screen keeps the close button beside the entry list', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = _FakeStore();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => HaqorLexiconReviewPage(
                  store: store,
                  today: () => '2026-11-08',
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // Nothing has been looked at yet, so there is no entry to go back to.
    expect(find.byKey(const ValueKey('lexicon-close')), findsOneWidget);
    expect(find.byKey(const ValueKey('lexicon-back')), findsNothing);
    // The entry list opens from the left, where its drawer slides out.
    expect(
      tester.getCenter(find.byKey(const ValueKey('lexicon-entry-list'))).dx,
      lessThan(100),
    );
    await tester.tap(find.byKey(const ValueKey('lexicon-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CheckedPopupMenuItem<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('lexicon-more')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<CheckedPopupMenuItem<String>>(
            find.byType(CheckedPopupMenuItem<String>),
          )
          .checked,
      isTrue,
    );
    await tester.tapAt(const Offset(10, 700));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('lexicon-entry-list')));
    await tester.pumpAndSettle();
    expect(find.byType(Drawer), findsOneWidget);
    expect(_listed('changed'), findsOneWidget);
    await tester.tap(_listed('changed'));
    await tester.pumpAndSettle();
    expect(find.text('Lexicon: changed'), findsOneWidget);

    // The arrow goes back an entry and stays in the review; so does the
    // system back. A phone shows the arrow alone, with closing in the menu.
    expect(find.byKey(const ValueKey('lexicon-close')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('lexicon-more')));
    await tester.pumpAndSettle();
    expect(find.text('Close the review'), findsOneWidget);
    await tester.tapAt(const Offset(10, 700));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('lexicon-back')));
    await tester.pumpAndSettle();
    expect(find.text('Lexicon: amar'), findsOneWidget);
    expect(find.byKey(const ValueKey('lexicon-back')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('lexicon-entry-list')));
    await tester.pumpAndSettle();
    await tester.tap(_listed('changed'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Lexicon: amar'), findsOneWidget);

    // Only the cross leaves it.
    await tester.tap(find.byKey(const ValueKey('lexicon-close')));
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
  });
}
