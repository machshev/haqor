import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:rinf/rinf.dart';

import 'bindings/bindings.dart';

/// Whether each person is a man or a woman, from the list of Bible people,
/// asked for once and kept, for family trees to colour their boxes by. Any
/// list of people Rust sends (Bible people's own too) fills it.
class PersonSorts extends ChangeNotifier {
  PersonSorts._() {
    _sub = People.rustSignalStream.listen(_take);
  }

  static final instance = PersonSorts._();

  /// Stands in for the signal to Rust, for tests.
  static void Function(GetPeople)? send;

  /// Its own request's id, apart from Bible people's.
  static const _requestId = 0x7FFF0000;

  // Kept for the life of the app.
  // ignore: unused_field
  late final StreamSubscription<RustSignalPack<People>> _sub;
  final _sorts = <int, String>{};
  bool _asked = false;

  void _take(RustSignalPack<People> pack) {
    for (final p in pack.message.people) {
      _sorts[p.person.id] = p.sort;
    }
    notifyListeners();
  }

  /// Asks for the list, once.
  void ensure() {
    if (_asked || _sorts.isNotEmpty) return;
    _asked = true;
    final request = GetPeople(requestId: _requestId);
    final s = send;
    if (s != null) {
      s(request);
      return;
    }
    try {
      request.sendSignalToRust();
    } catch (e) {
      // Without Rust (as in widget tests) the boxes go uncoloured.
      debugPrint('PersonSorts: $e');
      _asked = false;
    }
  }

  /// `man`, `woman`, `people` or `other`; null until the list comes.
  String? of(int id) => _sorts[id];
}
