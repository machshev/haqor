import 'dart:convert';

import 'package:file_selector/file_selector.dart' show XFile;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/meetings/calendar.dart';
import 'package:haqor/src/meetings/duty_links.dart';
import 'package:haqor/src/meetings/duty_reminder.dart';
import 'package:haqor/src/meetings/import_page.dart';
import 'package:haqor/src/meetings/meeting.dart';
import 'package:haqor/src/meetings/meetings_page.dart';
import 'package:haqor/src/meetings/meetings_store.dart';
import 'package:haqor/src/presiding/presiding_store.dart';
import 'package:haqor/src/presiding/service.dart';
import 'package:haqor/src/study_workspace.dart';
import 'package:haqor/src/study_workspace_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A Sunday.
final now = DateTime(2027, 1, 3, 9);

const table =
    'Date\tPresiding\tExhortation\tPresiding\tLecture\tSubject\n'
    '3 Jan\tA Brown\tJ Jones\tC Green\tD Smith\tThe hope of Israel\n'
    '10 Jan\tD Smith\tJ Jones\tA Brown\tC Green\tThe way\n'
    '17 Jan\tD Smith\tC Green\tD Smith\tJ Jones\tThe truth\n'
    '24 Jan\tA Brown\tC Green\tA Brown\tJ Jones\tThe life\n';

Future<MeetingsStore> start(WidgetTester tester) async {
  tester.view.physicalSize = const Size(420, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  return MeetingsStore.load();
}

Future<StudyWorkspaceStore> open(WidgetTester tester) async {
  final studies = StudyWorkspaceStore(sendRequest: (_) {}, save: (_) {});
  await tester.pumpWidget(
    MaterialApp(
      home: MeetingsPage(now: now, studies: studies),
    ),
  );
  await tester.pumpAndSettle();
  return studies;
}

/// Bedford's programme, and the user in it as David Smith.
Future<Programme> bedford(MeetingsStore store) async {
  final p = await store.addProgramme('Bedford');
  Meeting at(int day, MeetingKind kind, String who, String chair, String on) =>
      Meeting(
        date: DateTime(2027, 1, day),
        kind: kind,
        subject: on,
        people: {'speaker': who, 'presiding': chair},
      );
  await store.saveMeetings(p, [
    at(3, MeetingKind.lecture, 'D Smith', 'C Green', 'The hope of Israel'),
    at(10, MeetingKind.memorial, 'J Jones', 'D Smith', ''),
    at(17, MeetingKind.lecture, 'J Jones', 'D Smith', 'The truth'),
    at(24, MeetingKind.lecture, 'C Green', 'A Brown', 'The life'),
  ]);
  await store.saveMe(names: ['David Smith']);
  return p;
}

Future<void> openTab(WidgetTester tester, String name) async {
  final tab = find.widgetWithText(Tab, name);
  await tester.ensureVisible(tab);
  await tester.pumpAndSettle();
  await tester.tap(tab);
  await tester.pumpAndSettle();
}

Future<void> filter(WidgetTester tester, String name) async {
  await tester.tap(find.widgetWithText(FilterChip, name));
  await tester.pumpAndSettle();
}

Future<void> choose(WidgetTester tester, String field, String option) async {
  await tester.tap(
    find.descendant(
      of: find.widgetWithText(InputDecorator, field),
      matching: find.byWidgetPredicate((w) => w is DropdownButton),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a pasted programme gives the user their duties', (tester) async {
    final store = await start(tester);
    await open(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Import a programme'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Or paste the table'),
      table,
    );
    await tester.pumpAndSettle();
    expect(find.text('Name the ecclesia to import'), findsOne);
    await tester.enterText(
      find.widgetWithText(TextField, 'Name of the ecclesia'),
      'Bedford',
    );
    await tester.pumpAndSettle();
    final button = find.text('Import 8 meetings');
    await tester.scrollUntilVisible(
      button,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(button);
    await tester.pumpAndSettle();
    // Not knowing who they are, it asks.
    await tester.enterText(
      find.widgetWithText(TextField, 'My full name'),
      'David Smith',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Lecture · D Smith'), findsOne);

    await openTab(tester, 'Duties');
    expect(find.text('Sun 3 Jan · Lecture'), findsOne);
    expect(find.text('Sun 10 Jan · Presiding · Memorial meeting'), findsOne);
    await filter(tester, 'Speaking');
    expect(find.text('Sun 3 Jan · Lecture'), findsOne);
    expect(find.text('Today: Exhortation, J Jones'), findsOne);
    expect(find.textContaining('· Presiding'), findsNothing);
    // Several may be seen together, or one alone.
    await filter(tester, 'Presiding');
    expect(find.text('Sun 3 Jan · Lecture'), findsOne);
    expect(find.text('Sun 10 Jan · Presiding · Memorial meeting'), findsOne);
    await filter(tester, 'Speaking');
    expect(find.text('Sun 3 Jan · Lecture'), findsNothing);
    expect(find.text('Sun 10 Jan · Presiding · Memorial meeting'), findsOne);
    expect(find.text('Sun 17 Jan · Presiding · Lecture'), findsOne);
    expect(find.textContaining('Today:'), findsNothing);
    await filter(tester, 'Everything');
    expect(find.text('Sun 3 Jan · Lecture'), findsOne);
    expect(store.upcoming(now), hasLength(4));
  });

  testWidgets('a full name and initials are kept side by side', (tester) async {
    final store = await start(tester);
    final programme = await store.addProgramme('Newtown');
    await store.saveMeetings(programme, [
      for (final (day, people) in [
        ('2027-01-10', {'speaker': 'A Brown', 'presiding': 'PMc'}),
        ('2027-01-17', {'speaker': 'Peter McKay', 'presiding': 'XY'}),
      ])
        Meeting(
          date: parseDay(day)!,
          kind: MeetingKind.memorial,
          people: people,
        ),
    ]);
    await open(tester);
    await tester.tap(find.text('About me').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'My full name'),
      'Peter McKay',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Sunday meetings'),
      'PMc',
    );
    await tester.pumpAndSettle();
    expect(find.text('Listed at 1 meeting'), findsOne);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(store.myNames, ['Peter McKay']);
    expect(store.listedAs('newtown', Rota.sunday), ['PMc']);
    expect(find.text('Sun 17 Jan · Exhortation'), findsOne);
    expect(find.text('Sun 10 Jan · Presiding · Memorial meeting'), findsOne);
    // One added while seeing another duty is of that duty.
    await filter(tester, 'Presiding');
    await tester.tap(find.text('Appointment'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputDecorator, 'Talk'), findsNothing);
    expect(find.widgetWithText(TextField, 'Subject'), findsOne);
  });

  testWidgets('names once kept for all are put to the programmes using them', (
    tester,
  ) async {
    final store = await start(tester);
    final programme = await store.addProgramme('Newtown');
    await store.saveMeetings(programme, [
      Meeting(
        date: DateTime(2027, 1, 10),
        kind: MeetingKind.memorial,
        people: {'presiding': 'PMc', 'door': 'Peter'},
      ),
      Meeting(
        date: DateTime(2027, 1, 17),
        kind: MeetingKind.sundaySchool,
        people: {'teacher/Class 1': 'Peter / Olga'},
      ),
    ]);
    await store.saveMe(names: ['Peter McKay', 'PMc', 'Peter']);
    expect(store.engagements, hasLength(3));
    await open(tester);
    await tester.tap(find.byType(PopupMenuButton<VoidCallback>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('About me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(store.myNames, ['Peter McKay']);
    expect(store.listedAs('newtown', Rota.sunday), ['PMc']);
    expect(store.listedAs('newtown', Rota.sundaySchool), ['Peter']);
    // The Peter on the door is another.
    expect(
      [for (final e in store.engagements) e.label],
      ['Presiding · Memorial meeting', 'Teaching Class 1 · Sunday school'],
    );
  });

  testWidgets('initials are asked for where only a forename is known', (
    tester,
  ) async {
    final store = await start(tester);
    tester.view.physicalSize = const Size(420, 3200);
    await store.saveMe(names: ['Peter McKay', 'Peter']);
    await tester.pumpWidget(
      MaterialApp(
        home: ImportPage(store: store, now: now),
      ),
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Or paste the table'),
      'Date\tPres\tSpeaker\tEcclesia\tTitle\tHost\tTable\tDoor\tCleaning\n'
      'Jan 10\tPMc\tA Brown\tOldtown\tHope\tXY\tQM\tPeter\tQM\n'
      'Jan 17\tXY\tPeter McKay\tNewtown\tFaith\t\tXY\tQM\tXY\n',
    );
    await tester.pumpAndSettle();
    expect(find.text('My name in this programme'), findsOne);
    await tester.enterText(
      find.widgetWithText(TextField, 'Name of the ecclesia'),
      'Newtown',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import 4 meetings'));
    await tester.pumpAndSettle();
    expect(store.listedAs('newtown', Rota.sunday), ['PMc']);
  });

  testWidgets('the user is found by name and by initials, all Sunday', (
    tester,
  ) async {
    final store = await start(tester);
    tester.view.physicalSize = const Size(420, 3200);
    await store.saveMe(names: ['Peter McKay']);
    await tester.pumpWidget(
      MaterialApp(
        home: ImportPage(store: store, now: now),
      ),
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Or paste the table'),
      'Date\tPres\tSpeaker\tEcclesia\tTitle\tHost\tTable\tDoor\tCleaning\n'
      'Jan 10\tPMc\tA Brown\tOldtown\tHope\tPMc\tXY\tQM\tPM/QM\n'
      'Jan 17\tPM\tPeter McKay\tNewtown\tFaith\t\tXY\tQM\tPMc/VM\n',
    );
    await tester.pumpAndSettle();
    expect(find.text('My name in this programme'), findsOne);
    expect(find.text('Sunday: exhortation and lecture'), findsOne);
    await tester.enterText(
      find.widgetWithText(TextField, 'Name of the ecclesia'),
      'Newtown',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import 4 meetings'));
    await tester.pumpAndSettle();
    expect(store.myNames, ['Peter McKay']);
    expect(store.listedAs('newtown', Rota.sunday), ['PMc']);
    expect(store.programmes.single.weekDuties, isTrue);
    expect(
      [
        for (final e in store.engagements)
          '${e.date.day} ${e.label} ${e.subject}'.trim(),
      ],
      [
        '10 Presiding · Memorial meeting',
        '10 Hosting the speaker A Brown (Oldtown)',
        '10 Presiding · Lecture Hope',
        '17 Exhortation',
        '17 Cleaning',
        '17 Lecture Faith',
      ],
    );
  });

  testWidgets('a Sunday school gives each teacher their class and lesson', (
    tester,
  ) async {
    final store = await start(tester);
    await store.saveMe(names: ['Peter McKay']);
    await tester.pumpWidget(
      MaterialApp(
        home: ImportPage(store: store, now: now),
      ),
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Or paste the table'),
      'Date\tOpening\tClass 2 teacher\tClass 2 lesson (Una)\tClass 1 (Vic) Teacher\n'
      '10.01.27 am\tPeter\tOlga\t1. Jonah\tPeter/ Rhoda\n'
      '17.01.27pm\tHugo\tPeter\t2. Amos\t----\n'
      '24.01.27 am\t----\t----\t-----\t----\n',
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Name of the ecclesia'),
      'Newtown',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import 2 meetings'));
    await tester.pumpAndSettle();
    expect(store.myNames, ['Peter McKay']);
    expect(store.listedAs('newtown', Rota.sundaySchool), ['Peter']);
    final programme = store.programmes.single;
    await store.saveTimes(programme, {'sundaySchool.pm': '15:00'});
    expect(
      [
        for (final e in store.engagements)
          '${e.date.day} ${e.time} ${e.label} ${e.subject}'.trim(),
      ],
      [
        '10 am Teaching Class 1 · Sunday school',
        '10 am Opening · Sunday school',
        '17 15:00 Teaching Class 2 · Sunday school 2. Amos',
      ],
    );
    expect([for (final e in store.engagements) e.others], ['Rhoda', '', '']);
    // The children in the headings are not kept.
    expect(store.programmesUpload, isNot(matches('Una|Vic')));
    expect(
      calendarFile(store.engagements, now: now),
      allOf(contains('DTSTART;VALUE=DATE:20270110'), contains('T150000')),
    );

    // A class may be corrected by hand.
    await tester.pumpWidget(const SizedBox());
    await open(tester);
    await openTab(tester, 'Programme');
    expect(find.textContaining('Class 2: Peter, 2. Amos'), findsOne);
    await tester.tap(find.textContaining('Class 2: Peter, 2. Amos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit meeting'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, '2. Amos'), 'Hosea');
    await tester.tap(find.text('Save').first);
    await tester.pumpAndSettle();
    expect(store.engagements.last.subject, 'Hosea');
    expect(store.engagements.last.time, '15:00');
  });

  testWidgets('importing again says what is new and keeps what it leaves out', (
    tester,
  ) async {
    final store = await start(tester);
    final p = await bedford(store);
    await store.saveMeetings(p, [
      p.meetings.first.copyWith(
        people: {...p.meetings.first.people, 'door': 'F Gray'},
      ),
    ]);
    await tester.pumpWidget(
      MaterialApp(
        home: ImportPage(
          store: store,
          now: now,
          programme: p,
          pickFile: () async => XFile.fromData(
            utf8.encode(
              'Date,Lecture,Subject\n3 Jan,A Brown,\n24 Jan,C Green,The life\n'
              '31 Jan,J Jones,Hope\n',
            ),
            path: 'programme.csv',
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      await tester.tap(find.text('Choose a Word, Excel or CSV file'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    expect(find.text('3 meetings · 1 new · 1 changed'), findsOne);
    await tester.tap(find.text('Import 3 meetings'));
    await tester.pumpAndSettle();
    final first = p.meetings.first;
    expect(first.person(Duty.speaker), 'A Brown');
    expect(first.person(Duty.door), 'F Gray');
    expect(first.subject, 'The hope of Israel');
    expect(p.meetings, hasLength(5));
  });

  testWidgets('entering an appointment shows what the date is up against', (
    tester,
  ) async {
    final store = await start(tester);
    await bedford(store);
    await store.saveTalk(const Talk(id: 'ruth', title: 'Ruth'));
    await store.saveAppointment(
      Appointment(
        id: 'luton',
        date: DateTime(2027, 1, 24),
        kind: MeetingKind.memorial,
        duty: Duty.speaker,
        place: 'Luton',
      ),
      link: const DutyLink(talkId: 'ruth'),
    );
    await open(tester);
    await tester.tap(find.text('Appointment'));
    await tester.pumpAndSettle();
    // The first Sunday a fortnight off is where another duty is.
    expect(find.text('You have something that day'), findsOne);
    await tester.tap(find.widgetWithText(ActionChip, 'Sun 7 Feb'));
    await tester.pumpAndSettle();
    expect(find.text('That week is free'), findsOne);
    expect(
      find.text('2 weeks after Exhortation · Luton · Sun 24 Jan'),
      findsOne,
    );

    // A talk already prepared can be given whole.
    await choose(tester, 'Meeting', 'Exhortation');
    expect(find.widgetWithText(TextField, 'Subject'), findsNothing);
    await choose(tester, 'Talk', 'Ruth');
    expect(
      tester
          .widget<SegmentedButton<Reuse>>(find.byType(SegmentedButton<Reuse>))
          .selected,
      {Reuse.same},
    );
    expect(find.text('Also given: Luton Sun 24 Jan'), findsOne);
    await tester.enterText(
      find.widgetWithText(TextField, 'Ecclesia or place'),
      'luton',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('This talk is also down for Luton'), findsOne);
    await tester.enterText(
      find.widgetWithText(TextField, 'Ecclesia or place'),
      'Hitchin',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save appointment'));
    await tester.pumpAndSettle();
    final made = store.engagements.last;
    expect((made.place, dayKey(made.date)), ('Hitchin', '2027-02-07'));
    expect(made.tentative, isTrue);
    expect(made.link.reuse, Reuse.same);

    await tester.tap(find.text('Sun 7 Feb · Exhortation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agree'));
    await tester.pumpAndSettle();
    expect(store.engagements.last.tentative, isFalse);
    expect(find.text('Not yet agreed'), findsNothing);
  });

  testWidgets('both of a Sunday\'s talks are entered and changed together', (
    tester,
  ) async {
    final store = await start(tester);
    await store.saveTalk(const Talk(id: 'ruth', title: 'Ruth'));
    await store.saveTalk(const Talk(id: 'jonah', title: 'Jonah'));
    List<String> duties() => [
      for (final e in store.engagements)
        '${dayKey(e.date)} ${e.time} ${e.label} ${e.place} ${e.subject} '
            '${e.tentative}',
    ];
    Future<void> edit() async {
      await tester.tap(find.byTooltip('Edit'));
      await tester.pumpAndSettle();
    }

    Future<void> tap(String text) async {
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    Future<void> write(String field, String text) =>
        tester.enterText(find.widgetWithText(TextField, field), text);

    await open(tester);
    await tap('Appointment');
    // Both is what a Sunday mostly is.
    await choose(tester, 'Exhortation', 'Ruth');
    await choose(tester, 'Lecture', 'Jonah');
    await write('Ecclesia or place', 'Luton');
    await write('Exhortation time', '10:30');
    await write('Lecture time', '6pm');
    await tap('Save both');
    final day = dayKey(store.engagements.first.date);
    expect(duties(), [
      '$day 10:30 Exhortation Luton Ruth true',
      '$day 18:00 Lecture Luton Jonah true',
    ]);

    // Agreed to and moved from either.
    await tester.tap(find.textContaining('· Lecture'));
    await tester.pumpAndSettle();
    expect(find.text('Nor the exhortation that day'), findsOne);
    await tap('Agree');
    expect(store.engagements.any((e) => e.tentative), isFalse);
    await edit();
    expect(find.textContaining('That day:'), findsNothing);
    await write('Ecclesia or place', 'Hitchin');
    await write('Lecture time', '18:30');
    await tap('Save both');
    expect(duties(), [
      '$day 10:30 Exhortation Hitchin Ruth false',
      '$day 18:30 Lecture Hitchin Jonah false',
    ]);

    // Only the lecture after all, which stays the duty that is open.
    await edit();
    await choose(tester, 'Meeting', 'Lecture');
    await tap('Save appointment');
    expect(duties(), ['$day 18:30 Lecture Hitchin Jonah false']);
    expect(find.text('Open study'), findsNothing);
    expect(find.text('Start a new study'), findsOne);

    // And the exhortation again.
    await edit();
    await choose(tester, 'Meeting', 'Exhortation and lecture');
    await tap('Save both');
    expect(duties(), [
      '$day  Exhortation Hitchin  false',
      '$day 18:30 Lecture Hitchin Jonah false',
    ]);
  });

  testWidgets('two duties giving one talk share its study', (tester) async {
    final store = await start(tester);
    final studies = await open(tester);
    for (final (id, place, day) in [('a', 'Luton', 24), ('b', 'Hitchin', 31)]) {
      await store.saveAppointment(
        Appointment(
          id: id,
          date: DateTime(2027, 1, day),
          kind: MeetingKind.memorial,
          duty: Duty.speaker,
          place: place,
          subject: 'Ruth',
        ),
      );
    }
    Engagement duty(String key) =>
        store.engagements.singleWhere((e) => e.key == key);
    await openStudyFor(store, studies, duty('a'));
    expect(studies.workspaces.single.name, 'Ruth');
    // It begins with the readings of the day.
    expect(studies.active!.passages, hasLength(3));
    await store.saveLink(
      'b',
      DutyLink(talkId: duty('a').link.talkId, reuse: Reuse.adapted),
    );
    await openStudyFor(store, studies, duty('b'));
    expect(studies.workspaces, hasLength(1));
    // Deleted since, it is begun again.
    await studies.remove(studies.workspaces.single.id);
    await openStudyFor(store, studies, duty('b'));
    expect(studies.workspaces, hasLength(1));
    expect(store.talks, hasLength(1));
  });

  testWidgets('a study there already is linked to a talk', (tester) async {
    final store = await start(tester);
    final studies = await open(tester);
    await studies.add(const StudyWorkspace(id: 's1', name: 'Ruth'));
    await studies.add(const StudyWorkspace(id: 's2', name: 'Jonah'));
    for (final (id, day, subject) in [('a', 24, ''), ('b', 31, 'Mercy')]) {
      await store.saveAppointment(
        Appointment(
          id: id,
          date: DateTime(2027, 1, day),
          kind: MeetingKind.memorial,
          duty: Duty.speaker,
          subject: subject,
        ),
      );
    }
    await tester.pumpAndSettle();
    DutyLink link(String key) =>
        store.engagements.singleWhere((e) => e.key == key).link;

    await tester.tap(find.text('Sun 24 Jan · Exhortation'));
    await tester.pumpAndSettle();
    expect(find.text('Start a new study'), findsOne);
    await choose(tester, 'Study', 'Ruth');
    // With no talk named, it is called after the study.
    final talk = store.talk(link('a').talkId)!;
    expect((talk.title, talk.studyId), ('Ruth', 's1'));
    await tester.tap(find.text('Open study'));
    await tester.pumpAndSettle();
    expect(studies.active!.id, 's1');
    expect(studies.workspaces, hasLength(2));

    // Another, and none: the studies are kept.
    await choose(tester, 'Study', 'Jonah');
    expect(store.talk(talk.id)!.studyId, 's2');
    await choose(tester, 'Study', 'None yet');
    expect(store.talk(talk.id)!.studyId, '');
    expect(find.text('Start a new study'), findsOne);
    expect(studies.workspaces, hasLength(2));
    await choose(tester, 'Study', 'Ruth');

    // Chosen for another duty, it brings the talk prepared in it.
    Engagement b() => store.engagements.singleWhere((e) => e.key == 'b');
    await linkStudy(store, b(), studies.workspaces.first);
    expect((link('b').talkId, link('b').reuse), (talk.id, Reuse.same));
    await store.saveLink('b', const DutyLink());
    await linkStudy(store, b(), studies.workspaces.last);
    expect(store.talk(link('b').talkId)!.title, 'Mercy');
  });

  testWidgets('presiding opens an order filled in from the programme', (
    tester,
  ) async {
    final store = await start(tester);
    await bedford(store);
    Engagement duty() => store.engagements.singleWhere(
      (e) => e.date.day == 17 && e.duty == Duty.presiding,
    );
    await selectOrderOfService(store, duty());
    final presiding = await PresidingStore.load();
    final service = presiding.services[presiding.selected];
    expect(service.name, 'Lecture, Bedford');
    expect(service.date, DateTime(2027, 1, 17));
    ServiceItem item(Kind kind, String label) =>
        service.items.singleWhere((i) => i.kind == kind && i.label == label);
    expect(item(Kind.other, 'Lecture').details, 'J Jones · The truth');
    final next = item(Kind.lectureAnnouncements, 'Announcements');
    expect((next.person, next.details), ('C Green', 'The life'));

    // Opened again it is the same one, with what was written left alone.
    next.details = 'The life to come';
    final count = presiding.services.length;
    await selectOrderOfService(store, duty());
    expect(presiding.services, hasLength(count));
    expect(next.details, 'The life to come');
  });

  testWidgets('the programme says what the collections are for', (
    tester,
  ) async {
    final store = await start(tester);
    final p = await bedford(store);
    await store.saveMeetings(p, [
      p.meetings[1].copyWith(collections: ['General', 'Preaching']),
    ]);
    final duty = store.engagements.singleWhere((e) => e.date.day == 10);
    await selectOrderOfService(store, duty);
    final presiding = await PresidingStore.load();
    final item = presiding.services[presiding.selected].items.singleWhere(
      (i) => i.kind == Kind.collection,
    );
    expect(
      [for (final c in item.collections) (c.cause, c.enabled)],
      [('General', true), ('Preaching', true), ('', false)],
    );

    // Changed by the user, they are left alone.
    item.collections.first.cause = 'Welfare';
    await selectOrderOfService(store, duty);
    expect(item.collections.first.cause, 'Welfare');
  });

  testWidgets('notes on a talk are kept as they are typed', (tester) async {
    final store = await start(tester);
    final p = await bedford(store);
    await store.saveMe(names: ['Nobody Here']);
    await open(tester);
    await tester.tap(find.text('Today: Lecture, D Smith'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'The hope of Israel'), findsOne);
    await tester.enterText(
      find.widgetWithText(TextField, 'My notes'),
      'Paul in chains for it, Acts 28:20',
    );
    await tester.pump(const Duration(seconds: 2));
    final id = TalkNote.idFor('bedford', p.meetings.first);
    expect(store.note(id)!.text, contains('in chains'));
    await tester.pumpAndSettle();
    expect(find.byType(ActionChip), findsOne);
    // Leaving at once keeps the last words too.
    await tester.enterText(
      find.widgetWithText(TextField, 'My notes'),
      'Paul in chains for it, Acts 28:20. The promises',
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(store.note(id)!.text, endsWith('The promises'));
    await openTab(tester, 'Notes');
    expect(find.text('The hope of Israel · D Smith'), findsOne);
    // The programme is not where they are kept.
    expect(store.programmesUpload, isNot(contains('in chains')));
  });

  testWidgets('a programme one may only read offers no changes', (
    tester,
  ) async {
    final store = await start(tester);
    final p = await bedford(store);
    p
      ..shared = true
      ..editor = false;
    await open(tester);
    await openTab(tester, 'Programme');
    expect(find.byType(FloatingActionButton), findsNothing);
    await tester.tap(find.text('Lecture · D Smith'));
    await tester.pumpAndSettle();
    expect(find.text('Take notes on this talk'), findsOne);
    expect(find.text('Edit meeting'), findsNothing);
  });

  testWidgets('a wife\'s duties are shown beside the user\'s, in her colour', (
    tester,
  ) async {
    final store = await start(tester);
    final p = await bedford(store);
    await store.saveMeetings(p, [
      p.meetings[1].copyWith(
        people: {...p.meetings[1].people, 'music': 'R Smith'},
      ),
      p.meetings[2].copyWith(
        people: {...p.meetings[2].people, 'door': 'D Smith / R Smith'},
      ),
    ]);
    final own = store.engagements.length;
    Future<void> tap(Finder what) async {
      await tester.tap(what);
      await tester.pumpAndSettle();
    }

    Future<void> menu(String item) async {
      await tap(find.byType(PopupMenuButton<VoidCallback>));
      await tap(find.text(item));
    }

    await open(tester);
    expect(find.widgetWithText(FilterChip, 'Me'), findsNothing);
    await menu('Show someone else’s duties');
    await tester.enterText(
      find.widgetWithText(TextField, 'What I call them'),
      'Ruthie',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Their full name'),
      'Ruth Smith',
    );
    await tester.pumpAndSettle();
    await tap(find.widgetWithText(ChoiceChip, 'Orange'));
    await tap(find.text('Save'));
    expect(store.companions.single.colour, 2);

    final hers = find.text('Sun 10 Jan · Ruthie · Music · Memorial meeting');
    final mine = find.text('Sun 10 Jan · Presiding · Memorial meeting');
    expect(mine, findsOne);
    expect(find.text('Sun 17 Jan · Ruthie · On the door · Lecture'), findsOne);
    expect(find.text('Sun 17 Jan · On the door · Lecture'), findsOne);
    Color? colour(Finder title) => tester
        .widget<ListTile>(
          find.ancestor(of: title, matching: find.byType(ListTile)),
        )
        .textColor;
    expect(colour(hers), isNotNull);
    expect(colour(mine), isNull);

    // Hers can be put away, and are no part of the user's own.
    await tap(find.widgetWithText(FilterChip, 'Ruthie'));
    expect(hers, findsNothing);
    expect(mine, findsOne);
    expect(find.widgetWithText(FilterChip, 'Music'), findsNothing);
    await tap(find.widgetWithText(FilterChip, 'Ruthie'));
    expect(store.engagements, hasLength(own));

    await tap(hers);
    expect(find.text('Ruthie: Music · Memorial meeting'), findsOne);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // One the programme does not list.
    await tap(find.text('Appointment'));
    await choose(tester, 'Whose', 'Ruthie');
    await choose(tester, 'Duty', 'Speaking');
    expect(find.text('Save both'), findsNothing);
    await tester.enterText(find.widgetWithText(TextField, 'Subject'), 'Hannah');
    await tap(find.text('Save appointment'));
    expect(store.engagements, hasLength(own));
    final entered = store.household.singleWhere((e) => e.appointment != null);
    expect((entered.subject, entered.duty), ('Hannah', Duty.speaker));

    await filter(tester, 'Speaking');
    expect(hers, findsNothing);
    await tap(find.textContaining('· Ruthie · Exhortation'));
    expect(find.text('Start a new study'), findsNothing);
    await tap(find.text('Agree'));
    expect(
      store.household.singleWhere((e) => e.appointment != null).tentative,
      isFalse,
    );
    await tap(find.byTooltip('Edit'));
    await tap(find.text('Save appointment'));
    expect(
      store.household.singleWhere((e) => e.appointment != null).subject,
      'Hannah',
    );
    await tester.pageBack();
    await tester.pumpAndSettle();

    await openTab(tester, 'Programme');
    // Each duty by its own icon, in the colour of whose it is.
    Icon icon(String tooltip) => tester.widget(
      find.descendant(of: find.byTooltip(tooltip), matching: find.byType(Icon)),
    );
    expect(icon('Ruthie: Music').icon, Icons.music_note_outlined);
    expect(icon('Ruthie: On the door').icon, Icons.door_front_door_outlined);
    final before = icon('Me: On the door').color;
    expect(before, isNot(icon('Ruthie: On the door').color));

    // The user may choose a colour, and go back to none.
    await menu('About me');
    await tap(find.widgetWithText(ChoiceChip, 'Blue'));
    await tap(find.text('Save'));
    expect(store.myColour, 1);
    final blue = icon('Me: On the door').color;
    expect(blue, isNot(before));
    await openTab(tester, 'Duties');
    await filter(tester, 'Everything');
    expect(colour(mine), blue);
    // Changing something else keeps it.
    await store.saveMe(preparationDays: 21);
    expect(store.myColour, 1);
    await menu('About me');
    await tap(find.widgetWithText(ChoiceChip, 'Plain'));
    await tap(find.text('Save'));
    expect(store.myColour, isNull);
    expect(colour(mine), isNull);
    await menu('Remove Ruthie');
    await tap(find.text('Remove'));
    expect(store.household, hasLength(own));
    expect(store.diaryUpload, isNot(contains('Hannah')));
  });

  testWidgets('clear times are shown among all the duties', (tester) async {
    final store = await start(tester);
    await bedford(store);
    await store.saveAppointment(
      Appointment(
        id: 'luton',
        date: DateTime(2027, 2, 7),
        kind: MeetingKind.memorial,
        duty: Duty.speaker,
      ),
    );
    await open(tester);
    expect(find.text('Clear Mon 18 Jan to Sat 6 Feb · 20 days'), findsOne);
    await filter(tester, 'Speaking');
    expect(find.textContaining('Clear '), findsNothing);
  });

  test('duties near are mentioned once a day', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await MeetingsStore.load();
    expect(await dutyReminder(now), isNull);
    await bedford(store);
    expect(
      await dutyReminder(now),
      'Sun 3 Jan 2027: Lecture · Bedford'.replaceAll(' 2027', ''),
    );
    expect(await dutyReminder(now), isNull);
    expect(await dutyReminder(DateTime(2027, 1, 4)), isNull);
    expect(await dutyReminder(DateTime(2027, 1, 8)), contains('Presiding'));
  });

  test('a calendar file a calendar will read', () {
    final file = calendarFile([
      Engagement(
        key: 'bedford/2027-01-03/lecture/speaker',
        date: DateTime(2027, 1, 3),
        kind: MeetingKind.lecture,
        duty: Duty.speaker,
        time: '18:00',
        place: 'Bedford',
        subject:
            'Hope, faith; and love, which is a subject long enough to '
            'be carried over “a line” or two',
      ),
      Engagement(
        key: 'a',
        date: DateTime(2027, 1, 31),
        kind: MeetingKind.memorial,
        duty: Duty.door,
        tentative: true,
      ),
    ], now: now);
    expect(file, contains('DTSTART:20270103T180000\r\n'));
    expect(file, contains('DTSTART;VALUE=DATE:20270131\r\n'));
    expect(file, contains('DTEND;VALUE=DATE:20270201\r\n'));
    expect(file, contains('TRIGGER:-P7D'));
    expect('BEGIN:VALARM'.allMatches(file), hasLength(3));
    for (final line in file.split('\r\n')) {
      expect(utf8.encode(line).length, lessThanOrEqualTo(75));
    }
    expect(
      file.replaceAll('\r\n ', ''),
      contains(r'DESCRIPTION:Hope\, faith\; and love\, which'),
    );
  });
}
