import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'service.dart';

// One record per meeting/template. An empty document is a deletion, which
// must survive later uploads from devices that were offline at the time.
typedef _Record = ({String revision, String document});

class PresidingStore extends ChangeNotifier {
  static const key = 'presiding.services.v1';
  static final _stores = Expando<PresidingStore>();

  static Future<PresidingStore> load() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = _stores[prefs];
    if (cached != null) return cached;
    final store = _stores[prefs] = PresidingStore(prefs);
    if (store._upgraded) await store.save();
    return store;
  }

  bool _upgraded = false;
  final SharedPreferences prefs;
  final services = <Service>[];
  int selected = 0;
  final _ids = <Service, String>{};
  final _records = <String, _Record>{};
  final _random = Random.secure();
  String _nonce() => List.generate(
    16,
    (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  PresidingStore(this.prefs) {
    final saved = prefs.getString(key);
    final data = saved == null
        ? <String, dynamic>{}
        : jsonDecode(saved) as Map<String, dynamic>;
    final defaults = Service.templates();
    final savedRows = data['services'] as List? ?? const [];
    for (final row in savedRows) {
      services.add(Service.fromJson(row));
    }
    selected = data['selected'] ?? 0;
    if (data['templatesAdded'] != true) {
      services.addAll(defaults);
    } else if ((data['sundayOrderVersion'] ?? 0) < 3) {
      final previous = {
        if (data['sundayOrderVersion'] == null)
          jsonEncode(Service.originalSunday()),
        jsonEncode(Service.splitSunday()),
      };
      final i = services.indexWhere(
        (s) => s.template && previous.contains(jsonEncode(s)),
      );
      if (i >= 0) {
        services[i] = Service.sunday();
        _upgraded = true;
      }
    }

    // A store-wide version flag can outlive the order it upgraded. Repair
    // only a pristine built-in, since deliberate removals have an edit revision.
    if (data['templatesAdded'] == true) {
      final lecture = defaults.singleWhere((s) => s.name == 'Lecture');
      final previous = lecture.fresh(lecture.name, template: true)
        ..items.removeWhere((i) => i.kind == Kind.lectureAnnouncements);
      for (final (index, s) in services.indexed) {
        if (!s.template || s.name != lecture.name) continue;
        final id = data['ids']?[index];
        final untouched =
            id == 'default-Lecture' && data['revisions']?[id] == '';
        if ((untouched || data['lectureOrderVersion'] == null) &&
            jsonEncode(s) == jsonEncode(previous)) {
          services[index] = lecture.fresh(lecture.name, template: true);
          _upgraded = true;
        }
      }
    }

    // The built-ins have the same ids everywhere. Never upload an untouched
    // example over an edited copy, or resurrect one deleted on another device.
    for (final (index, s) in services.indexed) {
      final doc = jsonEncode(s);
      final builtin = defaults.indexWhere(
        (d) => s.template && s.name == d.name,
      );
      // Only legacy records lack ids. Their content gives identical copies
      // on two installations the same identity without exposing names in ids.
      final existingId = data['ids']?[index] as String?;
      final legacyMemorial =
          s.memorial &&
          index < savedRows.length &&
          savedRows[index]['memorialOrderVersion'] == null;
      if (legacyMemorial) _upgraded = true;
      final fingerprint = existingId == null
          ? sha256
                .convert(
                  utf8.encode(
                    legacyMemorial ? jsonEncode(savedRows[index]) : doc,
                  ),
                )
                .toString()
          : '';
      var id =
          existingId ??
          (builtin >= 0 ? 'default-${s.name}' : 'legacy-$fingerprint');
      if (_records.containsKey(id)) id = 'legacy-$fingerprint-$index';
      final revision =
          data['revisions']?[id] as String? ??
          (builtin >= 0 && doc == jsonEncode(defaults[builtin])
              ? ''
              : '00000000000000000000-$fingerprint');
      _ids[s] = id;
      // Keep the legacy identity and revision so a format upgrade never
      // outranks a newer edit from another device.
      final grouped = s.groupSundayReadings();
      final split = s.splitWelfare();
      final announcements = _upgradeAnnouncements(s);
      final upgraded = grouped || split || announcements;
      if (upgraded) _upgraded = true;
      _records[id] = (
        revision: revision,
        document: upgraded ? jsonEncode(s) : doc,
      );
    }
    for (final entry in Map<String, String>.from(
      data['deleted'] ?? {},
    ).entries) {
      _records[entry.key] = (revision: entry.value, document: '');
    }
  }

  // An older device may sync a plain announcements row after the local upgrade.
  static bool _upgradeAnnouncements(Service s) {
    if (s.name != 'Lecture' ||
        s.items.any((i) => i.kind == Kind.lectureAnnouncements)) {
      return false;
    }
    final slot = s.items.indexWhere(
      (i) =>
          i.kind == Kind.other &&
          i.label.trim().toLowerCase() == 'announcements',
    );
    if (slot < 0) return false;
    s.items[slot] = ServiceItem.fromJson({
      ...s.items[slot].toJson(),
      'lectureAnnouncements': true,
    });
    return true;
  }

  /// What [service] is known by on every device, once it has been captured.
  String? idOf(Service service) => _ids[service];

  Service? serviceOf(String id) =>
      services.where((s) => _ids[s] == id).firstOrNull;

  String _revision(String id) {
    final previous =
        int.tryParse(_records[id]?.revision.split('-').first ?? '') ?? 0;
    final ticks = max(DateTime.now().microsecondsSinceEpoch, previous + 1);
    return '${ticks.toString().padLeft(20, '0')}-${_nonce()}';
  }

  // Record only actual edits. Merely selecting a different service is local.
  bool capture() {
    var changed = false;
    for (final s in _ids.keys.toList()) {
      if (!services.contains(s)) {
        final id = _ids.remove(s)!;
        _records[id] = (revision: _revision(id), document: '');
        changed = true;
      }
    }
    for (final s in services) {
      final id = _ids.putIfAbsent(s, _nonce);
      final doc = jsonEncode(s);
      if (_records[id]?.document == doc) continue;
      _records[id] = (revision: _revision(id), document: doc);
      changed = true;
    }
    return changed;
  }

  String get upload => jsonEncode({
    for (final e in _records.entries)
      if (e.value.revision.isNotEmpty)
        e.key: [e.value.revision, e.value.document],
  });

  Future<bool> save() => prefs.setString(
    key,
    jsonEncode({
      'templatesAdded': true,
      'sundayOrderVersion': 3,
      'lectureOrderVersion': 2,
      'selected': selected,
      'services': services,
      'ids': [for (final s in services) _ids[s]],
      'revisions': {
        for (final e in _records.entries)
          if (e.value.document.isNotEmpty) e.key: e.value.revision,
      },
      'deleted': {
        for (final e in _records.entries)
          if (e.value.document.isEmpty) e.key: e.value.revision,
      },
    }),
  );

  Future<void> receive(String json) async {
    final incoming = jsonDecode(json) as Map<String, dynamic>;
    final current = _ids[services[selected]];
    final changes = <String, (_Record, Service?)>{};
    for (final e in incoming.entries) {
      final revision = e.value[0] as String;
      // Compare with the live revision, not the one sent at request time.
      final kept = _records[e.key];
      final newer = revision.compareTo(kept?.revision ?? '');
      if (newer < 0) continue;
      final doc = e.value[1] as String;
      final s = doc.isEmpty ? null : Service.fromJson(jsonDecode(doc));
      if (s != null &&
          s.items.any(
            (item) => item.hymn != null && (item.hymn! < 1 || item.hymn! > 438),
          )) {
        throw const FormatException('Invalid green hymnbook number');
      }
      s?.groupSundayReadings();
      s?.splitWelfare();
      if (s != null) _upgradeAnnouncements(s);
      final document = s == null ? '' : jsonEncode(s);
      // At the same revision an older app may have kept less of it than there
      // was: every device takes the server's copy, and so they agree.
      if (newer == 0 && document == kept?.document) continue;
      changes[e.key] = ((revision: revision, document: document), s);
    }
    if (changes.isEmpty) return;
    for (final e in changes.entries) {
      final (record, s) = e.value;
      final index = services.indexWhere((old) => _ids[old] == e.key);
      if (index >= 0) _ids.remove(services.removeAt(index));
      if (s != null) {
        services.insert(index < 0 ? services.length : index, s);
        _ids[s] = e.key;
      }
      _records[e.key] = record;
    }
    if (services.isEmpty) {
      services.add(Service('New order', [], template: true));
      capture();
    }
    selected = max(0, services.indexWhere((s) => _ids[s] == current));
    final saved = save();
    notifyListeners();
    if (!await saved) throw StateError('Could not save synced services');
  }
}
