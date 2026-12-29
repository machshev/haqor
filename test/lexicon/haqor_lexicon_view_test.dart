import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/app_settings.dart' show adminModeChanges;
import 'package:haqor/src/bindings/bindings.dart' show HaqorLexiconNameRoot;
import 'package:haqor/src/commentary_links.dart' show linkProseRoots;
import 'package:haqor/src/lexicon/haqor_lexicon_store.dart';
import 'package:haqor/src/lexicon/haqor_lexicon_view.dart';
import 'package:haqor/src/widgets/markdown_note.dart';

const _entry = '''
{
  "id": "amar",
  "root": "אמר",
  "status": "draft",
  "updated": "2026-11-06",
  "tags": ["speech"],
  "gloss": "say, speak",
  "summary": "The ordinary verb of saying.",
  "words": [
    {
      "lemma": "אָמַר",
      "pos": "verb",
      "gloss": "say",
      "stems": [
        {
          "stem": "qal",
          "gloss": "say, speak",
          "senses": [
            {
              "gloss": "say",
              "definition": "Utter words to someone.",
              "evidence": [
                { "ref": "Gen.1.3", "role": "defining", "note": "God said." },
                { "ref": "Est.1.10", "to": "Est.1.11" }
              ]
            }
          ]
        }
      ]
    }
  ],
  "cognates": [
    {
      "lang": "ar",
      "form": "أَمَرَ",
      "translit": "ʾamara",
      "gloss": "command",
      "relation": "cognate",
      "evidence": [{ "source": "lane", "locator": "p. 95" }]
    }
  ],
  "doctrine": [
    {
      "topic": "word-of-god",
      "statement": "His word is refined.",
      "evidence": [{ "ref": "Gen.1.3" }]
    },
    {
      "topic": "creation-by-word",
      "statement": "God said, and it was.",
      "evidence": [{ "ref": "Gen.1.3" }]
    }
  ]
}
''';

LexiconEntryDraft _draft() => LexiconEntryDraft(
  id: 'amar',
  data: jsonDecode(_entry) as Map<String, dynamic>,
  verses: const {
    'Gen.1.3': LexiconVerse(
      reference: 'Gen.1.3',
      book: 1,
      chapter: 1,
      verse: 3,
      original: 'וַיֹּאמֶר אֱלֹהִים יְהִי אוֹר',
      english: 'Then God said, “Let there be light.”',
    ),
    'Est.1.10': LexiconVerse(
      reference: 'Est.1.10',
      book: 34,
      chapter: 1,
      verse: 10,
      original: 'אָמַר',
      english: 'he said',
    ),
    'Est.1.11': LexiconVerse(
      reference: 'Est.1.11',
      book: 34,
      chapter: 1,
      verse: 11,
      original: 'לְהָבִיא',
      english: 'to bring',
    ),
  },
);

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

Future<void> _openTab(WidgetTester tester, String name) async {
  await tester.tap(
    find.descendant(
      of: find.byType(Tab),
      matching: find.textContaining(RegExp('^$name')),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a sister root in the summary opens its entry', (tester) async {
    final opened = <String>[];
    final entry = LexiconEntryDraft(
      id: 'knn',
      data: {
        'root': 'כננ',
        'gloss': 'base',
        'summary':
            'כּוֹנֵן is from the sister root כון, as in Gen 1:3. כננ has no verb.',
        'words': <dynamic>[],
      },
      verses: const {},
      proseRoots: const [
        HaqorLexiconNameRoot(root: 'כון', entryId: 'kwn', gloss: 'be firm'),
      ],
    );
    Widget view({bool editing = false}) => _host(
      HaqorLexiconEntryView(
        entry: entry,
        editing: editing,
        onEdit: editing ? (_, _, {required label, multiline = false}) {} : null,
        onOpenRootEntry: opened.add,
      ),
    );
    await tester.pumpWidget(view());
    await tester.pumpAndSettle();
    await tester.tapOnText(find.textRange.ofSubstring('כון'));
    expect(opened, ['kwn']);
    final note = tester.widget<MarkdownNote>(find.byType(MarkdownNote).first);
    expect('haqor-root:'.allMatches(note.data), hasLength(1));

    // While editing, a tap is for the text.
    await tester.pumpWidget(view(editing: true));
    await tester.pumpAndSettle();
    final edited = tester.widget<MarkdownNote>(find.byType(MarkdownNote).first);
    expect(edited.data, isNot(contains('haqor-root:')));
  });

  test('links a root only where it stands unpointed on its own', () {
    String link(String text) =>
        linkProseRoots(text, {'כון'}, (root) => 'x:$root');
    expect(link('see כון.'), 'see [כון](x:כון).');
    for (final text in ['כּוּן', 'כונן', 'written כון', '[כון](y)', '`כון`']) {
      expect(link(text), text);
    }
  });

  testWidgets(
    'all five phone tabs are reachable without horizontal scrolling',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _host(
          HaqorLexiconEntryView(
            entry: _draft(),
            occurrences: const Text('Matches'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(TabBar)).height, 36);
      for (final label in [
        'Overview',
        'Words (1)',
        'Cognates (1)',
        'Doctrine (2)',
        'Occurrences',
      ]) {
        expect(find.byTooltip(label).hitTestable(), findsOneWidget);
      }
      await tester.tap(find.byTooltip('Occurrences'));
      await tester.pumpAndSettle();
      expect(find.text('Matches'), findsOneWidget);
    },
  );

  testWidgets('opens the resolved word after its article is reordered', (
    tester,
  ) async {
    final entry = _draft();
    final words = entry.data['words'] as List;
    (words.first as Map)['word_id'] = 0;
    words.insert(0, {
      'word_id': 8,
      'lemma': 'אֵמֶר',
      'pos': 'noun',
      'gloss': 'saying',
    });
    await tester.pumpWidget(
      _host(HaqorLexiconEntryView(entry: entry, initialWord: 1)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Qal'), findsOneWidget);
    expect(find.text('Genesis 1:3'), findsWidgets);
  });

  testWidgets('shows the distilled entry first, then its evidence', (
    tester,
  ) async {
    await tester.pumpWidget(_host(HaqorLexiconEntryView(entry: _draft())));
    // The overview: gloss, summary, and an outline of what the entry holds.
    expect(find.text('say, speak'), findsOneWidget);
    expect(find.text('The ordinary verb of saying.'), findsOneWidget);
    expect(find.text('Creation by word'), findsOneWidget);
    expect(find.text('Word of God'), findsOneWidget);
    expect(find.text('Words (1)'), findsOneWidget);
    expect(find.text('Cognates (1)'), findsOneWidget);
    expect(find.text('Doctrine (2)'), findsOneWidget);
    // A lone word opens without a click.
    await _openTab(tester, 'Words');
    expect(find.text('Qal'), findsOneWidget);
    expect(find.text('Genesis 1:3'), findsWidgets);
    expect(find.text('Esther 1:10–11'), findsOneWidget);
    await _openTab(tester, 'Cognates');
    expect(find.text('Arabic'), findsOneWidget);
    // Readers never see the editor's note or the edit controls.
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
  });

  testWidgets('labels the reduplicated Hebrew stem Pealal', (tester) async {
    final entry = LexiconEntryDraft(
      id: 'sachar',
      data: {
        'id': 'sachar',
        'root': 'סחר',
        'words': [
          {
            'lemma': 'סָחַר',
            'pos': 'verb',
            'stems': [
              {'stem': 'pealal', 'gloss': 'pound'},
            ],
          },
        ],
      },
      verses: const {},
    );
    await tester.pumpWidget(_host(HaqorLexiconEntryView(entry: entry)));
    await _openTab(tester, 'Words');
    expect(find.text('Pealal'), findsWidgets);
  });

  testWidgets('on a phone the header scrolls away and the tabs stay', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 420);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_host(HaqorLexiconEntryView(entry: _draft())));
    await tester.pumpAndSettle();
    final root = find.byTooltip('Root');
    expect(root.hitTestable(), findsOneWidget);
    await tester.drag(find.byType(TabBarView), const Offset(0, -300));
    await tester.pumpAndSettle();
    // The root has scrolled up out of view; the tab bar is pinned in it.
    expect(root.hitTestable(), findsNothing);
    expect(
      tester.getTopLeft(find.byTooltip('Overview')).dy,
      greaterThanOrEqualTo(0),
    );
    expect(find.byTooltip('Overview').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mouse wheel scrolls adjacent lexicon tabs on desktop', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    tester.view.physicalSize = const Size(800, 420);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_host(HaqorLexiconEntryView(entry: _draft())));
    await _openTab(tester, 'Words');
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    final wheelAt = tester.getCenter(find.byType(TabBarView));
    await tester.sendEventToBinding(mouse.hover(wheelAt));
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, 300)));
    await tester.pumpAndSettle();

    debugDefaultTargetPlatformOverride = null;
    expect(find.byTooltip('Root').hitTestable(), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a verse chip opens the verse', (tester) async {
    await tester.pumpWidget(_host(HaqorLexiconEntryView(entry: _draft())));
    await _openTab(tester, 'Words');
    await tester.tap(find.text('Genesis 1:3').first);
    await tester.pumpAndSettle();
    expect(find.text('Then God said, “Let there be light.”'), findsOneWidget);
    expect(find.text('Defines the sense'), findsOneWidget);
  });

  testWidgets('editing mode hands a tapped field to the editor', (
    tester,
  ) async {
    final edits = <String>[];
    await tester.pumpWidget(
      _host(
        HaqorLexiconEntryView(
          entry: _draft(),
          editing: true,
          onEdit: (node, key, {required label, multiline = false}) =>
              edits.add('$label:${node[key]}'),
        ),
      ),
    );
    await tester.tap(find.text('The ordinary verb of saying.'));
    expect(edits, ['summary:The ordinary verb of saying.']);
  });

  test('saves in the layout jq writes', () {
    final draft = _draft();
    expect(draft.encode(), startsWith('{\n  "id": "amar",\n  "root": "אמר",'));
  });

  test('reads scripts in their own direction', () {
    expect(directionOf('אָמַר'), TextDirection.rtl);
    expect(directionOf('أَمَرَ'), TextDirection.rtl);
    expect(directionOf('ܐܡܪ'), TextDirection.rtl);
    expect(directionOf('𐤀𐤌𐤓'), TextDirection.rtl);
    expect(directionOf('𐎀𐎎𐎗'), TextDirection.ltr);
    expect(directionOf('amāru'), TextDirection.ltr);
  });

  testWidgets('shows Aramaic words and the sound a sense goes with', (
    tester,
  ) async {
    final data = jsonDecode(_entry) as Map<String, dynamic>;
    final cognate = (data['cognates'] as List).first as Map<String, dynamic>;
    cognate['id'] = 'ar-amara';
    cognate['sounds'] = {'ע': 'ġ'};
    (data['words'] as List).add({
      'lemma': 'אֶמַר',
      'lang': 'syc',
      'root': 'אמר',
      'pos': 'verb',
      'gloss': 'say',
      'cognate_ids': ['ar-amara'],
      'stems': [
        {
          'stem': 'peal',
          'gloss': 'say',
          'senses': [
            {
              'gloss': 'say',
              'definition': 'Speak.',
              'evidence': [
                {'ref': 'Rom.10.6'},
              ],
            },
          ],
        },
      ],
    });
    final entry = LexiconEntryDraft(
      id: 'amar',
      data: data,
      verses: const {
        'Rom.10.6': LexiconVerse(
          reference: 'Rom.10.6',
          book: 45,
          chapter: 10,
          verse: 6,
          original: 'μὴ εἴπῃς ἐν τῇ καρδίᾳ σου',
          english: 'Do not say in your heart',
          peshitta: 'דלא תאמר בלבך',
        ),
      },
    );
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_host(HaqorLexiconEntryView(entry: entry)));
    await _openTab(tester, 'Words');
    expect(find.text('Peshitta Syriac · root אמר'), findsOneWidget);
    await tester.tap(find.text('אֶמַר'));
    await tester.pumpAndSettle();
    expect(find.text('Peal'), findsOneWidget);
    expect(find.text('ע ġ · Arabic أَمَرَ'), findsOneWidget);
    await tester.tap(find.text('Romans 10:6'));
    await tester.pumpAndSettle();
    expect(find.text('דלא תאמר בלבך'), findsOneWidget);
    await tester.tapAt(const Offset(400, 20));
    await tester.pumpAndSettle();
    await _openTab(tester, 'Cognates');
    expect(find.text('ע = ġ'), findsOneWidget);
  });

  testWidgets('names both languages of a word Daniel and the Peshitta share', (
    tester,
  ) async {
    final data = jsonDecode(_entry) as Map<String, dynamic>;
    (data['words'] as List).add({
      'lemma': 'אֲמַר',
      'lang': ['arc', 'syc'],
      'root': 'אמר',
      'pos': 'verb',
      'gloss': 'say',
      'stems': [
        {
          'stem': 'peal',
          'gloss': 'say',
          'senses': [
            {'gloss': 'say', 'definition': 'Speak.', 'evidence': []},
          ],
        },
      ],
    });
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _host(
        HaqorLexiconEntryView(
          entry: LexiconEntryDraft(id: 'amar', data: data, verses: const {}),
        ),
      ),
    );
    await _openTab(tester, 'Words');
    expect(
      find.text('Biblical Aramaic and Peshitta Syriac · root אמר'),
      findsOneWidget,
    );
  });

  testWidgets('marks a Greek loan', (tester) async {
    final data = jsonDecode(_entry) as Map<String, dynamic>;
    ((data['words'] as List).first as Map<String, dynamic>)['greek'] = [
      {
        'lemma': 'ἀρραβών',
        'gloss': 'pledge',
        'relation': 'loan',
        'evidence': [
          {'ref': 'Gen.1.3'},
        ],
      },
    ];
    final entry = LexiconEntryDraft(id: 'amar', data: data, verses: const {});
    await tester.pumpWidget(_host(HaqorLexiconEntryView(entry: entry)));
    await _openTab(tester, 'Words');
    expect(find.text('ἀρραβών'), findsOneWidget);
    expect(find.text('loan'), findsOneWidget);
  });
  testWidgets('shows the evidence for a word, counted', (tester) async {
    final entry = LexiconEntryDraft(
      id: 'amar',
      data: jsonDecode(_entry) as Map<String, dynamic>,
      verses: const {},
      support: const [
        {
          'lemma': 'אָמַר',
          'uses': 45,
          'cited': 20,
          'defining': 8,
          'cognates': {
            'sharing': <String>[],
            'sharing_languages': 0,
            'differing': ['Arabic أَثَرٌ (footstep)'],
            'differing_languages': 1,
            'possible': <String>[],
            'balance': -2,
          },
          'kin': [
            {
              'sense': 'אָשַׁר piel: call on the right path',
              'uses': 15,
              'cited': 7,
              'defining': 2,
              'cognates': 0,
            },
          ],
          'senses': <Object>[],
        },
      ],
    );
    await tester.pumpWidget(_host(HaqorLexiconEntryView(entry: entry)));
    await _openTab(tester, 'Words');
    // The cognates for and against are in a box, shut for a reader.
    expect(find.text('Cognates: 0 for, 1 against'), findsOneWidget);
    expect(
      find.textContaining('Arabic أَثَرٌ (footstep)', findRichText: true),
      findsNothing,
    );
    await tester.tap(find.text('Cognates: 0 for, 1 against'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining(
        '45 uses · 20 verses (8 defining) · cognates: 0 for, 1 against',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining('balance -2 · 1 kin sense', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining('Arabic أَثَرٌ (footstep)', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'אָשַׁר piel: call on the right path — 15 uses, 7 verses (2 defining), 0 cognates',
        findRichText: true,
      ),
      findsOneWidget,
    );
  });
  testWidgets('in review the cognates for and against start open', (
    tester,
  ) async {
    final entry = LexiconEntryDraft(
      id: 'amar',
      data: jsonDecode(_entry) as Map<String, dynamic>,
      verses: const {},
      support: const [
        {
          'uses': 45,
          'cited': 20,
          'defining': 8,
          'balance': 1,
          'cognates': {
            'sharing': ['Arabic أَمَرَ'],
            'differing': <String>[],
            'possible': <String>[],
          },
          'kin': <Object>[],
          'senses': <Object>[],
        },
      ],
    );
    await tester.pumpWidget(
      _host(HaqorLexiconEntryView(entry: entry, showSignOff: true)),
    );
    await _openTab(tester, 'Words');
    expect(find.text('Cognates: 1 for, 0 against'), findsOneWidget);
    expect(
      find.textContaining('Arabic أَمَرَ', findRichText: true),
      findsWidgets,
    );
    await tester.tap(find.text('Cognates: 1 for, 0 against'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Cognates sharing its meaning', findRichText: true),
      findsNothing,
    );
  });

  testWidgets('words open on a click, or from the overview', (tester) async {
    final data = jsonDecode(_entry) as Map<String, dynamic>;
    (data['words'] as List).add({
      'lemma': 'אֵמֶר',
      'pos': 'noun',
      'gender': 'm',
      'gloss': 'utterance',
      'senses': [
        {'gloss': 'speech', 'definition': 'What is said.'},
      ],
    });
    final entry = LexiconEntryDraft(id: 'amar', data: data, verses: const {});
    await tester.pumpWidget(_host(HaqorLexiconEntryView(entry: entry)));
    // The overview lists both words; a tap opens that one in Words.
    expect(find.text('utterance'), findsOneWidget);
    await tester.tap(find.text('utterance'));
    await tester.pumpAndSettle();
    expect(find.text('What is said.'), findsOneWidget);
    // The other word stays closed, its outline showing what it holds.
    expect(find.text('Qal · 1 sense'), findsOneWidget);
    expect(find.text('Utter words to someone.'), findsNothing);
    await tester.tap(find.text('Qal · 1 sense'));
    await tester.pumpAndSettle();
    expect(find.text('Utter words to someone.'), findsOneWidget);
    await tester.tap(find.text('Collapse all'));
    await tester.pumpAndSettle();
    expect(find.text('Utter words to someone.'), findsNothing);
    expect(find.text('What is said.'), findsNothing);
  });

  testWidgets('joins words written alike under the one lemma', (tester) async {
    final data = jsonDecode(_entry) as Map<String, dynamic>;
    Map<String, dynamic> noun(String lemma, String gloss, String definition) =>
        {
          'lemma': lemma,
          'pos': 'noun',
          'gloss': gloss,
          'senses': [
            {'gloss': gloss, 'definition': definition},
          ],
        };
    (data['words'] as List).addAll([
      // Two nouns written alike are different words and stay apart.
      noun('אֵמֶר', 'utterance', 'What is said.'),
      // Written as the verb, another part of speech: joined to it.
      noun('אָמַר', 'a saying', 'The thing said.'),
      noun('אֵמֶר', 'promise', 'What is promised.'),
    ]);
    final entry = LexiconEntryDraft(id: 'amar', data: data, verses: const {});
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_host(HaqorLexiconEntryView(entry: entry)));

    // The overview writes the shared lemma once, the others each time.
    expect(find.text('אָמַר'), findsOneWidget);
    expect(find.text('אֵמֶר'), findsNWidgets(2));
    expect(find.text('a saying'), findsOneWidget);

    // A tap on one of the joined words opens that word alone.
    await tester.tap(find.text('a saying'));
    await tester.pumpAndSettle();
    final card = find.byKey(const ValueKey('haqor-spelling-אָמַר'));
    Finder inCard(String text) =>
        find.descendant(of: card, matching: find.text(text));
    expect(inCard('אָמַר'), findsOneWidget);
    expect(inCard('verb · noun'), findsOneWidget);
    expect(inCard('The thing said.'), findsOneWidget);
    expect(inCard('Qal · 1 sense'), findsOneWidget);
    expect(find.text('Utter words to someone.'), findsNothing);
    await tester.tap(inCard('Qal · 1 sense'));
    await tester.pumpAndSettle();
    expect(inCard('Utter words to someone.'), findsOneWidget);
    // The two nouns of one spelling keep a card each.
    expect(find.text('אֵמֶר'), findsNWidgets(2));
    expect(inCard('utterance'), findsNothing);
    expect(inCard('promise'), findsNothing);
  });

  testWidgets('groups the words by the older root each is formed from', (
    tester,
  ) async {
    final data = jsonDecode(_entry) as Map<String, dynamic>;
    data['origins'] = [
      {'id': 'top', 'gloss': 'top, summit', 'note': 'Arabic ʾamara "be high".'},
      {
        'id': 'say',
        'gloss': 'say, speak',
        'sounds': {'ע': 'ʿ'},
      },
    ];
    final words = data['words'] as List;
    (words.first as Map<String, dynamic>)['origin'] = 'say';
    words.addAll([
      {
        'lemma': 'אָמִיר',
        'origin': 'top',
        'pos': 'noun',
        'gloss': 'summit',
        'senses': [
          {'gloss': 'top', 'definition': 'The top of a tree.'},
        ],
      },
      {
        'lemma': 'אֵמֶר',
        'origin': 'say',
        'pos': 'noun',
        'gloss': 'utterance',
        'senses': [
          {'gloss': 'speech', 'definition': 'What is said.'},
        ],
      },
    ]);
    final cognates = data['cognates'] as List;
    (cognates.first as Map<String, dynamic>)['origin'] = 'say';
    cognates.addAll([
      {
        'lang': 'akk',
        'origin': 'top',
        'form': 'amāru',
        'gloss': 'be high',
        'relation': 'cognate',
        'evidence': <Object>[],
      },
      {
        'lang': 'uga',
        'form': 'amr',
        'gloss': 'see',
        'relation': 'possible',
        'evidence': <Object>[],
      },
    ]);
    final entry = LexiconEntryDraft(id: 'amar', data: data, verses: const {});
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_host(HaqorLexiconEntryView(entry: entry)));

    Finder cognateUnder(String origin, String text) => find.descendant(
      of: find.byKey(ValueKey('haqor-cognate-origin-$origin')),
      matching: find.textContaining(text),
    );
    void expectCognatesGrouped() {
      expect(cognateUnder('say', 'أَمَرَ'), findsOneWidget);
      expect(cognateUnder('top', 'amāru'), findsOneWidget);
      expect(cognateUnder('say', 'amāru'), findsNothing);
      expect(cognateUnder('', 'Not tied to one root'), findsOneWidget);
      expect(cognateUnder('', 'amr'), findsOneWidget);
    }

    // The overview's cognates and the Cognates tab are grouped alike.
    expectCognatesGrouped();
    await _openTab(tester, 'Cognates');
    expectCognatesGrouped();
    await _openTab(tester, 'Overview');

    Finder under(String origin, String text) => find.descendant(
      of: find.byKey(ValueKey('haqor-origin-$origin')),
      matching: find.text(text),
    );
    double top(String origin) =>
        tester.getTopLeft(find.byKey(ValueKey('haqor-origin-$origin'))).dy;

    // The overview heads each older root's words, in the order listed.
    expect(under('top', 'top, summit'), findsOneWidget);
    expect(under('top', 'summit'), findsOneWidget);
    expect(under('say', 'ע ʿ'), findsOneWidget);
    expect(under('say', 'say'), findsOneWidget);
    expect(under('say', 'utterance'), findsOneWidget);
    expect(under('top', 'utterance'), findsNothing);
    expect(top('top'), lessThan(top('say')));
    // The note is for the Words tab.
    expect(find.text('Arabic ʾamara "be high".'), findsNothing);

    // A word still opens itself, wherever its group puts it.
    await tester.tap(find.text('utterance'));
    await tester.pumpAndSettle();
    expect(under('say', 'What is said.'), findsOneWidget);
    expect(under('top', 'Arabic ʾamara "be high".'), findsOneWidget);
    expect(top('top'), lessThan(top('say')));
  });

  testWidgets('opens on the word the review assigned the occurrence', (
    tester,
  ) async {
    final data = jsonDecode(_entry) as Map<String, dynamic>;
    (data['words'] as List).add({
      'lemma': 'אֵמֶר',
      'pos': 'noun',
      'gloss': 'utterance',
      'senses': [
        {'gloss': 'speech', 'definition': 'What is said.'},
      ],
    });
    final entry = LexiconEntryDraft(id: 'amar', data: data, verses: const {});
    await tester.pumpWidget(
      _host(HaqorLexiconEntryView(entry: entry, initialWord: 1)),
    );
    await tester.pumpAndSettle();
    // Word 1 is open in the Words tab; word 0 stays closed.
    expect(find.text('What is said.'), findsOneWidget);
    expect(find.text('Utter words to someone.'), findsNothing);
  });

  testWidgets('a gloss opening on a Hebrew word still runs left to right', (
    tester,
  ) async {
    final data = jsonDecode(_entry) as Map<String, dynamic>;
    data['gloss'] = '(לְמַעַן) for the sake of';
    final entry = LexiconEntryDraft(id: 'amar', data: data, verses: const {});
    await tester.pumpWidget(_host(HaqorLexiconEntryView(entry: entry)));
    final gloss = tester.widget<Text>(find.text('(לְמַעַן) for the sake of'));
    expect(gloss.textDirection, TextDirection.ltr);
  });

  testWidgets('a summary is Markdown: paragraphs and a list', (tester) async {
    final data = jsonDecode(_entry) as Map<String, dynamic>;
    data['summary'] = 'Two accounts.\n\n- The number.\n- A loan.';
    final entry = LexiconEntryDraft(id: 'amar', data: data, verses: const {});
    await tester.pumpWidget(_host(HaqorLexiconEntryView(entry: entry)));
    expect(find.text('Two accounts.'), findsOneWidget);
    // Each item is its own line, its marker drawn and not written out.
    expect(find.text('The number.'), findsOneWidget);
    expect(find.text('A loan.'), findsOneWidget);
    expect(find.textContaining('- The number'), findsNothing);
  });

  testWidgets('a doctrine statement is Markdown too', (tester) async {
    final data = jsonDecode(_entry) as Map<String, dynamic>;
    ((data['doctrine'] as List).first as Map)['statement'] =
        'What the verses show.\n\n- He spoke.\n- It was.';
    final entry = LexiconEntryDraft(id: 'amar', data: data, verses: const {});
    await tester.pumpWidget(_host(HaqorLexiconEntryView(entry: entry)));
    await _openTab(tester, 'Doctrine');
    expect(find.text('What the verses show.'), findsOneWidget);
    expect(find.text('He spoke.'), findsOneWidget);
    expect(find.textContaining('- He spoke'), findsNothing);
  });

  testWidgets('marks an entry not yet signed off, and only that', (
    tester,
  ) async {
    LexiconEntryDraft entry(Map<String, dynamic> status) {
      final data = jsonDecode(_entry) as Map<String, dynamic>..addAll(status);
      return LexiconEntryDraft(id: 'amar', data: data, verses: const {});
    }

    await tester.pumpWidget(_host(HaqorLexiconEntryView(entry: _draft())));
    expect(find.text('Not yet reviewed'), findsOneWidget);

    await tester.pumpWidget(
      _host(
        HaqorLexiconEntryView(
          key: const ValueKey('changed'),
          entry: entry({'status': 'reviewed', 'reviewed': '2026-11-01'}),
        ),
      ),
    );
    expect(find.text('Changed since review'), findsOneWidget);

    await tester.pumpWidget(
      _host(
        HaqorLexiconEntryView(
          key: const ValueKey('signed'),
          entry: entry({'status': 'reviewed', 'reviewed': '2026-11-06'}),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('lexicon-unreviewed-amar')), findsNothing);
    expect(find.text('Not yet reviewed'), findsNothing);
  });

  testWidgets('with admin tools on, the unreviewed mark links to review', (
    tester,
  ) async {
    addTearDown(() => adminModeChanges.value = false);
    await tester.pumpWidget(_host(HaqorLexiconEntryView(entry: _draft())));
    const link = ValueKey('lexicon-unreviewed-link-amar');
    expect(find.byKey(link), findsNothing);

    adminModeChanges.value = true;
    await tester.pump();
    expect(find.byKey(link), findsOneWidget);
  });

  testWidgets('a compound name listed under a root links each of its roots', (
    tester,
  ) async {
    // As a root's overview lists it: the JSON alone, no verses or roots.
    final listed = LexiconEntryDraft(
      id: '2ea7iyraam',
      data: {
        'id': '2ea7iyraam',
        'name': 'אֲחִירָם',
        'english': 'Ahiram',
        'root': 'רומ',
        'entry': 'rwm',
        'additional_roots': ['אחה'],
        'people': <String>[],
        'status': 'draft',
        'updated': '2026-12-01',
        'gloss': 'my brother is exalted',
        'summary': 'A son of Benjamin.',
        'evidence': [
          {'ref': 'Num.26.38', 'role': 'defining'},
        ],
      },
      verses: const {},
    );
    expect(listed.needsDetail, isTrue);
    expect(listed.formedFrom.map((r) => r.root), ['רומ', 'אחה']);
    final store = _DetailStore();
    await tester.pumpWidget(
      MaterialApp(
        home: HaqorLexiconNamePage(name: listed, store: store),
      ),
    );
    await tester.pumpAndSettle();
    expect(store.loaded, ['2ea7iyraam']);
    expect(find.text('From the roots'), findsOneWidget);
    // Both roots have entries, so both link, each glossed by its entry.
    expect(find.byKey(const ValueKey('haqor-name-root')), findsOneWidget);
    expect(find.byKey(const ValueKey('haqor-name-root-1')), findsOneWidget);
    expect(find.textContaining('brother'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a compound name opened from its second root links its first to its own entry',
    (tester) async {
      // Ahiram opened from אחה's entry: only the אחה link goes back; the רומ
      // link must open רומ, not return to אחה.
      final name = LexiconEntryDraft(
        id: '2ea7iyraam',
        data: {
          'id': '2ea7iyraam',
          'name': 'אֲחִירָם',
          'english': 'Ahiram',
          'root': 'רומ',
          'entry': 'rwm',
          'additional_roots': ['אחה'],
          'people': <String>[],
          'status': 'draft',
          'updated': '2026-12-01',
          'gloss': 'my brother is exalted',
          'summary': 'A son of Benjamin.',
          'evidence': [
            {'ref': 'Num.26.38', 'role': 'defining'},
          ],
        },
        verses: const {},
        nameRoots: const [
          HaqorLexiconNameRoot(root: 'רומ', entryId: 'rwm', gloss: 'be high'),
          HaqorLexiconNameRoot(root: 'אחה', entryId: '27h', gloss: 'brother'),
        ],
      );
      var back = 0;
      final opened = <String>[];
      await tester.pumpWidget(
        _host(
          HaqorLexiconEntryView(
            entry: name,
            onOpenRoot: () => back++,
            rootBehind: '27h',
            onOpenRootEntry: opened.add,
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('haqor-name-root')));
      expect(opened, ['rwm']);
      expect(back, 0);
      await tester.tap(find.byKey(const ValueKey('haqor-name-root-1')));
      expect(opened, ['rwm']);
      expect(back, 1);
    },
  );
}

/// Answers a listed name's detail fetch with its resolved roots.
class _DetailStore extends HaqorLexiconStore {
  final loaded = <String>[];

  @override
  Future<LexiconEntryDraft> loadEntry(LexiconEntryDraft entry) async {
    loaded.add(entry.id);
    return LexiconEntryDraft(
      id: entry.id,
      data: entry.data,
      verses: const {},
      nameRoots: const [
        HaqorLexiconNameRoot(root: 'רומ', entryId: 'rwm', gloss: 'be high'),
        HaqorLexiconNameRoot(
          root: 'אחה',
          entryId: '27h',
          gloss: 'brother, sister; kinsman',
        ),
      ],
    );
  }
}
