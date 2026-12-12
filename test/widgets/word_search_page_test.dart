import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/widgets/word_search_page.dart';

WordSearchEntry _entry(
  String language,
  String headword, {
  String matched = 'headword',
  String root = '',
  String gloss = '',
  int occurrences = 1,
}) => WordSearchEntry(
  language: language,
  matched: matched,
  headword: headword,
  root: root,
  gloss: gloss,
  partOfSpeech: '',
  word: headword,
  forms: const [],
  lexeme: '',
  occurrences: occurrences,
);

void _answer(SearchWords request, List<WordSearchEntry> matches) {
  assignRustSignal['WordSearchResults']!(
    WordSearchResults(
      requestId: request.requestId,
      matches: matches,
    ).bincodeSerialize(),
    Uint8List(0),
  );
}

/// Pumps the page under a launcher that records what it closes with.
Future<(List<SearchWords>, List<WordSearchEntry?>)> _pump(
  WidgetTester tester,
) async {
  final requests = <SearchWords>[];
  final chosen = <WordSearchEntry?>[];
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            chosen.add(
              await Navigator.of(context).push(
                MaterialPageRoute<WordSearchEntry>(
                  builder: (_) => WordSearchPage(
                    initialVerses: false,
                    sendRequest: requests.add,
                  ),
                ),
              ),
            );
          },
          child: const Text('open'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return (requests, chosen);
}

void main() {
  testWidgets('search controls share a row on phones and wrap for large text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Future<void> show(double scale) => tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: const WordSearchPage(),
        ),
      ),
    );
    await show(1);
    await tester.pumpAndSettle();
    final mode = find.text('Verses');
    final scope = find.text('1 verse');
    expect(tester.getCenter(scope).dy, closeTo(tester.getCenter(mode).dy, 2));
    await show(1.6);
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(scope).dy,
      greaterThan(tester.getBottomLeft(mode).dy),
    );
    expect(tester.takeException(), isNull);
  });

  for (final verses in [false, true]) {
    testWidgets(
      'typing continues through ${verses ? 'verse' : 'word'} results',
      (tester) async {
        final words = <SearchWords>[];
        final passages = <SearchVerses>[];
        await tester.pumpWidget(
          MaterialApp(
            home: WordSearchPage(
              initialVerses: verses,
              sendRequest: words.add,
              sendVerseRequest: passages.add,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final input = tester.testTextInput;
        input.enterText('l');
        await tester.pump(wordSearchDebounce);
        await tester.pump();
        expect(input.hasAnyClients, isTrue);
        if (verses) {
          assignRustSignal['VerseSearchResults']!(
            VerseSearchResults(
              requestId: passages.single.requestId,
              matches: const [],
              failed: false,
            ).bincodeSerialize(),
            Uint8List(0),
          );
        } else {
          _answer(words.single, []);
        }
        await tester.pumpAndSettle();
        expect(input.hasAnyClients, isTrue);
        input.enterText('la');
        await tester.pump(wordSearchDebounce);
        expect(verses ? passages.last.query : words.last.query, 'la');
      },
    );
  }

  testWidgets(
    'verse search ignores stale replies and opens the chosen reference',
    (tester) async {
      final requests = <SearchVerses>[];
      VerseSearchHit? chosen;
      await tester.pumpWidget(
        MaterialApp(
          home: WordSearchPage(
            sendVerseRequest: requests.add,
            onVerse: (hit) => chosen = hit,
          ),
        ),
      );
      expect(find.text('1 verse'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'lamp');
      await tester.pump(wordSearchDebounce);
      expect(requests.single.maxVerses, 1);
      await tester.tap(find.text('1 verse'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      await tester.tap(find.text('Up to 3 verses').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(requests.last.maxVerses, 3);
      expect(requests.last.query, 'lamp');
      await tester.enterText(find.byType(TextField), 'lamp feet');
      const hit = VerseSearchHit(
        book: 27,
        chapter: 119,
        verse: 105,
        endVerse: 107,
        text: 'Example match',
        greek: false,
      );
      void answer(SearchVerses req) {
        assignRustSignal['VerseSearchResults']!(
          VerseSearchResults(
            requestId: req.requestId,
            matches: const [hit],
            failed: false,
          ).bincodeSerialize(),
          Uint8List(0),
        );
      }

      answer(requests.first);
      await tester.pump();
      expect(find.textContaining('Example match'), findsNothing);
      await tester.pump(wordSearchDebounce);
      expect(requests.last.query, 'lamp feet');
      answer(requests.last);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Psalms 119:105–107'));
      expect(chosen, hit);
    },
  );
  testWidgets('a query is asked for once typing pauses', (tester) async {
    final (requests, _) = await _pump(tester);
    final field = find.byKey(const ValueKey('word-search-field'));

    await tester.enterText(field, 'lo');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(field, 'love');
    expect(requests, isEmpty);
    await tester.pump(wordSearchDebounce);

    expect(requests.map((r) => r.query), ['love']);
  });

  testWidgets('matches are listed under their language, and one is chosen', (
    tester,
  ) async {
    final (requests, chosen) = await _pump(tester);
    await tester.enterText(
      find.byKey(const ValueKey('word-search-field')),
      'love',
    );
    await tester.pump(wordSearchDebounce);
    final agapao = _entry(
      'greek',
      'ἀγαπάω',
      matched: 'gloss',
      gloss: 'to love',
      occurrences: 143,
    );
    _answer(requests.single, [
      _entry(
        'hebrew',
        'אָהֵב',
        matched: 'wordSummary',
        root: 'אהב',
        gloss: 'love',
        occurrences: 214,
      ),
      agapao,
    ]);
    await tester.pumpAndSettle();

    expect(find.text('Hebrew & Aramaic · Old Testament'), findsOneWidget);
    expect(find.text('Greek · New Testament'), findsOneWidget);
    expect(find.text('Aramaic · Peshitta'), findsNothing);
    expect(find.text('root אהב · word summary'), findsOneWidget);
    expect(find.text('214×'), findsOneWidget);

    await tester.tap(find.text('ἀγαπάω'));
    await tester.pumpAndSettle();
    expect(chosen.single?.headword, agapao.headword);
  });

  testWidgets('a reply to an earlier keystroke is not shown', (tester) async {
    final (requests, _) = await _pump(tester);
    final field = find.byKey(const ValueKey('word-search-field'));
    await tester.enterText(field, 'lov');
    await tester.pump(wordSearchDebounce);
    await tester.enterText(field, 'love');
    await tester.pump(wordSearchDebounce);
    expect(requests, hasLength(2));

    _answer(requests.first, [_entry('hebrew', 'לוֹא')]);
    // Still waiting for the newer reply, whose progress bar keeps running.
    await tester.pump();
    expect(find.text('לוֹא'), findsNothing);

    _answer(requests.last, const []);
    await tester.pumpAndSettle();
    expect(find.textContaining('No word of the text matches'), findsOneWidget);
  });

  testWidgets('an example fills the search', (tester) async {
    final (requests, _) = await _pump(tester);
    await tester.tap(find.text('shepherd'));
    await tester.pump(wordSearchDebounce);
    expect(requests.single.query, 'shepherd');
  });
}
