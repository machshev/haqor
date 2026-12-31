import 'dart:async';

import 'package:flutter/material.dart';

import '../study_workspace_store.dart';
import '../tutor/progress_sync.dart';
import 'appointment_page.dart';
import 'calendar.dart';
import 'duty_page.dart';
import 'import_page.dart';
import 'meeting.dart';
import 'meeting_page.dart';
import 'meeting_ui.dart';
import 'meetings_store.dart';
import 'talk_note_page.dart';

/// The user's duties to come with those of their companions, the programmes of
/// their ecclesias, and their notes on the talks they have heard.
class MeetingsPage extends StatefulWidget {
  const MeetingsPage({super.key, this.studies, this.onOpenStudy, this.now});

  final StudyWorkspaceStore? studies;
  final VoidCallback? onOpenStudy;

  /// Lets tests fix the day.
  final DateTime? now;

  @override
  State<MeetingsPage> createState() => _MeetingsPageState();
}

class _MeetingsPageState extends State<MeetingsPage>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 3, vsync: this)
    ..addListener(() => setState(() {}));
  MeetingsStore? _loaded;
  MeetingsStore get store => _loaded!;
  bool _failed = false;
  String? _slug;
  bool _showPast = false;
  bool _showPastDuties = false;
  String _search = '';

  /// The duties to see alone; empty for them all.
  final _only = <Duty>{};

  /// Whose duties are left out for now: companions, or empty for the user.
  final _hidden = <String>{};

  DateTime get now => widget.now ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    MeetingsStore.load().then(
      (store) {
        if (!mounted) return;
        setState(() => _loaded = store..addListener(_changed));
        if (progressSyncReady) unawaited(syncProgressNow());
      },
      onError: (Object error) {
        debugPrint('meetings: $error');
        if (mounted) setState(() => _failed = true);
      },
    );
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _loaded?.removeListener(_changed);
    _tabs.dispose();
    super.dispose();
  }

  Programme? get _programme =>
      store.programme(_slug ?? '') ?? store.programmes.firstOrNull;

  Future<T?> _push<T>(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<T>(builder: (_) => page));

  Future<void> _import() async {
    final slug = await _push<String>(
      ImportPage(store: store, now: now, programme: _programme),
    );
    if (slug == null || !mounted) return;
    setState(() => _slug = slug);
    _tabs.animateTo(1);
    // A short name is not how a visiting speaker is listed.
    if (store.myNames.every((n) => shortNameOf(n) != null)) await _askWho();
  }

  Future<void> _addMeeting() async {
    var programme = _programme;
    if (programme == null || !programme.editor) {
      final name = await _askText('Add an ecclesia', 'Name of the ecclesia');
      if (name == null || name.isEmpty || !mounted) return;
      await saving(context, () async {
        programme = await store.addProgramme(name);
      }());
      if (!mounted || programme == null) return;
      setState(() => _slug = programme!.slug);
    }
    await _push<bool>(
      MeetingEditPage(store: store, programme: programme!, date: dayOf(now)),
    );
  }

  Future<String?> _askText(String title, String label) {
    var text = '';
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          autofocus: true,
          decoration: fieldLabel(label),
          onChanged: (v) => text = v.trim(),
          onSubmitted: (_) => Navigator.pop(context, text),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, text),
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  /// Ask about the user, or a [companion].
  Future<void> _askWho([Companion? companion]) async {
    final save = await showDialog<Future<void> Function()>(
      context: context,
      builder: (_) => _AboutPerson(store, companion: companion),
    );
    if (save == null || !mounted) return;
    await saving(context, save());
  }

  Future<void> _addCompanion() {
    final taken = {?store.myColour, for (final c in store.companions) c.colour};
    final free = [
      for (var i = 0; i < personColours.length; i++)
        if (!taken.contains(i)) i,
    ];
    return _askWho(
      Companion(
        id: 'companion/${RecordBook.nonce()}',
        name: '',
        colour: free.firstOrNull ?? 0,
      ),
    );
  }

  Future<void> _removeCompanion(Companion companion) async {
    if (await confirmed(
          context,
          title: 'Remove ${companion.name}?',
          detail:
              'The appointments you entered for ${companion.name} are deleted. '
              'Programmes are kept as they are.',
          action: 'Remove',
        ) &&
        mounted) {
      await saving(context, store.removeCompanion(companion.id));
    }
  }

  Future<void> _askTimes(Programme programme) async {
    final times = {...programme.times};
    var week = programme.weekDuties;
    final school = programme.meetings.where(
      (m) => m.kind == MeetingKind.sundaySchool,
    );
    final kinds = {
      for (final kind in [
        MeetingKind.memorial,
        MeetingKind.lecture,
        MeetingKind.bibleClass,
        if (school.any((m) => !const {'am', 'pm'}.contains(m.time)))
          MeetingKind.sundaySchool,
      ])
        kind.name: kind.label,
      if (school.any((m) => m.time == 'am'))
        'sundaySchool.am': 'Sunday school in the morning',
      if (school.any((m) => m.time == 'pm'))
        'sundaySchool.pm': 'Sunday school in the afternoon',
    };
    final save = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Usual times at ${programme.name}'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final MapEntry(key: kind, value: label) in kinds.entries) ...[
              TextFormField(
                initialValue: times[kind],
                decoration: fieldLabel(label, hint: 'e.g. 10:30'),
                onChanged: (v) => times[kind] = v,
              ),
              const SizedBox(height: 12),
            ],
            StatefulBuilder(
              builder: (context, set) => WeekDutiesSwitch(
                value: week,
                onChanged: (v) => set(() => week = v),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (save != true || !mounted) return;
    await saving(
      context,
      store.saveTimes(programme, {
        for (final e in times.entries) e.key: normaliseTime(e.value),
      }, weekDuties: week),
    );
  }

  Future<void> _newNote() => TalkNotePage.open(
    context,
    store,
    TalkNote(
      id: 'note/${RecordBook.nonce()}',
      date: dayOf(now),
      kind: now.weekday == DateTime.sunday
          ? (now.hour < 14 ? MeetingKind.memorial : MeetingKind.lecture)
          : MeetingKind.bibleClass,
    ),
  );

  void _openDuty(Engagement duty) => _push<void>(
    DutyPage(
      store: store,
      dutyKey: duty.key,
      now: now,
      studies: widget.studies,
      onOpenStudy: widget.onOpenStudy,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final loaded = _loaded;
    if (loaded == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Meetings')),
        body: Center(
          child: _failed
              ? const Text('Unable to open the saved meetings.')
              : const CircularProgressIndicator(),
        ),
      );
    }
    final programme = _programme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meetings'),
        actions: [
          PopupMenuButton<VoidCallback>(
            onSelected: (action) => action(),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: _import,
                child: const Text('Import a programme'),
              ),
              if (programme != null && programme.editor)
                PopupMenuItem(
                  value: () => _askTimes(programme),
                  child: Text('Usual times at ${programme.name}'),
                ),
              if (programme != null && !programme.shared)
                PopupMenuItem(
                  value: () async {
                    if (await confirmed(
                          context,
                          title: 'Remove ${programme.name}?',
                          detail:
                              'Its programme is only on this device. Your '
                              'notes and talks are kept.',
                          action: 'Remove',
                        ) &&
                        context.mounted) {
                      await saving(
                        context,
                        store.removeProgramme(programme.slug),
                      );
                    }
                  },
                  child: Text('Remove ${programme.name}'),
                ),
              PopupMenuItem(
                value: () => exportCalendar(context, store.upcoming(now)),
                child: const Text('Add my duties to a calendar'),
              ),
              PopupMenuItem(value: _askWho, child: const Text('About me')),
              PopupMenuItem(
                value: _addCompanion,
                child: const Text('Show someone else’s duties'),
              ),
              for (final c in store.companions) ...[
                PopupMenuItem(
                  value: () => _askWho(c),
                  child: Text('About ${c.name}'),
                ),
                PopupMenuItem(
                  value: () => _removeCompanion(c),
                  child: Text('Remove ${c.name}'),
                ),
              ],
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          // They may not fit a narrow phone at a large text size.
          isScrollable: true,
          tabAlignment: TabAlignment.center,
          labelPadding: const EdgeInsets.symmetric(horizontal: 12),
          tabs: const [
            Tab(text: 'Duties'),
            Tab(text: 'Programme'),
            Tab(text: 'Notes'),
          ],
        ),
      ),
      floatingActionButton: switch (_tabs.index) {
        0 => FloatingActionButton.extended(
          onPressed: () => _push<bool>(
            AppointmentPage(
              store: store,
              now: now,
              duty: _only.length == 1 ? _only.single : Duty.speaker,
            ),
          ),
          icon: const Icon(Icons.add),
          label: const Text('Appointment'),
        ),
        1 when programme == null || programme.editor =>
          FloatingActionButton.extended(
            onPressed: _addMeeting,
            icon: const Icon(Icons.add),
            label: const Text('Meeting'),
          ),
        2 => FloatingActionButton.extended(
          onPressed: _newNote,
          icon: const Icon(Icons.edit_note),
          label: const Text('Notes'),
        ),
        _ => null,
      },
      body: TabBarView(
        controller: _tabs,
        children: [_duties(), _programmeTab(), _notes()],
      ),
    );
  }

  Widget _list(List<Widget> children) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 740),
      child: ListView.builder(
        // Clear of the button.
        padding: const EdgeInsets.only(top: 8, bottom: 96),
        itemCount: children.length,
        itemBuilder: (_, i) => children[i],
      ),
    ),
  );

  Widget _empty(String text, {String? action, VoidCallback? onPressed}) =>
      Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(text, textAlign: TextAlign.center),
            if (action != null) ...[
              const SizedBox(height: 12),
              FilledButton.tonal(onPressed: onPressed, child: Text(action)),
            ],
          ],
        ),
      );

  // --- duties -----------------------------------------------------------------

  /// A choice of what to see, in [colour] where it is someone's.
  Widget _filter(
    String label,
    bool selected,
    void Function(bool) onSelected, [
    Color? colour,
  ]) => FilterChip(
    label: Text(label),
    labelStyle: colour == null ? null : TextStyle(color: colour),
    checkmarkColor: colour,
    side: colour == null ? null : BorderSide(color: colour),
    selected: selected,
    onSelected: (on) => setState(() => onSelected(on)),
  );

  Widget _filters(List<Widget> chips) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    child: Wrap(spacing: 8, children: chips),
  );

  /// The colour of [who]'s duties, a [Companion.id] or empty for the user;
  /// null where the user has chosen none.
  Color? _colourOf(String who) {
    final index = who.isEmpty ? store.myColour : store.companion(who)?.colour;
    return index == null ? null : personColour(context, index);
  }

  /// Every duty, with the clear times between them, to plan all else by; or
  /// some alone, as the talks to plan their preparation.
  Widget _duties() {
    final companions = {for (final c in store.companions) c.id: c};
    final theirs = store.household
        .where((e) => companions.isEmpty || !_hidden.contains(e.who))
        .toList();
    final kinds = {..._only, for (final e in theirs) e.duty}.toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    final all = theirs.where((e) => _only.isEmpty || _only.contains(e.duty));
    Widget tile(Engagement e) =>
        _dutyTile(e, companions[e.who]?.name, _colourOf(e.who));
    final today = dayOf(now);
    final coming = all.where((e) => !e.date.isBefore(today)).toList();
    final past = all.where((e) => e.date.isBefore(today)).toList().reversed;
    // The talks of today, to take notes on as they are given.
    final heard = [
      for (final p in store.programmes)
        for (final m in p.meetings)
          if ((_only.isEmpty || _only.contains(Duty.speaker)) &&
              m.date == today &&
              m.person(Duty.speaker).isNotEmpty &&
              !store.isMine(p, m, Duty.speaker.name))
            (p, m),
    ];
    return _list([
      // Whose is which colour, and whose to see.
      if (companions.isNotEmpty)
        _filters([
          for (final (id, name, colour) in [
            ('', 'Me', _colourOf('') ?? Theme.of(context).colorScheme.primary),
            for (final c in companions.values) (c.id, c.name, _colourOf(c.id)),
          ])
            _filter(
              name,
              !_hidden.contains(id),
              (show) => show ? _hidden.remove(id) : _hidden.add(id),
              colour,
            ),
        ]),
      if (kinds.length > 1 || _only.isNotEmpty)
        _filters([
          _filter('Everything', _only.isEmpty, (_) => _only.clear()),
          for (final duty in kinds)
            _filter(
              duty.label,
              _only.contains(duty),
              (on) => on ? _only.add(duty) : _only.remove(duty),
            ),
        ]),
      for (final (p, m) in heard)
        Card(
          child: ListTile(
            leading: const Icon(Icons.edit_note),
            title: Text(
              'Today: ${m.kind == MeetingKind.other ? m.label : m.kind.talk}, '
              '${m.person(Duty.speaker)}',
            ),
            subtitle: Text(
              [
                p.name,
                if (m.subject.isNotEmpty) m.subject,
                'Take notes',
              ].join(' · '),
            ),
            onTap: () => TalkNotePage.openFor(context, store, p, m),
          ),
        ),
      if (store.programmes.isNotEmpty && !store.knowsMe)
        _empty(
          'Say who you are, and your duties are found in the programme.',
          action: 'About me',
          onPressed: _askWho,
        ),
      if (coming.isEmpty)
        _empty(
          '${_only.isEmpty ? 'Nothing' : 'None of these'} coming up. '
          'Add an appointment, or import your ecclesia’s programme.',
          action: store.programmes.isEmpty ? 'Import a programme' : null,
          onPressed: _import,
        ),
      for (final (i, e) in coming.indexed) ...[
        if (_only.isEmpty)
          if (clearBefore(coming, i, today) case (final from, final to)?)
            _clear(from, to),
        if (i == 0 ||
            coming[i - 1].date.month != e.date.month ||
            coming[i - 1].date.year != e.date.year)
          _month(e.date),
        tile(e),
      ],
      if (past.isNotEmpty)
        TextButton(
          onPressed: () => setState(() => _showPastDuties = !_showPastDuties),
          child: Text(_showPastDuties ? 'Hide past duties' : 'Past duties'),
        ),
      if (_showPastDuties)
        for (final e in past) tile(e),
    ]);
  }

  Widget _clear(DateTime from, DateTime to) {
    final colour = Theme.of(context).colorScheme.outline;
    return ListTile(
      dense: true,
      iconColor: colour,
      textColor: colour,
      leading: const Icon(Icons.event_available_outlined),
      title: Text(
        'Clear ${dayLabel(from, now: now)} to ${dayLabel(to, now: now)} · '
        '${daysBetween(from, to) + 1} days',
      ),
    );
  }

  Widget _month(DateTime date) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Text(
      MaterialLocalizations.of(context).formatMonthYear(date),
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
  );

  static IconData _icon(Duty duty) => switch (duty) {
    Duty.speaker => Icons.record_voice_over_outlined,
    Duty.teacher => Icons.school_outlined,
    Duty.opening => Icons.wb_sunny_outlined,
    Duty.presiding => Icons.format_list_numbered,
    Duty.reading => Icons.menu_book_outlined,
    Duty.prayer => Icons.volunteer_activism_outlined,
    Duty.door => Icons.door_front_door_outlined,
    Duty.tech => Icons.settings_input_component_outlined,
    Duty.music => Icons.music_note_outlined,
    Duty.host => Icons.restaurant_outlined,
    Duty.table => Icons.table_restaurant_outlined,
    Duty.cleaning => Icons.cleaning_services_outlined,
    Duty.other => Icons.event_outlined,
  };

  /// A companion's has their [name]; [colour] is whose it is.
  Widget _dutyTile(Engagement e, String? name, Color? colour) {
    final talk = store.talk(e.link.talkId);
    return ListTile(
      shape: colour == null
          ? null
          : Border(left: BorderSide(color: colour, width: 4)),
      iconColor: colour,
      textColor: colour,
      leading: Icon(_icon(e.duty)),
      title: Text([dayLabel(e.date, now: now), ?name, e.label].join(' · ')),
      subtitle: Text(
        [
          untilLabel(e.date, now),
          if (e.time.isNotEmpty) e.time,
          if (e.place.isNotEmpty) e.place,
          if (e.subject.isNotEmpty) e.subject,
          if (e.classToo) Engagement.classTooLabel,
          if (e.others.isNotEmpty) 'listed with ${e.others}',
          if (talk != null && talk.title != e.subject) '“${talk.title}”',
          if (talk != null && e.link.reuse != Reuse.fresh)
            e.link.reuse.label.toLowerCase(),
        ].join(' · '),
      ),
      trailing: e.tentative ? const Chip(label: Text('Not agreed')) : null,
      onTap: () => _openDuty(e),
    );
  }

  // --- programme --------------------------------------------------------------

  Widget _programmeTab() {
    final programme = _programme;
    if (programme == null) {
      return _list([
        _empty(
          'Import your ecclesia’s programme from the table it is sent '
          'out in, or add its meetings one by one.',
          action: 'Import a programme',
          onPressed: _import,
        ),
      ]);
    }
    final today = dayOf(now);
    final meetings = programme.staffed;
    final past = meetings.where((m) => m.date.isBefore(today)).length;
    final shown = _showPast ? meetings : meetings.skip(past).toList();
    final theme = Theme.of(context);
    return _list([
      if (store.programmes.length > 1)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: ChoiceField<String>(
            name: 'Ecclesia',
            value: programme.slug,
            values: [for (final p in store.programmes) p.slug],
            label: (slug) => store.programme(slug)!.name,
            onChanged: (slug) => setState(() => _slug = slug),
          ),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Text(
          '${programme.name} · ${!programme.shared
              ? 'only on this device'
              : programme.editor
              ? 'shared, and you can change it'
              : 'shared'}',
          style: theme.textTheme.bodySmall,
        ),
      ),
      if (past > 0)
        TextButton(
          onPressed: () => setState(() => _showPast = !_showPast),
          child: Text(_showPast ? 'Hide past meetings' : 'Past meetings'),
        ),
      if (shown.isEmpty)
        _empty(
          'No meetings to come.',
          action: programme.editor ? 'Import a programme' : null,
          onPressed: _import,
        ),
      for (final (i, m) in shown.indexed) ...[
        if (i == 0 || shown[i - 1].date != m.date)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(
              dayLabel(m.date, now: now),
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        _meetingTile(programme, m),
      ],
    ]);
  }

  Widget _meetingTile(Programme programme, Meeting m) {
    final speaker = m.person(Duty.speaker);
    final time = programme.timeOf(m);
    // Each duty once for each of us, in the order of the icons' own.
    Map<Duty, String> dutiesOf(String who) => {
      for (final duty in Duty.values)
        for (final role in m.people.keys)
          if (Duty.of(role) == duty &&
              store.isMine(programme, m, role, who: who))
            duty: Duty.labelOf(role),
    };
    final icons = [
      for (final (who, name, duties) in [
        ('', 'Me', dutiesOf('')),
        for (final c in store.companions) (c.id, c.name, dutiesOf(c.id)),
      ])
        for (final MapEntry(key: duty, value: label) in duties.entries)
          Tooltip(
            message: '$name: $label',
            child: Icon(
              _icon(duty),
              color: _colourOf(who) ?? Theme.of(context).colorScheme.primary,
            ),
          ),
      if (store.note(TalkNote.idFor(programme.slug, m)) != null)
        const Icon(Icons.sticky_note_2_outlined),
    ];
    return ListTile(
      title: Text([m.label, if (speaker.isNotEmpty) speaker].join(' · ')),
      subtitle: Text(
        [
          if (time.isNotEmpty) time,
          if (m.subject.isNotEmpty) m.subject,
          ...m.duties,
          if (m.note.isNotEmpty) m.note,
        ].join(' · '),
      ),
      trailing: icons.isEmpty
          ? null
          // However many there are, the words keep most of the width.
          : ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 84),
              child: Wrap(spacing: 4, runSpacing: 4, children: icons),
            ),
      onTap: () => _openMeeting(programme, m),
    );
  }

  Future<void> _openMeeting(Programme programme, Meeting m) async {
    final listed = store.household.where(
      (e) => e.programme == programme.slug && e.meeting?.id == m.id,
    );
    final noted = store.note(TalkNote.idFor(programme.slug, m)) != null;
    final action = await showModalBottomSheet<VoidCallback>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        Widget item(
          IconData icon,
          String label,
          VoidCallback action, [
          Color? colour,
        ]) => ListTile(
          iconColor: colour,
          textColor: colour,
          leading: Icon(icon),
          title: Text(label),
          onTap: () => Navigator.pop(context, action),
        );
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: Text(
                    '${m.label} · ${dayLabel(m.date, now: now)}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  subtitle: m.subject.isEmpty ? null : Text(m.subject),
                ),
                for (final e in listed)
                  item(
                    _icon(e.duty),
                    '${store.companion(e.who)?.name ?? 'My duty'}: ${e.label}',
                    () => _openDuty(e),
                    _colourOf(e.who),
                  ),
                item(
                  Icons.edit_note,
                  noted ? 'My notes on this talk' : 'Take notes on this talk',
                  () => TalkNotePage.openFor(this.context, store, programme, m),
                ),
                if (programme.editor) ...[
                  item(Icons.edit_outlined, 'Edit meeting', () {
                    _push<bool>(
                      MeetingEditPage(
                        store: store,
                        programme: programme,
                        date: m.date,
                        // As written, without the week's duties.
                        existing: programme.meeting(m.id),
                      ),
                    );
                  }),
                  item(Icons.delete_outline, 'Delete meeting', () async {
                    if (await confirmed(
                          this.context,
                          title:
                              'Delete ${m.label}, ${dayLabel(m.date, now: now)}?',
                          detail: programme.shared
                              ? 'It is taken out for every member of '
                                    '${programme.name}.'
                              : null,
                          action: 'Delete',
                        ) &&
                        mounted) {
                      await saving(
                        this.context,
                        store.removeMeeting(programme, m),
                      );
                    }
                  }),
                ],
              ],
            ),
          ),
        );
      },
    );
    if (mounted) action?.call();
  }

  // --- notes ------------------------------------------------------------------

  Widget _notes() {
    final notes = store.notes;
    final wanted = _search.trim().toLowerCase();
    final shown = notes.where(
      (n) => [
        n.speaker,
        n.subject,
        n.place,
        n.text,
      ].any((s) => s.toLowerCase().contains(wanted)),
    );
    return _list([
      if (notes.isEmpty)
        _empty(
          'Notes you take while listening are kept here, each with its '
          'talk. Only you can see them.',
        )
      else
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            decoration: fieldLabel('Search notes, speakers and subjects'),
            onChanged: (v) => setState(() => _search = v),
          ),
        ),
      if (notes.isNotEmpty && shown.isEmpty) _empty('No notes match.'),
      for (final n in shown)
        ListTile(
          title: Text(
            [
              if (n.subject.isNotEmpty) n.subject else n.kind.talk,
              if (n.speaker.isNotEmpty) n.speaker,
            ].join(' · '),
          ),
          subtitle: Text(
            [
              dayLabel(n.date, now: now),
              if (n.place.isNotEmpty) n.place,
              n.text.replaceAll(RegExp(r'\s+'), ' ').trim(),
            ].where((s) => s.isNotEmpty).join(' · '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          onTap: () => TalkNotePage.open(context, store, n),
        ),
    ]);
  }
}

/// Who the user is, or a [companion]: their full name, and what each rota
/// calls them.
class _AboutPerson extends StatefulWidget {
  const _AboutPerson(this.store, {this.companion});

  final MeetingsStore store;
  final Companion? companion;

  @override
  State<_AboutPerson> createState() => _AboutPersonState();
}

class _AboutPersonState extends State<_AboutPerson> {
  MeetingsStore get store => widget.store;
  Companion? get companion => widget.companion;
  String get _who => companion?.id ?? '';
  static bool _short(String name) => shortNameOf(name) != null;

  late final _names = store.namesOf(_who);
  late final _everywhere = _names.where(_short).toList();
  late final _name = TextEditingController(
    text: _names.where((n) => !_short(n)).join(' / '),
  );
  late final _called = TextEditingController(text: companion?.name);

  /// Null for the page's own colour, which only the user may have.
  late int? _colour = companion == null ? store.myColour : companion!.colour;
  late final _days = TextEditingController(text: '${store.preparationDays}');

  /// The rotas that list people by short names, with their meetings.
  late final _rotas = {
    for (final p in store.programmes)
      for (final rota in Rota.values)
        if (p.meetings.where((m) => m.kind.rota == rota).toList()
            case final meetings
            when shortNamesIn(meetings).isNotEmpty ||
                store.listedAs(p.slug, rota, who: _who).isNotEmpty)
          (p, rota): meetings,
  };
  late final _listed = {
    for (final MapEntry(key: (p, rota), value: meetings) in _rotas.entries)
      (p, rota): TextEditingController(
        text: {
          ...store.listedAs(p.slug, rota, who: _who),
          ..._foundIn(meetings),
        }.join(', '),
      ),
  };

  /// The short names once kept for every programme that [meetings] use: the
  /// initials where there are some, as "Peter" may there be another Peter.
  Iterable<String> _foundIn(List<Meeting> meetings) {
    final used = shortNamesIn(meetings).map(shortNameOf).toSet();
    final mine = _everywhere.where((n) => used.contains(shortNameOf(n)));
    final initials = mine.where((n) => initialsOf(n) != null);
    return initials.isEmpty ? mine : initials;
  }

  @override
  void dispose() {
    for (final c in [_name, _called, _days, ..._listed.values]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() {
    final names = {
      ...namesFrom(_name.text),
      // With no rota to put them to, they are kept as they were.
      if (_rotas.isEmpty) ..._everywhere,
    }.toList();
    final listed = {
      for (final MapEntry(key: (p, rota), value: text) in _listed.entries)
        (p.slug, rota): namesFrom(text.text),
    };
    return companion == null
        ? store.saveMe(
            names: names,
            listed: listed,
            preparationDays: int.tryParse(_days.text.trim())?.clamp(0, 365),
            colour: _colour ?? -1,
          )
        : store.saveCompanion(
            Companion(
              id: _who,
              name: _called.text.trim(),
              names: names,
              colour: _colour ?? 0,
            ),
            listed: listed,
          );
  }

  Widget _rota(Programme programme, Rota rota) {
    final meetings = _rotas[(programme, rota)]!;
    final text = _listed[(programme, rota)]!;
    final names = namesFrom(text.text);
    final count = meetings
        .where(
          (m) => m.people.values.any(
            (cell) => names.any((name) => namesPerson(cell, name)),
          ),
        )
        .length;
    final likely = likelyShortName(
      namesFrom(_name.text),
      shortNamesIn(meetings),
    );
    return TextField(
      controller: text,
      decoration: fieldLabel(
        store.programmes.length == 1
            ? rota.label
            : '${programme.name}, ${rota.label}',
        hint: likely.isEmpty ? null : 'Perhaps $likely',
        helper: names.isEmpty
            ? 'Found by full name only'
            : count == 0
            ? 'Not listed there'
            : 'Listed at $count ${count == 1 ? 'meeting' : 'meetings'}',
      ),
      onChanged: (_) => setState(() {}),
    );
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 16);
    final companion = this.companion;
    return AlertDialog(
      title: Text(
        companion == null
            ? 'About me'
            : companion.name.isEmpty
            ? 'Show someone else’s duties'
            : 'About ${companion.name}',
      ),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (companion != null) ...[
            TextField(
              controller: _called,
              textCapitalization: TextCapitalization.words,
              decoration: fieldLabel('What I call them'),
              onChanged: (_) => setState(() {}),
            ),
            gap,
          ],
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: fieldLabel(
              companion == null ? 'My full name' : 'Their full name',
              helper: 'Looked for in every programme, and as “D Smith” too.',
            ),
            onChanged: (_) => setState(() {}),
          ),
          if (_rotas.isNotEmpty) ...[
            gap,
            Text(
              'The initials or short name each programme lists '
              '${companion == null ? 'me' : 'them'} by, with a '
              'comma between if there are several:',
            ),
          ],
          for (final (programme, rota) in _rotas.keys) ...[
            gap,
            _rota(programme, rota),
          ],
          gap,
          if (companion == null) ...[
            TextField(
              controller: _days,
              keyboardType: TextInputType.number,
              decoration: fieldLabel('Days I like to prepare a new talk'),
            ),
            gap,
          ],
          Text(companion == null ? 'My colour' : 'Their colour'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (companion == null)
                ChoiceChip(
                  label: const Text('Plain'),
                  selected: _colour == null,
                  onSelected: (_) => setState(() => _colour = null),
                ),
              for (final (i, (name, _)) in personColours.indexed)
                ChoiceChip(
                  label: Text(name),
                  labelStyle: TextStyle(color: personColour(context, i)),
                  checkmarkColor: personColour(context, i),
                  side: BorderSide(color: personColour(context, i)),
                  selected: _colour == i,
                  onSelected: (_) => setState(() => _colour = i),
                ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: companion != null && _called.text.trim().isEmpty
              ? null
              : () => Navigator.pop(context, _save),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
