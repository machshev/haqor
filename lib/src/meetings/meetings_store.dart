import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'meeting.dart';

/// Documents by id, each with a revision that sorts by time. The newer
/// revision wins, and an empty document is a deletion, kept so that a device
/// that was offline does not bring the record back.
class RecordBook {
  RecordBook([Map<String, dynamic> json = const {}]) {
    merge(json);
  }

  static final _random = Random.secure();
  static String nonce() => List.generate(
    16,
    (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  final _records = <String, (String, String)>{};

  /// The records there are, deletions left out.
  Iterable<(String, Map<String, dynamic>)> get live sync* {
    for (final MapEntry(:key, value: (_, document)) in _records.entries) {
      if (document.isEmpty) continue;
      yield (key, jsonDecode(document) as Map<String, dynamic>);
    }
  }

  Map<String, dynamic>? operator [](String id) {
    final document = _records[id]?.$2 ?? '';
    return document.isEmpty
        ? null
        : jsonDecode(document) as Map<String, dynamic>;
  }

  /// Whether this changed anything.
  bool put(String id, Map<String, dynamic> document) =>
      _write(id, jsonEncode(document));

  bool remove(String id) => _records.containsKey(id) && _write(id, '');

  bool _write(String id, String document) {
    final old = _records[id];
    if (old?.$2 == document) return false;
    final previous = int.tryParse(old?.$1.split('-').first ?? '') ?? 0;
    final ticks = max(DateTime.now().microsecondsSinceEpoch, previous + 1);
    _records[id] = (
      '${ticks.toString().padLeft(20, '0')}-${nonce()}',
      document,
    );
    return true;
  }

  /// Take the newer of each of [json]'s records. Whether any was.
  bool merge(Map<String, dynamic> json) {
    // Read them all first, so that a bad one leaves the book as it was.
    final incoming = <String, (String, String)>{};
    for (final MapEntry(:key, :value) in json.entries) {
      final [revision as String, document as String] = value as List;
      if (document.isNotEmpty && jsonDecode(document) is! Map) {
        throw FormatException('Record $key is not an object');
      }
      if (revision.compareTo(_records[key]?.$1 ?? '') > 0) {
        incoming[key] = (revision, document);
      }
    }
    _records.addAll(incoming);
    return incoming.isNotEmpty;
  }

  Map<String, dynamic> toJson() => {
    for (final MapEntry(:key, value: (revision, document)) in _records.entries)
      key: [revision, document],
  };
}

/// An ecclesia's programme of meetings: this device's own, or [shared] by the
/// sync server between those who belong to the ecclesia.
class Programme {
  Programme(
    this.slug,
    this.name, {
    this.shared = false,
    this.editor = true,
    RecordBook? book,
  }) : book = book ?? RecordBook();

  /// The ecclesia's id on the server, and its key here.
  final String slug;
  String name;
  bool shared;

  /// Whether the user may change it.
  bool editor;
  RecordBook book;

  static const _timesId = 'times';

  /// The meetings, in order of time.
  List<Meeting> get meetings {
    final found = [
      for (final (id, document) in book.live)
        if (id != _timesId) ?Meeting.fromJson(document),
    ];
    return found..sort((a, b) {
      final day = a.date.compareTo(b.date);
      if (day != 0) return day;
      final time = clockOf(timeOf(a)).compareTo(clockOf(timeOf(b)));
      return time != 0 ? time : a.kind.index.compareTo(b.kind.index);
    });
  }

  Meeting? meeting(String id) {
    final document = book[id];
    return document == null ? null : Meeting.fromJson(document);
  }

  /// When each kind of meeting usually begins, by [MeetingKind.name], with
  /// `.am` or `.pm` for one that is sometimes in the morning.
  Map<String, String> get times => {
    for (final e in (book[_timesId] ?? const {}).entries)
      if (e.value is String) e.key: e.value as String,
  };

  set times(Map<String, String> value) => book.put(_timesId, {
    for (final e in value.entries)
      if (e.value.isNotEmpty) e.key: e.value,
  });

  String timeOf(Meeting meeting) => switch (meeting.time) {
    '' => times[meeting.kind.name] ?? '',
    final half && ('am' || 'pm') => times['${meeting.kind.name}.$half'] ?? half,
    final time => time,
  };

  static const _weekId = 'week';

  /// Whether those on the door and tech on a Sunday are so for the whole week,
  /// at the Bible class too.
  bool get weekDuties => book[_weekId]?['duties'] == true;
  set weekDuties(bool value) => book.put(_weekId, {'duties': value});

  static const _weekly = {Duty.door, Duty.tech};

  static bool _inWeekOf(Meeting sunday, Meeting other) {
    final days = daysBetween(sunday.date, other.date);
    return sunday.date.weekday == DateTime.sunday && days >= 0 && days < 7;
  }

  /// The [meetings], each Bible class with the week's duties where it does not
  /// say who has them.
  List<Meeting> get staffed {
    final all = meetings;
    if (!weekDuties) return all;
    final sundays = all.where((m) => m.kind != MeetingKind.bibleClass).toList();
    return [
      for (final m in all)
        if (m.kind != MeetingKind.bibleClass)
          m
        else
          m.copyWith(
            people: {
              for (final duty in _weekly)
                for (final s in sundays)
                  if (_inWeekOf(s, m) && s.person(duty).isNotEmpty)
                    duty.name: s.person(duty),
              for (final e in m.people.entries)
                if (e.value.isNotEmpty) e.key: e.value,
            },
          ),
    ];
  }

  /// The rota that [role] at [meeting], of the [staffed], was written in: the
  /// Sunday's where it is for the whole week.
  Rota rotaOf(Meeting meeting, String role) =>
      weekDuties &&
          meeting.kind == MeetingKind.bibleClass &&
          _weekly.contains(Duty.of(role)) &&
          (this.meeting(meeting.id)?.people[role] ?? '').isEmpty
      ? Rota.sunday
      : meeting.kind.rota;

  /// Whether [duty] at [meeting] is for a Bible class not among [all].
  bool _coversClass(Duty duty, Meeting meeting, List<Meeting> all) =>
      weekDuties &&
      _weekly.contains(duty) &&
      meeting.kind != MeetingKind.bibleClass &&
      meeting.date.weekday == DateTime.sunday &&
      !all.any(
        (m) => m.kind == MeetingKind.bibleClass && _inWeekOf(meeting, m),
      );

  /// A name as the short id a server allows: `st-albans`.
  static String slugOf(String name) {
    var slug = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+'), '');
    if (slug.length > 32) slug = slug.substring(0, 32);
    slug = slug.replaceAll(RegExp(r'-+$'), '');
    return slug.isEmpty ? 'ecclesia' : slug;
  }
}

/// The first and last days of the clear time before the [i]th of [coming],
/// which are in order: since the duties before it, or from [today]. Null where
/// it is under a week, as between one Sunday and the next.
(DateTime, DateTime)? clearBefore(
  List<Engagement> coming,
  int i,
  DateTime today,
) {
  var from = today;
  for (final e in coming.take(i)) {
    // The night of that week's class is not known, so none of it is clear.
    final next = addDays(e.date, e.classToo ? 7 : 1);
    if (next.isAfter(from)) from = next;
  }
  final to = addDays(coming[i].date, -1);
  return daysBetween(from, to) >= 6 ? (from, to) : null;
}

/// How a date stands with the user's other appointments.
class Availability {
  const Availability({
    required this.date,
    required this.sameDay,
    required this.sameWeek,
    required this.before,
    required this.after,
    required this.problems,
  });

  final DateTime date;

  /// Duties that day, and others from the Monday to the Sunday of its week.
  final List<Engagement> sameDay;
  final List<Engagement> sameWeek;

  /// The nearest talks either side.
  final Engagement? before;
  final Engagement? after;

  /// Why not to take it, in words; empty when it is clear.
  final List<String> problems;

  bool get weekFree => sameDay.isEmpty && sameWeek.isEmpty;
  bool get clear => sameDay.isEmpty && problems.isEmpty;
  int? get daysSince => before == null ? null : daysBetween(before!.date, date);
  int? get daysUntil => after == null ? null : daysBetween(date, after!.date);
}

/// The programmes of the user's ecclesias, and their own diary: duties
/// elsewhere, talks, and notes on the talks of others. Flutter keeps it all in
/// preferences; a sync carries the diary to the user's own devices, and
/// each programme to those who belong to its ecclesia.
class MeetingsStore extends ChangeNotifier {
  MeetingsStore(this.prefs) {
    final saved = prefs.getString(key);
    final data = saved == null
        ? const <String, dynamic>{}
        : jsonDecode(saved) as Map<String, dynamic>;
    diary = RecordBook(data['diary'] ?? const <String, dynamic>{});
    final saves = data['programmes'] as Map<String, dynamic>? ?? const {};
    for (final MapEntry(key: slug, value: row) in saves.entries) {
      _programmes[slug] = Programme(
        slug,
        row['name'],
        shared: row['shared'] == true,
        editor: row['editor'] != false,
        book: RecordBook(row['records']),
      );
    }
  }

  static const key = 'meetings.v1';
  static final _stores = Expando<MeetingsStore>();

  static Future<MeetingsStore> load() async {
    final prefs = await SharedPreferences.getInstance();
    return _stores[prefs] ??= MeetingsStore(prefs);
  }

  /// Called after each change of the user's own, to sync it.
  static VoidCallback? onEdited;

  final SharedPreferences prefs;
  late final RecordBook diary;
  final _programmes = <String, Programme>{};

  List<Programme> get programmes =>
      _programmes.values.toList()..sort((a, b) => a.name.compareTo(b.name));

  Programme? programme(String slug) => _programmes[slug];

  // --- the user ---------------------------------------------------------------

  static const _meId = 'me';

  /// The record of [who] is meant: a [Companion.id], or empty for the user.
  Map<String, dynamic>? _person(String who) => diary[who.isEmpty ? _meId : who];

  /// The names every programme may know the user by: their full name.
  List<String> get myNames => namesOf('');

  List<String> namesOf(String who) => [
    for (final name in (_person(who)?['names'] as List?) ?? const [])
      if (name is String) ...namesFrom(name),
  ];

  static String _rotaKey(String slug, Rota rota) => '$slug/${rota.name}';

  /// The short names the user, or [who], goes by in one rota of the programme
  /// [slug], as whoever draws it up writes them. The user's own, so not in the
  /// programme.
  List<String> listedAs(String slug, Rota rota, {String who = ''}) =>
      switch (_person(who)?['listed']) {
        final Map listed => [
          for (final name
              in (listed[_rotaKey(slug, rota)] as List?) ?? const [])
            if (name is String) name,
        ],
        _ => const [],
      };

  List<String> namesFor(String slug, Rota rota, {String who = ''}) =>
      {...namesOf(who), ...listedAs(slug, rota, who: who)}.toList();

  /// Whether [role] at [meeting] is the user's, or [who]'s.
  bool isMine(
    Programme programme,
    Meeting meeting,
    String role, {
    String who = '',
  }) => namesFor(
    programme.slug,
    programme.rotaOf(meeting, role),
    who: who,
  ).any((name) => namesPerson(meeting.people[role] ?? '', name));

  /// Whether there is any name to find the user by.
  bool get knowsMe =>
      myNames.isNotEmpty ||
      ((diary[_meId]?['listed'] as Map?)?.values ?? const []).any(
        (names) => names is List && names.isNotEmpty,
      );

  /// How many days the user likes to have for a new talk.
  int get preparationDays => switch (diary[_meId]?['preparationDays']) {
    final int days when days >= 0 => days,
    _ => 14,
  };

  /// Which of the colours to choose from the user's duties are in; null for
  /// the page's own.
  int? get myColour => switch (diary[_meId]?['colour']) {
    final int colour when colour >= 0 => colour,
    _ => null,
  };

  /// [listed] has the short names for each rota it changes. A [colour] below
  /// nothing is the page's own.
  Future<void> saveMe({
    List<String>? names,
    int? preparationDays,
    int? colour,
    Map<(String, Rota), List<String>> listed = const {},
  }) => _edit(
    () => diary.put(_meId, {
      'type': 'me',
      'names': names ?? myNames,
      'listed': _listedWith('', listed),
      'preparationDays': preparationDays ?? this.preparationDays,
      if (colour ?? myColour case final colour? when colour >= 0)
        'colour': colour,
    }),
  );

  Map<String, dynamic> _listedWith(
    String who,
    Map<(String, Rota), List<String>> changed,
  ) => {
    ...?(_person(who)?['listed'] as Map?)?.cast<String, dynamic>(),
    for (final MapEntry(key: (slug, rota), value: names) in changed.entries)
      _rotaKey(slug, rota): names,
  };

  // --- companions -------------------------------------------------------------

  /// Those whose duties are shown beside the user's.
  List<Companion> get companions => [
    for (final (id, data) in _typed('companion')) Companion.fromJson(id, data),
  ]..sort((a, b) => a.name.compareTo(b.name));

  Companion? companion(String id) {
    final data = diary[id];
    return data?['type'] == 'companion' ? Companion.fromJson(id, data!) : null;
  }

  /// [listed] has the short names for each rota it changes.
  Future<void> saveCompanion(
    Companion companion, {
    Map<(String, Rota), List<String>> listed = const {},
  }) => _edit(
    () => diary.put(companion.id, {
      ...companion.toJson(),
      'listed': _listedWith(companion.id, listed),
    }),
  );

  /// Forget a companion, and the appointments entered for them.
  Future<void> removeCompanion(String id) => _edit(() {
    for (final a in appointmentsOf(id)) {
      diary.remove(a.id);
    }
    return diary.remove(id);
  });

  // --- the user's own records -------------------------------------------------

  static String _linkId(String key) => 'link/$key';

  Iterable<(String, Map<String, dynamic>)> _typed(String type) =>
      diary.live.where((record) => record.$2['type'] == type);

  List<Appointment> get appointments => appointmentsOf('');

  /// The appointments entered by hand for [who], or empty for the user's own.
  List<Appointment> appointmentsOf(String who) => [
    for (final (id, data) in _typed(
      who.isEmpty ? 'appointment' : Appointment.theirsType,
    ))
      if (Appointment.fromJson(id, data) case final a? when a.who == who) a,
  ];

  List<Talk> get talks =>
      [for (final (id, data) in _typed('talk')) Talk.fromJson(id, data)]
        ..sort((a, b) => a.title.compareTo(b.title));

  Talk? talk(String id) {
    final data = diary[id];
    return data?['type'] == 'talk' ? Talk.fromJson(id, data!) : null;
  }

  /// The notes on talks, the latest first.
  List<TalkNote> get notes =>
      [for (final (id, data) in _typed('note')) ?TalkNote.fromJson(id, data)]
        ..sort((a, b) => b.date.compareTo(a.date));

  TalkNote? note(String id) {
    final data = diary[id];
    return data == null ? null : TalkNote.fromJson(id, data);
  }

  DutyLink _link(String key) {
    final data = diary[_linkId(key)];
    return data == null ? const DutyLink() : DutyLink.fromJson(data);
  }

  Future<void> saveAppointment(Appointment appointment, {DutyLink? link}) =>
      saveAppointments([(appointment, link)]);

  /// Keep each of [saved] with its link, where one is given, and forget the
  /// appointment [without].
  Future<void> saveAppointments(
    List<(Appointment, DutyLink?)> saved, {
    String? without,
  }) => _edit(() {
    var changed = false;
    for (final (appointment, link) in saved) {
      if (diary.put(appointment.id, appointment.toJson())) changed = true;
      if (link != null && _putLink(appointment.id, link)) changed = true;
    }
    if (without != null) {
      diary.remove(_linkId(without));
      if (diary.remove(without)) changed = true;
    }
    return changed;
  });

  /// The lecture arranged with the exhortation [appointment], or the
  /// exhortation with the lecture: the same visit, alike in all they share.
  Engagement? sameVisit(Appointment appointment) {
    final other = switch (appointment.kind) {
      MeetingKind.memorial => MeetingKind.lecture,
      MeetingKind.lecture => MeetingKind.memorial,
      _ => null,
    };
    if (other == null ||
        appointment.duty != Duty.speaker ||
        appointment.who.isNotEmpty) {
      return null;
    }
    return engagements.where((e) {
      final a = e.appointment;
      return a != null &&
          a.kind == other &&
          a.duty == Duty.speaker &&
          a.date == appointment.date &&
          (a.place == appointment.place ||
              samePlace(a.place, appointment.place)) &&
          a.note == appointment.note &&
          a.tentative == appointment.tentative;
    }).firstOrNull;
  }

  Future<void> removeAppointment(String id) => _edit(() {
    diary.remove(_linkId(id));
    return diary.remove(id);
  });

  bool _putLink(String key, DutyLink link) => link.isEmpty
      ? diary.remove(_linkId(key))
      : diary.put(_linkId(key), link.toJson());

  Future<void> saveLink(String key, DutyLink link) =>
      _edit(() => _putLink(key, link));

  Future<void> saveTalk(Talk talk) =>
      _edit(() => diary.put(talk.id, talk.toJson()));

  /// With [sync] false, kept on this device alone until the next change.
  Future<void> saveNote(TalkNote note, {bool sync = true}) async {
    final changed = diary.put(note.id, note.toJson());
    if (changed) {
      notifyListeners();
      await _save();
    }
    if (sync) onEdited?.call();
  }

  Future<void> removeNote(String id) => _edit(() => diary.remove(id));

  // --- programmes -------------------------------------------------------------

  /// The programme called [name], made on this device if there is none.
  Future<Programme> addProgramme(String name) async {
    final slug = Programme.slugOf(name);
    final existing = _programmes[slug];
    if (existing != null) return existing;
    final made = _programmes[slug] = Programme(slug, name.trim());
    await _edit(() => true);
    return made;
  }

  /// Forget a programme held only on this device.
  Future<void> removeProgramme(String slug) =>
      _edit(() => _programmes.remove(slug) != null);

  Future<void> saveTimes(
    Programme programme,
    Map<String, String> times, {
    bool? weekDuties,
  }) => _edit(() {
    programme.times = times;
    if (weekDuties != null && weekDuties != programme.weekDuties) {
      programme.weekDuties = weekDuties;
    }
    return true;
  });

  /// Keep [meetings] in [programme]; [replacing] is the meeting one was before
  /// it was edited, which may have been on another day.
  Future<void> saveMeetings(
    Programme programme,
    Iterable<Meeting> meetings, {
    Meeting? replacing,
  }) => _edit(() {
    var changed = false;
    if (replacing != null && meetings.every((m) => m.id != replacing.id)) {
      changed = programme.book.remove(replacing.id);
    }
    for (final meeting in meetings) {
      if (programme.book.put(meeting.id, meeting.toJson())) changed = true;
    }
    return changed;
  });

  Future<void> removeMeeting(Programme programme, Meeting meeting) =>
      _edit(() => programme.book.remove(meeting.id));

  // --- duties -----------------------------------------------------------------

  /// All the user's duties, past and to come, in order of time.
  List<Engagement> get engagements => engagementsOf('');

  /// The user's duties and their companions' together, in order of time.
  List<Engagement> get household =>
      [...engagements, for (final c in companions) ...engagementsOf(c.id)]
        ..sort(_inOrder);

  /// All the duties of [who], a [Companion.id], or empty for the user.
  List<Engagement> engagementsOf(String who) {
    final found = <Engagement>[];
    for (final programme in programmes) {
      final known = {
        for (final rota in Rota.values)
          rota: namesFor(programme.slug, rota, who: who),
      };
      if (known.values.every((names) => names.isEmpty)) continue;
      final meetings = programme.staffed;
      for (final meeting in meetings) {
        for (final MapEntry(key: role, value: cell) in meeting.people.entries) {
          final names = known[programme.rotaOf(meeting, role)]!;
          if (!names.any((name) => namesPerson(cell, name))) continue;
          final duty = Duty.of(role);
          final key = [
            if (who.isNotEmpty) who,
            programme.slug,
            meeting.id,
            role,
          ].join('/');
          found.add(
            Engagement(
              key: key,
              who: who,
              date: meeting.date,
              kind: meeting.kind,
              duty: duty,
              dutyLabel: duty.name == role ? '' : Duty.labelOf(role),
              others: othersNamed(cell, names),
              classToo: programme._coversClass(duty, meeting, meetings),
              title: meeting.title,
              time: programme.timeOf(meeting),
              place: programme.name,
              subject: switch (duty) {
                Duty.teacher =>
                  meeting.lessons[role.split('/').skip(1).join('/')] ?? '',
                Duty.host => meeting.person(Duty.speaker),
                _ => meeting.subject,
              },
              note: meeting.note,
              programme: programme.slug,
              meeting: meeting,
              link: _link(key),
            ),
          );
        }
      }
    }
    return _withAppointments(found, who);
  }

  /// The duties of [who] [found] in programmes and those entered by hand, in
  /// order.
  List<Engagement> _withAppointments(List<Engagement> found, String who) {
    for (final a in appointmentsOf(who)) {
      // Entered by hand before the programme came: the same duty once, with
      // what was tied to it.
      final listed = found.indexWhere(
        (e) =>
            e.programme.isNotEmpty &&
            e.date == a.date &&
            e.kind == a.kind &&
            e.duty == a.duty &&
            (a.place.isEmpty || samePlace(a.place, e.place)),
      );
      final link = _link(a.id);
      if (listed >= 0) {
        final e = found[listed];
        found[listed] = Engagement(
          key: e.key,
          who: who,
          date: e.date,
          kind: e.kind,
          duty: e.duty,
          dutyLabel: e.dutyLabel,
          others: e.others,
          classToo: e.classToo,
          title: e.title,
          time: e.time.isEmpty ? a.time : e.time,
          place: e.place,
          subject: e.subject.isEmpty ? a.subject : e.subject,
          note: [e.note, a.note].where((n) => n.isNotEmpty).join('\n'),
          programme: e.programme,
          meeting: e.meeting,
          link: e.link.isEmpty ? link : e.link,
        );
        continue;
      }
      found.add(
        Engagement(
          key: a.id,
          who: who,
          date: a.date,
          kind: a.kind,
          duty: a.duty,
          title: a.title,
          time: a.time,
          place: a.place,
          subject: a.subject.isEmpty
              ? talk(link.talkId)?.title ?? ''
              : a.subject,
          note: a.note,
          tentative: a.tentative,
          appointment: a,
          link: link,
        ),
      );
    }
    return found..sort(_inOrder);
  }

  /// In order of time, the user's own before a companion's.
  static int _inOrder(Engagement a, Engagement b) {
    final day = a.date.compareTo(b.date);
    if (day != 0) return day;
    final time = clockOf(a.time).compareTo(clockOf(b.time));
    if (time != 0) return time;
    final kind = a.kind.index.compareTo(b.kind.index);
    if (kind != 0) return kind;
    final who = a.who.compareTo(b.who);
    return who != 0 ? who : a.duty.index.compareTo(b.duty.index);
  }

  static bool samePlace(String a, String b) {
    String plain(String s) => Programme.slugOf(
      s.replaceAll(
        RegExp(r'\b(ecclesia|christadelphians?)\b', caseSensitive: false),
        '',
      ),
    );
    return a.trim().isNotEmpty && plain(a) == plain(b);
  }

  List<Engagement> upcoming(DateTime now) => [
    for (final e in engagements)
      if (!e.date.isBefore(dayOf(now))) e,
  ];

  /// Where [talkId] has been or is to be given.
  List<Engagement> given(String talkId) => [
    if (talkId.isNotEmpty)
      for (final e in engagements)
        if (e.link.talkId == talkId) e,
  ];

  /// How [date] stands for a duty: what else is on, and whether a talk
  /// would leave time to prepare it and those around it. [except] has the
  /// keys of the appointments being changed.
  Availability availability(
    DateTime date, {
    required DateTime now,
    Duty duty = Duty.speaker,
    Reuse reuse = Reuse.fresh,
    Set<String> except = const {},
    List<Engagement>? among,
  }) {
    final day = dayOf(date);
    final others = [
      for (final e in among ?? engagements)
        if (!except.contains(e.key)) e,
    ];
    final monday = addDays(day, 1 - day.weekday);
    final sunday = addDays(monday, 6);
    final sameDay = [
      for (final e in others)
        if (e.date == day) e,
    ];
    final talks = others.where((e) => e.speaking);
    final before = talks.where((e) => e.date.isBefore(day)).lastOrNull;
    final after = talks.where((e) => e.date.isAfter(day)).firstOrNull;
    final problems = <String>[];
    if (duty == Duty.speaker) {
      int needed(Reuse r) => (preparationDays * r.preparation).ceil();
      String days(int n) => n == 1 ? '1 day' : '$n days';
      final need = needed(reuse);
      // A talk needing no work leaves the days before it for this one.
      final worked = talks
          .where((e) => e.date.isBefore(day) && needed(e.link.reuse) > 0)
          .lastOrNull;
      final since = worked == null ? null : daysBetween(worked.date, day);
      final ahead = daysBetween(dayOf(now), day);
      if (ahead >= 0 && ahead < need) {
        problems.add('Only ${days(ahead)} from now to prepare');
      } else if (since != null && since < need) {
        problems.add('Only ${days(since)} after ${_named(worked!)}');
      }
      final next = talks
          .where((e) => e.date.isAfter(day) && needed(e.link.reuse) > 0)
          .firstOrNull;
      if (next != null && need > 0) {
        final until = daysBetween(day, next.date);
        if (until < needed(next.link.reuse)) {
          problems.add('Leaves ${days(until)} to prepare ${_named(next)}');
        }
      }
    }
    return Availability(
      date: day,
      sameDay: sameDay,
      sameWeek: [
        for (final e in others)
          if (e.date != day &&
              !e.date.isBefore(monday) &&
              !e.date.isAfter(sunday))
            e,
      ],
      before: before,
      after: after,
      problems: problems,
    );
  }

  static String _named(Engagement e) =>
      e.place.isEmpty ? e.label : '${e.label} at ${e.place}';

  /// The next days of the week [weekday] that are clear for a duty.
  List<DateTime> clearDates(
    DateTime from,
    int weekday, {
    required DateTime now,
    Duty duty = Duty.speaker,
    Reuse reuse = Reuse.fresh,
    Set<String> except = const {},
    int count = 5,
    int weeks = 52,
  }) {
    final among = engagements;
    final first = addDays(from, (weekday - from.weekday) % 7);
    return [for (var i = 0; i < weeks; i++) addDays(first, 7 * i)]
        .where((date) {
          final a = availability(
            date,
            now: now,
            duty: duty,
            reuse: reuse,
            except: except,
            among: among,
          );
          return a.clear && a.weekFree;
        })
        .take(count)
        .toList();
  }

  /// The next talk of [kind] in the programme [slug] after [date], for the
  /// announcements.
  Meeting? following(String slug, MeetingKind kind, DateTime date) => programme(
    slug,
  )?.meetings.where((m) => m.kind == kind && m.date.isAfter(date)).firstOrNull;

  // --- saving and sync --------------------------------------------------------

  Future<void> _edit(bool Function() change) async {
    if (!change()) return;
    notifyListeners();
    await _save();
    onEdited?.call();
  }

  Future<void> _save() async {
    final saved = await prefs.setString(
      key,
      jsonEncode({
        'diary': diary,
        'programmes': {
          for (final p in _programmes.values)
            p.slug: {
              'name': p.name,
              'shared': p.shared,
              'editor': p.editor,
              'records': p.book,
            },
        },
      }),
    );
    if (!saved) throw StateError('Could not save meetings');
  }

  String get diaryUpload => jsonEncode(diary);

  /// The programmes the user may change. The server keeps only those of
  /// ecclesias it knows them to edit.
  String get programmesUpload => jsonEncode({
    for (final p in _programmes.values)
      if (p.editor) p.slug: p.book,
  });

  /// Take what a sync brought back. Either is empty when the server does not
  /// keep it.
  Future<void> receive({
    required String diaryJson,
    required String programmesJson,
  }) async {
    var changed = false;
    if (diaryJson.isNotEmpty) {
      changed = diary.merge(jsonDecode(diaryJson));
    }
    if (programmesJson.isNotEmpty) {
      final incoming = jsonDecode(programmesJson) as Map<String, dynamic>;
      for (final MapEntry(key: slug, value: row) in incoming.entries) {
        final name = row['name'] as String;
        final editor = row['editor'] == true;
        final records = row['records'] as Map<String, dynamic>;
        var held = _programmes[slug];
        if (held != null &&
            !held.shared &&
            !editor &&
            held.meetings.isNotEmpty) {
          // Theirs is the ecclesia's; the user's own copy is set beside it.
          final own = '${slug.length > 27 ? slug.substring(0, 27) : slug}-mine';
          _programmes.putIfAbsent(
            own,
            () => Programme(own, '${held!.name} (mine)', book: held.book),
          );
          held = null;
        }
        if (held == null) {
          held = _programmes[slug] = Programme(slug, name);
          changed = true;
        }
        if (held.name != name || !held.shared || held.editor != editor) {
          changed = true;
        }
        held
          ..name = name
          ..shared = true
          ..editor = editor;
        if (editor) {
          if (held.book.merge(records)) changed = true;
        } else {
          final book = RecordBook(records);
          if (jsonEncode(book) != jsonEncode(held.book)) {
            held.book = book;
            changed = true;
          }
        }
      }
      for (final p in _programmes.values) {
        // No longer a member: what is here stays, as this device's own.
        if (p.shared && !incoming.containsKey(p.slug)) {
          p
            ..shared = false
            ..editor = true;
          changed = true;
        }
      }
    }
    if (!changed) return;
    notifyListeners();
    await _save();
  }
}
