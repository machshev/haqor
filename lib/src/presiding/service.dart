enum Kind {
  hymn('Hymn'),
  reading('Reading'),
  prayer('Prayer'),
  collection('Collections'),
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

class ServiceItem {
  final Kind kind;
  String label;
  String person;
  String details;
  int? hymn;
  bool skipped;
  bool completed;
  bool hymnPosted;
  bool bookmarked;
  bool roleFilled;
  bool get hasRole => kind == Kind.reading || kind == Kind.prayer;

  void setHymn(int? number) {
    if (hymn != number) hymnPosted = false;
    hymn = number;
  }

  final List<CollectionCause> collections;
  ServiceItem(
    this.kind,
    this.label, {
    this.person = '',
    this.details = '',
    this.hymn,
    this.skipped = false,
    this.completed = false,
    this.hymnPosted = false,
    this.bookmarked = false,
    bool? roleFilled,
    List<CollectionCause>? collections,
  }) : roleFilled = roleFilled ?? person.trim().isNotEmpty,
       collections = kind == Kind.collection
           ? collections ?? List.generate(3, (_) => CollectionCause())
           : const [];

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
    Kind.values.byName(data['kind']),
    data['label'],
    person: data['person'],
    details: data['details'],
    hymn: data['hymn'],
    skipped: data['skipped'] ?? false,
    hymnPosted: data['hymnPosted'] ?? false,
    bookmarked: data['bookmarked'] ?? false,
    roleFilled: data['roleFilled'],
    completed: data['completed'] ?? false,
    collections: data['collections'] == null
        ? null
        : [
            for (final c in data['collections'])
              CollectionCause(cause: c['cause'], enabled: c['enabled']),
          ],
  );

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'label': label,
    'person': person,
    'details': details,
    'hymn': hymn,
    'skipped': skipped,
    'completed': completed,
    if (hymnPosted) 'hymnPosted': true,
    if (bookmarked) 'bookmarked': true,
    if (roleFilled != person.trim().isNotEmpty) 'roleFilled': roleFilled,
    if (kind == Kind.collection) 'collections': collections,
  };
}

class Service {
  String name;
  final List<ServiceItem> items;
  final bool template;
  // Local calendar day. Only templates and pre-date saves have no date.
  DateTime? date;
  bool bibleOut;
  bool numbersAway;
  Service(
    this.name,
    this.items, {
    this.template = false,
    this.date,
    this.bibleOut = false,
    this.numbersAway = false,
  }) : assert(!template || date == null);

  List<ServiceItem> get active => items.where((item) => !item.skipped).toList();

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
        ServiceItem(Kind.hymn, 'Closing hymn'),
        ServiceItem(Kind.prayer, 'Closing prayer'),
      ], template: true),
  ];

  factory Service.sunday() => Service('Sunday memorial meeting', [
    ServiceItem(Kind.hymn, 'Opening hymn'),
    ServiceItem(Kind.other, 'Welfare and welcome to visitors'),
    ServiceItem(Kind.prayer, 'Opening prayer'),
    ServiceItem(Kind.reading, 'First reading'),
    ServiceItem(Kind.reading, 'Second reading'),
    ServiceItem(Kind.other, 'Announcements'),
    ServiceItem(Kind.collection, 'Collections'),
    ServiceItem(Kind.hymn, 'Hymn'),
    ServiceItem(Kind.other, '[Remove cloth]'),
    ServiceItem(Kind.other, 'Exhortation'),
    ServiceItem(Kind.prayer, 'Prayer for the bread'),
    ServiceItem(Kind.other, '[Bread]'),
    ServiceItem(Kind.prayer, 'Prayer for the wine'),
    ServiceItem(Kind.other, '[Wine]'),
    ServiceItem(Kind.hymn, 'Closing hymn'),
    ServiceItem(Kind.prayer, 'Closing prayer'),
  ], template: true);

  // Match the entire original default before upgrading saved templates.
  factory Service.originalSunday() => Service('Sunday memorial meeting', [
    ServiceItem(Kind.other, 'Welcome'),
    ServiceItem(Kind.hymn, 'Opening hymn'),
    ServiceItem(Kind.prayer, 'Opening prayer'),
    ServiceItem(Kind.reading, 'First reading'),
    ServiceItem(Kind.reading, 'Second reading'),
    ServiceItem(Kind.hymn, 'Hymn'),
    ServiceItem(Kind.other, 'Exhortation'),
    ServiceItem(Kind.hymn, 'Hymn before the emblems'),
    ServiceItem(Kind.prayer, 'Thanks for the bread'),
    ServiceItem(Kind.prayer, 'Thanks for the wine'),
    ServiceItem(Kind.other, 'Announcements'),
    ServiceItem(Kind.collection, 'Collections'),
    ServiceItem(Kind.hymn, 'Closing hymn'),
    ServiceItem(Kind.prayer, 'Closing prayer'),
  ], template: true);

  Service fresh(String name, {bool template = false, DateTime? date}) =>
      Service(
        name,
        [
          for (final item in items)
            ServiceItem(
              item.kind,
              item.label,
              details: item.kind == Kind.prayer ? item.details : '',
            ),
        ],
        template: template,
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

  factory Service.fromJson(Map<String, dynamic> data) => Service(
    data['name'],
    _readItems(data['items'], data['template'] ?? false),
    template: data['template'] ?? false,
    bibleOut: data['bibleOut'] ?? false,
    numbersAway: data['numbersAway'] ?? false,
    date: data['date'] == null ? null : DateTime.parse(data['date']),
  );
  Map<String, dynamic> toJson() => {
    'name': name,
    'items': items,
    'template': template,
    if (bibleOut) 'bibleOut': true,
    if (numbersAway) 'numbersAway': true,
    if (date != null) 'date': date!.toIso8601String().split('T').first,
  };
}
