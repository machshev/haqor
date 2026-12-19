import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/presiding/hymns.dart';

void main() {
  final source = File('assets/green_hymns.json').readAsStringSync();
  final book = HymnBook.decode(source);
  test('green book only contains short openings and unordered keywords', () {
    expect(jsonDecode(source).keys, unorderedEquals(['ignore', 'hymns']));
    expect(book.hymns.map((h) => h.number), List.generate(438, (i) => i + 1));
    for (final hymn in book.hymns) {
      expect(hymn.opening, isNotEmpty);
      expect(hymn.opening.length, lessThanOrEqualTo(60));
      expect(hymn.opening, isNot(matches(RegExp(r'[.!?].'))));
      expect(hymn.words, isNotEmpty);
      expect(hymn.words, hymn.words.toSet().toList()..sort());
      expect(hymn.words, everyElement(matches(RegExp(r'^[a-z]+$'))));
      expect(hymn.words.toSet().intersection(book.ignored), isEmpty);
    }
  });
  test('numbers, later verses, common words, prefixes and typos', () {
    expect(book.search('#438').single.number, 438);
    expect(book.search('23').first.number, 23);
    expect(book.search('the and in'), isEmpty);
    for (final query in [
      'the ripened fruit',
      'ripene frui',
      'ripneed fruit',
      'ripend fruit',
      'ripenned fruit',
      'ripenxd fruit',
    ]) {
      expect(book.search(query).first.number, 1, reason: query);
    }
    expect(book.search('ripened impossibleword'), isEmpty);
    expect(book.search('saved endure').map((h) => h.number), contains(350));
  });
}
