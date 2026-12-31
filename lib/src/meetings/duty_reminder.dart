import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'meeting.dart';
import 'meeting_ui.dart';
import 'meetings_store.dart';

const _remindedKey = 'meetings.reminded';

/// Duties this near are mentioned when the app is opened.
const _days = 3;

/// What to remind the user of as the app is opened, once a day: null when
/// there is nothing near, or it has been said today.
Future<String?> dutyReminder(DateTime now) async {
  final prefs = await SharedPreferences.getInstance();
  final today = dayKey(now);
  if (prefs.getString(_remindedKey) == today) return null;
  final store = await MeetingsStore.load();
  final near = store
      .upcoming(now)
      .where((e) => !e.tentative && daysBetween(dayOf(now), e.date) <= _days)
      .toList();
  if (near.isEmpty) return null;
  await prefs.setString(_remindedKey, today);
  final first = near.first;
  return [
    '${dayLabel(first.date, now: now)}: ${first.label}',
    if (first.place.isNotEmpty) first.place,
    if (near.length > 1) 'and ${near.length - 1} more',
  ].join(' · ');
}

/// Show [dutyReminder], with [open] to see the duties.
Future<void> remindOfDuties(
  ScaffoldMessengerState messenger,
  VoidCallback open,
) async {
  try {
    final reminder = await dutyReminder(DateTime.now());
    if (reminder == null || !messenger.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(reminder),
        duration: const Duration(seconds: 8),
        action: SnackBarAction(label: 'Meetings', onPressed: open),
      ),
    );
  } catch (error) {
    // A reminder is never worth keeping the reader from opening.
    debugPrint('duty reminder: $error');
  }
}
