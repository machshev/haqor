/// The kinds of meeting a programme lists.
enum MeetingKind {
  memorial('Memorial meeting', 'Exhortation'),
  lecture('Lecture', 'Lecture'),
  bibleClass('Bible class', 'Bible class'),
  sundaySchool('Sunday school', 'Sunday school'),
  other('Other meeting', 'Talk');

  const MeetingKind(this.label, this.talk);
  final String label;

  /// What is given at it.
  final String talk;

  static MeetingKind of(Object? name) => values.asNameMap()[name] ?? other;

  /// The rota it is listed in: each is drawn up by someone of its own, who has
  /// their own way of writing names.
  Rota get rota => switch (this) {
    memorial || lecture => Rota.sunday,
    bibleClass => Rota.bibleClass,
    sundaySchool => Rota.sundaySchool,
    other => Rota.other,
  };
}

enum Rota {
  sunday('Sunday meetings'),
  bibleClass('Bible class'),
  sundaySchool('Sunday school'),
  other('Other meetings');

  const Rota(this.label);
  final String label;
}

/// What a brother or sister may be asked to do at a meeting.
enum Duty {
  speaker('Speaking'),
  teacher('Teaching'),
  opening('Opening'),
  presiding('Presiding'),
  reading('Reading'),
  prayer('Prayer'),
  door('On the door'),
  tech('Tech'),
  music('Music'),

  /// Having the speaker to lunch between the meetings, or bringing enough for
  /// them and their family where lunch is at the hall.
  host('Hosting the speaker'),
  table('Table'),
  cleaning('Cleaning'),
  other('Other duty');

  const Duty(this.label);
  final String label;

  /// The duty of a [Meeting.people] key.
  static Duty of(Object? role) =>
      values.asNameMap()[role is String && role.startsWith('teacher/')
          ? 'teacher'
          : role] ??
      other;

  /// What a [Meeting.people] key is called: "On the door", "Teaching Class 4".
  static String labelOf(String role) => role.startsWith('teacher/')
      ? '${teacher.label} ${role.substring(8)}'
      : values.asNameMap()[role]?.label ?? role;
}

/// How much of an earlier talk an appointment uses.
enum Reuse {
  fresh('New talk', 1),
  adapted('Partly reused', 0.5),
  same('Reused whole', 0);

  const Reuse(this.label, this.preparation);
  final String label;

  /// The share of a new talk's preparation it needs.
  final double preparation;

  static Reuse of(Object? name) => values.asNameMap()[name] ?? fresh;
}

/// The calendar day of [date], without a time.
DateTime dayOf(DateTime date) => DateTime(date.year, date.month, date.day);

/// [date] as `2027-01-03`.
String dayKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// The day written by [dayKey], or null.
DateTime? parseDay(Object? key) {
  final m = key is String
      ? RegExp(r'^(\d{4})-(\d\d)-(\d\d)$').firstMatch(key)
      : null;
  if (m == null) return null;
  final parts = [for (var i = 1; i < 4; i++) int.parse(m.group(i)!)];
  final date = DateTime(parts[0], parts[1], parts[2]);
  return date.month == parts[1] && date.day == parts[2] ? date : null;
}

/// Whole days from [from] to [to], whatever the clocks do between them.
int daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

DateTime addDays(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

/// A time as typed ("7.30pm", "10:30", "6 pm") as `19:30`; empty where it is
/// none.
String normaliseTime(String text) {
  final m = RegExp(
    r'^(\d{1,2})(?:[:.](\d\d))?\s*(am|pm|a\.m\.?|p\.m\.?)?$',
    caseSensitive: false,
  ).firstMatch(text.trim());
  if (m == null || (m.group(2) == null && m.group(3) == null)) return '';
  var hour = int.parse(m.group(1)!);
  final minute = int.parse(m.group(2) ?? '0');
  final half = m.group(3)?.toLowerCase();
  if (half != null) {
    if (hour < 1 || hour > 12) return '';
    hour = hour % 12 + (half.startsWith('p') ? 12 : 0);
  }
  if (hour > 23 || minute > 59) return '';
  return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

/// The [clock] a time sorts by: "am" and "pm" may stand for one not known.
String clockOf(String time) =>
    const {'am': '09:00', 'pm': '14:00'}[time] ?? time;

String _text(Object? value) => value is String ? value : '';

/// One meeting of an ecclesia's programme.
class Meeting {
  const Meeting({
    required this.date,
    required this.kind,
    this.title = '',
    this.time = '',
    this.subject = '',
    this.note = '',
    this.people = const {},
    this.lessons = const {},
    this.collections = const [],
  });

  final DateTime date;
  final MeetingKind kind;

  /// The name of a meeting of [MeetingKind.other].
  final String title;

  /// `19:30`, `am` or `pm`, or empty for the ecclesia's usual time.
  final String time;
  final String subject;
  final String note;

  /// Who does each duty, by [Duty.name], and who teaches each class of a
  /// Sunday school, by `teacher/Class 4`. A duty a newer version adds is kept.
  final Map<String, String> people;

  /// What each class is taught, by `Class 4`.
  final Map<String, String> lessons;

  /// What each collection is for, the first of them first.
  final List<String> collections;

  /// The causes written in [text], with the initials ecclesias commonly use
  /// spelt out: "G", "G/B", "General, Building".
  static List<String> collectionsIn(String text) => [
    for (final part in text.split(RegExp(r'[,/&+\n]')))
      if (part.trim() case final cause when cause.isNotEmpty)
        const {'g': 'General', 'b': 'Building', 'p': 'Preaching'}[cause
                .toLowerCase()] ??
            cause,
  ];

  /// The same meeting has the same id on every device, so that two people
  /// importing one programme do not make two of it.
  String get id {
    final base = '${dayKey(date)}/${kind.name}';
    if (kind != MeetingKind.other) return base;
    final slug = title
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return '$base/${slug.length > 60 ? slug.substring(0, 60) : slug}';
  }

  String get label =>
      kind == MeetingKind.other && title.isNotEmpty ? title : kind.label;

  String person(Duty duty) => people[duty.name] ?? '';

  /// The classes with a teacher or a lesson, in order.
  List<String> get classes => {
    for (final role in people.keys)
      if (role.startsWith('teacher/')) role.substring(8),
    ...lessons.keys,
  }.toList()..sort();

  /// Who does what, a line each, with what the classes are taught and what
  /// the collections are for.
  List<String> get duties => [
    for (final e in people.entries)
      if (e.key != Duty.speaker.name &&
          e.value.isNotEmpty &&
          !e.key.startsWith('teacher/'))
        '${Duty.labelOf(e.key)}: ${e.value}',
    for (final c in classes)
      '$c: ${[people['teacher/$c'], lessons[c]].where((s) => s != null && s.isNotEmpty).join(', ')}',
    if (collections.isNotEmpty) 'Collections: ${collections.join(', ')}',
  ];

  Meeting copyWith({
    DateTime? date,
    MeetingKind? kind,
    String? title,
    String? time,
    String? subject,
    String? note,
    Map<String, String>? people,
    Map<String, String>? lessons,
    List<String>? collections,
  }) => Meeting(
    date: date ?? this.date,
    kind: kind ?? this.kind,
    title: title ?? this.title,
    time: time ?? this.time,
    subject: subject ?? this.subject,
    note: note ?? this.note,
    people: people ?? this.people,
    lessons: lessons ?? this.lessons,
    collections: collections ?? this.collections,
  );

  /// This meeting with what [newer] says written over it, and what it leaves
  /// blank kept: a revised programme need not repeat who is on the door.
  Meeting updatedBy(Meeting newer) => copyWith(
    time: newer.time.isEmpty ? null : newer.time,
    subject: newer.subject.isEmpty ? null : newer.subject,
    note: newer.note.isEmpty ? null : newer.note,
    people: {
      ...people,
      for (final e in newer.people.entries)
        if (e.value.isNotEmpty) e.key: e.value,
    },
    collections: newer.collections.isEmpty ? null : newer.collections,
    lessons: {
      ...lessons,
      for (final e in newer.lessons.entries)
        if (e.value.isNotEmpty) e.key: e.value,
    },
  );

  static Meeting? fromJson(Map<String, dynamic> data) {
    final date = parseDay(data['date']);
    if (date == null) return null;
    Map<String, String> texts(Object? map) => {
      if (map is Map)
        for (final e in map.entries)
          if (e.value is String && e.value != '') '${e.key}': e.value as String,
    };
    return Meeting(
      date: date,
      kind: MeetingKind.of(data['kind']),
      title: _text(data['title']),
      time: _text(data['time']),
      subject: _text(data['subject']),
      note: _text(data['note']),
      people: texts(data['people']),
      lessons: texts(data['lessons']),
      collections: [
        for (final cause
            in data['collections'] is List
                ? data['collections'] as List
                : const [])
          if (cause is String && cause.isNotEmpty) cause,
      ],
    );
  }

  Map<String, dynamic> toJson() {
    // In one order, so that the same meeting is always the same text.
    Map<String, String> ordered(Map<String, String> map) => {
      for (final key in map.keys.toList()..sort())
        if (map[key]!.isNotEmpty) key: map[key]!,
    };
    final taught = ordered(lessons);
    return {
      'date': dayKey(date),
      'kind': kind.name,
      if (title.isNotEmpty) 'title': title,
      if (time.isNotEmpty) 'time': time,
      if (subject.isNotEmpty) 'subject': subject,
      if (note.isNotEmpty) 'note': note,
      'people': ordered(people),
      if (taught.isNotEmpty) 'lessons': taught,
      if (collections.isNotEmpty) 'collections': collections,
    };
  }
}

/// Someone whose duties are shown beside the user's, as a wife's or
/// husband's: the user's own record, so on no one else's devices.
class Companion {
  const Companion({
    required this.id,
    required this.name,
    this.names = const [],
    this.colour = 0,
  });

  final String id;

  /// What the user calls them.
  final String name;

  /// The full names a programme may know them by.
  final List<String> names;

  /// Which of the colours to choose from is theirs.
  final int colour;

  factory Companion.fromJson(String id, Map<String, dynamic> data) => Companion(
    id: id,
    name: _text(data['name']),
    names: [
      for (final name in data['names'] is List ? data['names'] : const [])
        if (name is String) name,
    ],
    colour: data['colour'] is int ? data['colour'] : 0,
  );

  Map<String, dynamic> toJson() => {
    'type': 'companion',
    'name': name,
    'names': names,
    'colour': colour,
  };
}

/// A duty of the user's own, or of a [Companion], that no programme here
/// lists: at an ecclesia whose programme they do not have, or one only being
/// asked about.
class Appointment {
  const Appointment({
    required this.id,
    this.who = '',
    required this.date,
    required this.kind,
    required this.duty,
    this.title = '',
    this.time = '',
    this.place = '',
    this.subject = '',
    this.note = '',
    this.tentative = false,
  });

  final String id;

  /// The [Companion.id] of whose it is; empty for the user's own.
  final String who;
  final DateTime date;
  final MeetingKind kind;
  final Duty duty;
  final String title;
  final String time;
  final String place;
  final String subject;
  final String note;

  /// Asked about, and not yet agreed to.
  final bool tentative;

  static Appointment? fromJson(String id, Map<String, dynamic> data) {
    final date = parseDay(data['date']);
    if (date == null) return null;
    return Appointment(
      id: id,
      who: _text(data['who']),
      date: date,
      kind: MeetingKind.of(data['kind']),
      duty: Duty.of(data['duty']),
      title: _text(data['title']),
      time: _text(data['time']),
      place: _text(data['place']),
      subject: _text(data['subject']),
      note: _text(data['note']),
      tentative: data['tentative'] == true,
    );
  }

  /// The type a [Companion]'s has. A version that knows of none leaves it
  /// alone, rather than showing it as the user's own.
  static const theirsType = 'companion-appointment';

  Map<String, dynamic> toJson() => {
    'type': who.isEmpty ? 'appointment' : theirsType,
    if (who.isNotEmpty) 'who': who,
    'date': dayKey(date),
    'kind': kind.name,
    'duty': duty.name,
    if (title.isNotEmpty) 'title': title,
    if (time.isNotEmpty) 'time': time,
    if (place.isNotEmpty) 'place': place,
    if (subject.isNotEmpty) 'subject': subject,
    if (note.isNotEmpty) 'note': note,
    if (tentative) 'tentative': true,
  };
}

/// A talk of the user's own, which several appointments may give.
class Talk {
  const Talk({required this.id, required this.title, this.studyId = ''});

  final String id;
  final String title;

  /// The study workspace it is prepared in; empty until there is one.
  final String studyId;

  Talk copyWith({String? title, String? studyId}) => Talk(
    id: id,
    title: title ?? this.title,
    studyId: studyId ?? this.studyId,
  );

  factory Talk.fromJson(String id, Map<String, dynamic> data) =>
      Talk(id: id, title: _text(data['title']), studyId: _text(data['study']));

  Map<String, dynamic> toJson() => {
    'type': 'talk',
    'title': title,
    if (studyId.isNotEmpty) 'study': studyId,
  };
}

/// What the user has tied to one of their duties, whether the duty came from
/// a programme or was entered by hand.
class DutyLink {
  const DutyLink({
    this.talkId = '',
    this.reuse = Reuse.fresh,
    this.serviceId = '',
  });

  final String talkId;
  final Reuse reuse;

  /// The order of service in Presiding.
  final String serviceId;

  bool get isEmpty =>
      talkId.isEmpty && serviceId.isEmpty && reuse == Reuse.fresh;

  DutyLink copyWith({String? talkId, Reuse? reuse, String? serviceId}) =>
      DutyLink(
        talkId: talkId ?? this.talkId,
        reuse: reuse ?? this.reuse,
        serviceId: serviceId ?? this.serviceId,
      );

  factory DutyLink.fromJson(Map<String, dynamic> data) => DutyLink(
    talkId: _text(data['talk']),
    reuse: Reuse.of(data['reuse']),
    serviceId: _text(data['service']),
  );

  Map<String, dynamic> toJson() => {
    'type': 'link',
    if (talkId.isNotEmpty) 'talk': talkId,
    'reuse': reuse.name,
    if (serviceId.isNotEmpty) 'service': serviceId,
  };
}

/// The user's private notes on a talk someone else gave. It holds the talk's
/// details itself, so it outlives the programme it was opened from.
class TalkNote {
  const TalkNote({
    required this.id,
    required this.date,
    required this.kind,
    this.title = '',
    this.speaker = '',
    this.subject = '',
    this.place = '',
    this.text = '',
  });

  final String id;
  final DateTime date;
  final MeetingKind kind;
  final String title;
  final String speaker;
  final String subject;
  final String place;

  /// Markdown.
  final String text;

  /// The id of the notes on [meeting] of the programme [slug]: the same on
  /// each of the user's devices.
  static String idFor(String slug, Meeting meeting) =>
      'note/$slug/${meeting.id}';

  TalkNote copyWith({
    DateTime? date,
    MeetingKind? kind,
    String? speaker,
    String? subject,
    String? place,
    String? text,
  }) => TalkNote(
    id: id,
    date: date ?? this.date,
    kind: kind ?? this.kind,
    title: title,
    speaker: speaker ?? this.speaker,
    subject: subject ?? this.subject,
    place: place ?? this.place,
    text: text ?? this.text,
  );

  static TalkNote? fromJson(String id, Map<String, dynamic> data) {
    final date = parseDay(data['date']);
    if (date == null) return null;
    return TalkNote(
      id: id,
      date: date,
      kind: MeetingKind.of(data['kind']),
      title: _text(data['title']),
      speaker: _text(data['speaker']),
      subject: _text(data['subject']),
      place: _text(data['place']),
      text: _text(data['text']),
    );
  }

  Map<String, dynamic> toJson() => {
    'type': 'note',
    'date': dayKey(date),
    'kind': kind.name,
    if (title.isNotEmpty) 'title': title,
    if (speaker.isNotEmpty) 'speaker': speaker,
    if (subject.isNotEmpty) 'subject': subject,
    if (place.isNotEmpty) 'place': place,
    'text': text,
  };
}

/// One of the user's duties, or a [Companion]'s, from a programme or entered
/// by hand.
class Engagement {
  const Engagement({
    required this.key,
    this.who = '',
    required this.date,
    required this.kind,
    required this.duty,
    this.dutyLabel = '',
    this.others = '',
    this.classToo = false,
    this.title = '',
    this.time = '',
    this.place = '',
    this.subject = '',
    this.note = '',
    this.tentative = false,
    this.programme = '',
    this.meeting,
    this.appointment,
    this.link = const DutyLink(),
  });

  /// What its [DutyLink] is kept under.
  final String key;

  /// The [Companion.id] of whose it is; empty for the user's own.
  final String who;
  final DateTime date;
  final MeetingKind kind;
  final Duty duty;

  /// The duty's own name where [duty] does not say it all.
  final String dutyLabel;

  /// Who else the programme lists for it, to do it with or instead.
  final String others;

  /// Whether it is also for that week's Bible class, whose night the
  /// programme does not give.
  final bool classToo;
  static const classTooLabel = 'and the Bible class that week';
  final String title;
  final String time;
  final String place;
  final String subject;
  final String note;
  final bool tentative;

  /// The programme it is in, with its [meeting]; empty for one of the
  /// user's own entry, which is its [appointment].
  final String programme;
  final Meeting? meeting;
  final Appointment? appointment;
  final DutyLink link;

  bool get speaking => duty == Duty.speaker;

  /// Whether there is something to study for it.
  bool get studied => speaking || duty == Duty.teacher;

  String get meetingLabel =>
      kind == MeetingKind.other && title.isNotEmpty ? title : kind.label;

  /// "Exhortation", "Presiding · Lecture".
  String get label => speaking
      ? (kind == MeetingKind.other && title.isNotEmpty ? title : kind.talk)
      // Not done at the meeting it is listed with.
      : duty == Duty.cleaning || duty == Duty.host
      ? duty.label
      : '${dutyLabel.isEmpty ? duty.label : dutyLabel} · $meetingLabel';
}

// --- names -------------------------------------------------------------------

const _titles = {
  'bro',
  'bros',
  'brother',
  'sis',
  'sister',
  'mr',
  'mrs',
  'miss',
  'ms',
  'dr',
};

List<String> _nameWords(String name) => [
  for (final word
      in name
          .replaceAll(RegExp(r'\([^)]*\)'), ' ')
          .replaceAll(RegExp(r'[.\s]+'), ' ')
          .trim()
          .split(' '))
    // Initials run together ("DJ Smith") are read one by one.
    if (RegExp(r'^[A-Z]{2,3}$').hasMatch(word) &&
        !_titles.contains(word.toLowerCase()))
      ...word.toLowerCase().split('')
    else if (word.isNotEmpty && !_titles.contains(word.toLowerCase()))
      word.toLowerCase(),
];

/// Whether each of [a] stands for a name of [b], in order: "d" or "dav" for
/// "david".
bool _forenames(List<String> a, List<String> b) {
  var at = 0;
  for (final name in a) {
    while (at < b.length &&
        !b[at].startsWith(name) &&
        !name.startsWith(b[at])) {
      at++;
    }
    if (at++ >= b.length) return false;
  }
  return true;
}

/// [text] in lower case without its stops where it is initials alone ("XY",
/// "X.Mc"), and null for a name.
String? initialsOf(String text) {
  final plain = text
      .replaceAll(RegExp(r'\([^)]*\)'), ' ')
      .replaceAll(RegExp(r'[.\s]+'), ' ')
      .trim();
  return RegExp(
        r'^((?:[A-Z]c?){2,4}|(?:[A-Z]c? ){1,3}[A-Z]c?)$',
      ).hasMatch(plain)
      ? plain.replaceAll(' ', '').toLowerCase()
      : null;
}

final _between = RegExp(r'[/&;+\n]|\band\b', caseSensitive: false);

/// [text] in lower case where it is a short name, initials or a forename
/// alone, that stands only for itself; null for a fuller one.
String? shortNameOf(String text) {
  final words = _nameWords(text);
  return initialsOf(text) ?? (words.length == 1 ? words.single : null);
}

/// The names in [text], as someone writes their own: one a line, or with
/// commas or slashes between them. "Smith, David" is one name.
List<String> namesFrom(String text) => {
  for (final line in text.split(RegExp(r'[\n/;]')))
    if (line.split(',').map((p) => p.trim()).toList() case final parts)
      if (parts.length == 2 &&
          parts.every(
            (p) => _nameWords(p).length == 1 && initialsOf(p) == null,
          ))
        line.trim()
      else
        for (final part in parts)
          if (part.isNotEmpty) part,
}.toList();

/// The short names people are listed by in [meetings], each once.
List<String> shortNamesIn(Iterable<Meeting> meetings) {
  final found = <String, String>{};
  for (final meeting in meetings) {
    for (final cell in meeting.people.values) {
      for (final part in cell.split(_between).expand((p) => p.split(','))) {
        final name = shortNameOf(part);
        if (name != null) found[name] ??= part.trim();
      }
    }
  }
  return found.values.toList()..sort();
}

/// Which of [listed] are likely those of someone called one of [names]; empty
/// when none are.
String likelyShortName(List<String> names, List<String> listed) {
  final marksMc = listed.any((i) => i.contains('Mc'));
  for (final name in names) {
    final words = [
      for (final w in name.replaceAll('.', ' ').split(RegExp(r'\s+')))
        if (w.isNotEmpty && !_titles.contains(w.toLowerCase())) w,
    ];
    if (words.length < 2 || initialsOf(name) != null) continue;
    final found = <String>[];
    // Where some are written "XMc", "XM" is somebody else.
    final mc = marksMc && words.last.startsWith('Mc');
    final last = mc ? 'mc' : words.last[0].toLowerCase();
    String first(Iterable<String> of) =>
        of.map((w) => w[0].toLowerCase()).join();
    final forenames = words.take(words.length - 1);
    for (final wanted in {
      '${first(forenames)}$last',
      '${first(forenames.take(1))}$last',
    }) {
      for (final initials in listed) {
        if (initialsOf(initials) == wanted) found.add(initials);
      }
    }
    // Else by a forename alone, the first before a middle one.
    for (final forename in forenames) {
      for (final short in listed) {
        if (initialsOf(short) == null &&
            shortNameOf(short) == forename.toLowerCase()) {
          found.add(short);
        }
      }
    }
    if (found.isNotEmpty) return found.first;
  }
  return '';
}

/// Those a [cell] names beside the person called any of [names]: "A Brown" of
/// "D Smith / A Brown".
String othersNamed(String cell, List<String> names) => [
  for (final part in cell.split(_between))
    if (part.trim().isNotEmpty && !names.any((n) => namesPerson(part, n)))
      part.trim(),
].join(', ');

/// Whether a programme's [cell] names the person called [name], however it
/// shortens it: "Bro. D. Smith (Bedford)", "D J Smith / A Brown", "Smith".
/// Initials alone are only ever the same initials: "XZ" is not "XYZ"; and a
/// [name] of one word only that word, so that "Peter" is not "A Peter".
bool namesPerson(String cell, String name) {
  final me = _nameWords(name);
  if (me.isEmpty) return false;
  final parts = <String>[];
  for (final part in cell.split(_between)) {
    final listed = part.split(',').map((p) => p.trim()).toList();
    // "Smith, David" is one name and "D Smith, A Brown" two.
    if (listed.length == 2 && listed.every((p) => !p.contains(' '))) {
      parts.add('${listed[1]} ${listed[0]}');
    } else {
      parts.addAll(listed);
    }
  }
  final myInitials = initialsOf(name);
  return parts.any((part) {
    final initials = initialsOf(part);
    if (myInitials != null) return initials == myInitials;
    if (me.length == 1) return shortNameOf(part) == me.single;
    if (initials != null) return false;
    final words = _nameWords(part);
    if (words.isEmpty || words.last != me.last) return false;
    final theirs = words.sublist(0, words.length - 1);
    final mine = me.sublist(0, me.length - 1);
    return _forenames(theirs, mine) || _forenames(mine, theirs);
  });
}
