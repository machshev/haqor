/// The kinds of meeting a programme lists.
enum MeetingKind {
  memorial('Memorial meeting', 'Exhortation'),
  lecture('Lecture', 'Lecture'),
  bibleClass('Bible class', 'Bible class'),
  other('Other meeting', 'Talk');

  const MeetingKind(this.label, this.talk);
  final String label;

  /// What is given at it.
  final String talk;

  static MeetingKind of(Object? name) => values.asNameMap()[name] ?? other;
}

/// What a brother or sister may be asked to do at a meeting.
enum Duty {
  speaker('Speaking'),
  presiding('Presiding'),
  reading('Reading'),
  prayer('Prayer'),
  door('On the door'),
  tech('Tech'),
  music('Music'),
  host('Hosting'),
  table('Table'),
  cleaning('Cleaning'),
  other('Other duty');

  const Duty(this.label);
  final String label;

  static Duty of(Object? name) => values.asNameMap()[name] ?? other;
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
  });

  final DateTime date;
  final MeetingKind kind;

  /// The name of a meeting of [MeetingKind.other].
  final String title;

  /// `19:30`, or empty for the ecclesia's usual time.
  final String time;
  final String subject;
  final String note;

  /// Who does each duty, by [Duty.name]. A duty a newer version adds is kept.
  final Map<String, String> people;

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

  Meeting copyWith({
    DateTime? date,
    MeetingKind? kind,
    String? title,
    String? time,
    String? subject,
    String? note,
    Map<String, String>? people,
  }) => Meeting(
    date: date ?? this.date,
    kind: kind ?? this.kind,
    title: title ?? this.title,
    time: time ?? this.time,
    subject: subject ?? this.subject,
    note: note ?? this.note,
    people: people ?? this.people,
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
  );

  static Meeting? fromJson(Map<String, dynamic> data) {
    final date = parseDay(data['date']);
    if (date == null) return null;
    final people = data['people'];
    return Meeting(
      date: date,
      kind: MeetingKind.of(data['kind']),
      title: _text(data['title']),
      time: _text(data['time']),
      subject: _text(data['subject']),
      note: _text(data['note']),
      people: {
        if (people is Map)
          for (final e in people.entries)
            if (e.value is String && e.value != '')
              '${e.key}': e.value as String,
      },
    );
  }

  Map<String, dynamic> toJson() => {
    'date': dayKey(date),
    'kind': kind.name,
    if (title.isNotEmpty) 'title': title,
    if (time.isNotEmpty) 'time': time,
    if (subject.isNotEmpty) 'subject': subject,
    if (note.isNotEmpty) 'note': note,
    'people': {
      // In one order, so that the same meeting is always the same text.
      for (final key in people.keys.toList()..sort())
        if (people[key]!.isNotEmpty) key: people[key],
    },
  };
}

/// A duty of the user's own that no programme here lists: at an ecclesia
/// whose programme they do not have, or one only being asked about.
class Appointment {
  const Appointment({
    required this.id,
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

  Map<String, dynamic> toJson() => {
    'type': 'appointment',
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

/// One of the user's duties, from a programme or their own entry.
class Engagement {
  const Engagement({
    required this.key,
    required this.date,
    required this.kind,
    required this.duty,
    this.dutyLabel = '',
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
  final DateTime date;
  final MeetingKind kind;
  final Duty duty;

  /// The duty's own name where it is [Duty.other].
  final String dutyLabel;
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

  String get meetingLabel =>
      kind == MeetingKind.other && title.isNotEmpty ? title : kind.label;

  /// "Exhortation", "Presiding · Lecture".
  String get label => speaking
      ? (kind == MeetingKind.other && title.isNotEmpty ? title : kind.talk)
      // Done in the week, and not at the meeting it is listed with.
      : duty == Duty.cleaning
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

/// The initials people are listed by in [meetings], each once.
List<String> initialsIn(Iterable<Meeting> meetings) {
  final found = <String, String>{};
  for (final meeting in meetings) {
    for (final cell in meeting.people.values) {
      for (final part in cell.split(_between).expand((p) => p.split(','))) {
        final initials = initialsOf(part);
        if (initials != null) found[initials] ??= part.trim();
      }
    }
  }
  return found.values.toList()..sort();
}

/// Which of [listed] are likely those of someone called one of [names]; empty
/// when none are.
String likelyInitials(List<String> names, List<String> listed) {
  final marksMc = listed.any((i) => i.contains('Mc'));
  for (final name in names) {
    final words = [
      for (final w in name.replaceAll('.', ' ').split(RegExp(r'\s+')))
        if (w.isNotEmpty && !_titles.contains(w.toLowerCase())) w,
    ];
    if (words.length < 2 || initialsOf(name) != null) continue;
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
        if (initialsOf(initials) == wanted) return initials;
      }
    }
  }
  return '';
}

/// Whether a programme's [cell] names the person called [name], however it
/// shortens it: "Bro. D. Smith (Bedford)", "D J Smith / A Brown", "Smith".
/// Initials alone are only ever the same initials: "XZ" is not "XYZ".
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
    if (initials != null || myInitials != null) return initials == myInitials;
    final words = _nameWords(part);
    if (words.isEmpty || words.last != me.last) return false;
    final theirs = words.sublist(0, words.length - 1);
    final mine = me.sublist(0, me.length - 1);
    return _forenames(theirs, mine) || _forenames(mine, theirs);
  });
}
