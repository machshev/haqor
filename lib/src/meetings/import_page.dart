import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'meeting.dart';
import 'meeting_ui.dart';
import 'meetings_store.dart';
import 'programme_import.dart';
import 'table_files.dart';

/// Read an ecclesia's programme out of a table, from a file or pasted. How
/// each column was understood is shown and can be put right, with the
/// meetings it makes, before any of it is kept.
class ImportPage extends StatefulWidget {
  const ImportPage({
    super.key,
    required this.store,
    required this.now,
    this.programme,
    this.pickFile,
  });

  final MeetingsStore store;
  final DateTime now;

  /// The programme first offered to import into.
  final Programme? programme;

  /// Lets tests give a file.
  final Future<XFile?> Function()? pickFile;

  @override
  State<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<ImportPage> {
  final _pasted = TextEditingController();
  final _name = TextEditingController();
  List<TextTable> _tables = const [];
  int _table = 0;
  ImportPlan? _plan;
  String? _problem;
  bool _saving = false;

  /// The user's own initials or first name in the table, once chosen: empty for none.
  String? _shortName;

  /// Whether the door and tech are for the week, once chosen.
  bool? _week;
  late final List<Programme> _editable = [
    for (final p in widget.store.programmes)
      if (p.editor) p,
  ];
  late String _into = widget.programme?.editor == true
      ? widget.programme!.slug
      : _editable.firstOrNull?.slug ?? '';

  @override
  void dispose() {
    _pasted.dispose();
    _name.dispose();
    super.dispose();
  }

  void _use(List<TextTable> tables) => setState(() {
    _tables = [
      for (final t in tables)
        if (t.rows.isNotEmpty) t,
    ];
    _table = 0;
    _problem = null;
    _shortName = null;
    _guess();
  });

  void _guess() => _plan = _tables.isEmpty
      ? null
      : ImportPlan.guess(_tables[_table], now: widget.now);

  Future<void> _choose() async {
    try {
      final file = await (widget.pickFile ?? _pick)();
      if (file == null) return;
      final tables = readTables(file.name, await file.readAsBytes());
      if (!mounted) return;
      _use(tables);
      if (_tables.isEmpty) {
        setState(() => _problem = 'There is no table in ${file.name}.');
      }
    } on FormatException catch (error) {
      if (mounted) setState(() => _problem = error.message);
    } catch (error) {
      debugPrint('programme import: $error');
      if (mounted) setState(() => _problem = 'Could not open that file.');
    }
  }

  static Future<XFile?> _pick() => openFile(
    acceptedTypeGroups: [
      // Android offers nothing it cannot match by type, and few files come
      // with a right one, so leave the choice open there.
      if (kIsWeb || defaultTargetPlatform != TargetPlatform.android)
        const XTypeGroup(
          label: 'Tables',
          extensions: tableFileExtensions,
          uniformTypeIdentifiers: [
            'org.openxmlformats.wordprocessingml.document',
            'org.openxmlformats.spreadsheetml.sheet',
            'public.text',
          ],
        ),
    ],
  );

  Set<Rota> _rotas(List<Meeting> meetings) => {
    for (final m in meetings) m.kind.rota,
  };

  /// The names the user is known by in all the rotas of [meetings].
  List<String> _namesIn(List<Meeting> meetings) {
    final slug = _into.isEmpty ? Programme.slugOf(_name.text) : _into;
    final each = [
      for (final rota in _rotas(meetings)) widget.store.namesFor(slug, rota),
    ];
    return each.isEmpty
        ? const []
        : each.first.where((n) => each.every((e) => e.contains(n))).toList();
  }

  /// The short names to ask which is the user's: none where they are known. A
  /// forename known from elsewhere, as from a Sunday school, does not stand for
  /// initials that are likely theirs too.
  List<String> _unknownShortNames(List<Meeting> meetings) {
    final listed = shortNamesIn(meetings);
    final names = _namesIn(meetings);
    final known = names.map(shortNameOf).nonNulls.toSet();
    final mine = listed.where((i) => known.contains(shortNameOf(i))).toList();
    if (mine.isEmpty) return listed;
    if (mine.any((i) => initialsOf(i) != null)) return const [];
    final others = listed.where((i) => !mine.contains(i)).toList();
    return initialsOf(likelyShortName(names, others)) == null
        ? const []
        : others;
  }

  String _mine(List<String> listed) => listed.contains(_shortName)
      ? _shortName!
      : _shortName == null
      ? likelyShortName(widget.store.myNames, listed)
      : '';

  Future<void> _import(List<Meeting> meetings, {bool? week}) async {
    final mine = _mine(_unknownShortNames(meetings));
    setState(() => _saving = true);
    final saved = await saving(context, () async {
      final programme =
          widget.store.programme(_into) ??
          await widget.store.addProgramme(_name.text);
      await widget.store.saveMeetings(programme, [
        for (final m in meetings) programme.meeting(m.id)?.updatedBy(m) ?? m,
      ]);
      if (week != null && week != programme.weekDuties) {
        await widget.store.saveTimes(
          programme,
          programme.times,
          weekDuties: week,
        );
      }
      if (mine.isNotEmpty) {
        await widget.store.saveMe(
          listed: {
            for (final rota in _rotas(meetings))
              (programme.slug, rota): {
                ...widget.store.listedAs(programme.slug, rota),
                mine,
              }.toList(),
          },
        );
      }
    }());
    if (!mounted) return;
    if (saved) {
      Navigator.pop(
        context,
        _into.isEmpty ? Programme.slugOf(_name.text) : _into,
      );
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Import a programme')),
    body: FormBody(
      children: [
        ..._source(context),
        if (_plan case final plan?) ..._review(context, plan),
      ],
    ),
  );

  List<Widget> _source(BuildContext context) => [
    FilledButton.tonalIcon(
      onPressed: _choose,
      icon: const Icon(Icons.file_open_outlined),
      label: const Text('Choose a Word, Excel or CSV file'),
    ),
    TextField(
      controller: _pasted,
      minLines: 2,
      maxLines: 6,
      decoration: fieldLabel(
        'Or paste the table',
        helper:
            'Copy the whole table, headings and all, from the document, '
            'email or web page.',
      ),
      onChanged: (text) => _use([(title: '', rows: tableFromText(text))]),
    ),
    if (_problem case final problem?)
      Text(
        problem,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
  ];

  List<Widget> _review(BuildContext context, ImportPlan plan) {
    final theme = Theme.of(context);
    final table = _tables[_table];
    final read = readProgramme(table.rows, plan);
    final target = widget.store.programme(_into);
    var added = 0, changed = 0;
    for (final m in read.meetings) {
      final old = target?.meeting(m.id);
      if (old == null) {
        added++;
      } else if ('${old.updatedBy(m).toJson()}' != '${old.toJson()}') {
        changed++;
      }
    }
    final shortNames = _unknownShortNames(read.meetings);
    // Asked of a Sunday's table with either; a Bible class's says nothing of it.
    final week =
        plan.sunday &&
            plan.columns.any(
              (c) => c.field == ColumnField.door || c.field == ColumnField.tech,
            )
        ? _week ?? true
        : null;
    final named = _into.isNotEmpty || _name.text.trim().isNotEmpty;
    void set(ImportPlan next) => setState(() => _plan = next);
    return [
      const Divider(),
      if (_tables.length > 1)
        ChoiceField<int>(
          name: 'Table',
          value: _table,
          values: [for (var i = 0; i < _tables.length; i++) i],
          label: (i) => _tables[i].title.isEmpty
              ? 'Table ${i + 1}'
              : _tables[i].title.replaceAll('\n', ' '),
          onChanged: (i) => setState(() {
            _table = i;
            _shortName = null;
            _guess();
          }),
        ),
      ChoiceField<String>(
        name: 'Ecclesia',
        value: _into,
        values: [for (final p in _editable) p.slug, ''],
        label: (slug) =>
            widget.store.programme(slug)?.name ?? 'Another ecclesia…',
        onChanged: (slug) => setState(() => _into = slug),
      ),
      if (_into.isEmpty)
        TextField(
          controller: _name,
          decoration: fieldLabel('Name of the ecclesia'),
          onChanged: (_) => setState(() {}),
        ),
      Text('What each column holds', style: theme.textTheme.titleMedium),
      for (final (x, use) in plan.columns.indexed)
        _column(table, plan, x, use, set),
      Row(
        children: [
          Expanded(
            child: ChoiceField<int>(
              name: 'Year it begins',
              value: plan.year,
              values: {
                for (var y = widget.now.year - 1; y <= widget.now.year + 2; y++)
                  y,
                plan.year,
              }.toList()..sort(),
              label: (y) => '$y',
              onChanged: (y) => set(plan.copyWith(year: y)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ChoiceField<int>(
              name: 'Heading rows',
              value: plan.headerRows,
              values: {
                for (var i = 0; i <= 6 && i <= table.rows.length; i++) i,
                plan.headerRows,
              }.toList()..sort(),
              label: (n) => '$n',
              onChanged: (n) => set(plan.copyWith(headerRows: n)),
            ),
          ),
        ],
      ),
      if (plan.needsKind)
        ChoiceField<MeetingKind?>(
          name: 'Meeting, where the table does not say',
          value: plan.sunday ? null : plan.kind,
          values: const [null, ...MeetingKind.values],
          label: (k) => k?.label ?? 'Sunday: exhortation and lecture',
          onChanged: (k) => set(plan.copyWith(kind: k, sunday: k == null)),
        ),
      if (plan.classByWeek)
        ChoiceField<int?>(
          name: 'Bible class is on',
          value: plan.classWeekday,
          values: const [null, 1, 2, 3, 4, 5, 6, 7],
          label: (d) => d == null
              ? 'the date in its row'
              : const [
                  'Monday',
                  'Tuesday',
                  'Wednesday',
                  'Thursday',
                  'Friday',
                  'Saturday',
                  'Sunday',
                ][d - 1],
          onChanged: (d) => set(plan.copyWith(classWeekday: () => d)),
        ),
      if (week != null)
        WeekDutiesSwitch(
          value: week,
          onChanged: (v) => setState(() => _week = v),
        ),
      if (shortNames.isNotEmpty)
        ChoiceField<String>(
          name: 'My name in this programme',
          value: _mine(shortNames),
          values: ['', ...shortNames],
          label: (i) => i.isEmpty ? 'Not chosen' : i,
          onChanged: (i) => setState(() => _shortName = i),
        ),
      for (final warning in read.warnings.take(8))
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.warning_amber_rounded,
              size: 20,
              color: theme.colorScheme.error,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(warning)),
          ],
        ),
      if (read.warnings.length > 8)
        Text('And ${read.warnings.length - 8} more like these.'),
      Text(
        read.meetings.isEmpty
            ? 'No meetings found. Check which column is the date.'
            : '${read.meetings.length} meetings · $added new'
                  '${changed == 0 ? '' : ' · $changed changed'}',
        style: theme.textTheme.titleMedium,
      ),
      for (final m in read.meetings)
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text('${dayLabel(m.date, now: widget.now)} · ${m.label}'),
          subtitle: Text(
            [
              if (m.person(Duty.speaker) case final who when who.isNotEmpty)
                'Speaking: $who',
              ...m.duties,
              if (m.subject.isNotEmpty) m.subject,
              if (m.note.isNotEmpty) m.note,
            ].join(' · '),
          ),
        ),
      FilledButton(
        onPressed: _saving || !named || read.meetings.isEmpty
            ? null
            : () => _import(read.meetings, week: week),
        child: Text(
          named
              ? 'Import ${read.meetings.length} meetings'
              : 'Name the ecclesia to import',
        ),
      ),
    ];
  }

  Widget _column(
    TextTable table,
    ImportPlan plan,
    int x,
    ColumnUse use,
    ValueChanged<ImportPlan> set,
  ) {
    String at(List<String> row) => x < row.length ? row[x] : '';
    final heading = [
      for (final row in table.rows.take(plan.headerRows))
        if (at(row).isNotEmpty) at(row).replaceAll('\n', ' '),
    ].join(' · ');
    final sample = [
      for (final row in table.rows.skip(plan.headerRows))
        if (at(row).isNotEmpty) at(row).replaceAll('\n', ' '),
    ].take(3).join(', ');
    void replace(ColumnUse next) =>
        set(plan.copyWith(columns: [...plan.columns]..[x] = next));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          heading.isEmpty ? 'Column ${x + 1}' : heading,
          style: Theme.of(context).textTheme.labelLarge,
        ),
        if (sample.isNotEmpty)
          Text(sample, maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: ChoiceField<ColumnField>(
                name: 'Holds',
                value: use.field,
                values: ColumnField.values,
                label: (f) => f.label,
                onChanged: (f) => replace(ColumnUse(f, use.kind)),
              ),
            ),
            if (use.field != ColumnField.ignore &&
                use.field != ColumnField.meeting) ...[
              const SizedBox(width: 12),
              Expanded(
                child: ChoiceField<MeetingKind?>(
                  name: 'For',
                  value: use.kind,
                  values: const [null, ...MeetingKind.values],
                  label: (k) =>
                      k?.label ??
                      (!plan.sunday
                          ? 'The row’s meeting'
                          : switch (ImportPlan.sundayMeeting(use.field)) {
                              null => 'Both meetings',
                              final usual => 'Usual (${usual.label})',
                            }),
                  onChanged: (k) => replace(ColumnUse(use.field, k)),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
