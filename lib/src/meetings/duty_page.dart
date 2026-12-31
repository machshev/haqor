import 'package:flutter/material.dart';

import '../presiding/presiding_page.dart';
import '../study_workspace_store.dart';
import 'appointment_page.dart';
import 'duty_links.dart';
import 'meeting.dart';
import 'meeting_ui.dart';
import 'meetings_store.dart';

/// One of the user's duties, and what there is to do for it: its talk and
/// study, or its order of service.
class DutyPage extends StatelessWidget {
  const DutyPage({
    super.key,
    required this.store,
    required this.dutyKey,
    required this.now,
    this.studies,
    this.onOpenStudy,
  });

  final MeetingsStore store;
  final String dutyKey;
  final DateTime now;
  final StudyWorkspaceStore? studies;

  /// Show the active study, leaving these pages.
  final VoidCallback? onOpenStudy;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([store, studies]),
    builder: (context, _) {
      final duty = store.household.where((e) => e.key == dutyKey).firstOrNull;
      if (duty == null) {
        // Deleted, or given to someone else by a sync.
        return Scaffold(
          appBar: AppBar(),
          body: const Center(child: Text('This duty is no longer listed.')),
        );
      }
      return _page(context, duty);
    },
  );

  Widget _page(BuildContext context, Engagement duty) {
    final theme = Theme.of(context);
    // Someone else's is only to be seen: its preparation is theirs.
    final mine = duty.who.isEmpty;
    final companion = store.companion(duty.who);
    final talk = store.talk(duty.link.talkId);
    final others = store
        .given(duty.link.talkId)
        .where((e) => e.key != duty.key)
        .toList();
    final appointment = duty.appointment;
    final visit = appointment == null ? null : store.sameVisit(appointment);
    final studies = this.studies;
    final study = studies?.workspaces
        .where((w) => w.id == talk?.studyId)
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          companion == null ? duty.label : '${companion.name}: ${duty.label}',
          style: companion == null
              ? null
              : TextStyle(color: companionColour(context, companion.colour)),
        ),
        actions: [
          if (appointment != null)
            IconButton(
              tooltip: 'Edit',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      AppointmentPage(store: store, now: now, existing: duty),
                ),
              ),
            ),
          if (appointment != null)
            PopupMenuButton<String>(
              onSelected: (_) async {
                if (await confirmed(
                      context,
                      title: 'Delete this appointment?',
                      detail: !mine
                          ? null
                          : visit == null
                          ? 'Its talk and study are kept.'
                          : 'Its talk and study are kept, and so is the '
                                '${visit.label.toLowerCase()} that day.',
                      action: 'Delete',
                    ) &&
                    context.mounted) {
                  Navigator.pop(context);
                  await saving(
                    context,
                    store.removeAppointment(appointment.id),
                  );
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
        ],
      ),
      body: FormBody(
        children: [
          Text(
            [
              MaterialLocalizations.of(context).formatFullDate(duty.date),
              if (duty.time.isNotEmpty) duty.time,
            ].join(', '),
            style: theme.textTheme.titleMedium,
          ),
          Text(
            [
              untilLabel(duty.date, now),
              if (duty.place.isNotEmpty) duty.place,
              if (duty.subject.isNotEmpty) duty.subject,
            ].join(' · '),
          ),
          if (duty.classToo)
            const Text('For the whole week: the Bible class too.'),
          if (duty.others.isNotEmpty) Text('Listed with ${duty.others}'),
          if (duty.note.isNotEmpty) Text(duty.note),
          if (duty.tentative && appointment != null)
            Card.outlined(
              margin: EdgeInsets.zero,
              child: ListTile(
                title: const Text('Not yet agreed'),
                subtitle: visit == null
                    ? null
                    : Text('Nor the ${visit.label.toLowerCase()} that day'),
                trailing: FilledButton.tonal(
                  onPressed: () => saving(
                    context,
                    store.saveAppointments([
                      for (final a in [appointment, ?visit?.appointment])
                        (
                          Appointment.fromJson(a.id, {
                            ...a.toJson(),
                            'tentative': false,
                          })!,
                          null,
                        ),
                    ]),
                  ),
                  child: const Text('Agree'),
                ),
              ),
            ),
          if (mine && duty.speaking) ...[
            TalkPicker(
              store: store,
              link: duty.link,
              undecided: talk == null ? duty.subject : '',
              onChanged: (link) =>
                  saving(context, store.saveLink(duty.key, link)),
            ),
            if (others.isNotEmpty)
              Text(
                'Also given: ${others.map((e) => '${e.place.isEmpty ? e.label : e.place} ${dayLabel(e.date, now: now)}').join('; ')}',
              ),
          ],
          if (mine && duty.studied)
            if (studies != null) ...[
              if (studies.workspaces.isNotEmpty)
                ChoiceField<String>(
                  name: 'Study',
                  value: study?.id ?? '',
                  values: ['', for (final w in studies.workspaces) w.id],
                  label: (id) => id.isEmpty
                      ? 'None yet'
                      : studies.workspaces.firstWhere((w) => w.id == id).name,
                  onChanged: (id) => saving(
                    context,
                    linkStudy(
                      store,
                      duty,
                      studies.workspaces.where((w) => w.id == id).firstOrNull,
                    ),
                  ),
                ),
              FilledButton.icon(
                icon: const Icon(Icons.account_tree_outlined),
                label: Text(study == null ? 'Start a new study' : 'Open study'),
                onPressed: () async {
                  if (await saving(
                    context,
                    openStudyFor(store, studies, duty),
                  )) {
                    onOpenStudy?.call();
                  }
                },
              ),
            ],
          if (mine && duty.duty == Duty.presiding)
            FilledButton.icon(
              icon: const Icon(Icons.format_list_numbered),
              label: Text(
                duty.link.serviceId.isEmpty
                    ? 'Prepare order of service'
                    : 'Open order of service',
              ),
              onPressed: () async {
                if (await saving(context, selectOrderOfService(store, duty)) &&
                    context.mounted) {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PresidingPage(),
                    ),
                  );
                }
              },
            ),
        ],
      ),
    );
  }
}
