import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/lexicon/haqor_lexicon_review_page.dart';
import 'package:haqor/src/widgets/lexicon_source.dart';
import 'package:haqor/src/widgets/name_details.dart' show NameCard;
import 'package:haqor/src/widgets/word_info_sheet.dart';

/// The Lexicon tab lists every lexicon's entries for the word's root family —
/// BDB and SEDRA, on OT and NT words alike — and badges each with the lexicon
/// it comes from. BDB ships as glosses only: Haqor's own lexicon stands in for
/// its articles.

const _sedra = BdbSummary(
  headword: 'שְׁלָמָא',
  gloss: 'peace, wholeness',
  contentJson: '{"senses":[{"definition":[{"t":"peace, greeting"}]}]}',
  posCategory: 'noun',
  source: 'sedra',
);

const _bdb = BdbSummary(
  headword: 'שָׁלוֹם',
  gloss: 'completeness; soundness; welfare; peace',
  contentJson: '',
  posCategory: 'noun',
  source: 'bdb',
);

const _bdbVerb = BdbSummary(
  headword: 'שָׁלֵם',
  gloss: 'be complete, sound',
  contentJson: '',
  posCategory: 'verb',
  source: 'bdb',
);

/// A small Haqor lexicon entry, in the schema's shape.
const _haqorEntry = '''
{
  "id": "shalam",
  "root": "שלם",
  "status": "draft",
  "updated": "2026-11-07",
  "gloss": "completeness, peace",
  "summary": "Whole, sound, at peace.",
  "words": [
    {
      "lemma": "שָׁלוֹם",
      "pos": "noun",
      "gloss": "peace, welfare",
      "senses": [
        {
          "gloss": "welfare",
          "definition": "How someone fares.",
          "evidence": [{ "ref": "Gen.43.27", "role": "defining" }]
        }
      ]
    }
  ]
}
''';

const _haqorText = HaqorLexiconEntryText(
  id: 'shalam',
  json: _haqorEntry,
  verses: [
    HaqorLexiconVerse(
      reference: 'Gen.43.27',
      book: 1,
      chapter: 43,
      verse: 27,
      original: 'וַיִּשְׁאַל לָהֶם לְשָׁלוֹם',
      english: 'And he asked them of their welfare',
      peshitta: '',
    ),
  ],
  support: '',
  uses: 0,
  proseRoots: [],
  names: [],
);

class _RouteObserver extends NavigatorObserver {
  late Route<dynamic> lastRoute;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    lastRoute = route;
  }
}

Future<void> _pumpSheet(
  WidgetTester tester, {
  required bool syriac,
  bool detailed = false,
  bool admin = false,
  NavigatorObserver? observer,
  List<LexemeSummary>? lexemes,
  List<GreekEquivalentEntry> greekEquivalents = const [],
  HaqorLexiconEntryText? haqorLexicon,
  NameSummaryEntry? name,
  HaqorLexiconNameText? haqorName,
  void Function(GetDictionaryEntry)? onDictionaryRequest,
  void Function(GetWordOccurrences)? onOccurrencesRequest,
}) async {
  SharedPreferences.setMockInitialValues({
    'occurrence_verse_english_only': false,
    'tutor_admin_mode': admin,
  });
  final requests = <GetWordInfo>[];
  await tester.pumpWidget(
    MaterialApp(
      navigatorObservers: [?observer],
      home: Scaffold(
        body: SizedBox(
          height: 900,
          child: WordInfoSheet(
            word: syriac ? 'שְׁלָמָא' : 'שָׁלוֹם',
            syriac: syriac,
            useEnglishBookNames: true,
            sendInfoRequest: requests.add,
            sendOccurrencesRequest: onOccurrencesRequest ?? (_) {},
            sendVerseTextsRequest: (_) {},
            sendDictionaryRequest: onDictionaryRequest,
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
      word: syriac ? 'שְׁלָמָא' : 'שָׁלוֹם',
      root: 'שלם',
      gloss: 'peace',
      partOfSpeech: 'noun',
      gender: detailed ? 'Masculine' : null,
      number: detailed ? 'Singular' : null,
      prefix: detailed ? 'Preposition' : null,
      suffix: null,
      vavCon: false,
      lexemes:
          lexemes ??
          const [
            LexemeSummary(
              headword: 'שָׁלוֹם',
              posCategory: 'noun',
              isCurrent: false,
              entries: [_bdb, _sedra],
            ),
            LexemeSummary(
              headword: 'שָׁלֵם',
              posCategory: 'verb',
              isCurrent: false,
              entries: [_bdbVerb],
            ),
          ],
      person: null,
      state: detailed ? 'Absolute' : null,
      tense: null,
      form: null,
      roots: const [],
      greekEquivalents: greekEquivalents,
      haqorLexicon: haqorLexicon,
      name: name,
      haqorName: haqorName,
    ).bincodeSerialize(),
    Uint8List(0),
  );
  await tester.pumpAndSettle();
}

/// Unfold the [i]th lexeme's entries, which start folded when it has several.
Future<void> _openLexeme(WidgetTester tester, [int i = 0]) async {
  await tester.tap(find.byKey(ValueKey('lexeme-group-$i')));
  await tester.pumpAndSettle();
}

/// Tap the linked span reading [text]. Entry bodies are [SelectableText], whose
/// spans the text-range finders cannot reach, so the span's own recognizer is
/// fired — the last match, being the topmost preview's.
void tapLink(WidgetTester tester, String text) {
  TapGestureRecognizer? found;
  for (final widget in tester.widgetList<SelectableText>(
    find.byType(SelectableText),
  )) {
    widget.textSpan?.visitChildren((span) {
      if (span is TextSpan && span.text == text && span.recognizer != null) {
        found = span.recognizer! as TapGestureRecognizer;
      }
      return true;
    });
  }
  expect(found, isNotNull, reason: 'no link reading $text');
  found!.onTap!();
}

void main() {
  testWidgets('morphology stays on one line and keeps full labels', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pumpSheet(tester, syriac: false, detailed: true);
    final y = tester.getCenter(find.text('Masc')).dy;
    for (final label in ['Sg', 'Abs', 'Prep']) {
      expect(tester.getCenter(find.text(label).hitTestable()).dy, y);
    }
    expect(find.byTooltip('Gender: Masculine'), findsOneWidget);
    tester.view.physicalSize = const Size(900, 800);
    await tester.pumpAndSettle();
    expect(find.text('Masculine'), findsOneWidget);
  });

  testWidgets('a reviewed name opens without an entity record', (tester) async {
    const name = HaqorLexiconNameText(
      id: 'ya3eaqob',
      json:
          '{"id":"ya3eaqob","name":"יַעֲקֹב","english":"Jacob","root":"עקב","entry":"3qb","gloss":"Jacob"}',
      verses: [],
      uses: 0,
      proseRoots: [],
      roots: [],
    );
    for (final root in [null, _haqorText]) {
      await _pumpSheet(
        tester,
        syriac: false,
        haqorLexicon: root,
        haqorName: name,
      );
      expect(
        find.byKey(const ValueKey('haqor-name-card-ya3eaqob')),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a Peshitta word lists the Greek words it renders', (
    tester,
  ) async {
    await _pumpSheet(
      tester,
      syriac: true,
      greekEquivalents: const [
        GreekEquivalentEntry(lemma: 'εἰρήνη', gloss: 'peace', links: 85),
      ],
    );
    expect(find.text('Greek equivalents'), findsOneWidget);
    expect(find.textContaining('εἰρήνη', findRichText: true), findsOneWidget);
    expect(find.textContaining('85×', findRichText: true), findsOneWidget);
  });

  testWidgets('a Hebrew word has no Greek equivalents', (tester) async {
    await _pumpSheet(tester, syriac: false);
    expect(find.text('Greek equivalents'), findsNothing);
  });

  _groupedLexemeTests();

  testWidgets('admin shortcut opens review for the displayed root', (
    tester,
  ) async {
    final observer = _RouteObserver();
    await _pumpSheet(
      tester,
      observer: observer,
      syriac: false,
      admin: true,
      haqorLexicon: _haqorText,
    );
    await tester.tap(find.byTooltip('Review lexicon entry'));
    // Inspect the destination before mounting it and starting a Rust load.
    final route = observer.lastRoute as MaterialPageRoute<void>;
    final page =
        route.builder(tester.element(find.byType(WordInfoSheet)))
            as HaqorLexiconReviewPage;
    expect(page.initialEntry?.id, 'shalam');
  });

  testWidgets('admin shortcut requires a Haqor entry', (tester) async {
    await _pumpSheet(tester, syriac: false, admin: true);
    expect(find.byTooltip('Review lexicon entry'), findsNothing);
  });

  testWidgets("Haqor's own entry, where there is one, is shown alone", (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pumpSheet(
      tester,
      syriac: false,
      lexemes: const [],
      haqorLexicon: _haqorText,
    );
    expect(find.byTooltip('Review lexicon entry'), findsNothing);
    // The entry's root, gloss and tabs, as the review page shows them.
    expect(find.text('completeness, peace'), findsWidgets);
    expect(find.text('Overview'), findsOneWidget);
    // No other lexicon beside it.
    expect(find.byType(LexiconSourceBadge), findsNothing);
    expect(find.text(_bdb.gloss), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets("a Haqor entry's tabs take Occurrences: one tab bar, not two", (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final occurrenceRequests = <GetWordOccurrences>[];
    await _pumpSheet(
      tester,
      syriac: false,
      haqorLexicon: _haqorText,
      onOccurrencesRequest: occurrenceRequests.add,
    );
    expect(find.byType(TabBar), findsOneWidget);
    expect(find.text('Lexicon'), findsNothing);
    expect(find.textContaining('Other words'), findsNothing);
    occurrenceRequests.clear();
    await tester.tap(find.text('Occurrences'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    // Opening the tab fetches them, as the sheet's own tab did.
    expect(occurrenceRequests, isNotEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    "a person's name shows its meaning, and its root's entry lists it",
    (tester) async {
      tester.view.physicalSize = const Size(900, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const nameJson = '''
{
  "id": "shelomith",
  "name": "שְׁלֹמִית",
  "english": "Shelomith",
  "root": "שלם",
  "entry": "shalam",
  "status": "draft",
  "updated": "2026-11-08",
  "people": ["Shelomith@Lev.24.11"],
  "gloss": "peaceful",
  "summary": "A woman of Dan, from the root of peace.",
  "evidence": [{ "ref": "Gen.43.27", "role": "defining" }]
}
''';
      const verse = HaqorLexiconVerse(
        reference: 'Gen.43.27',
        book: 1,
        chapter: 43,
        verse: 27,
        original: 'וַיִּשְׁאַל לָהֶם לְשָׁלוֹם',
        english: 'And he asked them of their welfare',
        peshitta: '',
      );
      const name = HaqorLexiconNameText(
        id: 'shelomith',
        json: nameJson,
        verses: [verse],
        uses: 0,
        proseRoots: [],
        roots: [
          HaqorLexiconNameRoot(root: "שלם", entryId: "shalam", gloss: "whole"),
          HaqorLexiconNameRoot(root: "בית", entryId: "byt", gloss: "house"),
        ],
      );
      await _pumpSheet(
        tester,
        syriac: false,
        haqorLexicon: HaqorLexiconEntryText(
          id: _haqorText.id,
          json: _haqorText.json,
          verses: _haqorText.verses,
          support: '',
          uses: 0,
          proseRoots: const [],
          names: const [name],
        ),
        name: const NameSummaryEntry(
          id: 1,
          key: 'k1@Gen.1.1',
          name: 'Shelomith',
          kind: 'person',
          description: 'Woman of Dan',
          origin: '',
          occurrences: 1,
          newTestamentVerses: 0,
        ),
        haqorName: name,
      );
      // Who it names is shown, and what the name means is left to their page;
      // the sheet opens on the root's entry, which lists the names from it.
      expect(find.byType(NameCard), findsOneWidget);
      expect(
        find.byKey(const ValueKey('haqor-name-card-shelomith')),
        findsNothing,
      );
      expect(
        tester.widget<NameCard>(find.byType(NameCard)).name.name,
        'Shelomith',
      );
      expect(find.textContaining('peaceful', findRichText: true), findsWidgets);
      expect(find.text('Whole, sound, at peace.'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('haqor-name-row-shelomith')),
        findsOneWidget,
      );
      // Its own page: the name, its meaning, its root and its evidence.
      await tester.ensureVisible(
        find.byKey(const ValueKey('haqor-name-row-shelomith')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('haqor-name-row-shelomith')));
      await tester.pumpAndSettle();
      expect(find.text('Shelomith'), findsWidgets);
      expect(
        find.text('A woman of Dan, from the root of peace.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('haqor-name-root')), findsOneWidget);
      // A compound name links each of its roots, glossed by its entry.
      expect(find.text('From the roots'), findsOneWidget);
      expect(find.byKey(const ValueKey('haqor-name-root-1')), findsOneWidget);
      expect(find.text('Evidence'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'opening the page');
      // The root link goes back to the root's entry.
      await tester.tap(find.byKey(const ValueKey('haqor-name-root')));
      await tester.pumpAndSettle();
      expect(find.text('Whole, sound, at peace.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('each entry is badged with the lexicon it comes from', (
    tester,
  ) async {
    await _pumpSheet(tester, syriac: false);
    await _openLexeme(tester);
    expect(find.byTooltip(LexiconSource.bdb.title), findsNWidgets(2));
    expect(find.byTooltip(LexiconSource.sedra.title), findsOneWidget);
  });

  testWidgets('a SEDRA entry opens on its senses; a BDB row has none to open', (
    tester,
  ) async {
    await _pumpSheet(tester, syriac: false);
    await _openLexeme(tester);
    // Only SEDRA's row carries an article, so only it unfolds.
    await tester.tap(find.text(_bdb.gloss));
    await tester.pumpAndSettle();
    expect(find.byType(SelectableText), findsNothing);
    await tester.tap(find.text(_sedra.gloss));
    await tester.pumpAndSettle();
    expect(find.textContaining('peace, greeting'), findsOneWidget);
  });

  testWidgets(
    'a dictionary link opens the entry it names, and so on from there',
    (tester) async {
      final asked = <GetDictionaryEntry>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LexiconEntryView(
              entry: const BdbSummary(
                headword: 'εἰρήνη',
                gloss: 'peace',
                contentJson:
                    '{"senses":[{"definition":[{"t":"peace; cf. "},'
                    '{"t":"εἰρηνεύω","dref":"εἰρηνεύω"}]}]}',
                posCategory: '',
                source: 'thayer',
              ),
              sendDictionaryRequest: asked.add,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      tapLink(tester, 'εἰρηνεύω');
      await tester.pump();
      expect(asked, hasLength(1));
      expect(asked.single.source, 'thayer');
      expect(asked.single.key, 'εἰρηνεύω');
      // The link's own text heads the preview while the entry is on its way.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      assignRustSignal['DictionaryEntry']!(
        DictionaryEntry(
          requestId: asked.single.requestId,
          found: true,
          entry: const BdbSummary(
            headword: 'εἰρηνεύω',
            gloss: 'to make peace',
            contentJson:
                '{"senses":[{"definition":[{"t":"to be at peace; cf. "},'
                '{"t":"εἰρήνη","dref":"εἰρήνη"}]}]}',
            posCategory: '',
            source: 'thayer',
          ),
        ).bincodeSerialize(),
        Uint8List(0),
      );
      await tester.pumpAndSettle();
      final preview = find.byType(AlertDialog);
      expect(
        find.descendant(of: preview, matching: find.text('to make peace')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: preview,
          matching: find.textContaining('to be at peace'),
        ),
        findsOneWidget,
      );

      // The preview's own links open a further preview over it.
      tapLink(tester, 'εἰρήνη');
      await tester.pump();
      expect(asked.last.key, 'εἰρήνη');
      expect(asked.last.requestId, isNot(asked.first.requestId));
      assignRustSignal['DictionaryEntry']!(
        DictionaryEntry(
          requestId: asked.last.requestId,
          found: false,
          entry: null,
        ).bincodeSerialize(),
        Uint8List(0),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNWidgets(2));
      expect(
        find.text('This entry is not in the installed dictionary.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Close').last);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
    },
  );

  testWidgets('an NT word reads SEDRA as one lexicon among the others', (
    tester,
  ) async {
    await _pumpSheet(
      tester,
      syriac: true,
      lexemes: const [
        LexemeSummary(
          headword: 'שְׁלָמָא',
          posCategory: 'noun',
          isCurrent: true,
          entries: [_sedra],
        ),
        LexemeSummary(
          headword: 'שָׁלוֹם',
          posCategory: 'noun',
          isCurrent: false,
          entries: [_bdb],
        ),
      ],
    );
    expect(find.byTooltip(LexiconSource.sedra.title), findsOneWidget);
    expect(find.byTooltip(LexiconSource.bdb.title), findsOneWidget);
    // No separate root tree: SEDRA's lexemes are the family's own rows, the
    // looked-up word's marked.
    expect(find.text('Root tree'), findsNothing);
    expect(find.byKey(const ValueKey('current-lexeme-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('current-lexeme-1')), findsNothing);
  });

  test('an unknown or missing source reads as BDB', () {
    expect(LexiconSource.of(''), LexiconSource.bdb);
    expect(LexiconSource.of('klein'), LexiconSource.bdb);
    expect(LexiconSource.of('sedra'), LexiconSource.sedra);
    expect(LexiconSource.of('thayer'), LexiconSource.thayer);
  });
}

void _groupedLexemeTests() {
  BdbSummary entry(String source, String gloss) => BdbSummary(
    headword: 'שֶׁבֶת',
    gloss: gloss,
    contentJson: '',
    posCategory: 'noun',
    source: source,
  );

  testWidgets("one word's entries share one headword", (tester) async {
    await _pumpSheet(
      tester,
      syriac: false,
      lexemes: [
        LexemeSummary(
          headword: 'שֶׁבֶת',
          posCategory: 'noun',
          isCurrent: false,
          entries: [
            entry('bdb', 'cessation'),
            entry('bdb', 'seat, sitting'),
            entry('sedra', 'rest'),
          ],
        ),
      ],
    );
    await _openLexeme(tester);
    // The headword once, over all three entries.
    // The sheet reorders the points for display, so match them as a set.
    String points(String s) => String.fromCharCodes(s.runes.toList()..sort());
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Text && w.data != null && points(w.data!) == points('שֶׁבֶת'),
      ),
      findsOneWidget,
    );
    expect(find.text('Nouns'), findsOneWidget);
    for (final gloss in ['cessation', 'seat, sitting', 'rest']) {
      expect(find.text(gloss), findsOneWidget);
    }
    expect(find.byTooltip(LexiconSource.bdb.title), findsNWidgets(2));
    expect(find.byTooltip(LexiconSource.sedra.title), findsOneWidget);
  });

  testWidgets("an entry that only refers to the word keeps its own headword", (
    tester,
  ) async {
    const armour = BdbSummary(
      headword: 'שִׁרְיוֹן',
      gloss: 'body-armour',
      contentJson: '',
      posCategory: 'noun',
      source: 'bdb',
    );
    const variant = BdbSummary(
      headword: 'שִׁרְיָן',
      gloss: 'see שִׁרְיוֹן under שׁרה',
      contentJson: '',
      posCategory: 'other',
      source: 'bdb',
    );
    await _pumpSheet(
      tester,
      syriac: false,
      lexemes: const [
        LexemeSummary(
          headword: 'שִׁרְיוֹן',
          posCategory: 'noun',
          isCurrent: false,
          entries: [armour, variant],
        ),
      ],
    );
    await _openLexeme(tester);
    String points(String s) => String.fromCharCodes(s.runes.toList()..sort());
    Finder hebrew(String word) => find.byWidgetPredicate(
      (w) => w is Text && w.data != null && points(w.data!) == points(word),
    );
    expect(hebrew('שִׁרְיוֹן'), findsOneWidget);
    expect(hebrew('שִׁרְיָן'), findsOneWidget);
  });

  testWidgets("a word's entries start folded under its fullest gloss", (
    tester,
  ) async {
    await _pumpSheet(
      tester,
      syriac: false,
      lexemes: [
        LexemeSummary(
          headword: 'יִשְׂרָאֵל',
          posCategory: 'proper',
          isCurrent: false,
          entries: [
            entry('bdb', 'see שׂרה').copyWith(posCategory: 'other'),
            entry('bdb', 'Israel; Ēl persisteth; persevereth'),
            entry('sedra', 'Israel'),
            // A clipped citation excerpt, longer but no definition.
            entry('sedra', 'Israel, the people of the land, as it is said…'),
          ],
        ),
      ],
    );
    expect(find.text('Israel; Ēl persisteth; persevereth'), findsOneWidget);
    expect(find.text('×4'), findsOneWidget);
    expect(find.byTooltip(LexiconSource.sedra.title), findsNothing);

    await _openLexeme(tester);
    expect(find.byTooltip(LexiconSource.sedra.title), findsNWidgets(2));
    expect(find.text('see שׂרה'), findsOneWidget);

    await _openLexeme(tester);
    expect(find.byTooltip(LexiconSource.sedra.title), findsNothing);
  });

  testWidgets("the looked-up word's own lexeme starts open", (tester) async {
    await _pumpSheet(
      tester,
      syriac: true,
      lexemes: [
        LexemeSummary(
          headword: 'שֶׁבֶת',
          posCategory: 'noun',
          isCurrent: true,
          entries: [entry('sedra', 'rest'), entry('bdb', 'cessation')],
        ),
      ],
    );
    expect(find.text('rest'), findsOneWidget);
    expect(find.text('cessation'), findsOneWidget);
  });
}
