import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/meetings/meeting.dart';
import 'package:haqor/src/meetings/meetings_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

final now = DateTime(2026, 12, 31, 15);

Future<MeetingsStore> device() async {
  SharedPreferences.setMockInitialValues({});
  return MeetingsStore.load();
}

Meeting meeting(
  String date, {
  MeetingKind kind = MeetingKind.memorial,
  Map<String, String> people = const {},
  String subject = '',
}) => Meeting(
  date: parseDay(date)!,
  kind: kind,
  people: people,
  subject: subject,
);

Appointment talkOn(String date, {String id = '', String place = 'Luton'}) =>
    Appointment(
      id: id.isEmpty ? 'a$date' : id,
      date: parseDay(date)!,
      kind: MeetingKind.memorial,
      duty: Duty.speaker,
      place: place,
    );

void main() {
  test('names as programmes shorten them', () {
    const me = 'David James Smith';
    for (final cell in [
      'D Smith',
      'Bro. D. J. Smith (Bedford)',
      'DJ Smith',
      'James Smith',
      'Smith',
      'A Brown / D Smith',
      'A Brown and Dave Jones, D Smith',
      'Smith, David',
    ]) {
      expect(namesPerson(cell, me), isTrue, reason: cell);
    }
    for (final cell in [
      'A Smith',
      'D Smithson',
      'D Brown',
      'James',
      '',
      'J D Smith',
    ]) {
      expect(namesPerson(cell, me), isFalse, reason: cell);
    }
    expect(namesPerson('D Smith', ''), isFalse);
  });

  test('initials are only the same initials', () {
    expect(namesPerson('XZ/QZ', 'XZ'), isTrue);
    expect(namesPerson('XYC', 'XYc'), isTrue);
    expect(namesPerson('X. Z.', 'XZ'), isTrue);
    for (final other in ['XYZ', 'XQZ', 'ZZ/QZ', 'Xander Zed']) {
      expect(namesPerson(other, 'XZ'), isFalse, reason: other);
    }
    expect(namesPerson('PM', 'PMc'), isFalse);
    expect(namesPerson('XZ', 'Xander Zed'), isFalse);
    expect(namesPerson('Peter McKay (Newtown)', 'Peter McKay'), isTrue);
    const listed = ['PM', 'PMc', 'XY'];
    expect(likelyShortName(['Peter McKay'], listed), 'PMc');
    expect(likelyShortName(['Paul Mount'], listed), 'PM');
    expect(likelyShortName(['Peter McKay'], ['PM', 'XY']), 'PM');
    expect(likelyShortName(['Quentin Hill'], listed), '');

    // Forenames alone, as a Sunday school may list its teachers.
    expect(likelyShortName(['Peter McKay'], ['Olga', 'Peter']), 'Peter');
    expect(namesPerson('Olga/ Peter', 'Peter'), isTrue);
    expect(namesPerson('A Peter', 'Peter'), isFalse);
    expect(namesPerson('Peter McKay', 'Peter'), isFalse);
  });

  test('several names, however they are set out', () {
    for (final text in [
      'Peter McKay\nPMc\nPeter',
      'Peter McKay, PMc, Peter',
      'Peter McKay / PMc; Peter, PMc',
    ]) {
      expect(namesFrom(text), ['Peter McKay', 'PMc', 'Peter'], reason: text);
    }
    expect(namesFrom('PMc, Peter'), ['PMc', 'Peter']);
    expect(namesFrom('Smith, David'), ['Smith, David']);
    expect(namesFrom(' \n,'), isEmpty);
    expect(namesPerson('XY/PMc', 'pmc'), isTrue);
    expect(namesPerson('PM', 'pmc'), isFalse);
  });

  test('times as typed', () {
    expect(normaliseTime('7.30pm'), '19:30');
    expect(normaliseTime('10:30'), '10:30');
    expect(normaliseTime('12 am'), '00:00');
    expect(normaliseTime('6 p.m.'), '18:00');
    expect(normaliseTime('25:00'), '');
    expect(normaliseTime('7'), '');
  });

  test(
    'duties are found in programmes and kept with those elsewhere',
    () async {
      final store = await device();
      final home = await store.addProgramme('St Albans');
      expect(home.slug, 'st-albans');
      await store.saveTimes(home, {'memorial': '10:30'});
      await store.saveMeetings(home, [
        meeting(
          '2027-01-10',
          people: {'speaker': 'D Smith', 'presiding': 'A Brown'},
        ),
        meeting('2027-01-03', people: {'door': 'D Smith', 'coffee': 'D Smith'}),
      ]);
      expect(
        store.engagements,
        isEmpty,
        reason: 'nobody has said who they are',
      );
      await store.saveMe(names: ['David Smith']);
      await store.saveAppointment(talkOn('2027-01-24'));
      expect(
        [for (final e in store.upcoming(now)) '${dayKey(e.date)} ${e.label}'],
        [
          '2027-01-03 On the door · Memorial meeting',
          '2027-01-03 coffee · Memorial meeting',
          '2027-01-10 Exhortation',
          '2027-01-24 Exhortation',
        ],
      );
      expect(store.engagements.first.time, '10:30');

      // Entered by hand before the programme came: shown once, its talk kept.
      await store.saveTalk(const Talk(id: 't', title: 'Ruth'));
      await store.saveAppointment(
        talkOn('2027-01-10', place: 'St Albans ecclesia'),
        link: const DutyLink(talkId: 't'),
      );
      final both = store.engagements.where(
        (e) => dayKey(e.date) == '2027-01-10',
      );
      expect(both.single.programme, 'st-albans');
      expect(both.single.link.talkId, 't');

      // And all of it is there after a restart.
      final again = MeetingsStore(store.prefs);
      expect(again.engagements, hasLength(4));
      expect(again.talk('t')!.title, 'Ruth');
    },
  );

  test('the door on Sunday may be for the whole week', () async {
    final store = await device();
    await store.saveMe(names: ['David Smith']);
    final p = await store.addProgramme('Bedford');
    Meeting on(String day, MeetingKind kind, Map<String, String> people) =>
        Meeting(date: parseDay(day)!, kind: kind, people: people);
    await store.saveMeetings(p, [
      on('2027-01-03', MeetingKind.memorial, {'door': 'D Smith'}),
      on('2027-01-10', MeetingKind.memorial, {'tech': 'D Smith'}),
      on('2027-01-17', MeetingKind.memorial, {'door': 'A Brown'}),
    ]);
    List<String> mine() => [
      for (final e in store.engagements)
        '${dayKey(e.date)} ${e.label}${e.classToo ? ' +class' : ''}',
    ];
    expect(mine(), [
      '2027-01-03 On the door · Memorial meeting',
      '2027-01-10 Tech · Memorial meeting',
    ]);
    await store.saveTimes(p, p.times, weekDuties: true);
    expect(mine(), [
      '2027-01-03 On the door · Memorial meeting +class',
      '2027-01-10 Tech · Memorial meeting +class',
    ]);
    // Once the classes are known they are duties of their own, but for one
    // that says who else is on.
    await store.saveMeetings(p, [
      on('2027-01-06', MeetingKind.bibleClass, {'speaker': 'E Black'}),
      on('2027-01-13', MeetingKind.bibleClass, {'tech': 'E Black'}),
      on('2027-01-20', MeetingKind.bibleClass, {'speaker': 'E Black'}),
    ]);
    expect(mine(), [
      '2027-01-03 On the door · Memorial meeting',
      '2027-01-06 On the door · Bible class',
      '2027-01-10 Tech · Memorial meeting',
    ]);
    expect(p.meetings[1].person(Duty.door), '', reason: 'not written in');
    expect(MeetingsStore(store.prefs).programmes.single.weekDuties, isTrue);
  });

  test('each rota has its own short names for the user', () async {
    final store = await device();
    final p = await store.addProgramme('Bedford');
    Meeting on(String day, MeetingKind kind, Map<String, String> people) =>
        Meeting(date: parseDay(day)!, kind: kind, people: people);
    await store.saveMeetings(p, [
      on('2027-01-03', MeetingKind.memorial, {
        'door': 'DS',
        'reading': 'David',
      }),
      on('2027-01-03', MeetingKind.sundaySchool, {'opening': 'David'}),
      on('2027-01-06', MeetingKind.bibleClass, {'speaker': 'D Smith'}),
      on('2027-01-13', MeetingKind.bibleClass, {'door': 'DS'}),
    ]);
    await store.saveTimes(p, p.times, weekDuties: true);
    await store.saveMe(
      listed: {
        (p.slug, Rota.sunday): ['DS'],
        (p.slug, Rota.sundaySchool): ['David'],
      },
    );
    List<String> mine() => [
      for (final e in store.engagements) '${e.date.day} ${e.label}',
    ];
    // The Sunday's DS has the door at the class too; the class's own is
    // whoever its rota means by it.
    final short = [
      '3 On the door · Memorial meeting',
      '3 Opening · Sunday school',
      '6 On the door · Bible class',
    ];
    expect(mine(), short);
    await store.saveMe(names: ['David Smith']);
    expect(mine(), unorderedEquals([...short, '6 Bible class']));
    // They are the user's own, and not for the others of the ecclesia.
    expect(store.programmesUpload, isNot(contains('listed')));
    expect(MeetingsStore(store.prefs).listedAs(p.slug, Rota.sunday), ['DS']);
  });

  test('a date is weighed against the talks around it', () async {
    final store = await device();
    await store.saveAppointment(talkOn('2027-02-07'));
    Availability on(String date, {Reuse reuse = Reuse.fresh, Duty? duty}) =>
        store.availability(
          parseDay(date)!,
          now: now,
          reuse: reuse,
          duty: duty ?? Duty.speaker,
        );

    final clear = on('2027-03-07');
    expect(clear.clear, isTrue);
    expect(clear.weekFree, isTrue);
    expect(clear.daysSince, 28);
    expect(clear.after, isNull);

    expect(on('2027-02-07').sameDay, hasLength(1));
    expect(on('2027-02-07').clear, isFalse);
    // The Wednesday before is in the Monday to Sunday of that week.
    expect(on('2027-02-03').weekFree, isFalse);
    expect(on('2027-02-10').weekFree, isTrue);

    expect(on('2027-02-14').problems, [
      'Only 7 days after Exhortation at Luton',
    ]);
    expect(on('2027-01-31').problems, [
      'Leaves 7 days to prepare Exhortation at Luton',
    ]);
    expect(on('2027-01-03').problems, ['Only 3 days from now to prepare']);
    // Part of a talk given before needs half the time; all of it, none.
    expect(on('2027-02-14', reuse: Reuse.adapted).problems, isEmpty);
    expect(on('2027-01-31', reuse: Reuse.same).problems, isEmpty);
    expect(on('2027-01-03', reuse: Reuse.same).problems, isEmpty);
    // Being on the door needs nothing prepared.
    expect(on('2027-02-14', duty: Duty.door).problems, isEmpty);

    // Looking at an appointment again does not count it against itself.
    final same = store.availability(
      parseDay('2027-02-07')!,
      now: now,
      except: {'a2027-02-07'},
    );
    expect(same.clear, isTrue);

    expect(
      store
          .clearDates(parseDay('2027-01-20')!, DateTime.sunday, now: now)
          .take(3)
          .map(dayKey),
      ['2027-01-24', '2027-02-21', '2027-02-28'],
    );
    await store.saveMe(preparationDays: 7);
    expect(on('2027-02-14').problems, isEmpty);
  });

  test('a talk given whole again frees the weeks about it', () async {
    final store = await device();
    await store.saveTalk(const Talk(id: 't', title: 'Ruth'));
    await store.saveAppointment(
      talkOn('2027-01-24'),
      link: const DutyLink(talkId: 't'),
    );
    await store.saveAppointment(
      talkOn('2027-02-07', place: 'Bedford'),
      link: const DutyLink(talkId: 't', reuse: Reuse.same),
    );
    expect([for (final e in store.given('t')) e.place], ['Luton', 'Bedford']);
    expect(
      store.availability(parseDay('2027-02-14')!, now: now).problems,
      isEmpty,
    );
  });

  test('the clear times between duties', () {
    Engagement on(String date, {bool classToo = false}) => Engagement(
      key: date,
      date: parseDay(date)!,
      kind: MeetingKind.memorial,
      duty: Duty.door,
      classToo: classToo,
    );
    final today = parseDay('2027-01-01')!;
    List<String> clear(List<Engagement> coming) => [
      for (var i = 0; i < coming.length; i++)
        if (clearBefore(coming, i, today) case (final from, final to)?)
          '${dayKey(from)} ${dayKey(to)}',
    ];
    // From one Sunday to the next is not clear, nor is a missed one's week
    // lost across the end of a month or the change of the clocks.
    expect(
      clear([
        on('2027-01-03'),
        on('2027-01-10'),
        on('2027-01-10'),
        on('2027-01-24'),
        on('2027-04-04'),
      ]),
      ['2027-01-11 2027-01-23', '2027-01-25 2027-04-03'],
    );
    expect(clear([on('2027-01-08')]), ['2027-01-01 2027-01-07']);
    expect(
      clear([on('2027-01-03', classToo: true), on('2027-01-16')]),
      isEmpty,
    );
    expect(clear([on('2027-01-03', classToo: true), on('2027-01-17')]), [
      '2027-01-10 2027-01-16',
    ]);
  });

  test('two devices converge, deletions and all', () async {
    final phone = await device();
    await phone.saveAppointment(talkOn('2027-02-07', id: 'x'));
    final laptop = await device();
    await laptop.receive(diaryJson: phone.diaryUpload, programmesJson: '');
    expect(laptop.appointments, hasLength(1));
    await laptop.removeAppointment('x');
    await phone.receive(diaryJson: laptop.diaryUpload, programmesJson: '');
    expect(phone.appointments, isEmpty);
    // What was deleted does not return from an older copy.
    await laptop.receive(diaryJson: phone.diaryUpload, programmesJson: '');
    expect(laptop.appointments, isEmpty);
  });

  test(
    'an ecclesia programme is shared, and a reader takes it as it is',
    () async {
      String served(Programme p, {required bool editor}) => jsonEncode({
        p.slug: {'name': 'Bedford', 'editor': editor, 'records': p.book},
      });
      final editor = await device();
      final theirs = await editor.addProgramme('bedford');
      await editor.saveMeetings(theirs, [
        meeting('2027-01-10', people: {'speaker': 'D Smith'}),
      ]);
      await editor.receive(
        diaryJson: '',
        programmesJson: served(theirs, editor: true),
      );
      expect(theirs.shared, isTrue);
      expect(theirs.name, 'Bedford');

      final reader = await device();
      final own = await reader.addProgramme('Bedford');
      await reader.saveMeetings(own, [meeting('2027-01-03')]);
      await reader.receive(
        diaryJson: '',
        programmesJson: served(theirs, editor: false),
      );
      expect(
        [for (final p in reader.programmes) '${p.name} ${p.editor}'],
        ['Bedford false', 'Bedford (mine) true'],
      );
      expect(reader.programme('bedford')!.meetings, hasLength(1));
      expect(jsonDecode(reader.programmesUpload).keys, ['bedford-mine']);

      // Taken out of the ecclesia, they keep what they had.
      await reader.receive(diaryJson: '', programmesJson: '{}');
      expect(reader.programme('bedford')!.shared, isFalse);
      // A server that does not share programmes changes nothing.
      await editor.receive(diaryJson: '', programmesJson: '');
      expect(theirs.shared, isTrue);
    },
  );

  test('a meeting moved to another day is not left on the first', () async {
    final store = await device();
    final p = await store.addProgramme('Bedford');
    final old = meeting('2027-01-10');
    await store.saveMeetings(p, [old]);
    await store.saveMeetings(p, [meeting('2027-01-17')], replacing: old);
    expect([for (final m in p.meetings) dayKey(m.date)], ['2027-01-17']);
  });
}
