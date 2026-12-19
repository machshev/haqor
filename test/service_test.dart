import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/presiding/service.dart';

void main() {
  test('weekly changes do not alter the template or another meeting', () {
    final order = Service.templates()[1];
    order.items.add(ServiceItem(Kind.prayer, 'Thanks', details: 'The bread'));
    for (var i = 0; i < 3; i++) {
      order.items.add(ServiceItem(Kind.collection, 'Collection'));
    }
    final first = order.fresh(order.name, date: DateTime(2027, 1, 3));
    final second = order.fresh(order.name, date: DateTime(2027, 1, 10));
    final reading = first.items.firstWhere((i) => i.kind == Kind.reading);
    reading
      ..skipped = true
      ..person = 'James'
      ..details = 'Psalm 1';
    final collections = first.items
        .where((i) => i.kind == Kind.collection)
        .toList();
    collections.first.details = 'Hall upkeep';
    collections[1].skipped = true;
    collections.last.details = 'Welfare';
    expect(first.collectionNumber(collections.last), '2nd');
    expect(first.active, isNot(contains(reading)));
    reading.completed = true;
    first.reorder(0, first.active.length - 1);
    expect(first.active.last.label, 'Welcome');
    final saved = Service.fromJson(jsonDecode(jsonEncode(first)));
    expect(saved.items.where((i) => i.completed), hasLength(1));
    expect(saved.date, DateTime(2027, 1, 3));
    expect(saved.active.last.label, 'Welcome');
    expect(saved.items.where((i) => i.skipped), hasLength(2));
    expect(
      saved.active
          .where((i) => i.kind == Kind.collection)
          .map((i) => i.details),
      ['Hall upkeep', 'Welfare'],
    );
    final fresh = saved.fresh(order.name, date: second.date);
    for (final s in [order, second, fresh]) {
      expect(s.items.any((i) => i.completed), isFalse);
      expect(s.active, hasLength(order.items.length));
      expect(
        s.active
            .where((i) => i.kind == Kind.collection)
            .every((i) => i.details.isEmpty),
        isTrue,
      );
      expect(
        s.collectionNumber(
          s.active.lastWhere((i) => i.kind == Kind.collection),
        ),
        '3rd',
      );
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
