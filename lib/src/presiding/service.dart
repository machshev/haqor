enum Kind {
  hymn('Hymn'),
  reading('Reading'),
  prayer('Prayer'),
  other('Other');

  const Kind(this.label);
  final String label;
}

class ServiceItem {
  final Kind kind;
  String label;
  String person;
  String details;
  int? hymn;
  ServiceItem(
    this.kind,
    this.label, {
    this.person = '',
    this.details = '',
    this.hymn,
  });

  factory ServiceItem.fromJson(Map<String, dynamic> data) => ServiceItem(
    Kind.values.byName(data['kind']),
    data['label'],
    person: data['person'],
    details: data['details'],
    hymn: data['hymn'],
  );

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'label': label,
    'person': person,
    'details': details,
    'hymn': hymn,
  };
}

class Service {
  String name;
  final List<ServiceItem> items;
  Service(this.name, this.items);

  factory Service.example() => Service('Memorial meeting', [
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
    ServiceItem(Kind.hymn, 'Closing hymn'),
    ServiceItem(Kind.prayer, 'Closing prayer'),
  ]);

  Service fresh(String name) => Service(name, [
    for (final item in items) ServiceItem(item.kind, item.label),
  ]);

  factory Service.fromJson(Map<String, dynamic> data) => Service(data['name'], [
    for (final row in data['items']) ServiceItem.fromJson(row),
  ]);
  Map<String, dynamic> toJson() => {'name': name, 'items': items};
}
