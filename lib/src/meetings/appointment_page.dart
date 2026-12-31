import 'package:flutter/material.dart';

import 'meeting.dart';
import 'meeting_ui.dart';
import 'meetings_store.dart';

/// One talk of the visit being entered, or its only duty.
class _Part {
  _Part([this.was])
    : link = was?.link ?? const DutyLink(),
      time = TextEditingController(text: was?.appointment?.time);

  final Engagement? was;
  DutyLink link;
  final TextEditingController time;
}

/// Enter an appointment, or change one: open while being asked, so what the
/// date is up against is shown as it is chosen.
class AppointmentPage extends StatefulWidget {
  const AppointmentPage({
    super.key,
    required this.store,
    required this.now,
    this.existing,
    this.duty = Duty.speaker,
  });

  final MeetingsStore store;
  final DateTime now;
  final Engagement? existing;

  /// What a new one begins as.
  final Duty duty;

  @override
  State<AppointmentPage> createState() => _AppointmentPageState();
}

class _AppointmentPageState extends State<AppointmentPage> {
  MeetingsStore get store => widget.store;
  late final Appointment? _was = widget.existing?.appointment;

  /// Whose it is: a [Companion.id], or empty for the user's own.
  late String _who = _was?.who ?? '';
  late DateTime _date =
      _was?.date ??
      // The Sunday far enough off to prepare for.
      () {
        final from = addDays(dayOf(widget.now), store.preparationDays);
        return addDays(from, (DateTime.sunday - from.weekday) % 7);
      }();
  late Duty _duty = _was?.duty ?? widget.duty;
  late MeetingKind _kind = _was?.kind ?? MeetingKind.memorial;

  /// Whether both of a Sunday's talks are wanted, as they mostly are. It counts
  /// only while the duty is to speak.
  late bool _whole;
  bool get _both => _whole && _duty == Duty.speaker && _who.isEmpty;

  /// The duty, or the exhortation of both.
  late _Part _part;

  /// The lecture of both.
  late _Part _lecture;
  late bool _tentative = _was?.tentative ?? true;
  late final _title = TextEditingController(text: _was?.title);
  late final _place = TextEditingController(text: _was?.place);
  late final _subject = TextEditingController(text: _was?.subject);
  late final _note = TextEditingController(text: _was?.note);
  final _placeFocus = FocusNode();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final was = _was;
    final visit = was == null ? null : store.sameVisit(was);
    _whole = was == null || visit != null;
    _part = _Part(widget.existing);
    _lecture = _Part(visit);
    if (visit != null && was!.kind == MeetingKind.lecture) _swap();
  }

  void _swap() {
    final part = _part;
    _part = _lecture;
    _lecture = part;
  }

  /// Choose the meeting; null is both of a Sunday's talks.
  void _meet(MeetingKind? kind) => setState(() {
    // What was entered for the lecture stays with the lecture.
    if (kind == null
        ? !_both && _kind == MeetingKind.lecture
        : _both && kind == MeetingKind.lecture) {
      _swap();
    }
    _whole = kind == null;
    _kind = kind ?? MeetingKind.memorial;
  });

  @override
  void dispose() {
    for (final c in [
      _title,
      _place,
      _part.time,
      _lecture.time,
      _subject,
      _note,
    ]) {
      c.dispose();
    }
    _placeFocus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final parts = [
      (_part, _both ? MeetingKind.memorial : _kind),
      if (_both) (_lecture, MeetingKind.lecture),
    ];
    if (parts.any(
      (p) =>
          p.$1.time.text.trim().isNotEmpty &&
          normaliseTime(p.$1.time.text).isEmpty,
    )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Write the time as 10:30 or 7.30pm.')),
      );
      return;
    }
    setState(() => _saving = true);
    // Only the user's own talks are kept here.
    final speaking = _duty == Duty.speaker && _who.isEmpty;
    final spare = _both ? null : _lecture.was?.key;
    final saved = await saving(
      context,
      store.saveAppointments([
        for (final (part, kind) in parts)
          (
            Appointment(
              id:
                  part.was?.key ??
                  (part == _part ? spare : null) ??
                  'appointment/${RecordBook.nonce()}',
              who: _who,
              date: _date,
              kind: kind,
              duty: _duty,
              title: kind == MeetingKind.other ? _title.text.trim() : '',
              time: normaliseTime(part.time.text),
              place: _place.text.trim(),
              // A talk's subject is the talk; one written before there was
              // a talk stands until there is.
              subject: !speaking
                  ? _subject.text.trim()
                  : part.link.talkId.isEmpty
                  ? part.was?.appointment?.subject ?? ''
                  : '',
              note: _note.text.trim(),
              tentative: _tentative,
            ),
            speaking ? part.link : DutyLink(serviceId: part.link.serviceId),
          ),
      ], without: _part.was == null ? null : spare),
    );
    if (!mounted) return;
    if (saved) {
      Navigator.pop(context, true);
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mine = _who.isEmpty;
    final speaking = _duty == Duty.speaker && mine;
    final except = {?_part.was?.key, ?_lecture.was?.key};
    final parts = [_part, if (_both) _lecture];
    // The more there is to prepare, the longer it needs.
    final reuse = parts
        .map((p) => p.link.reuse)
        .reduce((a, b) => a.preparation >= b.preparation ? a : b);
    final places = {
      for (final e in store.engagements)
        if (e.place.isNotEmpty) e.place,
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(_was == null ? 'New appointment' : 'Edit appointment'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: const Text('Save'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: FormBody(
        children: [
          if (store.companions.isNotEmpty)
            ChoiceField<String>(
              name: 'Whose',
              value: _who,
              // One entered stays theirs, whose talk may be tied to it.
              values: [
                if (_was == null || mine) '',
                for (final c in store.companions)
                  if (_was == null || c.id == _who) c.id,
              ],
              label: (id) => store.companion(id)?.name ?? 'Mine',
              onChanged: (id) => setState(() => _who = id),
            ),
          ChoiceField(
            name: 'Duty',
            value: _duty,
            values: Duty.values,
            label: (d) => d.label,
            onChanged: (d) => setState(() => _duty = d),
          ),
          ChoiceField<MeetingKind?>(
            name: 'Meeting',
            value: _both ? null : _kind,
            values: [if (speaking) null, ...MeetingKind.values],
            label: (k) => k == null
                ? 'Exhortation and lecture'
                : _duty == Duty.speaker
                ? k.talk
                : k.label,
            onChanged: _meet,
          ),
          if (_kind == MeetingKind.other)
            TextField(
              controller: _title,
              decoration: fieldLabel('Name', hint: 'e.g. Fraternal'),
            ),
          if (speaking)
            for (final part in parts)
              TalkPicker(
                store: store,
                name: !_both
                    ? 'Talk'
                    : part == _part
                    ? 'Exhortation'
                    : 'Lecture',
                link: part.link,
                undecided: part.was?.appointment?.subject ?? '',
                onChanged: (link) => setState(() => part.link = link),
              ),
          DateField(date: _date, onChanged: (d) => setState(() => _date = d)),
          if (mine)
            AvailabilityCard(
              store: store,
              now: widget.now,
              date: _date,
              duty: _duty,
              reuse: speaking ? reuse : Reuse.same,
              except: except,
              onDate: (d) => setState(() => _date = d),
            ),
          RawAutocomplete<String>(
            textEditingController: _place,
            focusNode: _placeFocus,
            optionsBuilder: (value) => places.where(
              (p) =>
                  p != value.text &&
                  p.toLowerCase().contains(value.text.trim().toLowerCase()),
            ),
            fieldViewBuilder: (_, controller, focus, _) => TextField(
              controller: controller,
              focusNode: focus,
              decoration: fieldLabel('Ecclesia or place'),
              onChanged: (_) => setState(() {}),
            ),
            optionsViewBuilder: (_, select, options) => Align(
              alignment: Alignment.topLeft,
              child: Material(
                elevation: 4,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 400,
                    maxHeight: 200,
                  ),
                  child: ListView(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    children: [
                      for (final option in options)
                        ListTile(
                          title: Text(option),
                          onTap: () {
                            select(option);
                            setState(() {});
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (speaking)
            for (final talkId in {for (final p in parts) p.link.talkId})
              if (store.given(talkId).any((e) => !except.contains(e.key)))
                _HeardBefore(
                  store: store,
                  talkId: talkId,
                  place: _place.text,
                  now: widget.now,
                  except: except,
                ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _part.time,
                  decoration: fieldLabel(
                    _both ? 'Exhortation time' : 'Time',
                    hint: 'e.g. 10:30',
                  ),
                ),
              ),
              if (_both) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _lecture.time,
                    decoration: fieldLabel('Lecture time', hint: 'e.g. 18:00'),
                  ),
                ),
              ],
            ],
          ),
          if (!speaking)
            TextField(controller: _subject, decoration: fieldLabel('Subject')),
          TextField(
            controller: _note,
            minLines: 2,
            maxLines: 6,
            decoration: fieldLabel(
              'Note',
              hint: 'Who asked, travel, lunch arrangements…',
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Not yet agreed'),
            subtitle: const Text('Keep the date while you decide'),
            value: _tentative,
            onChanged: (v) => setState(() => _tentative = v),
          ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_both ? 'Save both' : 'Save appointment'),
          ),
        ],
      ),
    );
  }
}

/// Which talk a duty gives, and how much of it has been given before.
class TalkPicker extends StatelessWidget {
  const TalkPicker({
    super.key,
    required this.store,
    required this.link,
    required this.onChanged,
    this.name = 'Talk',
    this.undecided = '',
  });

  final MeetingsStore store;
  final DutyLink link;
  final String name;

  /// The subject known while no talk is chosen.
  final String undecided;
  final ValueChanged<DutyLink> onChanged;

  @override
  Widget build(BuildContext context) {
    final talks = store.talks;
    final known = talks.any((t) => t.id == link.talkId) ? link.talkId : '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceField<String>(
          name: name,
          value: known,
          values: ['', for (final t in talks) t.id, 'new'],
          label: (id) => switch (id) {
            '' => undecided.isEmpty ? 'Not decided' : undecided,
            'new' => 'Name a new talk…',
            _ => talks.firstWhere((t) => t.id == id).title,
          },
          onChanged: (id) async {
            if (id != 'new') {
              final given = store.given(id).isNotEmpty;
              onChanged(
                link.copyWith(
                  talkId: id,
                  reuse: id.isEmpty || !given
                      ? Reuse.fresh
                      : link.reuse == Reuse.fresh
                      ? Reuse.same
                      : link.reuse,
                ),
              );
              return;
            }
            final title = await _askTitle(context);
            if (title == null || title.isEmpty || !context.mounted) return;
            final talk = Talk(id: 'talk/${RecordBook.nonce()}', title: title);
            if (await saving(context, store.saveTalk(talk))) {
              onChanged(link.copyWith(talkId: talk.id, reuse: Reuse.fresh));
            }
          },
        ),
        if (known.isNotEmpty) ...[
          const SizedBox(height: 12),
          SegmentedButton<Reuse>(
            showSelectedIcon: false,
            segments: [
              for (final r in Reuse.values)
                ButtonSegment(value: r, label: Text(r.label)),
            ],
            selected: {link.reuse},
            onSelectionChanged: (r) =>
                onChanged(link.copyWith(reuse: r.single)),
          ),
        ],
      ],
    );
  }

  static Future<String?> _askTitle(BuildContext context) {
    var title = '';
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New talk'),
        content: TextField(
          autofocus: true,
          decoration: fieldLabel('Title'),
          onChanged: (v) => title = v.trim(),
          onSubmitted: (_) => Navigator.pop(context, title),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, title),
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

/// Where the chosen talk has been given, and a warning where [place] has
/// heard it.
class _HeardBefore extends StatelessWidget {
  const _HeardBefore({
    required this.store,
    required this.talkId,
    required this.place,
    required this.now,
    required this.except,
  });

  final MeetingsStore store;
  final String talkId;
  final String place;
  final DateTime now;
  final Set<String> except;

  @override
  Widget build(BuildContext context) {
    final given = store
        .given(talkId)
        .where((e) => !except.contains(e.key))
        .toList();
    if (given.isEmpty) return const SizedBox.shrink();
    final here = given.where((e) => MeetingsStore.samePlace(e.place, place));
    final theme = Theme.of(context);
    return Text(
      here.isNotEmpty
          ? 'This talk is also down for ${here.first.place} on '
                '${dayLabel(here.first.date, now: now)}.'
          : 'Also given: ${given.map((e) => '${e.place.isEmpty ? e.label : e.place} ${dayLabel(e.date, now: now)}').join('; ')}',
      style: here.isNotEmpty
          ? theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error)
          : theme.textTheme.bodySmall,
    );
  }
}

/// Whether a date is free, what lies either side of it, and the next dates
/// that are clear.
class AvailabilityCard extends StatelessWidget {
  const AvailabilityCard({
    super.key,
    required this.store,
    required this.now,
    required this.date,
    required this.duty,
    required this.reuse,
    required this.onDate,
    this.except = const {},
  });

  final MeetingsStore store;
  final DateTime now;
  final DateTime date;
  final Duty duty;
  final Reuse reuse;
  final Set<String> except;
  final ValueChanged<DateTime> onDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final a = store.availability(
      date,
      now: now,
      duty: duty,
      reuse: reuse,
      except: except,
    );
    String named(Engagement e) => [
      e.label,
      if (e.place.isNotEmpty) e.place,
      dayLabel(e.date, now: now),
      if (e.tentative) 'not yet agreed',
    ].join(' · ');
    String gap(int days) => days < 14 || days % 7 != 0
        ? '$days ${days == 1 ? 'day' : 'days'}'
        : '${days ~/ 7} weeks';
    final (icon, colour, verdict) = a.sameDay.isNotEmpty
        ? (Icons.event_busy, colors.error, 'You have something that day')
        : a.problems.isNotEmpty
        ? (Icons.warning_amber_rounded, colors.error, 'Little time to prepare')
        : a.sameWeek.isNotEmpty
        ? (Icons.event_note, colors.tertiary, 'Something else that week')
        : (Icons.event_available, colors.primary, 'That week is free');
    final from = date.isBefore(dayOf(now)) ? dayOf(now) : date;
    final clear = a.clear && a.weekFree
        ? const <DateTime>[]
        : store.clearDates(
            from,
            date.weekday,
            now: now,
            duty: duty,
            reuse: reuse,
            except: except,
          );
    return Card.outlined(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: colour),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(verdict, style: theme.textTheme.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final p in a.problems)
              Text(p, style: TextStyle(color: colors.error)),
            for (final e in a.sameDay) Text('That day: ${named(e)}'),
            for (final e in a.sameWeek) Text('That week: ${named(e)}'),
            Text(
              a.before == null
                  ? 'No talk before it'
                  : '${gap(a.daysSince!)} after ${named(a.before!)}',
            ),
            Text(
              a.after == null
                  ? 'No talk after it'
                  : '${gap(a.daysUntil!)} before ${named(a.after!)}',
            ),
            if (clear.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Clear dates', style: theme.textTheme.labelLarge),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final d in clear)
                    ActionChip(
                      label: Text(dayLabel(d, now: now)),
                      onPressed: () => onDate(d),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
