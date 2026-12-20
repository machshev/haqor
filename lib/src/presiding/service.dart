import '../bible_data.dart';
import '../christadelphian_readings.dart';

typedef MemorialRange = ({
  int book,
  int chapter,
  int first,
  int last,
  bool wordsOnly,
});

extension MemorialReference on MemorialRange {
  String get reference {
    final verses = first == last ? '$first' : '$first–$last';
    return '${kEnglishBookNames[book - 1]} $chapter:$verses';
  }
}

enum MemorialPassage {
  paul(46, 11, 23, 26, 25),
  paulExtended(46, 11, 23, 29, 25),
  matthew(40, 26, 26, 29, 27),
  mark(41, 14, 22, 25, 23),
  luke(42, 22, 14, 20, 20),
  lukeShort(42, 22, 19, 20, 20),
  fellowship(46, 10, 16, 17, null);

  const MemorialPassage(
    this.book,
    this.chapter,
    this.first,
    this.last,
    this.wineVerse,
  );
  final int book;
  final int chapter;
  final int first;
  final int last;
  // The cup after supper in Luke is in verse 20. In 1 Cor 10:16
  // the cup and bread occur together, so there is no verse boundary.
  final int? wineVerse;
  MemorialRange _range(int start, int end, {bool wordsOnly = false}) => (
    book: book,
    chapter: chapter,
    first: start,
    last: end,
    wordsOnly: wordsOnly,
  );
  MemorialRange get whole => _range(first, last);
  MemorialRange get bread => _range(first, wineVerse! - 1);
  MemorialRange get wine => _range(wineVerse!, last);

  // The short readings start in the verse containing Jesus' direct speech.
  // Mark 14:23 and 1 Cor 11:23 are narrative, and Paul resumes in 11:26.
  MemorialRange get spokenBread =>
      _range(wineVerse! - 1, wineVerse! - 1, wordsOnly: true);
  MemorialRange get spokenWine => _range(
    this == mark ? 24 : wineVerse!,
    book == 46 ? 25 : last,
    wordsOnly: true,
  );
  String get reference => whole.reference;
}

enum Kind {
  hymn('Hymn'),
  reading('Reading'),
  prayer('Prayer'),
  introduction('Bread and wine introduction'),
  weeklyAnnouncements('Weekly announcements'),
  lectureAnnouncements('Lecture announcements'),
  collection('Collections'),
  welfare('Welfare'),
  other('Free text');

  const Kind(this.label);
  final String label;
}

class CollectionCause {
  String cause;
  bool enabled;
  CollectionCause({this.cause = '', this.enabled = true});

  Map<String, dynamic> toJson() => {'cause': cause, 'enabled': enabled};
}

class WelfareNotice {
  String text;
  WelfareNotice([this.text = '']);
}

class ServiceItem {
  final List<WelfareNotice> notices;
  bool get emptyWelfare =>
      kind == Kind.welfare &&
      details.trim().isEmpty &&
      notices.every((n) => n.text.trim().isEmpty);
  String get welfareSummary => notices
      .where((n) => n.text.trim().isNotEmpty)
      .map((n) => '• ${n.text.trim()}')
      .join('\n');

  final Kind kind;
  MemorialPassage _introduction;
  MemorialPassage get introduction => _introduction;

  // The extra steps belong to this introduction, so skipping or removing
  // it also removes them from the running order.
  ServiceItem? _breadStep;
  ServiceItem? _wineStep;
  ServiceItem? get breadStep => _breadStep;
  ServiceItem? get wineStep => _wineStep;
  MemorialPassage? get afterPrayers => _breadStep?.introduction;
  bool get splitIntroduction => _wineStep != null && _breadStep == null;
  String get viewLabel => splitIntroduction ? 'Bread introduction' : label;
  MemorialRange get readingRange =>
      splitIntroduction ? introduction.bread : introduction.whole;

  void configureIntroduction(
    MemorialPassage passage,
    bool split, {
    MemorialPassage? afterPrayers,
  }) {
    final wasSplit = splitIntroduction;
    final samePair = this.afterPrayers == afterPrayers;
    final wineDone = samePair ? (_wineStep?.completed ?? completed) : false;
    final breadDone = samePair && (_breadStep?.completed ?? false);
    if (wasSplit && !split) completed = completed && _wineStep!.completed;
    _introduction = passage;
    _setSteps(split, afterPrayers, breadDone, wineDone);
  }

  void _setSteps(
    bool split,
    MemorialPassage? after,
    bool breadDone,
    bool wineDone,
  ) {
    final pair = after ?? (split ? introduction : null);
    _breadStep = after?.wineVerse == null
        ? null
        : _EmblemStep(after!, 'Bread reading', after.spokenBread, breadDone);
    _wineStep = pair?.wineVerse == null
        ? null
        : _EmblemStep(
            pair!,
            after == null ? 'Wine introduction' : 'Wine reading',
            after == null ? pair.wine : pair.spokenWine,
            wineDone,
          );
  }

  String label;
  String person;
  String details;
  int? hymn;
  bool skipped;
  bool completed;
  bool hymnPosted;
  bool bookmarked;
  bool get roleFilled => person.trim().isNotEmpty;
  final List<ReadingPortion> portions;
  Iterable<ReadingPortion> get enabledPortions =>
      portions.where((p) => !p.skipped);
  Iterable<ServiceItem> get roles sync* {
    if (portions.isNotEmpty) {
      yield* enabledPortions;
    } else if (kind == Kind.reading ||
        kind == Kind.prayer ||
        kind == Kind.weeklyAnnouncements) {
      yield this;
    }
  }

  void setHymn(int? number) {
    if (hymn != number) hymnPosted = false;
    hymn = number;
  }

  final List<CollectionCause> collections;
  ServiceItem(
    this.kind,
    this.label, {
    this.person = '',
    MemorialPassage introduction = MemorialPassage.paul,
    bool splitIntroduction = false,
    MemorialPassage? afterPrayers,
    bool breadCompleted = false,
    bool wineCompleted = false,
    this.portions = const [],
    this.details = '',
    this.hymn,
    this.skipped = false,
    this.completed = false,
    this.hymnPosted = false,
    this.bookmarked = false,
    List<WelfareNotice>? notices,
    List<CollectionCause>? collections,
  }) : _introduction = introduction,
       notices = notices ?? [],
       collections = kind == Kind.collection
           ? collections ?? List.generate(3, (_) => CollectionCause())
           : const [] {
    if (kind == Kind.introduction &&
        (splitIntroduction || afterPrayers != null)) {
      _setSteps(splitIntroduction, afterPrayers, breadCompleted, wineCompleted);
    }
  }

  List<CollectionCause> get enabledCollections =>
      collections.where((c) => c.enabled).toList();
  String get collectionSummary {
    final active = enabledCollections;
    if (active.isEmpty) return 'No collections this meeting';
    return [
      for (var i = 0; i < active.length; i++)
        '${_ordinal(i + 1)} for ${active[i].cause.isEmpty ? '…' : active[i].cause}',
    ].join('\n');
  }

  static String _ordinal(int n) {
    final suffix = switch (n % 100) {
      11 || 12 || 13 => 'th',
      _ => switch (n % 10) {
        1 => 'st',
        2 => 'nd',
        3 => 'rd',
        _ => 'th',
      },
    };
    return '$n$suffix';
  }

  factory ServiceItem.fromJson(Map<String, dynamic> data) => ServiceItem(
    data['introduction'] != null
        ? Kind.introduction
        : data['welfare'] != null
        ? Kind.welfare
        : data['weeklyAnnouncements'] == true
        ? Kind.weeklyAnnouncements
        : data['lectureAnnouncements'] == true
        ? Kind.lectureAnnouncements
        : Kind.values.byName(data['kind']),
    data['label'],
    person: data['person'],
    splitIntroduction: data['splitIntroduction'] ?? false,
    afterPrayers: MemorialPassage.values.asNameMap()[data['afterPrayers']],
    breadCompleted: data['breadCompleted'] ?? false,
    wineCompleted: data['wineCompleted'] ?? false,
    introduction:
        MemorialPassage.values.asNameMap()[data['introduction']] ??
        MemorialPassage.paul,
    notices: [for (final text in data['welfare'] ?? []) WelfareNotice(text)],
    portions: [
      for (final (i, row) in ((data['portions'] as List?) ?? []).indexed)
        ReadingPortion(
          i,
          skipped: row['skipped'],
          details: row['details'],
          person: row['person'],
          bookmarked: row['bookmarked'] ?? false,
          completed: row['completed'] ?? false,
        ),
    ],
    details: data['details'],
    hymn: data['hymn'],
    skipped: data['skipped'] ?? false,
    hymnPosted: data['hymnPosted'] ?? false,
    bookmarked: data['bookmarked'] ?? false,
    completed: data['completed'] ?? false,
    collections: data['collections'] == null
        ? null
        : [
            for (final c in data['collections'])
              CollectionCause(cause: c['cause'], enabled: c['enabled']),
          ],
  );

  Map<String, dynamic> toJson() => {
    // Older clients can still display this as a free-text item.
    if (kind == Kind.introduction) 'introduction': introduction.name,
    if (splitIntroduction) 'splitIntroduction': true,
    if (afterPrayers != null) 'afterPrayers': afterPrayers!.name,
    if (_breadStep?.completed == true) 'breadCompleted': true,
    if (_wineStep?.completed == true) 'wineCompleted': true,
    'kind':
        kind == Kind.introduction ||
            kind == Kind.weeklyAnnouncements ||
            kind == Kind.lectureAnnouncements ||
            kind == Kind.welfare
        ? Kind.other.name
        : kind.name,
    if (kind == Kind.welfare) 'welfare': [for (final n in notices) n.text],
    if (kind == Kind.weeklyAnnouncements) 'weeklyAnnouncements': true,
    if (kind == Kind.lectureAnnouncements) 'lectureAnnouncements': true,
    if (portions.isNotEmpty) 'portions': portions,
    'label': label,
    'person': person,
    'details': details,
    'hymn': hymn,
    'skipped': skipped,
    'completed': completed,
    if (hymnPosted) 'hymnPosted': true,
    if (bookmarked) 'bookmarked': true,
    if (kind == Kind.collection) 'collections': collections,
  };
}

// The position in the three daily readings is stable even when a portion
// is switched off. Only a custom passage is stored in details.
class ReadingPortion extends ServiceItem {
  final int index;
  ReadingPortion(
    this.index, {
    super.skipped,
    super.details,
    super.person,
    super.bookmarked,
    super.completed,
  }) : super(Kind.reading, '${ServiceItem._ordinal(index + 1)} portion');
}

class _EmblemStep extends ServiceItem {
  _EmblemStep(
    MemorialPassage passage,
    String label,
    this.readingRange,
    bool done,
  ) : super(Kind.introduction, label, introduction: passage, completed: done);
  @override
  final MemorialRange readingRange;
}

class Service {
  String name;
  final List<ServiceItem> items;
  final bool template;
  // Local calendar day. Only templates and pre-date saves have no date.
  DateTime? _date;
  DateTime? get date => _date;
  set date(DateTime? value) {
    if (value?.year == _date?.year &&
        value?.month == _date?.month &&
        value?.day == _date?.day) {
      return;
    }
    for (final item in items) {
      for (final portion in item.portions) {
        if (portion.details.isEmpty) portion.bookmarked = false;
      }
    }
    _date = value;
  }

  String passage(ServiceItem item) {
    if (item is ReadingPortion && item.details.isEmpty && date != null) {
      return christadelphianReadingsFor(date!)[item.index].reference;
    }
    return item.details;
  }

  String portionSummary(ServiceItem item) {
    if (item.enabledPortions.isEmpty) return 'No portions selected';
    return [
      for (final portion in item.enabledPortions)
        [
          portion.label,
          passage(portion),
          portion.person,
        ].where((s) => s.isNotEmpty).join(' · '),
    ].join('\n');
  }

  List<ServiceItem> get roles => active.expand((item) => item.roles).toList();

  List<ServiceItem> get runningOrder {
    final order = active
        .where(
          (item) =>
              (item.kind != Kind.collection ||
                  item.enabledCollections.isNotEmpty) &&
              (item.portions.isEmpty || item.enabledPortions.isNotEmpty),
        )
        .toList();

    for (final intro in active.where((i) => i.wineStep != null)) {
      final start = order.indexOf(intro) + 1;
      int prayerFor(String emblem) => order.indexWhere(
        (i) =>
            i.kind == Kind.prayer &&
            (i.label == 'Prayer for the $emblem' ||
                i.label == 'Thanks for the $emblem'),
        start,
      );
      final winePrayer = prayerFor('wine');
      final bread = order.indexWhere((i) => i.label == '[Bread]', start);
      final wine = order.indexWhere((i) => i.label == '[Wine]', start);
      if (intro.breadStep case final breadStep?) {
        final breadPrayer = prayerFor('bread');
        // A customised order may have renamed a prayer or skipped it.
        // In that case put the reading immediately before the emblem.
        final beforeBread = breadPrayer >= 0
            ? breadPrayer + 1
            : bread >= 0
            ? bread
            : start;
        final beforeWine = winePrayer >= 0
            ? winePrayer + 1
            : wine >= 0
            ? wine
            : bread >= 0
            ? bread + 1
            : beforeBread;
        order.insert(beforeWine, intro.wineStep!);
        order.insert(beforeBread, breadStep);
      } else {
        final position = winePrayer >= 0
            ? winePrayer
            : bread >= 0
            ? bread + 1
            : wine >= 0
            ? wine
            : start;
        order.insert(position, intro.wineStep!);
      }
    }
    return order;
  }

  bool get meetingComplete {
    final order = runningOrder.where((item) => !item.emptyWelfare);
    return order.isNotEmpty && order.every((item) => item.completed);
  }

  bool get clearUpNeeded =>
      !numbersAway && active.any((item) => item.kind == Kind.hymn);

  bool get meetingStarted => items.any(
    (item) =>
        item.completed ||
        item.breadStep?.completed == true ||
        item.wineStep?.completed == true,
  );

  final bool memorial;
  bool breadOut;
  bool wineOut;

  // Confirmation applies only to the hymn numbers in their agreed order.
  String? _confirmedHymns;
  String get _hymnOrder =>
      active.where((i) => i.kind == Kind.hymn).map((i) => i.hymn).join(',');
  bool get organistConfirmed =>
      _confirmedHymns != null && _confirmedHymns == _hymnOrder;
  set organistConfirmed(bool value) =>
      _confirmedHymns = value ? _hymnOrder : null;

  Iterable<String> get missingPreparation sync* {
    for (final item in active) {
      switch (item.kind) {
        case Kind.hymn:
          if (item.hymn == null) yield item.label;
        case Kind.reading:
          for (final reading in item.roles) {
            if (passage(reading).trim().isEmpty) {
              yield '${reading.label} passage';
            }
          }
        case Kind.lectureAnnouncements:
          if (item.details.trim().isEmpty) yield 'Next week’s subject';
          if (!item.roleFilled) yield 'Next week’s speaker';
        case Kind.collection:
          for (final (index, slot) in item.collections.indexed) {
            if (slot.enabled && slot.cause.trim().isEmpty) {
              yield '${item.label} · Cause ${index + 1}';
            }
          }
        case Kind.introduction:
        case Kind.prayer:
        case Kind.weeklyAnnouncements:
        case Kind.welfare:
        case Kind.other:
          break;
      }
    }
  }

  bool get checksComplete =>
      missingPreparation.isEmpty &&
      (!memorial || (breadOut && wineOut)) &&
      (_hymnOrder.isEmpty || organistConfirmed) &&
      bibleOut &&
      active.where((i) => i.kind == Kind.hymn).every((i) => i.hymnPosted) &&
      roles.every(
        (role) =>
            role.roleFilled && (role.kind != Kind.reading || role.bookmarked),
      );

  bool bibleOut;
  bool numbersAway;
  Service(
    this.name,
    this.items, {
    this.template = false,
    DateTime? date,
    this.memorial = false,
    this.breadOut = false,
    this.wineOut = false,
    this.bibleOut = false,
    this.numbersAway = false,
  }) : _date = date,
       assert(!template || date == null);

  List<ServiceItem> get active => items.where((item) => !item.skipped).toList();

  // Upgrade the adjacent pair from either Sunday order, even if the
  // meeting was renamed. Never move a reading past another service item.
  bool groupSundayReadings() {
    if (template) return false;
    bool matches(ServiceItem item, String label) =>
        item.kind == Kind.reading &&
        item.portions.isEmpty &&
        item.label == label;
    for (var i = 0; i + 1 < items.length; i++) {
      final first = items[i];
      final second = items[i + 1];
      if (!matches(first, 'First reading') ||
          !matches(second, 'Second reading')) {
        continue;
      }
      final daily = date == null
          ? <String>[]
          : [
              for (final reading in christadelphianReadingsFor(date!))
                reading.reference.trim(),
            ];
      final a = daily.indexOf(first.details.trim());
      final b = daily.indexOf(second.details.trim());
      // Reserve exact calendar matches first, then use the usual 2nd/3rd
      // slots for custom passages, keeping them in order when possible.
      final firstIndex = a >= 0 ? a : (b == 1 ? 0 : 1);
      final secondIndex = b >= 0 && b != firstIndex
          ? b
          : (firstIndex == 2 ? 1 : 2);
      final portions = List.generate(
        3,
        (j) => ReadingPortion(j, skipped: true),
      );
      void copy(int index, ServiceItem old) {
        portions[index] = ReadingPortion(
          index,
          details: daily.indexOf(old.details.trim()) == index
              ? ''
              : old.details,
          person: old.person,
          skipped: old.skipped,
          bookmarked: old.bookmarked,
          completed: old.completed,
        );
      }

      copy(firstIndex, first);
      copy(secondIndex, second);
      final skipped = first.skipped && second.skipped;
      if (skipped) {
        portions[firstIndex].skipped = false;
        portions[secondIndex].skipped = false;
      }
      items.replaceRange(i, i + 2, [
        ServiceItem(
          Kind.reading,
          'Readings',
          portions: portions,
          skipped: skipped,
          completed: portions
              .where((p) => !p.skipped)
              .every((p) => p.completed),
        ),
      ]);
      return true;
    }
    return false;
  }

  bool splitWelfare() {
    if (!memorial || items.any((i) => i.kind == Kind.welfare)) return false;
    final index = items.indexWhere(
      (i) =>
          i.kind == Kind.other && i.label == 'Welfare and welcome to visitors',
    );
    if (index < 0) return false;
    final old = items[index];
    items.replaceRange(index, index + 1, [
      ServiceItem(
        Kind.welfare,
        'Welfare announcements',
        notices: [if (old.details.isNotEmpty) WelfareNotice(old.details)],
        person: old.person,
        skipped: old.skipped,
        completed: old.completed,
      ),
      ServiceItem(
        Kind.other,
        'Welcome to visitors',
        skipped: old.skipped,
        completed: old.completed,
      ),
    ]);
    return true;
  }

  // Flutter reports indices in the visible list. Leave skipped items in the
  // underlying order so restoring one puts it back among its neighbours.
  void reorder(int from, int to) {
    if (from == to) return;
    final visible = active;
    final target = items.indexOf(visible[to]);
    items.remove(visible[from]);
    items.insert(target, visible[from]);
  }

  static List<Service> templates() => [
    Service.sunday(),
    for (final title in ['Lecture', 'Bible class'])
      Service(title, [
        ServiceItem(Kind.other, 'Welcome'),
        ServiceItem(Kind.hymn, 'Opening hymn'),
        ServiceItem(Kind.prayer, 'Opening prayer'),
        ServiceItem(Kind.reading, 'Reading'),
        ServiceItem(Kind.other, title == 'Lecture' ? 'Lecture' : 'Bible study'),
        if (title == 'Lecture')
          ServiceItem(Kind.lectureAnnouncements, 'Announcements'),
        ServiceItem(Kind.hymn, 'Closing hymn'),
        ServiceItem(Kind.prayer, 'Closing prayer'),
      ], template: true),
  ];

  factory Service.sunday() => Service._sunday([
    ServiceItem(
      Kind.reading,
      'Readings',
      portions: [
        ReadingPortion(0, skipped: true),
        ReadingPortion(1),
        ReadingPortion(2),
      ],
    ),
  ]);

  // Only used to recognise the previous built-in template.
  factory Service.splitSunday() => Service._sunday([
    ServiceItem(Kind.reading, 'First reading'),
    ServiceItem(Kind.reading, 'Second reading'),
  ], combinedWelfare: true);

  factory Service._sunday(
    List<ServiceItem> readings, {
    bool combinedWelfare = false,
  }) => Service(
    'Sunday memorial meeting',
    [
      ServiceItem(Kind.hymn, 'Opening hymn'),
      if (combinedWelfare)
        ServiceItem(Kind.other, 'Welfare and welcome to visitors')
      else ...[
        ServiceItem(Kind.welfare, 'Welfare announcements'),
        ServiceItem(Kind.other, 'Welcome to visitors'),
      ],
      ServiceItem(Kind.prayer, 'Opening prayer'),
      ...readings,
      ServiceItem(Kind.weeklyAnnouncements, 'Weekly announcements'),
      ServiceItem(Kind.collection, 'Collections'),
      ServiceItem(Kind.hymn, 'Hymn'),
      ServiceItem(Kind.other, '[Remove cloth]'),
      ServiceItem(Kind.other, 'Exhortation'),
      ServiceItem(Kind.introduction, Kind.introduction.label),
      ServiceItem(Kind.prayer, 'Prayer for the bread'),
      ServiceItem(Kind.other, '[Bread]'),
      ServiceItem(Kind.prayer, 'Prayer for the wine'),
      ServiceItem(Kind.other, '[Wine]'),
      ServiceItem(Kind.hymn, 'Closing hymn'),
      ServiceItem(Kind.prayer, 'Closing prayer'),
    ],
    template: true,
    memorial: true,
  );

  // Match the entire original default before upgrading saved templates.
  factory Service.originalSunday() => Service(
    'Sunday memorial meeting',
    [
      ServiceItem(Kind.other, 'Welcome'),
      ServiceItem(Kind.hymn, 'Opening hymn'),
      ServiceItem(Kind.prayer, 'Opening prayer'),
      ServiceItem(Kind.reading, 'First reading'),
      ServiceItem(Kind.reading, 'Second reading'),
      ServiceItem(Kind.hymn, 'Hymn'),
      ServiceItem(Kind.other, 'Exhortation'),
      ServiceItem(Kind.hymn, 'Hymn before the emblems'),
      ServiceItem(Kind.introduction, Kind.introduction.label),
      ServiceItem(Kind.prayer, 'Thanks for the bread'),
      ServiceItem(Kind.prayer, 'Thanks for the wine'),
      ServiceItem(Kind.weeklyAnnouncements, 'Weekly announcements'),
      ServiceItem(Kind.collection, 'Collections'),
      ServiceItem(Kind.hymn, 'Closing hymn'),
      ServiceItem(Kind.prayer, 'Closing prayer'),
    ],
    template: true,
    memorial: true,
  );

  Service fresh(String name, {bool template = false, DateTime? date}) =>
      Service(
        name,
        [
          for (final item in items)
            ServiceItem(
              item.kind,
              item.label,
              introduction: item.introduction,
              splitIntroduction: item.splitIntroduction,
              afterPrayers: item.afterPrayers,
              portions: [
                for (final p in item.portions)
                  ReadingPortion(p.index, skipped: p.skipped),
              ],
              details: item.kind == Kind.prayer ? item.details : '',
            ),
        ],
        template: template,
        memorial: memorial,
        date: date,
      );

  // Earlier versions saved a separate item per cause. Only combine
  // consecutive entries so we never move one past another service item.
  static List<ServiceItem> _readItems(List<dynamic> rows, bool template) {
    final items = <ServiceItem>[];
    for (var i = 0; i < rows.length;) {
      final row = rows[i];
      if (row['kind'] != 'collection' || row['collections'] != null) {
        items.add(ServiceItem.fromJson(row));
        i++;
        continue;
      }
      final group = <ServiceItem>[];
      while (i < rows.length &&
          rows[i]['kind'] == 'collection' &&
          rows[i]['collections'] == null) {
        group.add(ServiceItem.fromJson(rows[i++]));
      }
      final skipped = group.every((item) => item.skipped);
      final causes = [
        for (final item in group)
          CollectionCause(
            cause: item.details,
            enabled: skipped || !item.skipped,
          ),
      ];
      while (causes.length < 3) {
        causes.add(CollectionCause(enabled: template));
      }
      items.add(
        ServiceItem(
          Kind.collection,
          group.first.label == 'Collection' ? 'Collections' : group.first.label,
          collections: causes,
          skipped: skipped,
          completed: group
              .where((item) => skipped || !item.skipped)
              .every((item) => item.completed),
        ),
      );
    }
    return items;
  }

  factory Service.fromJson(Map<String, dynamic> data) {
    final template = data['template'] ?? false;
    final items = _readItems(data['items'], template);
    // Older Sunday orders may have been renamed. Recognise both versions
    // of the prayers, and only promote the original announcements slot.
    final labels = items.map((i) => i.label).toSet();
    final memorial =
        data['memorial'] ??
        (data['name'] == 'Sunday memorial meeting' ||
            labels.containsAll([
              'Prayer for the bread',
              'Prayer for the wine',
            ]) ||
            labels.containsAll([
              'Thanks for the bread',
              'Thanks for the wine',
            ]));
    if (data['memorial'] == null &&
        memorial &&
        !items.any((i) => i.kind == Kind.weeklyAnnouncements)) {
      final index = items.indexWhere(
        (i) => i.kind == Kind.other && i.label == 'Announcements',
      );
      if (index >= 0) {
        final old = items[index];
        items[index] = ServiceItem(
          Kind.weeklyAnnouncements,
          'Weekly announcements',
          person: old.person,
          details: old.details,
          skipped: old.skipped,
          completed: old.completed,
        );
      }
    }
    // Upgrade older orders once. A later deliberate removal must stick.
    if (memorial &&
        data['memorialOrderVersion'] == null &&
        !items.any((i) => i.kind == Kind.introduction)) {
      final index = items.indexWhere(
        (i) =>
            i.kind == Kind.prayer &&
            (i.label == 'Prayer for the bread' ||
                i.label == 'Thanks for the bread'),
      );
      if (index >= 0) {
        final bread = items[index];
        items.insert(
          index,
          ServiceItem(
            Kind.introduction,
            Kind.introduction.label,
            skipped: bread.skipped,
            completed: bread.completed,
          ),
        );
      }
    }
    return Service(
      data['name'],
      items,
      template: template,
      memorial: memorial,
      breadOut: data['breadOut'] ?? false,
      wineOut: data['wineOut'] ?? false,
      bibleOut: data['bibleOut'] ?? false,
      numbersAway: data['numbersAway'] ?? false,
      date: data['date'] == null ? null : DateTime.parse(data['date']),
    ).._confirmedHymns = data['confirmedHymns'];
  }
  Map<String, dynamic> toJson() => {
    'name': name,
    'items': items,
    'template': template,
    if (memorial) 'memorial': true,
    if (memorial) 'memorialOrderVersion': 1,
    if (breadOut) 'breadOut': true,
    if (wineOut) 'wineOut': true,
    if (organistConfirmed) 'confirmedHymns': _confirmedHymns,
    if (bibleOut) 'bibleOut': true,
    if (numbersAway) 'numbersAway': true,
    if (date != null) 'date': date!.toIso8601String().split('T').first,
  };
}
