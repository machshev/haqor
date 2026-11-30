import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/widgets/word_info_sheet.dart';

/// The header's detail rows (the parse chips, the sense line, the commentary
/// actions) fold away once the Lexicon tab is scrolled into, so the entries get
/// the room on a phone, and come back at the top of the list.

BdbSummary _entry(int i) => BdbSummary(
  headword: 'שָׁלוֹם',
  gloss: 'gloss $i',
  contentJson: '{"senses":[{"definition":[{"t":"sense $i."}]}]}',
  posCategory: 'noun',
  source: 'bdb',
  lang: '',
  homograph: '$i',
);

Future<void> _pumpSheet(WidgetTester tester, {required int lexemes}) async {
  SharedPreferences.setMockInitialValues({
    'occurrence_verse_english_only': false,
  });
  final requests = <GetWordInfo>[];
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SizedBox(
          height: 900,
          child: WordInfoSheet(
            word: 'שָׁלוֹם',
            syriac: false,
            useEnglishBookNames: true,
            sendInfoRequest: requests.add,
            sendOccurrencesRequest: (_) {},
            sendVerseTextsRequest: (_) {},
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  assignRustSignal['WordInfo']!(
    WordInfo(
      requestId: requests.last.requestId,
      found: true,
      word: 'שָׁלוֹם',
      root: 'שלם',
      gloss: 'peace',
      partOfSpeech: 'noun',
      gender: 'masculine',
      number: null,
      prefix: null,
      suffix: null,
      vavCon: false,
      lexemes: [
        for (var i = 0; i < lexemes; i++)
          LexemeSummary(
            headword: 'שָׁלוֹם$i',
            posCategory: 'noun',
            isCurrent: false,
            entries: [_entry(i)],
          ),
      ],
      person: null,
      state: null,
      tense: null,
      form: null,
      roots: const [],
      greekEquivalents: const [],
      haqorLexicon: null,
      haqorLexiconCoversWord: false,
      name: null,
      haqorName: null,
    ).bincodeSerialize(),
    Uint8List(0),
  );
  await tester.pumpAndSettle();
}

Finder get _chip => find.text('masculine').hitTestable();

void main() {
  testWidgets('scrolling the lexicon folds the header, its top unfolds it', (
    tester,
  ) async {
    await _pumpSheet(tester, lexemes: 60);
    expect(_chip, findsOneWidget);

    // Expand the sheet to its full height first, then scroll the list.
    await tester.drag(find.text('gloss 1').first, const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.drag(find.text('gloss 5').first, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(_chip, findsNothing);

    await tester.fling(find.byType(TabBarView), const Offset(0, 3000), 3000);
    await tester.pumpAndSettle();
    expect(_chip, findsOneWidget);
  });

  testWidgets('a lexicon too short to scroll keeps the header', (tester) async {
    await _pumpSheet(tester, lexemes: 2);
    await tester.drag(find.byType(TabBarView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(_chip, findsOneWidget);
  });
}
