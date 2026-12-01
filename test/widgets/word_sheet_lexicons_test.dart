import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/widgets/lexicon_source.dart';
import 'package:haqor/src/widgets/word_info_sheet.dart';

/// The Lexicon tab lists every lexicon's entries for the word's root family —
/// BDB, Klein, Jastrow and SEDRA, on OT and NT words alike — and badges each with the
/// lexicon it comes from, so the reader can weigh them against each other.

const _klein = BdbSummary(
  headword: 'שָׁלוֹם',
  gloss: 'well-being, welfare',
  contentJson:
      '{"senses":[{"num":"1","definition":[{"t":"well-being."}]},'
      '{"num":"2","lang":"NH","definition":[{"t":"hello."}]}],'
      '"etymology":[{"t":"[From "},{"t":"שׁלם","rtl":true,"dref":"U01167"},'
      '{"t":". cp. Akka. "},{"t":"shalāmu","i":true},{"t":".]"}],'
      '"derivatives":[{"t":" "},{"t":"שְׁלוֹמִים","rtl":true}]}',
  posCategory: 'noun',
  source: 'klein',
  lang: '',
  homograph: '',
);

const _jastrow = BdbSummary(
  headword: 'שְׁלָם',
  gloss: 'perfection, soundness, health, peace',
  contentJson: '{"senses":[{"definition":[{"t":"peace."}]}]}',
  posCategory: 'noun',
  source: 'jastrow',
  lang: 'ch.',
  homograph: '',
);

const _sedra = BdbSummary(
  headword: 'שְׁלָמָא',
  gloss: 'peace',
  contentJson: '{"senses":[{"definition":[{"t":"peace"}]}]}',
  posCategory: 'noun',
  source: 'sedra',
  lang: '',
  homograph: '',
);

const _bdb = BdbSummary(
  headword: 'שָׁלוֹם',
  gloss: 'completeness; soundness; welfare; peace',
  contentJson: '{"senses":[{"definition":[{"t":"peace."}]}]}',
  posCategory: 'noun',
  source: 'bdb',
  lang: '',
  homograph: '',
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
  names: [],
);

Future<void> _pumpSheet(
  WidgetTester tester, {
  required bool syriac,
  List<LexemeSummary>? lexemes,
  List<GreekEquivalentEntry> greekEquivalents = const [],
  HaqorLexiconEntryText? haqorLexicon,
  bool haqorLexiconCoversWord = true,
  NameSummaryEntry? name,
  HaqorLexiconNameText? haqorName,
  void Function(GetDictionaryEntry)? onDictionaryRequest,
}) async {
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
            word: syriac ? 'שְׁלָמָא' : 'שָׁלוֹם',
            syriac: syriac,
            useEnglishBookNames: true,
            sendInfoRequest: requests.add,
            sendOccurrencesRequest: (_) {},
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
      gender: null,
      number: null,
      prefix: null,
      suffix: null,
      vavCon: false,
      lexemes:
          lexemes ??
          const [
            LexemeSummary(
              headword: 'שָׁלוֹם',
              posCategory: 'noun',
              isCurrent: false,
              entries: [_bdb, _klein],
            ),
            LexemeSummary(
              headword: 'שְׁלָם',
              posCategory: 'noun',
              isCurrent: false,
              entries: [_jastrow],
            ),
          ],
      person: null,
      state: null,
      tense: null,
      form: null,
      roots: const [],
      greekEquivalents: greekEquivalents,
      haqorLexicon: haqorLexicon,
      haqorLexiconCoversWord: haqorLexiconCoversWord,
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
  testWidgets('a reviewed name opens without an entity record', (tester) async {
    const name = HaqorLexiconNameText(
      id: 'ya3eaqob',
      json:
          '{"id":"ya3eaqob","name":"יַעֲקֹב","english":"Jacob","root":"עקב","entry":"3qb","gloss":"Jacob"}',
      verses: [],
      uses: 0,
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
    // The entry's root, gloss and tabs, as the review page shows them.
    expect(find.text('completeness, peace'), findsWidgets);
    expect(find.text('Overview'), findsOneWidget);
    // No other lexicon beside it.
    expect(find.byType(LexiconSourceBadge), findsNothing);
    expect(find.text(_bdb.gloss), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    "the root's words Haqor's entry does not hold keep the other lexicons",
    (tester) async {
      tester.view.physicalSize = const Size(900, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // The looked-up word is not one of the entry's (a name, say), so the
      // sheet opens on the words the entry does not hold, as before.
      await _pumpSheet(
        tester,
        syriac: false,
        haqorLexicon: _haqorText,
        haqorLexiconCoversWord: false,
      );
      expect(find.text('Other words (2)'), findsOneWidget);
      expect(find.byType(LexiconSourceBadge), findsWidgets);
      // The entry is a tab away.
      await tester.tap(find.text('Overview'));
      await tester.pumpAndSettle();
      expect(find.text('Whole, sound, at peace.'), findsOneWidget);
      expect(find.byType(LexiconSourceBadge), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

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
        roots: [
          HaqorLexiconNameRoot(root: "שלם", entryId: "shlm", gloss: "whole"),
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
          names: const [name],
        ),
        haqorLexiconCoversWord: false,
        name: const NameSummaryEntry(
          id: 1,
          key: 'k1@Gen.1.1',
          name: 'Shelomith',
          kind: 'person',
          description: 'Woman of Dan',
          origin: '',
          occurrences: 1,
        ),
        haqorName: name,
      );
      // The name's meaning, under who it names; the sheet opens on the
      // root's entry, which lists the names formed from it.
      expect(
        find.byKey(const ValueKey('haqor-name-card-shelomith')),
        findsOneWidget,
      );
      expect(find.text('peaceful'), findsWidgets);
      expect(find.text('Whole, sound, at peace.'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('haqor-name-row-shelomith')),
        findsOneWidget,
      );
      // Its own page: the name, its meaning, its root and its evidence.
      await tester.tap(find.byKey(const ValueKey('haqor-name-card-shelomith')));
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
    expect(find.byTooltip(LexiconSource.bdb.title), findsOneWidget);
    expect(find.byTooltip(LexiconSource.klein.title), findsOneWidget);
    expect(find.byTooltip(LexiconSource.jastrow.title), findsOneWidget);
    // Jastrow's Aramaic marker, spelled out for a reader who does not know
    // his abbreviations.
    expect(find.text('Aram.'), findsOneWidget);
    expect(find.byTooltip('Aramaic (Jastrow: ch.)'), findsOneWidget);
  });

  testWidgets("a Klein entry opens on its senses, periods and etymology", (
    tester,
  ) async {
    await _pumpSheet(tester, syriac: false);
    await _openLexeme(tester);
    await tester.tap(find.text('well-being, welfare'));
    await tester.pumpAndSettle();
    expect(find.textContaining('well-being.'), findsOneWidget);
    // Klein dates the greeting sense as modern Hebrew.
    expect(find.text('NH'), findsOneWidget);
    expect(find.textContaining('Etymology'), findsOneWidget);
    expect(find.textContaining('shalāmu'), findsOneWidget);
    expect(find.textContaining('Derivatives'), findsOneWidget);
  });

  testWidgets('a Klein link opens the entry it names, and so on from there', (
    tester,
  ) async {
    final asked = <GetDictionaryEntry>[];
    await _pumpSheet(tester, syriac: false, onDictionaryRequest: asked.add);
    await _openLexeme(tester);
    await tester.tap(find.text('well-being, welfare'));
    await tester.pumpAndSettle();

    tapLink(tester, 'שׁלם');
    await tester.pump();
    expect(asked, hasLength(1));
    expect(asked.single.source, 'klein');
    expect(asked.single.key, 'U01167');
    // The link's own text heads the preview while the entry is on its way.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    assignRustSignal['DictionaryEntry']!(
      DictionaryEntry(
        requestId: asked.single.requestId,
        found: true,
        entry: const BdbSummary(
          headword: 'שׁלם',
          gloss: 'to be complete',
          contentJson:
              '{"senses":[{"form":"Qal","senses":[{"definition":'
              '[{"t":"was whole."}]}]}],"derivatives":[{"t":" "},'
              '{"t":"שָׁלֵם","rtl":true,"dref":"U01168"}]}',
          posCategory: 'verb',
          source: 'klein',
          lang: '',
          homograph: '',
        ),
      ).bincodeSerialize(),
      Uint8List(0),
    );
    await tester.pumpAndSettle();
    final preview = find.byType(AlertDialog);
    expect(
      find.descendant(of: preview, matching: find.text('to be complete')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: preview, matching: find.textContaining('was whole.')),
      findsOneWidget,
    );

    // The preview's own links open a further preview over it.
    tapLink(tester, 'שָׁלֵם');
    await tester.pump();
    expect(asked.last.key, 'U01168');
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
  });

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
          entries: [_bdb, _klein],
        ),
      ],
    );
    await _openLexeme(tester, 1);
    expect(find.byTooltip(LexiconSource.sedra.title), findsOneWidget);
    expect(find.byTooltip(LexiconSource.bdb.title), findsOneWidget);
    expect(find.byTooltip(LexiconSource.klein.title), findsOneWidget);
    // No separate root tree: SEDRA's lexemes are the family's own rows, the
    // looked-up word's marked.
    expect(find.text('Root tree'), findsNothing);
    expect(find.byKey(const ValueKey('current-lexeme-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('current-lexeme-1')), findsNothing);
  });

  test('an unknown or missing source reads as BDB', () {
    expect(LexiconSource.of(''), LexiconSource.bdb);
    expect(LexiconSource.of('klein'), LexiconSource.klein);
    expect(LexiconSource.of('jastrow'), LexiconSource.jastrow);
    expect(LexiconSource.of('sedra'), LexiconSource.sedra);
  });

  test('period markers are spelled out', () {
    expect(LexiconPeriodLabel.describe('PBH').$2, 'Post-biblical Hebrew');
    expect(LexiconPeriodLabel.describe('b. h.').$1, 'BH');
    expect(LexiconPeriodLabel.describe('ch. = h.').$1, 'Aram.');
    expect(LexiconPeriodLabel.of(''), isNull);
  });
}

void _groupedLexemeTests() {
  BdbSummary entry(String source, String homograph, String gloss) => BdbSummary(
    headword: 'שֶׁבֶת',
    gloss: gloss,
    contentJson: '',
    posCategory: 'noun',
    source: source,
    lang: '',
    homograph: homograph,
  );

  testWidgets(
    "one word's entries share one headword, numbered by their source",
    (tester) async {
      await _pumpSheet(
        tester,
        syriac: false,
        lexemes: [
          LexemeSummary(
            headword: 'שֶׁבֶת',
            posCategory: 'noun',
            isCurrent: false,
            entries: [
              entry('bdb', '', 'cessation'),
              entry('klein', 'ᴵ', 'seat, sitting'),
              entry('klein', 'ᴵᴵ', 'Anethum'),
              entry('jastrow', 'I', 'dill'),
              entry('jastrow', 'II', 'seat'),
            ],
          ),
        ],
      );
      await _openLexeme(tester);
      // The headword once, over all five entries, and no stray numeral on it.
      // The sheet reorders the points for display, so match them as a set.
      String points(String s) => String.fromCharCodes(s.runes.toList()..sort());
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Text &&
              w.data != null &&
              points(w.data!) == points('שֶׁבֶת'),
        ),
        findsOneWidget,
      );
      expect(find.text('Nouns'), findsOneWidget);
      for (final gloss in ['cessation', 'seat, sitting', 'Anethum', 'dill']) {
        expect(find.text(gloss), findsOneWidget);
      }
      // Each source's numeral stays with its own entry.
      for (final mark in ['ᴵ', 'ᴵᴵ', 'I', 'II']) {
        expect(find.text(mark), findsOneWidget);
      }
      expect(find.byTooltip(LexiconSource.klein.title), findsNWidgets(2));
      expect(find.byTooltip(LexiconSource.jastrow.title), findsNWidgets(2));
    },
  );

  testWidgets("an entry that only refers to the word keeps its own headword", (
    tester,
  ) async {
    const armour = BdbSummary(
      headword: 'שִׁרְיוֹן',
      gloss: 'body-armour',
      contentJson: '',
      posCategory: 'noun',
      source: 'bdb',
      lang: '',
      homograph: '',
    );
    const variant = BdbSummary(
      headword: 'שִׁרְיָן',
      gloss: 'see שִׁרֽיוֹן',
      contentJson: '',
      posCategory: 'other',
      source: 'klein',
      lang: '',
      homograph: '',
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
            entry('bdb', '', 'see שׂרה').copyWith(posCategory: 'other'),
            entry('bdb', '', 'Israel; Ēl persisteth; persevereth'),
            entry('klein', '', 'Israel'),
            // A clipped Jastrow excerpt, longer but no definition.
            entry('jastrow', '', 'Israel, the people. Ber. 4ᵃ ב׳ וכ׳ and it…'),
          ],
        ),
      ],
    );
    expect(find.text('Israel; Ēl persisteth; persevereth'), findsOneWidget);
    expect(find.text('×4'), findsOneWidget);
    expect(find.byTooltip(LexiconSource.klein.title), findsNothing);

    await _openLexeme(tester);
    expect(find.byTooltip(LexiconSource.klein.title), findsOneWidget);
    expect(find.text('see שׂרה'), findsOneWidget);

    await _openLexeme(tester);
    expect(find.byTooltip(LexiconSource.klein.title), findsNothing);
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
          entries: [entry('sedra', '', 'rest'), entry('bdb', '', 'cessation')],
        ),
      ],
    );
    expect(find.text('rest'), findsOneWidget);
    expect(find.text('cessation'), findsOneWidget);
  });
}
