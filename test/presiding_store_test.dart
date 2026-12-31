import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/presiding/presiding_store.dart';
import 'package:haqor/src/presiding/service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<PresidingStore> device([Map<String, Object> data = const {}]) async {
  SharedPreferences.setMockInitialValues(data);
  return PresidingStore.load();
}

void main() {
  test(
    'upgrade original and manually added lecture announcements once',
    () async {
      final old = Service.templates()[1]
        ..items.removeWhere((i) => i.kind == Kind.lectureAnnouncements);
      final custom = old.fresh('Lecture', template: true)
        ..items.insert(1, ServiceItem(Kind.other, 'Announcements'));
      final store = await device({
        PresidingStore.key: jsonEncode({
          'templatesAdded': true,
          'services': [old, custom, old.fresh('Lecture')],
        }),
      });
      final items = store.services.first.items;
      expect(items[items.length - 3].kind, Kind.lectureAnnouncements);
      expect(store.services[1].items[1].kind, Kind.lectureAnnouncements);
      expect(store.services[1].items, hasLength(8));
      expect(store.services.last.items, hasLength(7));
      items.removeWhere((i) => i.kind == Kind.lectureAnnouncements);
      store.capture();
      await store.save();
      expect(PresidingStore(store.prefs).services.first.items, hasLength(7));
    },
  );

  test(
    'a synced lecture upgrades its manual announcement without a new edit',
    () async {
      final store = await device();
      final meeting = Service.templates()[1].fresh('Lecture');
      meeting.items[5] = ServiceItem(
        Kind.other,
        'announcements',
        details: 'The kingdom',
        person: 'James',
      );
      await store.receive(
        jsonEncode({
          'lecture': ['123', jsonEncode(meeting)],
        }),
      );
      final row = store.services.last.items[5];
      expect(row.kind, Kind.lectureAnnouncements);
      expect(row.details, 'The kingdom');
      expect(row.person, 'James');
      expect(store.capture(), isFalse);
      expect(jsonDecode(store.upload)['lecture'][0], '123');
    },
  );

  test(
    'full introduction and short readings follow prayer order and save separately',
    () {
      final meeting = Service.sunday().fresh('Memorial');
      final intro = meeting.items.singleWhere(
        (i) => i.kind == Kind.introduction,
      );
      intro.configureIntroduction(
        MemorialPassage.paulExtended,
        false,
        afterPrayers: MemorialPassage.lukeShort,
      );
      final order = meeting.runningOrder;
      final start = order.indexOf(intro);
      expect(order.skip(start).take(7).map((item) => item.viewLabel), [
        'Bread and wine introduction',
        'Prayer for the bread',
        'Bread reading',
        '[Bread]',
        'Prayer for the wine',
        'Wine reading',
        '[Wine]',
      ]);
      expect(
        order
            .where((i) => i.kind == Kind.introduction)
            .map((i) => i.readingRange.reference),
        ['1 Corinthians 11:23–29', 'Luke 22:19', 'Luke 22:20'],
      );
      expect(meeting.roles, hasLength(7));
      intro.completed = true;
      order[start + 2].completed = true;
      final saved = Service.fromJson(jsonDecode(jsonEncode(meeting)));
      final readings = saved.runningOrder.where(
        (i) => i.kind == Kind.introduction,
      );
      expect(readings.map((i) => i.completed), [true, true, false]);
      readings.last.completed = true;
      final fresh = saved
          .fresh('Template', template: true)
          .fresh('Next meeting');
      final next = fresh.runningOrder.where((i) => i.kind == Kind.introduction);
      expect(
        next.map((i) => i.readingRange),
        readings.map((i) => i.readingRange),
      );
      expect(next.map((i) => i.completed), [false, false, false]);
      intro.skipped = true;
      expect(
        meeting.runningOrder.where((i) => i.kind == Kind.introduction),
        isEmpty,
      );
      intro.skipped = false;
      intro.configureIntroduction(MemorialPassage.paulExtended, false);
      expect(
        meeting.runningOrder.where((i) => i.kind == Kind.introduction).single,
        intro,
      );
    },
  );

  test(
    'split introductions cover the passage once and retain independent progress',
    () {
      final service = Service.sunday().fresh('Sunday');
      final intro = service.items.singleWhere(
        (i) => i.kind == Kind.introduction,
      );
      for (final passage in MemorialPassage.values) {
        intro.configureIntroduction(passage, true);
        final steps = service.runningOrder
            .where((i) => i.kind == Kind.introduction)
            .toList();
        if (passage == MemorialPassage.fellowship) {
          expect(steps.single.readingRange, passage.whole);
          continue;
        }
        expect(steps.map((i) => i.viewLabel), [
          'Bread introduction',
          'Wine introduction',
        ]);
        expect(steps.first.readingRange.first, passage.first);
        expect(
          steps.first.readingRange.last + 1,
          steps.last.readingRange.first,
        );
        expect(steps.last.readingRange.last, passage.last);
      }
      intro.configureIntroduction(MemorialPassage.paul, true);
      expect(
        service.runningOrder
            .where((i) => i.kind == Kind.introduction)
            .map((i) => i.readingRange.reference),
        ['1 Corinthians 11:23–24', '1 Corinthians 11:25–26'],
      );
      intro.completed = true;
      final restored = Service.fromJson(jsonDecode(jsonEncode(service)));
      final pair = restored.runningOrder.where(
        (i) => i.kind == Kind.introduction,
      );
      expect(pair.map((i) => i.completed), [true, false]);
      pair.last.completed = true;
      expect(
        restored
            .fresh('Next')
            .runningOrder
            .where((i) => i.kind == Kind.introduction)
            .map((i) => i.completed),
        [false, false],
      );
      pair.first.skipped = true;
      expect(
        restored.runningOrder.where((i) => i.kind == Kind.introduction),
        isEmpty,
      );
      intro.configureIntroduction(MemorialPassage.paul, false);
      expect(intro.completed, isFalse);
      expect(
        service.runningOrder
            .where((i) => i.kind == Kind.introduction)
            .single
            .readingRange,
        MemorialPassage.paul.whole,
      );
    },
  );

  test('older memorials gain the introduction once and stay completed', () {
    final old = Service.sunday().fresh('Sunday');
    old.items.removeWhere((i) => i.kind == Kind.introduction);
    for (final item in old.items) {
      item.completed = true;
    }
    final data = jsonDecode(jsonEncode(old)) as Map<String, dynamic>
      ..remove('memorialOrderVersion');
    final upgraded = Service.fromJson(data);
    expect(upgraded.meetingComplete, isTrue);
    final intro = upgraded.items.singleWhere(
      (i) => i.kind == Kind.introduction,
    );
    expect(intro.introduction.reference, '1 Corinthians 11:23–26');
    upgraded.items.remove(intro);
    expect(
      Service.fromJson(
        jsonDecode(jsonEncode(upgraded)),
      ).items.any((i) => i.kind == Kind.introduction),
      isFalse,
    );
    expect(
      Service.templates().last.items.any((i) => i.kind == Kind.introduction),
      isFalse,
    );
  });

  test(
    'saved memorial meetings retain the weekly volunteer and reset checks on reuse',
    () {
      final old = Service.sunday().fresh('Renamed meeting');
      final legacy = jsonDecode(jsonEncode(old)) as Map<String, dynamic>;
      legacy.remove('memorial');
      final announcements = legacy['items'][5];
      announcements.remove('weeklyAnnouncements');
      announcements['label'] = 'Announcements';
      announcements['person'] = 'James';
      announcements['details'] = 'Weekly notices';
      final meeting = Service.fromJson(legacy);
      meeting.items.add(ServiceItem(Kind.other, 'Announcements'));
      expect(meeting.memorial, isTrue);
      expect(meeting.roles, hasLength(7));
      final weekly = meeting.roles.singleWhere(
        (i) => i.kind == Kind.weeklyAnnouncements,
      );
      expect(weekly.person, 'James');
      expect(weekly.details, 'Weekly notices');
      weekly.skipped = true;
      expect(meeting.roles, hasLength(6));
      weekly.skipped = false;
      meeting.breadOut = true;
      meeting.wineOut = true;
      for (final hymn in meeting.items.where((i) => i.kind == Kind.hymn)) {
        hymn.setHymn(123);
      }
      meeting.organistConfirmed = true;
      final saved = Service.fromJson(jsonDecode(jsonEncode(meeting)));
      expect(
        saved.breadOut && saved.wineOut && saved.organistConfirmed,
        isTrue,
      );
      expect(saved.roles, hasLength(7));
      final fresh = saved.fresh('Next Sunday');
      expect(fresh.memorial, isTrue);
      expect(
        fresh.breadOut || fresh.wineOut || fresh.organistConfirmed,
        isFalse,
      );
      expect(
        fresh.roles
            .singleWhere((i) => i.kind == Kind.weeklyAnnouncements)
            .roleFilled,
        isFalse,
      );
    },
  );

  test(
    'synced memorial upgrades preserve the revision and ordinary notices',
    () async {
      final old = jsonDecode(jsonEncode(Service.sunday().fresh('Sunday')));
      old.remove('memorial');
      old['items'][5].remove('weeklyAnnouncements');
      old['items'][5]['label'] = 'Announcements';
      old['items'].add(ServiceItem(Kind.other, 'Local announcements'));
      final store = await device();
      await store.receive(
        jsonEncode({
          'sunday': ['123', jsonEncode(old)],
        }),
      );
      expect(store.services.last.roles, hasLength(7));
      expect(
        store.services.last.roles.where((r) => r.kind == Kind.other),
        isEmpty,
      );
      expect(store.capture(), isFalse);
      expect(jsonDecode(store.upload)['sunday'][0], '123');
    },
  );

  test('organist confirmation follows the active hymns in any meeting', () {
    final hymn = ServiceItem(Kind.hymn, 'Hymn', hymn: 123, hymnPosted: true);
    final meeting = Service('Lecture', [
      hymn,
      ServiceItem(Kind.other, 'Announcements'),
    ], bibleOut: true);
    expect(meeting.roles, isEmpty);
    expect(meeting.checksComplete, isFalse);
    meeting.organistConfirmed = true;
    expect(meeting.checksComplete, isTrue);
    hymn.setHymn(321);
    hymn.hymnPosted = true;
    expect(meeting.organistConfirmed, isFalse);
    expect(meeting.checksComplete, isFalse);
    hymn.skipped = true;
    expect(meeting.checksComplete, isTrue);
  });

  test('memorial meetings need both bread and wine', () {
    final meeting = Service('Sunday', [], memorial: true, bibleOut: true);
    meeting.breadOut = true;
    expect(meeting.checksComplete, isFalse);
    meeting.wineOut = true;
    expect(meeting.checksComplete, isTrue);
    meeting.breadOut = false;
    expect(meeting.checksComplete, isFalse);
  });

  test(
    'local and synced meetings keep daily matches, readers and checks',
    () async {
      final old = Service.splitSunday().fresh(
        'Sunday',
        date: DateTime(2026, 12, 20),
      );
      old.items[1]
        ..details = 'Visit on Tuesday'
        ..completed = true;
      old.items[3]
        ..details = 'Job 25,26,27'
        ..person = 'James'
        ..bookmarked = true
        ..completed = true;
      old.items[4]
        ..details = 'Jude '
        ..completed = true;
      final legacy = jsonDecode(jsonEncode(old));
      legacy['items'][3]['roleFilled'] = false;
      legacy['items'][4]['roleFilled'] = true;
      final store = await device({
        PresidingStore.key: jsonEncode({
          'services': [legacy],
          'templatesAdded': true,
          'ids': ['saved'],
          'revisions': {'saved': '123-abc'},
        }),
      });
      final remote = await device();
      await remote.receive(
        jsonEncode({
          'saved': ['123-abc', jsonEncode(legacy)],
        }),
      );
      for (final copy in [
        store,
        remote,
        PresidingStore(store.prefs),
        PresidingStore(remote.prefs),
      ]) {
        final saved = copy.services.singleWhere((s) => !s.template);
        expect(saved.items[1].welfareSummary, '• Visit on Tuesday');
        expect(saved.items[2].label, 'Welcome to visitors');
        expect(saved.items[1].completed && saved.items[2].completed, isTrue);
        final group = saved.items[4];
        expect(group.completed, isTrue);
        expect(group.enabledPortions.map((p) => p.index), [0, 2]);
        expect(group.enabledPortions.map(saved.passage), [
          'Job 25,26,27',
          'Jude ',
        ]);
        expect(group.portions.first.person, 'James');
        expect(group.portions.first.bookmarked, isTrue);
        expect(group.portions.first.roleFilled, isTrue);
        expect(group.portions.last.roleFilled, isFalse);
        expect(copy.capture(), isFalse);
        expect(jsonDecode(copy.upload)['saved'][0], '123-abc');
      }
    },
  );

  test('upgrade only the unedited two-reading Sunday template', () async {
    final edited = Service.splitSunday()..items.first.label = 'Welcome hymn';
    final existing = Service.splitSunday().fresh('Earlier meeting');
    final store = await device({
      PresidingStore.key: jsonEncode({
        'templatesAdded': true,
        'sundayOrderVersion': 2,
        'services': [edited, Service.splitSunday(), existing],
      }),
    });
    expect(store.services.first.items.first.label, 'Welcome hymn');
    expect(
      store.services.first.items.where((i) => i.kind == Kind.reading),
      hasLength(2),
    );
    expect(store.services.last.items, hasLength(17));
    expect(store.services.last.items[4].label, 'Readings');
    expect(jsonEncode(store.services[1]), jsonEncode(Service.sunday()));
    final meeting = store.services[1].fresh(
      'Sunday',
      date: DateTime(2026, 12, 20),
    );
    final readings = meeting.items.singleWhere((i) => i.kind == Kind.reading);
    expect(readings.enabledPortions.map((p) => p.label), [
      '2nd portion',
      '3rd portion',
    ]);
    final second = readings.portions[1]..bookmarked = true;
    final third = readings.portions[2]
      ..details = 'Psalm 1'
      ..bookmarked = true;
    final passage = meeting.passage(second);
    meeting.date = DateTime(2026, 12, 27);
    expect(meeting.passage(second), isNot(passage));
    expect(second.bookmarked, isFalse);
    expect(meeting.passage(third), 'Psalm 1');
    expect(third.bookmarked, isTrue);
  });

  test('an existing installation syncs before opening Presiding', () async {
    final meeting = Service.sunday().fresh(
      'Sunday',
      date: DateTime(2027, 1, 3),
    );
    final laptop = await device({
      PresidingStore.key: jsonEncode({
        'selected': 0,
        'services': [meeting],
      }),
    });
    final phone = await device();
    expect(phone.upload, '{}');
    await phone.receive(laptop.upload);
    expect(phone.services, hasLength(4));
    final local = phone.services.last;
    local.items.first.hymn = 231;
    local.items.first.completed = true;
    local.roles.firstWhere((i) => i.kind == Kind.reading)
      ..details = 'Acts 1'
      ..person = 'Dave';
    final causes = local.items
        .singleWhere((i) => i.kind == Kind.collection)
        .collections;
    causes.first.cause = 'Hall repairs';
    causes.last.enabled = false;
    expect(phone.capture(), isTrue);
    await laptop.receive(phone.upload);
    final restored = PresidingStore(laptop.prefs);
    final saved = restored.services.first;
    expect(saved.date, meeting.date);
    expect(saved.items.first.hymn, 231);
    expect(saved.items.first.completed, isTrue);
    expect(
      saved.roles.firstWhere((i) => i.kind == Kind.reading).person,
      'Dave',
    );
    expect(
      saved.items
          .singleWhere((i) => i.kind == Kind.collection)
          .collectionSummary,
      contains('Hall repairs'),
    );
    expect(
      saved.items
          .singleWhere((i) => i.kind == Kind.collection)
          .enabledCollections,
      hasLength(2),
    );
    expect(restored.capture(), isFalse);
  });

  test(
    'offline edits, delayed replies and deletions merge by meeting',
    () async {
      final a = await device();
      final b = await device();
      a.services.first.items.removeLast();
      a.services.add(Service('Wedding', [], date: DateTime(2027, 2, 4)));
      a.capture();
      await b.receive(a.upload);
      expect(b.services.first.items, hasLength(16));
      final stale = b.upload;
      b.services.last.name = 'Updated wedding';
      b.capture();
      a.services[1].name = 'Evening lecture';
      a.capture();
      await b.receive(a.upload);
      expect(b.services.last.name, 'Updated wedding');
      expect(b.services[1].name, 'Evening lecture');
      await a.receive(b.upload);
      expect(a.upload, b.upload);
      a.services.removeLast();
      a.services.removeAt(1);
      a.capture();
      await b.receive(a.upload);
      final reloaded = PresidingStore(b.prefs);
      await reloaded.receive(stale);
      expect(reloaded.services, hasLength(2));
      expect(reloaded.upload, a.upload);
      final c = await device();
      await c.receive(reloaded.upload);
      expect(c.services, hasLength(2));
    },
  );

  test('an order kept short by an older app is made whole by a sync', () async {
    SharedPreferences.setMockInitialValues({});
    final laptop = PresidingStore(await SharedPreferences.getInstance());
    final order = Service.templates()
        .singleWhere((s) => s.name == 'Lecture')
        .fresh('Lecture, Newtown', date: DateTime(2027, 1, 17));
    laptop.services.add(order);
    laptop.capture();
    final id = laptop.idOf(order)!;
    final sent = jsonDecode(laptop.upload) as Map<String, dynamic>;
    final [revision as String, document as String] = sent[id] as List;

    // The phone has the same revision, less what its old version did not know.
    final less = jsonDecode(document) as Map<String, dynamic>;
    (less['items'] as List).removeLast();
    SharedPreferences.setMockInitialValues({});
    final phone = PresidingStore(await SharedPreferences.getInstance());
    await phone.receive(
      jsonEncode({
        id: [revision, jsonEncode(less)],
      }),
    );
    expect(phone.upload, isNot(laptop.upload));
    await phone.receive(laptop.upload);
    expect(phone.upload, laptop.upload);
    expect(phone.serviceOf(id)!.items, hasLength(order.items.length));

    // What is changed on the phone since is not put back.
    phone.serviceOf(id)!.items.first.details = 'Changed';
    phone.capture();
    await phone.receive(laptop.upload);
    expect(phone.serviceOf(id)!.items.first.details, 'Changed');
  });
}
