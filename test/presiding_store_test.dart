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
    'local and synced meetings keep daily matches, readers and checks',
    () async {
      final old = Service.splitSunday().fresh(
        'Sunday',
        date: DateTime(2026, 12, 20),
      );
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
        final group = saved.items[3];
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
    expect(jsonEncode(store.services.first), jsonEncode(edited));
    expect(store.services.last.items, hasLength(15));
    expect(store.services.last.items[3].label, 'Readings');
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
      expect(b.services.first.items, hasLength(14));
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
}
