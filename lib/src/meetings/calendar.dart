import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart' show ShareParams, SharePlus;

import 'meeting.dart';

/// [duties] as an iCalendar file, for the phone's or computer's own calendar
/// to show and remind of. Each keeps its identity, so exporting again
/// updates it instead of adding a second.
String calendarFile(List<Engagement> duties, {required DateTime now}) {
  String two(int n) => '$n'.padLeft(2, '0');
  String day(DateTime d) => '${d.year}${two(d.month)}${two(d.day)}';
  final utc = now.toUtc();
  final stamp =
      '${day(utc)}T${two(utc.hour)}${two(utc.minute)}${two(utc.second)}Z';
  String text(String s) => s
      .replaceAll(r'\', r'\\')
      .replaceAll(';', r'\;')
      .replaceAll(',', r'\,')
      .replaceAll('\n', r'\n');
  Iterable<String> alarm(int days, String words) => [
    'BEGIN:VALARM',
    'ACTION:DISPLAY',
    'DESCRIPTION:${text(words)}',
    'TRIGGER:-P${days}D',
    'END:VALARM',
  ];

  final lines = [
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//Haqor//Meetings//EN',
    for (final e in duties) ...[
      'BEGIN:VEVENT',
      'UID:${base64Url.encode(utf8.encode(e.key))}@haqor',
      'DTSTAMP:$stamp',
      // No time zone: the hour is the hour wherever the meeting is.
      if (!e.time.contains(':')) ...[
        'DTSTART;VALUE=DATE:${day(e.date)}',
        'DTEND;VALUE=DATE:${day(addDays(e.date, 1))}',
      ] else ...[
        'DTSTART:${day(e.date)}T${e.time.replaceAll(':', '')}00',
        'DURATION:PT1H30M',
      ],
      'SUMMARY:${text('${e.tentative ? 'Asked: ' : ''}${e.label}${const {'am', 'pm'}.contains(e.time) ? ' (${e.time})' : ''}')}',
      if (e.place.isNotEmpty) 'LOCATION:${text(e.place)}',
      if (e.subject.isNotEmpty || e.note.isNotEmpty || e.classToo)
        'DESCRIPTION:${text([e.subject, if (e.classToo) Engagement.classTooLabel, e.note].where((s) => s.isNotEmpty).join('\n'))}',
      if (e.tentative) 'STATUS:TENTATIVE',
      ...alarm(1, e.label),
      if (e.studied) ...alarm(7, 'Prepare: ${e.label}'),
      'END:VEVENT',
    ],
    'END:VCALENDAR',
  ];
  return '${lines.expand(_folded).join('\r\n')}\r\n';
}

/// A line of at most 75 bytes, carried on over lines that begin with a
/// space, no character split.
Iterable<String> _folded(String line) sync* {
  final part = StringBuffer();
  var bytes = 0;
  for (final rune in line.runes) {
    final c = String.fromCharCode(rune);
    final size = utf8.encode(c).length;
    if (bytes + size > 75) {
      yield part.toString();
      part
        ..clear()
        ..write(' ');
      bytes = 1;
    }
    part.write(c);
    bytes += size;
  }
  yield part.toString();
}

/// Hand [duties] to the calendar: through the share sheet on a phone, as a
/// file to open elsewhere.
Future<void> exportCalendar(
  BuildContext context,
  List<Engagement> duties,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final box = context.findRenderObject() as RenderBox?;
  final bytes = Uint8List.fromList(
    utf8.encode(calendarFile(duties, now: DateTime.now())),
  );
  final file = XFile.fromData(
    bytes,
    mimeType: 'text/calendar',
    name: 'haqor-meetings.ics',
  );
  final phone =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  try {
    if (phone) {
      await SharePlus.instance.share(
        ShareParams(
          files: [file],
          fileNameOverrides: const ['haqor-meetings.ics'],
          sharePositionOrigin: box == null || !box.hasSize
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
      return;
    }
    if (kIsWeb) {
      await file.saveTo('haqor-meetings.ics');
      return;
    }
    final to = await getSaveLocation(suggestedName: 'haqor-meetings.ics');
    if (to == null) return;
    await file.saveTo(to.path);
    messenger.showSnackBar(
      SnackBar(content: Text('Saved ${to.path}. Open it to add your duties.')),
    );
  } catch (error) {
    debugPrint('calendar export: $error');
    messenger.showSnackBar(
      const SnackBar(content: Text('Could not export your duties.')),
    );
  }
}
