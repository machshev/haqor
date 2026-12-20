import 'package:flutter/material.dart';

import 'service.dart';

class RoleField extends StatelessWidget {
  const RoleField({
    super.key,
    required this.service,
    required this.item,
    required this.last,
    required this.onChanged,
  });

  final Service service;
  final ServiceItem item;
  final bool last;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final filled = item.roleFilled;
    final reading = item.kind == Kind.reading;
    final detail = service.passage(item).trim();
    final passage = reading && detail.isNotEmpty;
    final foreground = filled
        ? colors.onSurfaceVariant
        : colors.onPrimaryContainer;
    final label = passage ? detail : item.label;
    final contextLabel = passage ? item.label : detail;
    final hint = switch (item.kind) {
      Kind.reading => 'Reader',
      Kind.weeklyAnnouncements => 'Announcements by',
      _ => 'Prayer by',
    };

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
      decoration: BoxDecoration(
        color: filled ? colors.surfaceContainer : colors.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      label,
                      style:
                          (passage
                                  ? theme.textTheme.titleLarge
                                  : theme.textTheme.titleMedium)
                              ?.copyWith(
                                color: foreground,
                                fontWeight: filled
                                    ? FontWeight.w500
                                    : FontWeight.bold,
                              ),
                    ),
                    if (contextLabel.isNotEmpty)
                      Text(
                        contextLabel,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: foreground,
                        ),
                      ),
                  ],
                ),
                Semantics(
                  label: '$hint · $label',
                  child: TextFormField(
                    initialValue: item.person,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: foreground,
                    ),
                    textCapitalization: TextCapitalization.words,
                    textInputAction: last
                        ? TextInputAction.done
                        : TextInputAction.next,
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 7),
                      hintText: hint,
                      hintStyle: TextStyle(color: foreground),
                      enabledBorder: InputBorder.none,
                      focusedBorder: const UnderlineInputBorder(),
                    ),
                    onChanged: (value) => onChanged(value.trim()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            filled ? 'Filled' : 'Open',
            style: theme.textTheme.labelMedium?.copyWith(color: foreground),
          ),
        ],
      ),
    );
  }
}
