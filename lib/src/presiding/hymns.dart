import 'dart:convert';

class Hymn {
  final int number;
  final String opening;
  final List<String> words;

  Hymn(this.number, this.opening, this.words);
}

class HymnBook {
  final Set<String> ignored;
  final List<Hymn> hymns;

  HymnBook._(this.ignored, this.hymns);

  factory HymnBook.decode(String source) {
    final data = jsonDecode(source) as Map<String, dynamic>;
    return HymnBook._(Set<String>.from(data['ignore']), [
      for (final row in data['hymns'])
        Hymn(row[0], row[1], List<String>.from(row[2])),
    ]);
  }

  List<Hymn> search(String input) {
    final query = input.trim().toLowerCase();
    if (query.isEmpty) return hymns;
    if (RegExp(r'^#?\d+$').hasMatch(query)) {
      final number = query.replaceAll('#', '');
      return hymns
          .where((h) => h.number.toString().startsWith(number))
          .toList();
    }
    final normalized = query
        .replaceAll('è', 'e')
        .replaceAll('’', "'")
        .replaceAll(RegExp(r"'s\b"), '')
        .replaceAll("heav'n", "heaven")
        .replaceAll("ev'ry", "every")
        .replaceAll("pow'r", "power")
        .replaceAll("o'er", "over")
        .replaceAll("pray'r", "prayer")
        .replaceAll("'", '');
    final terms = RegExp(
      '[a-z]+',
    ).allMatches(normalized).map((m) => m[0]!).toSet()..removeAll(ignored);
    if (terms.isEmpty) return [];
    final results = <(int, Hymn)>[];
    outer:
    for (final hymn in hymns) {
      var score = 0;
      for (final term in terms) {
        var best = 3;
        for (final word in hymn.words) {
          if (word == term) {
            best = 0;
            break;
          }
          if (word.startsWith(term)) {
            best = 1;
          } else if (best > 1 && term.length >= 4 && _near(term, word)) {
            best = 2;
          }
        }
        if (best == 3) continue outer;
        score += best;
      }
      results.add((score, hymn));
    }
    results.sort(
      (a, b) => a.$1 != b.$1
          ? a.$1.compareTo(b.$1)
          : a.$2.number.compareTo(b.$2.number),
    );
    return results.map((r) => r.$2).toList();
  }

  // Allow one insertion, deletion, substitution or adjacent transposition.
  static bool _near(String a, String b) {
    if (a.length > b.length) return _near(b, a);
    if (b.length - a.length > 1) return false;
    var i = 0;
    while (i < a.length && a.codeUnitAt(i) == b.codeUnitAt(i)) {
      i++;
    }
    if (i == a.length) return true;
    if (a.length != b.length) return a.substring(i) == b.substring(i + 1);
    return a.substring(i + 1) == b.substring(i + 1) ||
        (i + 1 < a.length &&
            a[i] == b[i + 1] &&
            a[i + 1] == b[i] &&
            a.substring(i + 2) == b.substring(i + 2));
  }
}
