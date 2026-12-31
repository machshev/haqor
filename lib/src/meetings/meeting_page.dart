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
  late final _people = {
    for (final duty in Duty.values)
      if (duty != Duty.other)
        duty: TextEditingController(text: _was?.person(duty)),
  };

  @override
  void dispose() {
    for (final c in [_title, _time, _subject, _note, ..._people.values]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    void tell(String message) => ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
    final time = normaliseTime(_time.text);
    if (_time.text.trim().isNotEmpty && time.isEmpty) {
      return tell('Write the time as 10:30 or 7.30pm.');
    }
    if (_kind == MeetingKind.other && _title.text.trim().isEmpty) {
      return tell('Name the meeting.');
    }
    final meeting = Meeting(
      date: _date,
      kind: _kind,
      title: _kind == MeetingKind.other ? _title.text.trim() : '',
      time: time,
      subject: _subject.text.trim(),
      note: _note.text.trim(),
      people: {
        ...?_was?.people,
        for (final e in _people.entries) e.key.name: e.value.text.trim(),
      },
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
        TextField(controller: _subject, decoration: fieldLabel('Subject')),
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
