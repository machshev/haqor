import 'meeting.dart';
import 'table_files.dart';

/// What a column of a programme's table holds.
enum ColumnField {
  ignore('Leave out'),
  date('Date'),
  time('Time'),
  meeting('Which meeting'),
  speaker('Speaker', Duty.speaker),
  from('Speaker’s ecclesia'),
  teacher('Class teacher', Duty.teacher),
  lesson('Class lesson'),
  opening('Opening', Duty.opening),
  subject('Subject'),
  presiding('Presiding', Duty.presiding),
  reading('Reading', Duty.reading),
  prayer('Prayer', Duty.prayer),
  door('Door', Duty.door),
  tech('Tech', Duty.tech),
  music('Music', Duty.music),
  host('Host', Duty.host),
  table('Table', Duty.table),
  cleaning('Cleaning', Duty.cleaning),
  collection('Collection'),
  note('Note');

  const ColumnField(this.label, [this.duty]);
  final String label;
  final Duty? duty;
}

/// A column's [field], and the [kind] of meeting it is about: null for
/// whichever meeting the row is.
class ColumnUse {
  const ColumnUse(this.field, [this.kind]);
  final ColumnField field;
  final MeetingKind? kind;

  @override
  bool operator ==(Object other) =>
      other is ColumnUse && other.field == field && other.kind == kind;
  @override
  int get hashCode => Object.hash(field, kind);
  @override
  String toString() => '${field.name}/${kind?.name}';
}

/// How a table is read as a programme: guessed by [guess], and put right by
/// the user where the guess is wrong.
class ImportPlan {
  const ImportPlan({
    required this.headerRows,
    required this.columns,
    required this.year,
    this.kind = MeetingKind.memorial,
    this.sunday = false,
    this.classWeekday,
  });

  /// Rows before the first meeting.
  final int headerRows;
  final List<ColumnUse> columns;

  /// The year of the first date, where the table does not say.
  final int year;

  /// The meeting of a column or row that does not say which it is for.
  final MeetingKind kind;

  /// Whether a row is instead a whole Sunday: one speaker gives both the
  /// exhortation and the lecture, and whoever presides, or is on the door,
  /// does so at both.
  final bool sunday;

  /// The weekday of the Bible class where its row gives only the week's
  /// Sunday; null for the row's own date.
  final int? classWeekday;

  ImportPlan copyWith({
    int? headerRows,
    List<ColumnUse>? columns,
    int? year,
    MeetingKind? kind,
    bool? sunday,
    int? Function()? classWeekday,
  }) => ImportPlan(
    headerRows: headerRows ?? this.headerRows,
    columns: columns ?? this.columns,
    year: year ?? this.year,
    kind: kind ?? this.kind,
    sunday: sunday ?? this.sunday,
    classWeekday: classWeekday == null ? this.classWeekday : classWeekday(),
  );

  /// Whether the Bible class is dated by its row's date alone.
  bool get classByWeek =>
      columns.any((c) => c.kind == MeetingKind.bibleClass) &&
      columns.any((c) => c.kind != MeetingKind.bibleClass && _content(c)) &&
      !columns.contains(
        const ColumnUse(ColumnField.date, MeetingKind.bibleClass),
      );

  /// Which of a Sunday's meetings a column that does not say is about; null
  /// for both. The title is the lecture's, for an exhortation has none, and
  /// what is done once in the day is listed with the memorial meeting.
  static MeetingKind? sundayMeeting(ColumnField field) => switch (field) {
    ColumnField.subject => MeetingKind.lecture,
    ColumnField.table ||
    ColumnField.host ||
    ColumnField.cleaning ||
    ColumnField.time ||
    ColumnField.collection ||
    ColumnField.note => MeetingKind.memorial,
    _ => null,
  };

  /// This plan for one meeting of its Sundays.
  ImportPlan _sundays(MeetingKind meeting) => copyWith(
    sunday: false,
    kind: meeting,
    columns: [
      for (final c in columns)
        if (c.field == ColumnField.ignore || c.field == ColumnField.date)
          c
        else if (c.kind == null)
          (sundayMeeting(c.field) ?? meeting) == meeting
              ? ColumnUse(c.field, meeting)
              : const ColumnUse(ColumnField.ignore)
        // Other meetings' columns are read once, with the memorial's.
        else if (c.kind == meeting ||
            (meeting == MeetingKind.memorial && c.kind != MeetingKind.lecture))
          c
        else
          const ColumnUse(ColumnField.ignore),
    ],
  );

  static bool _content(ColumnUse c) =>
      c.field.duty != null ||
      c.field == ColumnField.subject ||
      c.field == ColumnField.lesson;

  /// Whether some column or row does not say which meeting it is for.
  bool get needsKind => columns.any((c) => c.kind == null && _content(c));

  /// The likeliest reading of [table].
  static ImportPlan guess(TextTable table, {required DateTime now}) {
    final rows = table.rows;
    final width = rows.fold(0, (w, r) => r.length > w ? r.length : w);
    // The first row that gives a date begins the meetings.
    var headers = rows.indexWhere((row) => row.any(_isDate));
    if (headers < 0) headers = rows.isEmpty ? 0 : 1;
    final heads = [
      for (final row in rows.take(headers))
        if (row.where((c) => c.isNotEmpty).length > 1) row,
    ];
    final said = [
      table.title,
      for (final row in rows.take(headers))
        if (!heads.contains(row)) ...row,
    ].join(' ');

    // A Sunday school has classes of its own, each with its teacher.
    bool headed(ColumnField field) =>
        heads.any((row) => row.any((c) => _schoolField(c) == field));
    final school =
        kindNamed(said) == MeetingKind.sundaySchool ||
        (headed(ColumnField.teacher) && headed(ColumnField.lesson));

    final columns = <ColumnUse>[];
    for (var x = 0; x < width; x++) {
      final own = heads.isEmpty ? '' : _at(heads.last, x);
      // A heading over several columns is written in the first of them.
      final over = [
        for (final row in heads.take(heads.isEmpty ? 0 : heads.length - 1))
          Iterable.generate(
            x + 1,
            (i) => _at(row, x - i),
          ).firstWhere((c) => c.isNotEmpty, orElse: () => ''),
      ];
      final ownDated = rows.skip(headers).any((r) => _isDate(_at(r, x)));
      final kind = school
          ? null
          : kindNamed(own) ?? over.reversed.map(kindNamed).nonNulls.firstOrNull;
      var field =
          (school ? _schoolField(own) : null) ??
          fieldNamed(own) ??
          // The heading above says what a column with none of its own is.
          (own.isEmpty
              ? over.reversed.map(fieldNamed).nonNulls.firstOrNull
              : null);
      if (field == null && ownDated) field = ColumnField.date;
      // "Exhortation" or "Bible class" alone is who gives it.
      field ??= !school && own.isNotEmpty && kindNamed(own) != null
          ? ColumnField.speaker
          : ColumnField.ignore;
      columns.add(ColumnUse(field, kind));
    }
    if (!columns.any((c) => c.field == ColumnField.date)) {
      final dated = Iterable<int>.generate(
        width,
      ).where((x) => rows.skip(headers).any((r) => _isDate(_at(r, x))));
      if (dated.isNotEmpty) {
        columns[dated.first] = const ColumnUse(ColumnField.date);
      }
    }

    // With no column to say which meeting a row is, a column that does not
    // say belongs with its neighbour: "Presiding | Exhortation | Presiding |
    // Lecture | Subject".
    final byRow = columns.any((c) => c.field == ColumnField.meeting);
    if (byRow) {
      for (final (x, c) in columns.indexed) {
        columns[x] = ColumnUse(c.field);
      }
    } else if (columns.any((c) => _content(c) && c.kind != null)) {
      for (final (x, c) in columns.indexed) {
        if (c.kind != null ||
            c.field == ColumnField.date ||
            c.field == ColumnField.ignore) {
          continue;
        }
        final after = columns
            .skip(x + 1)
            .where((n) => n.kind != null)
            .firstOrNull;
        final before = columns.take(x).where((n) => n.kind != null).lastOrNull;
        final near = c.field == ColumnField.presiding
            ? after ?? before
            : before ?? after;
        columns[x] = ColumnUse(c.field, near?.kind);
      }
    }
    // The first date column is every meeting's; a second is its own.
    var dates = 0;
    for (final (x, c) in columns.indexed) {
      if (c.field != ColumnField.date) continue;
      if (dates++ == 0 && c.kind != MeetingKind.bibleClass) {
        columns[x] = const ColumnUse(ColumnField.date);
      } else if (c.kind == null) {
        final after = columns
            .skip(x + 1)
            .where((n) => n.kind != null)
            .firstOrNull;
        columns[x] = ColumnUse(ColumnField.date, after?.kind);
      }
    }

    final year = RegExp(
      r'\b(20\d\d)\b',
    ).firstMatch([said, ...heads.expand((r) => r)].join(' '));
    var plan = ImportPlan(
      headerRows: headers,
      columns: columns,
      year: year == null ? now.year : int.parse(year.group(1)!),
      // Lectures are given titles, and exhortations seldom are.
      kind: school
          ? MeetingKind.sundaySchool
          : kindNamed(said) ??
                (columns.any((c) => c.field == ColumnField.subject)
                    ? MeetingKind.lecture
                    : MeetingKind.memorial),
    );
    if (plan.classByWeek) plan = plan.copyWith(classWeekday: () => 3);
    if (year == null) {
      // The nearest year whose days of the week are those written.
      final years = [now.year, now.year + 1, now.year - 1];
      int distance(int y) {
        final first = readProgramme(
          rows,
          plan.copyWith(year: y),
        ).meetings.firstOrNull;
        return first == null ? 0 : daysBetween(now, first.date).abs();
      }

      int wrong(int y) => readProgramme(
        rows,
        plan.copyWith(year: y),
      ).warnings.where((w) => w.contains('is written as')).length;
      years.sort((a, b) {
        final days = wrong(a).compareTo(wrong(b));
        return days != 0 ? days : distance(a).compareTo(distance(b));
      });
      plan = plan.copyWith(year: years.first);
    }
    if (plan.needsKind && !byRow && !school && kindNamed(said) == null) {
      final days = readProgramme(
        rows,
        plan,
      ).meetings.map((m) => m.date.weekday);
      bool has(ColumnField field) => columns.any((c) => c.field == field);
      if (days.isEmpty) {
        // Nothing to go by.
      } else if (days.every((d) => d < DateTime.saturday)) {
        plan = plan.copyWith(kind: MeetingKind.bibleClass);
      } else if (has(ColumnField.subject) &&
          days.every((d) => d == DateTime.sunday) &&
          (has(ColumnField.table) ||
              has(ColumnField.host) ||
              _has(said, r'\bsundays?\b'))) {
        // Lectures with the emblems to set, or a visitor to have to lunch,
        // are the whole day's.
        plan = plan.copyWith(sunday: true);
      }
    }
    return plan;
  }
}

String _at(List<String> row, int x) => x < row.length ? row[x] : '';

bool _has(String text, String pattern) =>
    RegExp(pattern, caseSensitive: false).hasMatch(text);

/// The kind of meeting [text] names, if it names one.
MeetingKind? kindNamed(String text) {
  if (_has(text, r'sunday[ -]?school')) return MeetingKind.sundaySchool;
  if (_has(text, r'\bclass|midweek|mid-week|\b(tues|wednes|thurs)day')) {
    return MeetingKind.bibleClass;
  }
  if (_has(text, r'lectur|evening|gospel|public|\bp\.?m\b')) {
    return MeetingKind.lecture;
  }
  if (_has(text, r'memorial|exhort|morning|breaking|emblems|\ba\.?m\b')) {
    return MeetingKind.memorial;
  }
  return null;
}

/// What a column of a Sunday school's table holds for one of its classes.
ColumnField? _schoolField(String text) => _has(text, r'\bteach')
    ? ColumnField.teacher
    : _has(text, r'\blesson')
    ? ColumnField.lesson
    : null;

/// The class a column is headed with: "Class 4" of "Class 4 lesson (…)". The
/// children, often named there, are not kept.
String _classNamed(String heading) => heading
    .replaceAll(RegExp(r'\([^)]*\)?'), ' ')
    .replaceAll(
      RegExp(r'\b(teachers?|lessons?|taught by)\b', caseSensitive: false),
      ' ',
    )
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAll(RegExp(r'^[ :–-]+|[ :–-]+$'), '');

/// What a column headed [text] holds, if its heading says.
ColumnField? fieldNamed(String text) {
  const names = [
    (ColumnField.subject, r'subject|title|topic|theme|study'),
    (ColumnField.presiding, r'presid|chair|\bpres\b'),
    (ColumnField.door, r'\bdoor|steward|usher|welcom'),
    (ColumnField.tech, r'\btech|sound|\ba\.?v\b|zoom|stream|record|\bp\.?a\b'),
    (ColumnField.reading, r'\bread(er|ing)'),
    (ColumnField.prayer, r'prayer'),
    (ColumnField.music, r'organ|music|pian|keyboard'),
    (ColumnField.speaker, r'speak|exhorter|lecturer|\bleader|led by'),
    (ColumnField.date, r'\bdate|week (beginning|commencing)|\bw/[bc]\b|^day$'),
    (ColumnField.time, r'\btime\b'),
    (ColumnField.from, r'^ecclesia$|^from$|(speaker|visitor).s ecclesia'),
    (ColumnField.host, r'\bhost|hospitality'),
    (ColumnField.table, r'^table$|emblems'),
    (ColumnField.cleaning, r'\bclean'),
    (ColumnField.opening, r'^open(ing|er|ed by|s)?$'),
    (ColumnField.collection, r'\bcol(lection)?s?\b'),
    (ColumnField.note, r'note|remark|comment|event'),
    (ColumnField.meeting, r'^(type|meeting|service|type of meeting)$'),
  ];
  for (final (field, pattern) in names) {
    if (_has(text.trim(), pattern)) return field;
  }
  return null;
}

// --- dates ---------------------------------------------------------------------

const _months = [
  'jan', 'feb', 'mar', 'apr', 'may', 'jun', //
  'jul', 'aug', 'sep', 'oct', 'nov', 'dec',
];
const _monthName =
    r'(jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|june?|july?|'
    r'aug(?:ust)?|sept?(?:ember)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)';
final _weekday = RegExp(
  r'\b(mon|tue|wed|thu|fri|sat|sun)(?:s|nes|rs|ur|urs)?(?:day)?\b\.?,?',
  caseSensitive: false,
);
const _weekdays = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

/// "am" or "pm" after a date: "3 Jan pm".
final _half = RegExp(r'(?<=[\d\s.])([ap])\.?m\.?\s*$', caseSensitive: false);

/// A date as written, which may leave out its month or year.
class WrittenDate {
  const WrittenDate({this.day, this.month, this.year, this.weekday});
  final int? day, month, year;

  /// 1 for Monday, where the day of the week is written too.
  final int? weekday;

  /// The date [text] is, reading 3/1 as 3 January; null for anything else.
  /// A month alone, over the dates in it, has no [day].
  static WrittenDate? parse(String text) {
    final weekday = _weekday.firstMatch(text)?.group(1)?.toLowerCase();
    final plain = text
        .replaceFirst(_half, '')
        .replaceAll(_weekday, ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .replaceAll(RegExp(r'^[,.]|[,.]$'), '')
        .trim();
    RegExpMatch? match(String pattern) =>
        RegExp('^$pattern\$', caseSensitive: false).firstMatch(plain);
    int? year(String? written) => switch (written) {
      null => null,
      final y when y.length == 2 => 2000 + int.parse(y),
      final y => int.parse(y),
    };
    int month(String name) =>
        _months.indexOf(name.substring(0, 3).toLowerCase()) + 1;
    WrittenDate? made(int? day, int? month, int? year) =>
        (day != null && (day < 1 || day > 31)) ||
            (month != null && (month < 1 || month > 12))
        ? null
        : WrittenDate(
            day: day,
            month: month,
            year: year,
            weekday: weekday == null ? null : _weekdays.indexOf(weekday) + 1,
          );
    const yearly = r"(?:,? ?'?(\d{4}|\d\d))?";
    if (match(r'(\d{4})-(\d\d?)-(\d\d?)') case final m?) {
      return made(
        int.parse(m.group(3)!),
        int.parse(m.group(2)!),
        int.parse(m.group(1)!),
      );
    }
    if (match(r'(\d\d?)[/.-](\d\d?)(?:[/.-](\d{4}|\d\d))?') case final m?) {
      return made(
        int.parse(m.group(1)!),
        int.parse(m.group(2)!),
        year(m.group(3)),
      );
    }
    if (match(
          r'(\d\d?)(?: ?(?:st|nd|rd|th))?(?: of)?[ -]?'
          '$_monthName\\.?[ -]?$yearly',
        )
        case final m?) {
      return made(int.parse(m.group(1)!), month(m.group(2)!), year(m.group(3)));
    }
    if (match('$_monthName\\.? (\\d\\d?)(?: ?(?:st|nd|rd|th))?(?:,? (\\d{4}))?')
        case final m?) {
      return made(int.parse(m.group(2)!), month(m.group(1)!), year(m.group(3)));
    }
    if (match('$_monthName\\.?(?:,? (\\d{4}))?') case final m?) {
      return made(null, month(m.group(1)!), year(m.group(2)));
    }
    if (match(r'(\d\d?) ?(?:st|nd|rd|th)?') case final m?) {
      return made(int.parse(m.group(1)!), null, null);
    }
    return null;
  }
}

/// Whether [cell] is plainly a day: a number alone may be anything.
bool _isDate(String cell) {
  final written = WrittenDate.parse(cell);
  return written?.day != null &&
      (written!.month != null ||
          written.weekday != null ||
          _has(cell, r'\d(st|nd|rd|th)$'));
}

DateTime? _valid(int year, int month, int day) {
  final date = DateTime(year, month, day);
  return date.month == month && date.day == day ? date : null;
}

// --- reading -------------------------------------------------------------------

/// What was read from a table, and what there was to doubt in it.
typedef ProgrammeRead = ({List<Meeting> meetings, List<String> warnings});

/// The meetings of [rows] as [plan] reads them.
ProgrammeRead readProgramme(List<List<String>> rows, ImportPlan plan) {
  if (plan.sunday) {
    final morning = readProgramme(rows, plan._sundays(MeetingKind.memorial));
    final evening = readProgramme(rows, plan._sundays(MeetingKind.lecture));
    return (
      meetings: [...morning.meetings, ...evening.meetings]..sort(_inOrder),
      warnings: {...morning.warnings, ...evening.warnings}.toList(),
    );
  }
  final meetings = <String, Meeting>{};
  final warnings = <String>[];
  DateTime? last;
  int? month;
  int? year;
  // A month over the dates may stand among the headings.
  void setMonth(WrittenDate written) {
    month = written.month;
    year = written.year;
  }

  DateTime? resolve(WrittenDate written, String cell) {
    final m = written.month ?? month;
    if (m == null) {
      warnings.add('“$cell” does not say its month');
      return null;
    }
    // The year nearest the row before, so that January follows December.
    final said = written.year ?? (written.month == null ? year : null);
    final candidates = said != null
        ? [said]
        : last == null
        ? [plan.year]
        : [last!.year, last!.year + 1, last!.year - 1];
    final dates = [for (final y in candidates) ?_valid(y, m, written.day!)];
    if (dates.isEmpty) {
      warnings.add('“$cell” is not a date');
      return null;
    }
    if (last != null) {
      dates.sort(
        (a, b) =>
            daysBetween(last!, a).abs().compareTo(daysBetween(last!, b).abs()),
      );
    }
    final date = dates.first;
    if (written.weekday != null && written.weekday != date.weekday) {
      warnings.add(
        '${dayKey(date)} is written as a ${_dayNames[written.weekday! - 1]} '
        'but is a ${_dayNames[date.weekday - 1]}: is the year right?',
      );
    }
    month = m;
    return last = date;
  }

  final contentKinds = {
    for (final c in plan.columns)
      if (ImportPlan._content(c)) c.kind,
  };
  final subjects = {
    for (final c in plan.columns)
      if (c.field == ColumnField.subject) c.kind,
  };
  final notes = plan.columns.where((c) => c.field == ColumnField.note).length;
  String heading(int x) => plan.headerRows == 0
      ? ''
      : _at(rows[plan.headerRows - 1], x).replaceAll('\n', ' ');
  DateTime? rowDate;
  final ownDates = <MeetingKind, DateTime>{};
  for (final (y, row) in rows.indexed) {
    final filled = row.where((c) => c.isNotEmpty).toList();
    if (filled.length == 1) {
      final written = WrittenDate.parse(filled.single);
      if (written != null && written.day == null) {
        setMonth(written);
        continue;
      }
    }
    if (y < plan.headerRows) continue;
    // A table's headings may be repeated for each month or page.
    if (y > 0 && plan.headerRows > 0 && _same(row, rows[plan.headerRows - 1])) {
      continue;
    }
    MeetingKind? rowKind;
    var rowTitle = '';
    var rowTime = '';
    final people = <MeetingKind?, Map<String, String>>{};
    final subject = <MeetingKind?, String>{};
    final time = <MeetingKind, String>{};
    final note = <MeetingKind?, String>{};
    final from = <MeetingKind?, String>{};
    final lessons = <MeetingKind?, Map<String, String>>{};
    final collections = <MeetingKind?, List<String>>{};
    // Any month column first: "January | 3 | …".
    for (final (x, use) in plan.columns.indexed) {
      if (use.field != ColumnField.date) continue;
      final written = WrittenDate.parse(_at(row, x));
      if (written != null && written.day == null) setMonth(written);
    }
    for (final (x, use) in plan.columns.indexed) {
      final cell = _at(row, x);
      if (cell.isEmpty || RegExp(r'^[-–—.]+$').hasMatch(cell)) continue;
      switch (use.field) {
        case ColumnField.ignore:
          break;
        case ColumnField.date:
          final written = WrittenDate.parse(cell.replaceAll('\n', ' '));
          if (written == null) {
            warnings.add('“${cell.replaceAll('\n', ' ')}” is not a date');
          } else if (written.day != null) {
            final half = _half.firstMatch(cell)?.group(1)?.toLowerCase();
            if (use.kind == null && half != null && rowTime.isEmpty) {
              rowTime = '${half}m';
            }
            final date = resolve(written, cell);
            if (use.kind == null) {
              rowDate = date;
            } else if (date != null) {
              ownDates[use.kind!] = date;
            } else {
              ownDates.remove(use.kind);
            }
          }
        case ColumnField.time:
          final at = normaliseTime(cell);
          if (use.kind == null) {
            rowTime = at;
          } else {
            time[use.kind!] = at;
          }
        case ColumnField.meeting:
          rowKind = kindNamed(cell) ?? MeetingKind.other;
          rowTitle = rowKind == MeetingKind.other
              ? cell.replaceAll('\n', ' ')
              : '';
        case ColumnField.subject:
          subject[use.kind] = [
            ?subject[use.kind],
            cell.replaceAll('\n', ' '),
          ].join(' · ');
        case ColumnField.note:
          // One of several is told by its heading: "Visitors: from Bedford".
          final over = notes > 1 ? heading(x) : '';
          note[use.kind] = [
            ?note[use.kind],
            over.isEmpty ? cell : '$over: $cell',
          ].join(' · ');
        case ColumnField.collection:
          (collections[use.kind] ??= []).addAll(Meeting.collectionsIn(cell));
        case ColumnField.lesson:
          (lessons[use.kind] ??= {})[_classNamed(heading(x))] = cell.replaceAll(
            '\n',
            ' ',
          );
        case ColumnField.from:
          from[use.kind] = cell.replaceAll('\n', ' ');
        default:
          var name = cell;
          // A speaker with the subject written beneath, where no column
          // holds the subject.
          if (use.field == ColumnField.speaker &&
              cell.contains('\n') &&
              !subjects.contains(use.kind)) {
            final lines = cell.split('\n');
            name = lines.first;
            subject[use.kind] = lines.skip(1).join(' ');
          }
          final group = use.field == ColumnField.teacher
              ? _classNamed(heading(x))
              : '';
          final role = use.field.duty!.name;
          (people[use.kind] ??= {})[group.isEmpty ? role : '$role/$group'] =
              name.replaceAll(RegExp(r'\s*/?\s*\n\s*/?\s*'), ' / ');
      }
    }
    for (final columnKind in contentKinds) {
      final who = people[columnKind] ?? const <String, String>{};
      final speaker = who[Duty.speaker.name];
      final home = from[columnKind];
      if (speaker != null && home != null) {
        who[Duty.speaker.name] = '$speaker ($home)';
      }
      final about = subject[columnKind] ?? '';
      final taught = lessons[columnKind] ?? const <String, String>{};
      if (who.isEmpty && about.isEmpty && taught.isEmpty) continue;
      final kind = columnKind ?? rowKind ?? plan.kind;
      var date = ownDates[kind] ?? rowDate;
      if (date == null) {
        warnings.add('Row ${y + 1} has no date, and was left out');
        continue;
      }
      if (kind == MeetingKind.bibleClass &&
          !ownDates.containsKey(kind) &&
          plan.classByWeek &&
          plan.classWeekday != null) {
        date = addDays(date, (plan.classWeekday! - date.weekday) % 7);
      }
      final meeting = Meeting(
        date: date,
        kind: kind,
        title: columnKind == null ? rowTitle : '',
        time: time[kind] ?? (columnKind == null ? rowTime : ''),
        subject: about,
        note: note[kind] ?? (columnKind == null ? note[null] ?? '' : ''),
        people: who,
        lessons: taught,
        collections: collections[columnKind] ?? const [],
      );
      final before = meetings[meeting.id];
      meetings[meeting.id] = before?.updatedBy(meeting) ?? meeting;
    }
  }
  return (
    meetings: meetings.values.toList()..sort(_inOrder),
    warnings: warnings.toSet().toList(),
  );
}

int _inOrder(Meeting a, Meeting b) {
  final day = a.date.compareTo(b.date);
  return day != 0 ? day : a.kind.index.compareTo(b.kind.index);
}

const _dayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

bool _same(List<String> a, List<String> b) =>
    a.where((c) => c.isNotEmpty).join('\t') ==
    b.where((c) => c.isNotEmpty).join('\t');
