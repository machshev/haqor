import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/bindings/bindings.dart'
    show
        GetVerseTexts,
        VerseTexts,
        VerseTextEntry,
        TranslationSpanEntry,
        assignRustSignal;
import 'package:haqor/src/christadelphian_readings.dart';
import 'package:haqor/src/presiding/meeting_checks.dart';
import 'package:haqor/src/presiding/memorial_kjv.dart';
import 'package:haqor/src/presiding/memorial_reading.dart';
import 'package:haqor/src/presiding/presiding_page.dart';
import 'package:haqor/src/presiding/presiding_store.dart';
import 'package:haqor/src/presiding/service.dart';
import 'package:shared_preferences/shared_preferences.dart';

ValueChanged<GetVerseTexts> _replyWithTranslation(
  List<GetVerseTexts> sent,
) => (request) {
  sent.add(request);
  assignRustSignal['VerseTexts']!(
    VerseTexts(
      requestId: request.requestId,
      englishOnly: request.englishOnly,
      verses: [
        for (final ref in request.refs)
          VerseTextEntry(
            book: ref.book,
            chapter: ref.chapter,
            verse: ref.verse,
            text: 'gloss',
            glossWords: const [],
            sourceWords: const [],
            translation: [
              TranslationSpanEntry(
                text: switch ((ref.book, ref.verse)) {
                  (41, 22) => 'And he said, “Take. This is my body.”',
                  (41, 24) =>
                    'And he said to them, “This is my blood of the covenant, which is being poured out for many.',
                  (41, 25) => 'Truly I say to you …”',
                  _ => 'Translation ${ref.verse}',
                },
                supplied: false,
                words: const [],
              ),
            ],
          ),
      ],
    ).bincodeSerialize(),
    Uint8List(0),
  );
};

void main() {
  test('KJV covers every memorial passage and preserves split boundaries', () {
    for (final passage in MemorialPassage.values) {
      final whole = kjvLines(passage.whole);
      expect(whole, hasLength(passage.last - passage.first + 1));
      expect(whole, everyElement(isNotEmpty));
      if (passage.wineVerse == null) continue;
      expect([...kjvLines(passage.bread), ...kjvLines(passage.wine)], whole);
      expect(
        kjvLines(passage.spokenBread).single,
        startsWith(passage.book == 42 ? 'This is my body' : 'Take, eat'),
      );
      expect(
        kjvLines(passage.spokenWine).first,
        startsWith(switch (passage.book) {
          40 => 'Drink ye all of it',
          41 => 'This is my blood',
          _ => 'This cup is the new testament',
        }),
      );
    }
  });

  testWidgets('memorial wording follows the reader from bread to wine', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final sent = <GetVerseTexts>[];
    Future<void> showReading(MemorialRange passage) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MemorialReading(
            key: ValueKey(passage),
            passage: passage,
            prefs: prefs,
            send: _replyWithTranslation(sent),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await showReading(MemorialPassage.paul.bread);
    expect(find.textContaining('Translation 23'), findsOneWidget);
    await tester.tap(find.text('KJV'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Translation 23'), findsNothing);
    expect(
      find.textContaining(
        'And when he had given thanks, he brake it, and said, Take, eat:',
      ),
      findsOneWidget,
    );
    await showReading(MemorialPassage.mark.spokenWine);
    expect(sent, hasLength(1));
    expect(find.textContaining('And he said unto them'), findsNothing);
    expect(
      find.textContaining('shed for many. Verily I say unto you'),
      findsOneWidget,
    );
    await tester.tap(find.text('Haqor'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('This is my blood of the covenant'),
      findsOneWidget,
    );
  });

  test('after-prayer readings show direct speech across verse boundaries', () {
    expect(
      spokenWords(['And he said, “Take, eat. This is my body.”']),
      'Take, eat. This is my body.',
    );
    expect(
      spokenWords([
        'saying, “Drink from it, all of you.',
        'For this is my blood.',
        'Until that day.”',
      ]),
      'Drink from it, all of you. For this is my blood. Until that day.',
    );
    expect(
      spokenWords([
        'after the supper, saying, “This cup is the new covenant in my blood, which is poured out for you.',
      ]),
      'This cup is the new covenant in my blood, which is poured out for you.',
    );
    expect(spokenWords(['No direct speech.']), isEmpty);
  });

  test(
    'short references exclude the narrative and leave ordinary splits intact',
    () {
      for (final (passage, bread, wine) in [
        (MemorialPassage.paul, '1 Corinthians 11:24', '1 Corinthians 11:25'),
        (MemorialPassage.mark, 'Mark 14:22', 'Mark 14:24–25'),
        (MemorialPassage.matthew, 'Matthew 26:26', 'Matthew 26:27–29'),
        (MemorialPassage.lukeShort, 'Luke 22:19', 'Luke 22:20'),
      ]) {
        expect(passage.spokenBread.reference, bread);
        expect(passage.spokenWine.reference, wine);
        expect(
          passage.spokenBread.wordsOnly && passage.spokenWine.wordsOnly,
          isTrue,
        );
        expect(
          passage.whole.wordsOnly ||
              passage.bread.wordsOnly ||
              passage.wine.wordsOnly,
          isFalse,
        );
      }
    },
  );

  testWidgets(
    'select a full introduction and open the two short readings after prayers',
    (tester) async {
      final sent = <GetVerseTexts>[];
      final (open, tap) = await _startMeeting(
        tester,
        sendVerseRequest: _replyWithTranslation(sent),
      );
      await tap(find.text('Prepare'));
      await tester.scrollUntilVisible(
        find.text('Whole before bread'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tap(find.text('1 Corinthians 11:23–26'));
      await tap(find.text('1 Corinthians 11:23–29').last);
      await tap(find.text('Whole before bread'));
      await tap(find.text('Whole + after prayers').last);
      await tester.ensureVisible(find.text('Luke 22:19–20'));
      await tester.pumpAndSettle();
      await tap(find.text('Luke 22:19–20'));
      await tap(find.text('Mark 14:22–25').last);
      await tester.pumpWidget(const SizedBox());
      await open();
      await tap(find.text('View'));
      for (final (ref, book, verses) in [
        ('1 Corinthians 11:23–29', 46, [23, 24, 25, 26, 27, 28, 29]),
        ('Mark 14:22', 41, [22]),
        ('Mark 14:24–25', 41, [24, 25]),
      ]) {
        await tester.scrollUntilVisible(
          find.text(ref),
          180,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        await tap(find.text(ref));
        expect(sent.last.refs.first.book, book);
        expect(sent.last.refs.map((r) => r.verse), verses);
        if (book == 41) {
          expect(find.textContaining('he said'), findsNothing);
          expect(
            find.text(
              verses.first == 22
                  ? 'Take. This is my body.'
                  : 'This is my blood of the covenant, which is being poured out for many. Truly I say to you …',
            ),
            findsOneWidget,
          );
        } else {
          expect(find.textContaining('Translation 23'), findsOneWidget);
        }
        await tap(find.text('Close'));
      }
    },
  );

  testWidgets('editing the memorial introduction saves a favourite', (
    tester,
  ) async {
    final (_, tap) = await _startMeeting(tester);
    final edit = find.byTooltip('Edit Bread and wine introduction');
    await tester.scrollUntilVisible(
      edit,
      230,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tap(edit);
    await tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('1 Corinthians 11:23–26'),
      ),
    );
    await tap(find.text('Matthew 26:26–29').last);
    await tester.ensureVisible(find.text('Whole before bread'));
    await tester.pumpAndSettle();
    await tap(find.text('Whole before bread'));
    await tap(find.text('Split before prayers').last);
    await tap(find.text('Save'));
    final store = await PresidingStore.load();
    final template = store.services[store.selected].fresh(
      'Memorial',
      template: true,
    );
    final next = template.fresh('Sunday');
    expect(
      next.runningOrder
          .where((i) => i.kind == Kind.introduction)
          .map((i) => i.readingRange.reference),
      ['Matthew 26:26', 'Matthew 26:27–29'],
    );
    expect(
      next.items.singleWhere((i) => i.kind == Kind.introduction).introduction,
      MemorialPassage.matthew,
    );
  });

  testWidgets(
    'choose and read the entire introduction without advancing View',
    (tester) async {
      final sent = <GetVerseTexts>[];
      final (open, tap) = await _startMeeting(
        tester,
        sendVerseRequest: _replyWithTranslation(sent),
      );
      await tap(find.text('Prepare'));
      await tester.scrollUntilVisible(
        find.text('1 Corinthians 11:23–26'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tap(find.text('1 Corinthians 11:23–26'));
      await tap(find.text('Luke 22:14–20').last);
      final store = await PresidingStore.load();
      final saved = PresidingStore(store.prefs).services[store.selected];
      final index = saved.items.indexWhere((i) => i.kind == Kind.introduction);
      expect(saved.items[index + 1].label, 'Prayer for the bread');
      expect(saved.items[index].introduction, MemorialPassage.luke);
      expect(
        saved.fresh('Next Sunday').items[index].introduction,
        MemorialPassage.luke,
      );
      expect(saved.roles, hasLength(7));
      await tester.pumpWidget(const SizedBox());
      await open();
      await tap(find.text('View'));
      final button = find.text('Luke 22:14–20');
      await tester.scrollUntilVisible(
        button,
        220,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tap(button);
      expect(sent.single.englishOnly && sent.single.greek, isTrue);
      expect(
        sent.single.refs.every((r) => r.book == 42 && r.chapter == 22),
        isTrue,
      );
      expect(sent.single.refs.map((r) => r.verse), [
        14,
        15,
        16,
        17,
        18,
        19,
        20,
      ]);
      expect(find.textContaining('Translation 14'), findsOneWidget);
      expect(find.textContaining('Translation 20'), findsOneWidget);
      await tap(find.text('Close'));
      expect(find.text('NOT READY TO START'), findsOneWidget);
      expect(store.services[store.selected].items[index].completed, isFalse);

      await tap(find.text('Prepare'));
      final split = find.text('Whole before bread');
      await tester.scrollUntilVisible(
        split,
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tap(split);
      await tap(find.text('Split before prayers').last);
      final meeting = store.services[store.selected];
      for (final item in meeting.items.take(index)) {
        item.completed = true;
      }
      await tap(find.text('View'));
      expect(find.text('Next · Bread introduction'), findsOneWidget);
      for (final (label, reference, verses) in [
        ('Bread introduction', 'Luke 22:14–19', [14, 15, 16, 17, 18, 19]),
        ('Wine introduction', 'Luke 22:20', [20]),
      ]) {
        final button = find.text(reference);
        await tester.scrollUntilVisible(
          button,
          180,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        await tap(button);
        expect(sent.last.refs.map((r) => r.verse), verses);
        await tap(find.text('Close'));
        expect(find.text('Next · $label'), findsOneWidget);
        await tester.ensureVisible(find.text(label));
        await tester.pumpAndSettle();
        await tap(find.text(label));
        if (label == 'Bread introduction') {
          for (final step in ['Prayer for the bread', '[Bread]']) {
            await tester.ensureVisible(find.text(step));
            await tester.pumpAndSettle();
            await tap(find.text(step));
          }
        }
      }
      expect(find.text('Next · Prayer for the wine'), findsOneWidget);
      final restored = PresidingStore(store.prefs).services[store.selected];
      expect(
        restored.runningOrder
            .where((i) => i.kind == Kind.introduction)
            .map((i) => i.completed),
        [true, true],
      );
    },
  );

  testWidgets('empty welfare is grey and skipped until a notice is added', (
    tester,
  ) async {
    final (_, tap) = await _startMeeting(tester);
    final store = await PresidingStore.load();
    final meeting = store.services[store.selected];
    meeting.items.first.completed = true;
    await tap(find.text('Welfare'));
    await tap(find.text('Add notice'));
    await tester.enterText(find.byType(TextFormField), '   ');
    await tap(find.text('View'));
    final row = find.widgetWithText(ListTile, 'Welfare announcements');
    expect(tester.widget<ListTile>(row).enabled, isFalse);
    expect(find.text('Next · Welcome to visitors'), findsOneWidget);
    expect(find.text('1 of 16 done'), findsOneWidget);
    await tap(find.text('Welfare'));
    await tester.enterText(find.byType(TextFormField), 'Visits welcome');
    await tap(find.text('View'));
    expect(tester.widget<ListTile>(row).enabled, isTrue);
    expect(find.text('Next · Welfare announcements'), findsOneWidget);
    expect(find.text('1 of 17 done'), findsOneWidget);
  });

  testWidgets(
    'welfare notices are separate from the welcome and stay with the meeting',
    (tester) async {
      final (open, tap) = await _startMeeting(tester);
      await tap(find.text('Welfare'));
      await tap(find.text('Add notice'));
      await tester.enterText(find.byType(TextFormField), 'Visit on Monday');
      await tap(find.text('Add notice'));
      await tester.enterText(find.byType(TextFormField).last, 'Meals needed');
      await tester.enterText(
        find.byType(TextFormField).first,
        'Visit on Tuesday',
      );
      await tester.pumpAndSettle();
      await tester.timedDrag(
        find.byIcon(Icons.drag_indicator).first,
        const Offset(0, 110),
        const Duration(milliseconds: 500),
      );
      await tester.pumpAndSettle();
      await tap(find.text('View'));
      expect(find.text('• Meals needed\n• Visit on Tuesday'), findsOneWidget);
      expect(find.text('Welcome to visitors'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await open();
      await tap(find.text('Welfare'));
      expect(find.text('Meals needed'), findsOneWidget);
      await tap(find.byTooltip('Remove notice 2'));
      await tap(find.text('Remove'));
      expect(find.text('Visit on Tuesday'), findsNothing);
      final store = await PresidingStore.load();
      final saved = PresidingStore(store.prefs).services[store.selected];
      expect(saved.items[1].welfareSummary, '• Meals needed');
      expect(saved.fresh('Next week').items[1].notices, isEmpty);
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets('View emphasises numbers, passages and names in $brightness', (
      tester,
    ) async {
      final colors = ColorScheme.fromSeed(
        seedColor: const Color(0xff2d5a27),
        brightness: brightness,
      );
      final (_, tap) = await _startMeeting(
        tester,
        theme: ThemeData(colorScheme: colors),
      );
      final store = await PresidingStore.load();
      final meeting = store.services[store.selected];
      meeting.items.first.hymn = 123;
      meeting.items.last.completed = true;
      meeting.items[3].person = 'James';
      meeting.items[4].portions[1]
        ..details = 'Acts 2'
        ..person = 'Dave';
      meeting.items.insert(
        4,
        ServiceItem(Kind.reading, 'Extra reading', details: 'Psalm 23'),
      );
      await tap(find.text('View'));

      Color accent(String line, String value) {
        final text = tester.widget<Text>(find.textContaining(line));
        final span = (text.textSpan! as TextSpan).children!
            .whereType<TextSpan>()
            .singleWhere((s) => s.text == value);
        expect(span.style!.fontWeight, FontWeight.bold);
        return span.style!.color!;
      }

      final hymn = accent('Opening hymn · 123', '123');
      await tester.drag(find.byType(ListView), const Offset(0, -160));
      await tester.pumpAndSettle();
      final passage = accent('Acts 2 · Dave', 'Acts 2');
      final name = accent('Acts 2 · Dave', 'Dave');
      expect(accent('James', 'James'), name);
      expect(accent('Psalm 23', 'Psalm 23'), passage);
      final accents = {hymn, passage, name};
      expect(accents, hasLength(3));
      for (final color in accents) {
        for (final background in [colors.surface, colors.primaryContainer]) {
          final ratio =
              (color.computeLuminance() + 0.05) /
              (background.computeLuminance() + 0.05);
          expect(
            ratio >= 4.5 || 1 / ratio >= 4.5,
            isTrue,
            reason: '$color against $background',
          );
        }
      }
      await tester.drag(find.byType(ListView), const Offset(0, 180));
      await tester.pumpAndSettle();
      await tap(find.text('Opening hymn · 123'));
      expect(
        accent('Opening hymn · 123', '123'),
        colors.onSurface.withValues(alpha: 0.5),
      );
    });
  }

  testWidgets(
    'finishing the visible order links directly to unfinished clear-up',
    (tester) async {
      final (open, tap) = await _startMeeting(tester);
      final store = await PresidingStore.load();
      final meeting = store.services[store.selected];
      meeting.items.first.hymn = 123;
      meeting.items.last.skipped = true;
      for (final item in meeting.items) {
        for (final cause in item.collections) {
          cause.enabled = false;
        }
      }
      for (final item in meeting.runningOrder.skip(1)) {
        item.completed = true;
      }
      final reminder = find.text('Complete post-meeting checklist');
      await tap(find.text('View'));
      expect(reminder, findsNothing);
      await tap(find.text('Opening hymn · 123'));
      expect(reminder, findsOneWidget);
      await tap(find.text('Opening hymn · 123'));
      expect(reminder, findsNothing);
      await tap(find.text('Opening hymn · 123'));
      await tester.pumpWidget(const SizedBox());
      await open();
      await tap(find.text('View'));
      await tap(reminder);
      await tap(find.text('Put away the hymn numbers'));
      await tap(find.text('View'));
      expect(find.text('Meeting complete'), findsOneWidget);
      expect(reminder, findsNothing);
      meeting.numbersAway = false;
      for (final item in meeting.items.where((i) => i.kind == Kind.hymn)) {
        item.skipped = true;
      }
      await tap(find.text('Checks'));
      expect(find.text('No hymn numbers to put away.'), findsOneWidget);
      await tap(find.text('View'));
      expect(reminder, findsNothing);
    },
  );

  testWidgets('Checks and View require both lecture announcement fields', (
    tester,
  ) async {
    final meeting = Service('Lecture', [
      ServiceItem(Kind.lectureAnnouncements, 'Announcements'),
    ], bibleOut: true);
    final (_, tap) = await _startMeeting(
      tester,
      saved: {
        'templatesAdded': true,
        'services': [meeting],
      },
    );
    await tap(find.text('View'));
    expect(find.text('NOT READY TO START'), findsOneWidget);
    await tap(find.text('Complete checks to start'));
    expect(find.text('Start meeting'), findsNothing);
    expect(
      find.text('Next week’s subject\nNext week’s speaker'),
      findsOneWidget,
    );
    await tap(find.text('Missing in Prepare'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Next week’s subject'),
      'The resurrection',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Next week’s speaker'),
      '   ',
    );
    await tap(find.text('Checks'));
    expect(find.text('Next week’s speaker'), findsOneWidget);
    expect(find.text('Start meeting'), findsNothing);
    await tap(find.text('Missing in Prepare'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Next week’s speaker'),
      'James',
    );
    await tap(find.text('Checks'));
    expect(find.text('Missing in Prepare'), findsNothing);
    expect(find.text('Start meeting'), findsOneWidget);
    await tap(find.text('Prepare'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Next week’s subject'),
      '',
    );
    await tap(find.text('Checks'));
    expect(find.text('Next week’s subject'), findsOneWidget);
    expect(find.text('Start meeting'), findsNothing);
  });

  test('only active Prepare fields block starting', () {
    final collection = ServiceItem(Kind.collection, 'Collections');
    final meeting = Service('Evening', [
      ServiceItem(Kind.lectureAnnouncements, 'Announcements', skipped: true),
      collection,
      ServiceItem(Kind.hymn, 'Opening hymn', hymnPosted: true),
      ServiceItem(
        Kind.reading,
        'Reading',
        person: 'James',
        bookmarked: true,
        details: ' ',
      ),
    ], bibleOut: true);
    collection.collections[0].enabled = false;
    collection.collections[1].cause = ' ';
    collection.collections[2].cause = 'Hall';
    expect(meeting.missingPreparation, [
      'Collections · Cause 2',
      'Opening hymn',
      'Reading passage',
    ]);
    meeting.items[2].skipped = true;
    meeting.items[3].details = 'Psalm 1';
    expect(meeting.checksComplete, isFalse);
    collection.collections[1].cause = 'Welfare';
    expect(meeting.checksComplete, isTrue);
    collection.collections[1].cause = '';
    expect(meeting.checksComplete, isFalse);
    collection.collections[1].enabled = false;
    expect(meeting.checksComplete, isTrue);
  });

  test('only active pre-meeting tasks gate the start', () {
    final prayer = ServiceItem(Kind.prayer, 'Prayer');
    final meeting = Service('Evening', [
      prayer,
      ServiceItem(Kind.hymn, 'Skipped hymn', skipped: true),
      ServiceItem(Kind.reading, 'Skipped reading', skipped: true),
    ], bibleOut: true);
    expect(meeting.checksComplete, isFalse);
    prayer.person = 'James';
    expect(meeting.checksComplete, isTrue);
    meeting.bibleOut = false;
    expect(meeting.checksComplete, isFalse);
  });

  testWidgets(
    'Roles highlights open passages and keeps filled roles editable',
    (tester) async {
      final (_, tap) = await _startMeeting(tester);
      await tap(find.text('Roles'));
      final passage = find.text(
        christadelphianReadingsFor(DateTime.now())[1].reference.trim(),
      );
      TextStyle style(Finder text) => tester.widget<Text>(text).style!;
      final openStyle = style(passage);
      expect(
        openStyle.fontSize,
        greaterThan(style(find.text('2nd portion')).fontSize!),
      );
      expect(openStyle.fontWeight, FontWeight.bold);
      expect(find.text('Roles to assign · 7'), findsOneWidget);
      expect(find.text('Open'), findsWidgets);
      final reader = find.byType(TextFormField).at(1);
      await tester.enterText(reader, 'Dave');
      await tester.pumpAndSettle();
      expect(find.text('Filled'), findsOneWidget);
      expect(find.text('Roles to assign · 6'), findsOneWidget);
      expect(
        style(passage).color,
        Theme.of(tester.element(passage)).colorScheme.onSurfaceVariant,
      );
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText).at(1))
            .focusNode
            .hasFocus,
        isTrue,
      );
      await tester.enterText(reader, '');
      await tester.pumpAndSettle();
      expect(style(passage), openStyle);
      expect(find.byType(Checkbox), findsNothing);
      await tester.enterText(reader, '   ');
      await tester.pumpAndSettle();
      expect(find.text('Filled'), findsNothing);
      expect(find.text('Roles to assign · 7'), findsOneWidget);
    },
  );

  testWidgets('hymnboard keeps repeats in order and omits skipped jobs', (
    tester,
  ) async {
    final meeting = Service('Sunday', [
      ServiceItem(Kind.hymn, 'Opening', hymn: 321),
      ServiceItem(Kind.hymn, 'Skipped', hymn: 99, skipped: true),
      ServiceItem(Kind.hymn, 'Middle', hymn: 11),
      ServiceItem(Kind.reading, 'Extra reading', skipped: true),
      ServiceItem(Kind.hymn, 'Closing', hymn: 321),
    ]);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MeetingChecks(
            service: meeting,
            change: (update) => update(),
            openPrepare: () {},
            openRoles: () {},
            openMeeting: () {},
          ),
        ),
      ),
    );
    expect(find.text('99'), findsNothing);
    expect(find.textContaining('Extra reading'), findsNothing);
    final repeated = find.text('321');
    expect(repeated, findsNWidgets(2));
    final middle = tester.getCenter(find.text('11')).dy;
    expect(tester.getCenter(repeated.first).dy, lessThan(middle));
    expect(tester.getCenter(repeated.last).dy, greaterThan(middle));
    await tester.tap(repeated.last);
    expect(meeting.items.first.hymnPosted, isFalse);
    expect(meeting.items.last.hymnPosted, isTrue);
  });

  testWidgets('meeting checks persist independently of the running order', (
    tester,
  ) async {
    final (_, tap) = await _startMeeting(tester);
    await tap(find.text('Prepare'));
    await tester.enterText(find.byType(TextFormField).first, '123');
    await tap(find.text('2nd portion'));
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      ),
      'Psalm 23',
    );
    await tap(find.text('Save'));
    await tap(find.text('Checks'));
    await tap(find.text('123'));
    expect(find.byType(TextFormField), findsNothing);
    await tap(find.text('Volunteers · 0/7'));
    expect(find.text('Roles to assign · 7'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'James');
    await tester.pumpAndSettle();
    await tap(find.text('Checks'));
    expect(find.text('Volunteers · 1/7'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Bookmark · 2nd portion'),
      250,
      scrollable: find
          .descendant(
            of: find.byType(ListView).first,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tap(find.text('Put out the lectern Bible'));
    await tap(find.text('Bookmark · 2nd portion'));
    await tap(find.text('After meeting'));
    await tap(find.text('Put away the hymn numbers'));
    await tap(find.text('Roles'));
    expect(find.text('Roles to assign · 6'), findsOneWidget);
    await tap(find.text('View'));
    expect(find.text('Complete checks to start'), findsOneWidget);
    await tap(find.text('Opening hymn · 123'));
    expect(find.text('Before meeting'), findsOneWidget);

    final data = jsonDecode(
      (await SharedPreferences.getInstance()).getString(
        'presiding.services.v1',
      )!,
    );
    final saved = Service.fromJson(data['services'][data['selected']]);
    expect(saved.bibleOut && saved.numbersAway, isTrue);
    expect(saved.meetingStarted, isFalse);
    expect(saved.items.first.hymnPosted, isTrue);
    expect(saved.items[3].person, 'James');
    expect(saved.items[4].portions[1].bookmarked, isTrue);
    final fresh = saved.fresh('Next week');
    expect(fresh.bibleOut || fresh.numbersAway, isFalse);
    expect(
      fresh.items.any((i) => i.hymnPosted || i.roleFilled || i.bookmarked),
      isFalse,
    );
    await tap(find.text('Prepare'));
    await tester.enterText(find.byType(TextFormField).first, '321');
    await tap(find.text('Checks'));
    expect(
      tester
          .widget<CheckboxListTile>(
            find.widgetWithText(CheckboxListTile, '321'),
          )
          .value,
      isFalse,
    );
  });

  testWidgets('only an unchanged Sunday template is upgraded', (tester) async {
    const key = 'presiding.services.v1';
    final custom = Service.originalSunday();
    custom.items.first.label = 'Local welcome';
    final meeting = Service.originalSunday().fresh(
      'Sunday memorial meeting',
      date: DateTime(2026, 12, 20),
    );
    meeting.items.first.completed = true;
    SharedPreferences.setMockInitialValues({
      key: jsonEncode({
        'templatesAdded': true,
        'selected': 0,
        'services': [Service.originalSunday(), custom, meeting],
      }),
    });
    final source = await tester.runAsync(
      () => rootBundle.loadString('assets/green_hymns.json'),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: DefaultAssetBundle(
          bundle: _Assets(source!),
          child: const PresidingPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Welfare announcements'), findsOneWidget);
    await tester.tap(find.text('Use template'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Sunday service');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final saved = jsonDecode(
      (await SharedPreferences.getInstance()).getString(key)!,
    );
    final rows = saved['services'] as List;
    expect(jsonEncode(rows[1]), jsonEncode(custom));
    final upgraded = Service.fromJson(rows[2]);
    expect(upgraded.items.first.completed, isTrue);
    expect(upgraded.items[3].label, 'Readings');
    expect(upgraded.date, meeting.date);
    expect(Service.fromJson(rows.last).items.map((i) => i.label), [
      'Opening hymn',
      'Welfare announcements',
      'Welcome to visitors',
      'Opening prayer',
      'Readings',
      'Weekly announcements',
      'Collections',
      'Hymn',
      '[Remove cloth]',
      'Exhortation',
      'Bread and wine introduction',
      'Prayer for the bread',
      '[Bread]',
      'Prayer for the wine',
      '[Wine]',
      'Closing hymn',
      'Closing prayer',
    ]);
  });

  testWidgets(
    'version 1 saved Lecture keeps its order and opens announcements in Prepare',
    (tester) async {
      final old = Service.templates()[1]
        ..items.removeWhere((i) => i.kind == Kind.lectureAnnouncements);
      final meeting = old.fresh('Lecture');
      meeting.items[3].skipped = true;
      meeting.items[4].details = 'Today’s subject';
      meeting.items.insert(5, ServiceItem(Kind.other, 'announcements'));
      final (_, tap) = await _startMeeting(
        tester,
        saved: {
          'templatesAdded': true,
          'lectureOrderVersion': 1,
          'ids': ['default-Lecture', 'meeting'],
          'revisions': {'default-Lecture': '', 'meeting': '123'},
          'services': [old, meeting],
          'selected': 1,
        },
      );
      await tap(find.text('Prepare'));
      expect(find.text('Next week’s subject'), findsOneWidget);
      expect(find.text('Next week’s speaker'), findsOneWidget);
      final store = PresidingStore(await SharedPreferences.getInstance());
      expect(store.selected, 1);
      for (final s in store.services) {
        expect(s.items, hasLength(8));
        expect(s.items[5].kind, Kind.lectureAnnouncements);
      }
      expect(store.services.last.items[3].skipped, isTrue);
      expect(store.services.last.items[4].details, 'Today’s subject');
      expect(jsonDecode(store.upload).keys, ['meeting']);
    },
  );

  testWidgets(
    'Lecture template shows Announcements even with a stale upgrade flag',
    (tester) async {
      final old = Service.templates()[1]
        ..items.removeWhere((i) => i.kind == Kind.lectureAnnouncements);
      final (_, tap) = await _startMeeting(
        tester,
        saved: {
          'templatesAdded': true,
          'lectureOrderVersion': 2,
          'ids': ['default-Lecture'],
          'revisions': {'default-Lecture': ''},
          'services': [old],
        },
      );
      final announcements = find.text('Announcements');
      await tester.ensureVisible(announcements);
      expect(announcements.hitTestable(), findsOneWidget);
      expect(
        tester.getTopLeft(announcements).dy,
        greaterThan(tester.getTopLeft(find.text('Lecture')).dy),
      );
      expect(
        tester.getTopLeft(announcements).dy,
        lessThan(tester.getTopLeft(find.text('Closing hymn')).dy),
      );
      await tap(find.text('Use template'));
      await tap(find.text('Save'));
      await tap(find.text('Prepare'));
      expect(find.text('Next week’s subject'), findsOneWidget);
      expect(find.text('Next week’s speaker'), findsOneWidget);
    },
  );

  testWidgets('prepare next week’s lecture for announcements', (tester) async {
    final (_, tap) = await _startMeeting(tester, template: 'Lecture');
    await tap(find.text('Prepare'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Next week’s subject'),
      'The resurrection',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Next week’s speaker'),
      'Bro. James',
    );
    await tap(find.text('View'));
    await tester.scrollUntilVisible(
      find.text('Announcements'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      find.textContaining(
        'Next week’s subject: The resurrection\nSpeaker: Bro. James',
      ),
      findsOneWidget,
    );
    final store = PresidingStore(await SharedPreferences.getInstance());
    final meeting = store.services[store.selected];
    final item = meeting.items.singleWhere(
      (i) => i.kind == Kind.lectureAnnouncements,
    );
    expect(item.details, 'The resurrection');
    expect(item.person, 'Bro. James');
    expect(meeting.roles, isNot(contains(item)));
    final next = meeting
        .fresh('Next')
        .items
        .singleWhere((i) => i.kind == Kind.lectureAnnouncements);
    expect(next.person, isEmpty);
    expect(next.details, isEmpty);
  });

  testWidgets('prepare and assign, then follow progress across restarts', (
    tester,
  ) async {
    final (open, tap) = await _startMeeting(tester);
    await tap(find.text('Welfare'));
    await tap(find.text('Add notice'));
    await tester.enterText(find.byType(TextFormField), 'Visiting arrangements');
    await tap(find.text('Prepare'));
    expect(find.text('Add item'), findsNothing);
    await tester.enterText(find.byType(TextFormField).first, '439');
    await tester.pumpAndSettle();
    expect(find.text('Enter 1–438'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, '123');
    await tester.pumpAndSettle();
    await tap(find.byTooltip('Search green hymnbook').first);
    await tester.enterText(find.byType(TextField), '438');
    await tester.pumpAndSettle();
    await tap(find.text('438').last);
    expect(find.text('438'), findsOneWidget);
    await tester.ensureVisible(find.text('Collections'));
    await tester.pumpAndSettle();
    for (var i = 1; i <= 3; i++) {
      expect(find.bySemanticsLabel('Enable cause $i'), findsOneWidget);
    }
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Cause 1'),
      'Hall repairs',
    );
    await tap(find.bySemanticsLabel('Enable cause 2'));
    await tap(find.bySemanticsLabel('Enable cause 3'));
    await tester.pumpAndSettle();
    await tap(find.text('Roles'));
    expect(find.text('Opening hymn'), findsNothing);
    await tester.enterText(find.byType(TextFormField).first, 'Bro. John');
    await tester.pumpAndSettle();
    expect(find.text('Roles to assign · 6'), findsOneWidget);
    await tap(find.text('View'));
    expect(find.byType(TextFormField), findsNothing);
    expect(find.byIcon(Icons.drag_indicator), findsNothing);
    expect(find.text('Bro. John'), findsOneWidget);
    final watermark = find.text('NOT READY TO START');
    expect(watermark, findsOneWidget);
    final position = tester.getCenter(watermark);
    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(tester.getCenter(watermark), position);
    await tap(find.text('Complete checks to start'));
    await tap(find.text('Volunteers · 1/7'));
    expect(find.text('Weekly announcements'), findsOneWidget);
    expect(find.text('Announcements by'), findsOneWidget);
    for (var i = 1; i < 7; i++) {
      if (i == 6) {
        await tester.drag(find.byType(ListView), const Offset(0, -210));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField).last, 'Volunteer $i');
      } else {
        await tester.enterText(
          find.byType(TextFormField).at(i),
          'Volunteer $i',
        );
      }
      await tester.pumpAndSettle();
    }
    await tap(find.text('Prepare'));
    await tester.ensureVisible(find.text('Collections'));
    await tester.pumpAndSettle();
    for (final (label, number) in [('Hymn', '123'), ('Closing hymn', '321')]) {
      final field = find.widgetWithText(TextFormField, label);
      await tester.ensureVisible(field);
      await tester.enterText(field, number);
      await tester.pumpAndSettle();
    }
    await tap(find.text('Checks'));
    expect(
      tester
          .widget<CheckboxListTile>(
            find.widgetWithText(CheckboxListTile, 'Volunteers · 7/7'),
          )
          .value,
      isTrue,
    );
    for (final label in [
      '438',
      '123',
      '321',
      'Check the organist is happy with the hymns',
      'Check the bread is out',
      'Check the wine is out',
      'Put out the lectern Bible',
      'Bookmark · 2nd portion',
      'Bookmark · 3rd portion',
    ]) {
      expect(find.text('Start meeting'), findsNothing);
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tap(find.text(label));
    }
    await tester.ensureVisible(find.text('Start meeting'));
    await tester.pumpAndSettle();
    await tap(find.text('Start meeting'));
    expect(find.text('NOT READY TO START'), findsNothing);
    expect(find.text('Next · Opening hymn'), findsOneWidget);
    await tap(find.text('Opening hymn · 438'));
    expect(find.text('Next · Welfare announcements'), findsOneWidget);
    await tap(find.text('Welfare announcements'));
    expect(find.text('2 of 17 done'), findsOneWidget);
    await tap(find.text('Checks'));
    await tap(find.text('438'));
    await tester.pumpWidget(const SizedBox());
    await open();
    await tap(find.text('View'));
    expect(find.text('Next · Welcome to visitors'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline), findsNWidgets(2));
    await tap(find.text('Welfare announcements'));
    expect(find.text('Next · Welfare announcements'), findsOneWidget);
    expect(find.text('1 of 17 done'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('1st for Hall repairs'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('1st for Hall repairs'), findsOneWidget);
    await tap(find.text('Collections'));
    expect(find.text('2 of 17 done'), findsOneWidget);
    await tap(find.text('Prepare'));
    await tester.ensureVisible(find.text('Collections'));
    await tester.pumpAndSettle();
    await tap(find.bySemanticsLabel('Enable cause 1'));
    await tap(find.text('View'));
    expect(find.text('1 of 16 done'), findsOneWidget);
  });

  testWidgets(
    'choose a hymn, assign jobs, reopen and reuse an order on a phone',
    (tester) async {
      final (open, tap) = await _startMeeting(tester);
      await tester.drag(
        find.byIcon(Icons.drag_indicator).first,
        const Offset(0, 165),
      );
      await tester.pumpAndSettle();
      await tap(find.text('Opening hymn'));
      await tester.enterText(find.byType(TextField), 'ripneed fruit');
      await tester.pumpAndSettle();
      await tap(find.text('1'));
      expect(find.text('Opening hymn · 1'), findsOneWidget);
      await tap(find.text('Opening prayer'));
      await tester.enterText(find.byType(TextFormField).at(1), 'John');
      await tap(find.text('Save'));
      await tap(find.text("Readings"));
      await tap(find.text("Skip this meeting"));
      await tap(find.text("Save"));
      expect(find.text("Readings"), findsNothing);
      await tap(find.text("Skipped (1) · Restore"));
      await tap(find.text("Readings"));
      await tap(find.text('Prepare'));
      await tap(find.text('2nd portion'));
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextFormField),
        ),
        'Psalm 1',
      );
      await tap(find.text('Save'));
      await tap(find.text('Roles'));
      await tester.enterText(find.byType(TextFormField).at(1), 'James');
      await tester.pumpWidget(const SizedBox());
      await open();
      expect(
        find.textContaining('2nd portion · Psalm 1 · James'),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.text("Opening hymn · 1")).dy,
        greaterThan(tester.getTopLeft(find.text("Welfare announcements")).dy),
      );
      expect(find.text('John'), findsOneWidget);
      expect(find.text('Opening hymn · 1'), findsOneWidget);
      await tap(find.byTooltip('Manage services'));
      await tap(find.text('Reuse order'));
      expect(find.text('Already saved for this date'), findsOneWidget);
      await tap(find.byIcon(Icons.calendar_month_outlined));
      final now = DateTime.now();
      final day = now.day == 15 ? 16 : 15;
      await tap(find.text(day.toString()));
      await tap(find.text('OK'));
      expect(find.text('Already saved for this date'), findsNothing);
      await tap(find.text('Save'));
      final date = DateTime(now.year, now.month, day);
      final formatted = MaterialLocalizations.of(
        tester.element(find.byType(PresidingPage)),
      ).formatShortDate(date);
      expect(find.text('$formatted · Sunday memorial meeting'), findsOneWidget);
      expect(find.text('John'), findsNothing);
      expect(
        find.textContaining('2nd portion · Psalm 1 · James'),
        findsNothing,
      );
      expect(find.text('Opening hymn'), findsOneWidget);
      await tap(find.text('Prepare'));
      final readings = christadelphianReadingsFor(date);
      for (final reading in readings) {
        expect(find.text(reading.reference), findsOneWidget);
      }
      final chosen = readings.first.reference;
      await tap(find.byType(Switch).at(0));
      await tap(find.byType(Switch).at(2));
      await tap(find.text('2nd portion'));
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextFormField),
        ),
        'Daniel 3:1–18',
      );
      await tap(find.text('Save'));
      await tap(find.text('Roles'));
      expect(find.text(chosen), findsOneWidget);
      expect(find.text('3rd portion'), findsNothing);
      expect(find.text('Daniel 3:1–18'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(1), 'Dave');
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      await open();
      await tap(find.text('View'));
      expect(find.text('Readings'), findsOneWidget);
      expect(
        find.text('1st portion · $chosen · Dave\n2nd portion · Daniel 3:1–18'),
        findsOneWidget,
      );
      await tap(find.text('Checks'));
      await tester.scrollUntilVisible(
        find.text('Bookmark · 2nd portion'),
        250,
        scrollable: find
            .descendant(
              of: find.byType(ListView).first,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Bookmark · 1st portion'), findsOneWidget);
      expect(find.text('Bookmark · 2nd portion'), findsOneWidget);
      expect(find.text('Bookmark · 3rd portion'), findsNothing);
      await tap(find.text('Edit'));
      await tap(find.text('Add item'));
      await tester.enterText(find.byType(TextFormField), 'Extra hymn');
      await tap(find.text('Save'));
      await tester.scrollUntilVisible(
        find.text('Extra hymn'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tap(find.byTooltip('Edit Extra hymn'));
      await tap(find.byTooltip('Remove item'));
      await tap(find.text('Remove'));
      expect(find.text('Extra hymn'), findsNothing);
    },
  );
}

// Decode the large asset outside the fake clock used for widget pumps.
class _Assets extends CachingAssetBundle {
  final String source;
  _Assets(this.source);
  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      key == 'assets/green_hymns.json'
      ? source
      : super.loadString(key, cache: cache);
  @override
  Future<ByteData> load(String key) => rootBundle.load(key);
}

Future<(Future<void> Function(), Future<void> Function(Finder))> _startMeeting(
  WidgetTester tester, {
  ThemeData? theme,
  String? template,
  Map<String, dynamic>? saved,
  ValueChanged<GetVerseTexts>? sendVerseRequest,
}) async {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({
    if (saved != null) PresidingStore.key: jsonEncode(saved),
  });
  const asset = 'assets/green_hymns.json';
  final source = await tester.runAsync(() => rootBundle.loadString(asset));
  Future<void> tap(Finder f) async {
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<void> open() async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: DefaultAssetBundle(
          bundle: _Assets(source!),
          child: PresidingPage(sendVerseRequest: sendVerseRequest),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  await open();
  if (saved != null) return (open, tap);
  if (template != null) {
    await tap(find.byType(DropdownButton<int>));
    await tap(find.text('Template · $template').last);
  }
  await tap(find.text("Use template"));
  await tap(find.text("Save"));

  return (open, tap);
}
