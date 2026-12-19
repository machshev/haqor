enum Kind {
  hymn('Hymn'),
  reading('Reading'),
  prayer('Prayer'),
  collection('Collection'),
  other('Free text');

  const Kind(this.label);
  final String label;
}

class ServiceItem {
  final Kind kind;
  String label;
  String person;
  String details;
  int? hymn;
  bool skipped;
  bool completed;
  ServiceItem(
    this.kind,
    this.label, {
    this.person = '',
    this.details = '',
    this.hymn,
    this.skipped = false,
    this.completed = false,
  });

  factory ServiceItem.fromJson(Map<String, dynamic> data) => ServiceItem(
    Kind.values.byName(data['kind']),
    data['label'],
    person: data['person'],
    details: data['details'],
    hymn: data['hymn'],
    skipped: data['skipped'] ?? false,
    completed: data['completed'] ?? false,
  );

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'label': label,
    'person': person,
    'details': details,
    'hymn': hymn,
    'skipped': skipped,
    'completed': completed,
  };
}

class Service {
  String name;
  final List<ServiceItem> items;
  final bool template;
  // Local calendar day. Only templates and pre-date saves have no date.
  DateTime? date;
  Service(this.name, this.items, {this.template = false, this.date})
    : assert(!template || date == null);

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

  String collectionNumber(ServiceItem item) {
    final n =
        active.where((i) => i.kind == Kind.collection).toList().indexOf(item) +
        1;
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
    ServiceItem(Kind.collection, 'Collection'),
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
    ServiceItem(Kind.collection, 'Collection'),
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

  factory Service.fromJson(Map<String, dynamic> data) => Service(
    data['name'],
    [for (final row in data['items']) ServiceItem.fromJson(row)],
    template: data['template'] ?? false,
    date: data['date'] == null ? null : DateTime.parse(data['date']),
  );
  Map<String, dynamic> toJson() => {
    'name': name,
    'items': items,
    'template': template,
    if (date != null) 'date': date!.toIso8601String().split('T').first,
  };
}
