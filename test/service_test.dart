import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/presiding/service.dart';

void main() {
  test('weekly changes do not alter the template or another meeting', () {
    final order = Service.templates()[1];
    order.items.add(ServiceItem(Kind.prayer, 'Thanks', details: 'The bread'));
    order.items.add(ServiceItem(Kind.collection, 'Collections'));
    final first = order.fresh(order.name, date: DateTime(2027, 1, 3));
    final second = order.fresh(order.name, date: DateTime(2027, 1, 10));
    final reading = first.items.firstWhere((i) => i.kind == Kind.reading);
    reading
      ..skipped = true
      ..person = 'James'
      ..details = 'Psalm 1';
    final group = first.items.last;
    final collections = group.collections;
    expect(collections, hasLength(3));
    collections.first.cause = 'Hall upkeep';
    collections[1]
      ..cause = 'Special'
      ..enabled = false;
    collections.last.cause = 'Welfare';
    expect(group.collectionSummary, '1st for Hall upkeep\n2nd for Welfare');
    expect(first.active, isNot(contains(reading)));
    reading.completed = true;
    first.reorder(0, first.active.length - 1);
    expect(first.active.last.label, 'Welcome');
    final saved = Service.fromJson(jsonDecode(jsonEncode(first)));
    expect(saved.items.where((i) => i.completed), hasLength(1));
    expect(saved.date, DateTime(2027, 1, 3));
    expect(saved.active.last.label, 'Welcome');
    expect(saved.items.where((i) => i.skipped), hasLength(1));
    final restored = saved.items.singleWhere((i) => i.kind == Kind.collection);
    expect(restored.collectionSummary, group.collectionSummary);
    restored.collections[1].enabled = true;
    expect(
      restored.collectionSummary,
      '1st for Hall upkeep\n2nd for Special\n3rd for Welfare',
    );
    final fresh = saved.fresh(order.name, date: second.date);
    for (final s in [order, second, fresh]) {
      expect(s.items.any((i) => i.completed), isFalse);
      expect(s.active, hasLength(order.items.length));
      final causes = s.active
          .singleWhere((i) => i.kind == Kind.collection)
          .enabledCollections;
      expect(causes, hasLength(3));
      expect(causes.every((c) => c.cause.isEmpty), isTrue);
      expect(
        s.active.singleWhere((i) => i.kind == Kind.reading).person,
        isEmpty,
      );
      expect(
        s.active.lastWhere((i) => i.kind == Kind.prayer).details,
        'The bread',
      );
    }
    expect(order.date, isNull);
    expect(second.date, DateTime(2027, 1, 10));
  });
  test('legacy collections retain causes and skipped state as one item', () {
    final old = Service.fromJson({
      'name': 'Sunday',
      'items': [
        for (final name in ['Hall', 'Local', 'Welfare'])
          {
            'kind': 'collection',
            'label': 'Collection',
            'details': name,
            'person': '',
            'skipped': name == 'Local',
            'completed': true,
          },
      ],
    });
    final item = old.active.single;
    expect(item.completed, isTrue);
    expect(item.collectionSummary, '1st for Hall\n2nd for Welfare');
    expect(item.collections[1].cause, 'Local');
    expect(item.collections[1].enabled, isFalse);
  });
  test('pre-template saves retain assignments without inventing a date', () {
    final old = Service.fromJson({
      'name': 'Local',
      'items': [
        {
          'kind': 'reading',
          'label': 'Reading',
          'person': 'John',
          'details': 'Psalm 2',
          'hymn': null,
        },
      ],
    });
    expect(old.template, isFalse);
    expect(old.date, isNull);
    expect(old.active.single.person, 'John');
  });
}
