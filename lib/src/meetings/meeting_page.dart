import 'package:flutter/material.dart';

import 'meeting.dart';
import 'meeting_ui.dart';
import 'meetings_store.dart';

/// Write a meeting of a programme, or correct one. Pops true once kept.
class MeetingEditPage extends StatefulWidget {
  const MeetingEditPage({
    super.key,
    required this.store,
    required this.programme,
    required this.date,
    this.existing,
  });

  final MeetingsStore store;
  final Programme programme;

  /// The date a new meeting is first given.
  final DateTime date;
  final Meeting? existing;

  @override
  State<MeetingEditPage> createState() => _MeetingEditPageState();
}

class _MeetingEditPageState extends State<MeetingEditPage> {
  Meeting? get _was => widget.existing;
  late DateTime _date = _was?.date ?? widget.date;
  late MeetingKind _kind = _was?.kind ?? MeetingKind.memorial;
  late final _title = TextEditingController(text: _was?.title);
  late final _time = TextEditingController(text: _was?.time);
  late final _subject = TextEditingController(text: _was?.subject);
  late final _note = TextEditingController(text: _was?.note);
  late final _collections = TextEditingController(
    text: _was?.collections.join(', '),
  );
  late final _people = {
    for (final duty in Duty.values)
      if (duty != Duty.other && duty != Duty.teacher)
        duty: TextEditingController(text: _was?.person(duty)),
  };

  /// Each class of a Sunday school: its name, teacher and lesson.
  late final _classes = [
    for (final c in _was?.classes ?? const <String>[])
      _classFields(c, _was?.people['teacher/$c'], _was?.lessons[c]),
  ];

  static List<TextEditingController> _classFields([
    String? name,
    String? teacher,
    String? lesson,
  ]) => [
    for (final text in [name, teacher, lesson])
      TextEditingController(text: text),
  ];

  @override
  void dispose() {
    for (final c in [
      _title,
      _time,
      _subject,
      _note,
      _collections,
      ..._people.values,
      ..._classes.expand((c) => c),
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    void tell(String message) => ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
    final half = _time.text.trim().toLowerCase();
    final time = const {'am', 'pm'}.contains(half)
        ? half
        : normaliseTime(_time.text);
    if (_time.text.trim().isNotEmpty && time.isEmpty) {
      return tell('Write the time as 10:30 or 7.30pm.');
    }
    if (_kind == MeetingKind.other && _title.text.trim().isEmpty) {
      return tell('Name the meeting.');
    }
    final classes = [
      if (_kind == MeetingKind.sundaySchool)
        for (final fields in _classes)
          if ([for (final f in fields) f.text.trim()] case final texts
              when texts.any((t) => t.isNotEmpty))
            texts,
    ];
    final names = {for (final [name, ...] in classes) name};
    if (names.contains('') || names.length < classes.length) {
      return tell('Give each class a name of its own.');
    }
    final meeting = Meeting(
      date: _date,
      kind: _kind,
      title: _kind == MeetingKind.other ? _title.text.trim() : '',
      time: time,
      subject: _subject.text.trim(),
      note: _note.text.trim(),
      collections: Meeting.collectionsIn(_collections.text),
      people: {
        for (final e in (_was?.people ?? const <String, String>{}).entries)
          if (!e.key.startsWith('teacher/')) e.key: e.value,
        for (final e in _people.entries) e.key.name: e.value.text.trim(),
        for (final [name, teacher, _] in classes) 'teacher/$name': teacher,
      },
      lessons: {for (final [name, _, lesson] in classes) name: lesson},
    );
    if (meeting.id != _was?.id &&
        widget.programme.meeting(meeting.id) != null) {
      return tell('${meeting.label} on ${dayLabel(_date)} is already there.');
    }
    if (await saving(
          context,
          widget.store.saveMeetings(widget.programme, [
            meeting,
          ], replacing: _was),
        ) &&
        mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_was == null ? 'New meeting' : 'Edit meeting'),
      actions: [
        TextButton(onPressed: _save, child: const Text('Save')),
        const SizedBox(width: 8),
      ],
    ),
    body: FormBody(
      children: [
        Text(
          widget.programme.shared
              ? '${widget.programme.name}: changes are shared with its members.'
              : widget.programme.name,
        ),
        DateField(date: _date, onChanged: (d) => setState(() => _date = d)),
        ChoiceField(
          name: 'Meeting',
          value: _kind,
          values: MeetingKind.values,
          label: (k) => k.label,
          onChanged: (k) => setState(() => _kind = k),
        ),
        if (_kind == MeetingKind.other)
          TextField(controller: _title, decoration: fieldLabel('Name')),
        for (final e in _people.entries)
          TextField(
            controller: e.value,
            textCapitalization: TextCapitalization.words,
            decoration: fieldLabel(
              e.key == Duty.speaker ? 'Speaker' : e.key.label,
            ),
          ),
        if (_kind == MeetingKind.sundaySchool) ...[
          for (final [name, teacher, lesson] in _classes) ...[
            TextField(controller: name, decoration: fieldLabel('Class')),
            TextField(
              controller: teacher,
              textCapitalization: TextCapitalization.words,
              decoration: fieldLabel('Its teacher'),
            ),
            TextField(controller: lesson, decoration: fieldLabel('Its lesson')),
          ],
          OutlinedButton.icon(
            onPressed: () => setState(() => _classes.add(_classFields())),
            icon: const Icon(Icons.add),
            label: const Text('Add a class'),
          ),
        ],
        TextField(controller: _subject, decoration: fieldLabel('Subject')),
        TextField(
          controller: _collections,
          decoration: fieldLabel('Collections', hint: 'General, Building'),
        ),
        TextField(
          controller: _time,
          decoration: fieldLabel(
            'Time',
            hint: widget.programme.times[_kind.name] ?? 'e.g. 10:30',
          ),
        ),
        TextField(
          controller: _note,
          minLines: 1,
          maxLines: 5,
          decoration: fieldLabel('Note'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save meeting')),
      ],
    ),
  );
}
