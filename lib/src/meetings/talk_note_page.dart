import 'dart:async';

import 'package:flutter/material.dart';

import '../commentary_links.dart';
import '../element_hub.dart';
import '../element_ref.dart';
import '../widgets/element_preview.dart';
import '../widgets/markdown_note.dart';
import 'meeting.dart';
import 'meeting_ui.dart';
import 'meetings_store.dart';

/// The user's own notes on a talk, written as it is given: kept as they are
/// typed, with the passages they name ready to open.
class TalkNotePage extends StatefulWidget {
  const TalkNotePage({super.key, required this.store, required this.note});

  final MeetingsStore store;

  /// The notes to open: those already kept, or the talk to begin them on.
  final TalkNote note;

  /// Open the notes on [meeting], beginning them where there are none.
  static Future<void> openFor(
    BuildContext context,
    MeetingsStore store,
    Programme programme,
    Meeting meeting,
  ) {
    final id = TalkNote.idFor(programme.slug, meeting);
    return open(
      context,
      store,
      store.note(id) ??
          TalkNote(
            id: id,
            date: meeting.date,
            kind: meeting.kind,
            title: meeting.title,
            speaker: meeting.person(Duty.speaker),
            subject: meeting.subject,
            place: programme.name,
          ),
    );
  }

  static Future<void> open(
    BuildContext context,
    MeetingsStore store,
    TalkNote note,
  ) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => TalkNotePage(store: store, note: note),
    ),
  );

  @override
  State<TalkNotePage> createState() => _TalkNotePageState();
}

class _TalkNotePageState extends State<TalkNotePage>
    with WidgetsBindingObserver {
  late TalkNote _note = widget.note;
  late final _text = TextEditingController(text: _note.text);
  late final _speaker = TextEditingController(text: _note.speaker);
  late final _subject = TextEditingController(text: _note.subject);
  late final _place = TextEditingController(text: _note.place);
  Timer? _pause;
  bool _edited = false;
  bool _deleted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    for (final c in [_text, _speaker, _subject, _place]) {
      c.addListener(_changed);
    }
  }

  void _changed() {
    final now = _note.copyWith(
      text: _text.text,
      speaker: _speaker.text.trim(),
      subject: _subject.text.trim(),
      place: _place.text.trim(),
    );
    // Moving the cursor tells the listener too.
    if (now.text == _note.text &&
        now.speaker == _note.speaker &&
        now.subject == _note.subject &&
        now.place == _note.place) {
      return;
    }
    setState(() => _note = now);
    _edited = true;
    _pause?.cancel();
    _pause = Timer(const Duration(seconds: 1), () => _keep(sync: false));
  }

  /// Kept on this device at each pause, and synced once on leaving: a sync
  /// carries all of the user's progress, too much for every sentence.
  void _keep({required bool sync}) {
    _pause?.cancel();
    if (_deleted || !_edited) return;
    if (sync) _edited = false;
    unawaited(
      widget.store.saveNote(_note, sync: sync).catchError((Object error) {
        debugPrint('talk note: $error');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not save these notes on this device.'),
            ),
          );
        }
      }),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _keep(sync: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Saving tells the pages beneath, which cannot rebuild while this one is
    // being taken down.
    final store = widget.store, note = _note;
    _pause?.cancel();
    if (_edited && !_deleted) {
      scheduleMicrotask(
        () => store.saveNote(note).catchError((Object error) {
          debugPrint('talk note: $error');
        }),
      );
    }
    for (final c in [_text, _speaker, _subject, _place]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _delete() async {
    if (!await confirmed(
      context,
      title: 'Delete these notes?',
      action: 'Delete',
    )) {
      return;
    }
    if (!mounted) return;
    _deleted = true;
    if (await saving(context, widget.store.removeNote(_note.id)) && mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final passages = <String, ElementRef>{
      for (final ref in proseReferences(_note.text))
        if (ElementRef.passage(ref.passage) case final element)
          element.key: element,
    };
    final heading = [
      if (_note.kind == MeetingKind.other && _note.title.isNotEmpty)
        _note.title
      else
        _note.kind.talk,
      dayLabel(_note.date),
    ].join(' · ');
    return Scaffold(
      appBar: AppBar(
        title: Text(heading),
        actions: [
          PopupMenuButton<String>(
            onSelected: (_) => _delete(),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'delete', child: Text('Delete notes')),
            ],
          ),
        ],
      ),
      body: FormBody(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _speaker,
                  decoration: fieldLabel('Speaker'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _place,
                  decoration: fieldLabel('Place'),
                ),
              ),
            ],
          ),
          TextField(controller: _subject, decoration: fieldLabel('Subject')),
          MarkdownNoteField(
            controller: _text,
            label: 'My notes',
            minLines: 12,
            maxLines: 24,
            linkTargets: const [],
          ),
          if (passages.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final element in passages.values)
                  ActionChip(
                    avatar: const Icon(Icons.menu_book_outlined, size: 18),
                    label: Text(element.label),
                    onPressed: () => showElementPreview(
                      context,
                      element,
                      onOpen: elementHub.value?.open,
                    ),
                  ),
              ],
            ),
          Text(
            'Saved as you type. Only you can see these notes.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
