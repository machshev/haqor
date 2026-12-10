import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/games/question_review_page.dart';
import 'package:haqor/src/games/question_review_store.dart';
import 'package:haqor/src/lexicon/haqor_lexicon_store.dart' show LexiconSignOff;

Map<String, dynamic> _data(
  String id,
  String grade,
  String status, {
  String updated = '2026-12-10',
}) => {
  'id': id,
  'grade': grade,
  'status': status,
  if (status == 'reviewed') 'reviewed': '2026-12-10',
  'created': '2026-12-10',
  'updated': updated,
  'question': 'Question $id?',
  'answer': 'Answer $id',
  'wrong': ['Wrong 1', 'Wrong 2', 'Wrong 3'],
  'refs': ['Rom.3.23'],
};

const _verse = HaqorLexiconVerse(
  reference: 'Rom.3.23',
  book: 45,
  chapter: 3,
  verse: 23,
  original: 'πάντες γὰρ ἥμαρτον',
  english: 'For all have sinned',
  peshitta: '',
);

/// Serves a draft, a signed-off question and one changed since sign-off,
/// from a checkout or, with [phone], the bundled database; records saves.
class _FakeStore extends QuestionReviewStore {
  _FakeStore({this.phone = false, this.accept = true});

  final bool phone;
  final bool accept;
  final saved = <Map<String, dynamic>>[];
  final reviews = <(String, String)>[];

  @override
  Future<QuestionReviewData> load() async => QuestionReviewData(
    editable: !phone,
    dir: phone ? 'bundled database' : '/games',
    error: '',
    questions: [
      for (final d in [
        _data('rom3-little-a', 'little', 'draft'),
        _data('rom3-adult-b', 'adult', 'reviewed'),
        _data('rom3-adult-c', 'adult', 'reviewed', updated: '2026-12-11'),
      ])
        QuestionDraft(
          bookName: 'Rom',
          book: 45,
          chapter: 3,
          data: jsonDecode(jsonEncode(d)) as Map<String, dynamic>,
          verses: const [_verse],
          sourceHash: phone ? 'a' * 64 : '',
        ),
    ],
  );

  @override
  Future<ChapterQuestionSaveStatus> save(QuestionDraft q) async {
    if (accept) saved.add(Map.of(q.data));
    return ChapterQuestionSaveStatus(
      requestId: 0,
      success: accept,
      message: accept ? 'Saved.' : 'Rom.3 ${q.id}: no reference in Rom.3',
    );
  }

  @override
  Future<ChapterQuestionSaveStatus> review(
    QuestionDraft q, {
    String note = '',
  }) async {
    reviews.add((q.id, note));
    return const ChapterQuestionSaveStatus(
      requestId: 0,
      success: true,
      message: 'ok',
    );
  }
}

Future<void> _pump(WidgetTester tester, _FakeStore store) async {
  tester.view.physicalSize = const Size(1400, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: QuestionReviewPage(store: store, today: () => '2026-12-12'),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('a question is signed off until it changes after', () {
    QuestionDraft draft(Map<String, dynamic> d) => QuestionDraft(
      bookName: 'Rom',
      book: 45,
      chapter: 3,
      data: d,
      verses: const [],
    );
    expect(draft(_data('a', 'little', 'draft')).signOff, LexiconSignOff.draft);
    expect(
      draft(_data('b', 'adult', 'reviewed')).signOff,
      LexiconSignOff.signedOff,
    );
    expect(
      draft(_data('c', 'adult', 'reviewed', updated: '2026-12-11')).signOff,
      LexiconSignOff.changed,
    );
    final q = draft(_data('a', 'little', 'draft'))..setSignOff('2026-12-12');
    expect(q.data.keys.take(4), ['id', 'grade', 'status', 'reviewed']);
    q.setSignOff(null);
    expect(q.data.containsKey('reviewed'), isFalse);
    expect(q.data['status'], 'draft');
  });

  testWidgets('lists those to review and signs one off, moving on', (
    tester,
  ) async {
    final store = _FakeStore();
    await _pump(tester, store);
    expect(find.text('To review 2'), findsOneWidget);
    expect(find.text('Signed off 1'), findsOneWidget);
    expect(find.text('Romans 3'), findsWidgets);
    // The draft is shown with its verse's text.
    expect(find.text('Question rom3-little-a?'), findsNWidgets(2));
    expect(find.text('For all have sinned'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('question-sign-off')));
    await tester.pumpAndSettle();
    expect(store.saved.single['status'], 'reviewed');
    expect(store.saved.single['reviewed'], '2026-12-12');
    expect(store.saved.single['updated'], '2026-12-10');
    // On to the next to review: the one changed since its sign-off.
    expect(find.text('rom3-adult-c'), findsOneWidget);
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
    await tester.tap(find.byKey(const ValueKey('question-copy-id')));
    await tester.pumpAndSettle();
    expect(copied, 'rom3-little-a');
    expect(find.text('Copied rom3-little-a'), findsOneWidget);
  });

  testWidgets('an edit is saved dated today, and a refusal keeps nothing', (
    tester,
  ) async {
    final store = _FakeStore(accept: false);
    await _pump(tester, store);
    await tester.tap(find.byKey(const ValueKey('question-edit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('question-edit-answer')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('question-edit-field')),
      'All have sinned',
    );
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('rom3-little-a •'), findsOneWidget);
    await tester.tap(find.byTooltip('Save (checked first)'));
    await tester.pumpAndSettle();
    expect(find.text('Not saved'), findsOneWidget);
    expect(find.textContaining('no reference in Rom.3'), findsOneWidget);
    expect(store.saved, isEmpty);
  });

  testWidgets('on a phone: approve, or a note, for sync', (tester) async {
    final store = _FakeStore(phone: true);
    await _pump(tester, store);
    expect(find.byKey(const ValueKey('question-edit')), findsNothing);
    await tester.tap(find.byTooltip('Review note'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('question-note-field')),
      'Ask about verse 24 too',
    );
    await tester.tap(find.text('Save note'));
    await tester.pumpAndSettle();
    expect(store.reviews.single, ('rom3-little-a', 'Ask about verse 24 too'));
    expect(find.text('Ask about verse 24 too'), findsOneWidget);
    // A question with a note open cannot be approved.
    final approve = tester.widget<OutlinedButton>(
      find.byKey(const ValueKey('question-approve')),
    );
    expect(approve.onPressed, isNull);
    await tester.tap(find.byKey(const ValueKey('question-row-rom3-adult-c')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('question-approve')));
    await tester.pumpAndSettle();
    expect(store.reviews.last, ('rom3-adult-c', ''));
  });
}
