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
    local.items.firstWhere((i) => i.kind == Kind.reading)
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
      saved.items.firstWhere((i) => i.kind == Kind.reading).person,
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
      expect(b.services.first.items, hasLength(15));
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
