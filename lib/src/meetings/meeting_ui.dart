import 'package:flutter/material.dart';

import 'meeting.dart';

const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// "Sun 10 Jan", with its year where that is not [now]'s.
String dayLabel(DateTime date, {DateTime? now}) =>
    '${_days[date.weekday - 1]} ${date.day} ${_months[date.month - 1]}'
    '${date.year == (now ?? DateTime.now()).year ? '' : ' ${date.year}'}';

/// How far off [date] is: "today", "in 9 days", "in 5 weeks".
String untilLabel(DateTime date, DateTime now) {
  final days = daysBetween(dayOf(now), date);
  return switch (days) {
    0 => 'today',
    1 => 'tomorrow',
    -1 => 'yesterday',
    < 0 => '${-days} days ago',
    < 14 => 'in $days days',
    _ => 'in ${days ~/ 7} weeks',
  };
}

/// The colours a person's duties may be shown in, by [Companion.colour] and
/// the user's own choice.
const personColours = [
  ('Purple', Color(0xFF7B1FA2)),
  ('Blue', Color(0xFF1565C0)),
  ('Orange', Color(0xFFE65100)),
  ('Pink', Color(0xFFC2185B)),
  ('Teal', Color(0xFF00838F)),
  // Kept by place, so new ones go last.
  ('Green', Color(0xFF2E7D32)),
  ('Red', Color(0xFFC62828)),
];

/// The [index]th of [personColours], to be read on the theme's background.
Color personColour(BuildContext context, int index) {
  final brightness = Theme.of(context).brightness;
  final seed = personColours[index % personColours.length].$2;
  // Asked for by every line of a long list.
  return _readable[(seed, brightness)] ??= ColorScheme.fromSeed(
    seedColor: seed,
    brightness: brightness,
    dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
  ).primary;
}

final _readable = <(Color, Brightness), Color>{};

/// Await [save], telling the user if it could not be kept.
Future<bool> saving(BuildContext context, Future<void> save) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  try {
    await save;
    return true;
  } catch (error) {
    debugPrint('meetings: $error');
    messenger?.showSnackBar(
      const SnackBar(content: Text('Could not save changes on this device.')),
    );
    return false;
  }
}

Future<bool> confirmed(
  BuildContext context, {
  required String title,
  String? detail,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: detail == null ? null : Text(detail),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

/// A date, chosen from a calendar.
class DateField extends StatelessWidget {
  const DateField({super.key, required this.date, required this.onChanged});

  final DateTime date;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: const Icon(Icons.calendar_month_outlined),
    title: Text(MaterialLocalizations.of(context).formatFullDate(date)),
    trailing: const Text('Change'),
    onTap: () async {
      final picked = await showDatePicker(
        context: context,
        initialDate: date,
        firstDate: DateTime(1950),
        lastDate: DateTime(2200, 12, 31),
      );
      if (picked != null) onChanged(dayOf(picked));
    },
  );
}

/// A column of fields at a comfortable width, with room below for a button.
class FormBody extends StatelessWidget {
  const FormBody({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 740),
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          itemCount: children.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, i) => children[i],
        ),
      ),
    ),
  );
}

InputDecoration fieldLabel(String label, {String? hint, String? helper}) =>
    InputDecoration(
      border: const OutlineInputBorder(),
      labelText: label,
      hintText: hint,
      helperText: helper,
      helperMaxLines: 3,
    );

/// One of [values], each shown by [label].
class ChoiceField<T> extends StatelessWidget {
  const ChoiceField({
    super.key,
    required this.name,
    required this.value,
    required this.values,
    required this.label,
    required this.onChanged,
  });

  final String name;
  final T value;
  final List<T> values;
  final String Function(T value) label;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => InputDecorator(
    decoration: fieldLabel(name),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<T>(
        isDense: true,
        isExpanded: true,
        value: value,
        items: [
          for (final v in values)
            DropdownMenuItem(
              value: v,
              child: Text(label(v), overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (v) {
          if (v != null || null is T) onChanged(v as T);
        },
      ),
    ),
  );
}

/// Whether an ecclesia's Sunday door and tech rota is for the whole week.
class WeekDutiesSwitch extends StatelessWidget {
  const WeekDutiesSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: const Text('Door and tech are for the whole week'),
    subtitle: const Text('Sunday’s are on for that week’s Bible class too'),
    value: value,
    onChanged: onChanged,
  );
}
