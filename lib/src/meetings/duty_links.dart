import '../christadelphian_readings.dart';
import '../presiding/presiding_store.dart';
import '../presiding/service.dart';
import '../study_workspace.dart';
import '../study_workspace_store.dart';
import 'meeting.dart';
import 'meeting_ui.dart';
import 'meetings_store.dart';

/// Choose, in Presiding, the order of service for [duty]: the one made for it
/// before, or a new one from the template for its kind of meeting. What the
/// programme knows is written where the order is still blank.
Future<void> selectOrderOfService(MeetingsStore store, Engagement duty) async {
  final presiding = await PresidingStore.load();
  final name = duty.place.isEmpty
      ? duty.meetingLabel
      : '${duty.meetingLabel}, ${duty.place}';
  var service = presiding.serviceOf(duty.link.serviceId);
  service ??= presiding.services
      .where((s) => !s.template && s.date == duty.date && s.name == name)
      .firstOrNull;
  if (service == null) {
    service = _template(presiding, duty).fresh(name, date: duty.date);
    presiding.services.add(service);
  }
  _fill(service, store, duty);
  presiding.selected = presiding.services.indexOf(service);
  presiding.capture();
  if (!await presiding.save()) {
    throw StateError('Could not save the order of service');
  }
  await store.saveLink(
    duty.key,
    duty.link.copyWith(serviceId: presiding.idOf(service)),
  );
}

Service _template(PresidingStore presiding, Engagement duty) {
  bool fits(Service s) => switch (duty.kind) {
    MeetingKind.memorial => s.memorial,
    MeetingKind.lecture =>
      !s.memorial && s.name.toLowerCase().contains('lecture'),
    MeetingKind.bibleClass =>
      !s.memorial && s.name.toLowerCase().contains('class'),
    MeetingKind.sundaySchool || MeetingKind.other => false,
  };
  final fitting = presiding.services.where((s) => s.template && fits(s));
  final place = duty.place.toLowerCase();
  return fitting
          .where(
            (s) => place.isNotEmpty && s.name.toLowerCase().contains(place),
          )
          .firstOrNull ??
      fitting.firstOrNull ??
      Service.templates().where(fits).firstOrNull ??
      Service.templates().last;
}

void _fill(Service service, MeetingsStore store, Engagement duty) {
  final meeting = duty.meeting;
  final speaker = meeting?.person(Duty.speaker) ?? '';
  final next = store.following(duty.programme, duty.kind, duty.date);
  for (final item in service.items) {
    void blank({String person = '', String details = ''}) {
      if (item.person.trim().isEmpty) item.person = person;
      if (item.details.trim().isEmpty) item.details = details;
    }

    final causes = meeting?.collections ?? const [];
    if (item.kind == Kind.collection &&
        causes.isNotEmpty &&
        item.collections.every((c) => c.cause.trim().isEmpty)) {
      while (item.collections.length < causes.length) {
        item.collections.add(CollectionCause());
      }
      // Those the programme does not list are not taken that day.
      for (final (i, c) in item.collections.indexed) {
        c.enabled = i < causes.length;
        if (c.enabled) c.cause = causes[i];
      }
    } else if (item.kind == Kind.lectureAnnouncements && next != null) {
      blank(person: next.person(Duty.speaker), details: next.subject);
    } else if (item.kind == Kind.other &&
        const {
          'exhortation',
          'lecture',
          'bible study',
          'bible class',
        }.contains(item.label.trim().toLowerCase())) {
      // Free text shows only its details as the meeting goes on.
      blank(
        details: [speaker, duty.subject].where((s) => s.isNotEmpty).join(' · '),
      );
    }
  }
}

/// Prepare [duty]'s talk in the study [workspace] already there; null is in
/// none, the study itself being kept. Without a talk yet it is given the one
/// prepared there, or a new one.
Future<void> linkStudy(
  MeetingsStore store,
  Engagement duty,
  StudyWorkspace? workspace,
) async {
  final talk = store.talk(duty.link.talkId);
  if (talk != null) {
    await store.saveTalk(talk.copyWith(studyId: workspace?.id ?? ''));
    return;
  }
  if (workspace == null) return;
  var prepared = store.talks
      .where((t) => t.studyId == workspace.id)
      .firstOrNull;
  final given = prepared != null && store.given(prepared.id).isNotEmpty;
  if (prepared == null) {
    prepared = Talk(
      id: 'talk/${RecordBook.nonce()}',
      title: duty.subject.isNotEmpty ? duty.subject : workspace.name,
      studyId: workspace.id,
    );
    await store.saveTalk(prepared);
  }
  await store.saveLink(
    duty.key,
    duty.link.copyWith(
      talkId: prepared.id,
      reuse: given ? Reuse.same : Reuse.fresh,
    ),
  );
}

/// Open the study [duty]'s talk is prepared in, making the talk and the study
/// where there are none yet. An exhortation's begins with the day's readings.
Future<void> openStudyFor(
  MeetingsStore store,
  StudyWorkspaceStore studies,
  Engagement duty,
) async {
  var talk = store.talk(duty.link.talkId);
  if (talk == null) {
    talk = Talk(
      id: 'talk/${RecordBook.nonce()}',
      title: duty.subject.isNotEmpty
          ? duty.subject
          : '${duty.label} ${dayLabel(duty.date, now: DateTime(0))}',
    );
    await store.saveTalk(talk);
    await store.saveLink(duty.key, duty.link.copyWith(talkId: talk.id));
  }
  final studyId = talk.studyId;
  if (studies.workspaces.any((w) => w.id == studyId)) {
    await studies.select(studyId);
    return;
  }
  var workspace = StudyWorkspace(
    id: DateTime.now().microsecondsSinceEpoch.toString(),
    name: talk.title,
  );
  if (duty.kind == MeetingKind.memorial) {
    for (final reading in christadelphianReadingsFor(duty.date)) {
      workspace = workspace.putPassage(
        StudyPassage(
          bookIndex: reading.bookIndex,
          chapter: reading.chapter,
          verse: reading.verse ?? 1,
          wholeChapter: reading.verse == null,
          note: 'Reading for the day: ${reading.reference}',
          highlightEnabled: false,
        ),
      );
    }
  }
  await studies.add(workspace);
  await store.saveTalk(talk.copyWith(studyId: workspace.id));
}
