import 'package:flutter/material.dart';

import 'meeting.dart';
import 'meeting_ui.dart';
import 'meetings_store.dart';

/// Enter an appointment, or change one: open while being asked, so what the
/// date is up against is shown as it is chosen.
class AppointmentPage extends StatefulWidget {
  const AppointmentPage({
    super.key,
    required this.store,
    required this.now,
    this.existing,
  });

  final MeetingsStore store;
  final DateTime now;
  final Engagement? existing;

  @override
  State<AppointmentPage> createState() => _AppointmentPageState();
}

class _AppointmentPageState extends State<AppointmentPage> {
  MeetingsStore get store => widget.store;
  late final Appointment? _was = widget.existing?.appointment;
  late DateTime _date =
      _was?.date ??
      // The Sunday far enough off to prepare for.
      () {
        final from = addDays(dayOf(widget.now), store.preparationDays);
        return addDays(from, (DateTime.sunday - from.weekday) % 7);
      }();
  late Duty _duty = _was?.duty ?? Duty.speaker;
  late MeetingKind _kind = _was?.kind ?? MeetingKind.memorial;
  late bool _tentative = _was?.tentative ?? true;
  late DutyLink _link = widget.existing?.link ?? const DutyLink();
  late final _title = TextEditingController(text: _was?.title);
  late final _place = TextEditingController(text: _was?.place);
  late final _time = TextEditingController(text: _was?.time);
  late final _subject = TextEditingController(text: _was?.subject);
  late final _note = TextEditingController(text: _was?.note);
  final _placeFocus = FocusNode();
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_title, _place, _time, _subject, _note]) {
      c.dispose();
    }
    _placeFocus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final time = normaliseTime(_time.text);
    if (_time.text.trim().isNotEmpty && time.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Write the time as 10:30 or 7.30pm.')),
      );
      return;
    }
    setState(() => _saving = true);
    final saved = await saving(
      context,
      store.saveAppointment(
        Appointment(
          id: _was?.id ?? 'appointment/${RecordBook.nonce()}',
          date: _date,
          kind: _kind,
          duty: _duty,
          title: _kind == MeetingKind.other ? _title.text.trim() : '',
          time: time,
          place: _place.text.trim(),
          subject: _subject.text.trim(),
          note: _note.text.trim(),
          tentative: _tentative,
        ),
        link: _duty == Duty.speaker
            ? _link
            : DutyLink(serviceId: _link.serviceId),
      ),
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
    final speaking = _duty == Duty.speaker;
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
          Row(
            children: [
              Expanded(
                child: ChoiceField(
                  name: 'Duty',
                  value: _duty,
                  values: Duty.values,
                  label: (d) => d.label,
                  onChanged: (d) => setState(() => _duty = d),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ChoiceField(
                  name: 'Meeting',
                  value: _kind,
                  values: MeetingKind.values,
                  label: (k) => speaking ? k.talk : k.label,
                  onChanged: (k) => setState(() => _kind = k),
                ),
              ),
            ],
          ),
          if (_kind == MeetingKind.other)
            TextField(
              controller: _title,
              decoration: fieldLabel('Name', hint: 'e.g. Fraternal'),
            ),
          if (speaking) ...[
            TalkPicker(
              store: store,
              link: _link,
              onChanged: (link) => setState(() => _link = link),
            ),
          ],
          DateField(date: _date, onChanged: (d) => setState(() => _date = d)),
          AvailabilityCard(
            store: store,
            now: widget.now,
            date: _date,
            duty: _duty,
            reuse: speaking ? _link.reuse : Reuse.same,
            except: widget.existing?.key,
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
            _HeardBefore(
              store: store,
              talkId: _link.talkId,
              place: _place.text,
              now: widget.now,
              except: widget.existing?.key,
            ),
          TextField(
            controller: _time,
            decoration: fieldLabel('Time', hint: 'e.g. 10:30'),
          ),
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
            child: const Text('Save appointment'),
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
  });

  final MeetingsStore store;
  final DutyLink link;
  final ValueChanged<DutyLink> onChanged;

  @override
  Widget build(BuildContext context) {
    final talks = store.talks;
    final known = talks.any((t) => t.id == link.talkId) ? link.talkId : '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceField<String>(
          name: 'Talk',
          value: known,
          values: ['', for (final t in talks) t.id, 'new'],
          label: (id) => switch (id) {
            '' => 'Not decided',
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
    this.except,
  });

  final MeetingsStore store;
  final String talkId;
  final String place;
  final DateTime now;
  final String? except;

  @override
  Widget build(BuildContext context) {
    final given = store.given(talkId).where((e) => e.key != except).toList();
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
    this.except,
  });

  final MeetingsStore store;
  final DateTime now;
  final DateTime date;
  final Duty duty;
  final Reuse reuse;
  final String? except;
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
