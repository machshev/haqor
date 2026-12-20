import 'package:flutter/material.dart';

import 'service.dart';

class MeetingChecks extends StatelessWidget {
  const MeetingChecks({
    super.key,
    required this.service,
    required this.change,
    required this.openPrepare,
    required this.openRoles,
    required this.openMeeting,
  });

  final Service service;
  final VoidCallback openPrepare;
  final VoidCallback openRoles;
  final VoidCallback openMeeting;
  final ValueChanged<VoidCallback> change;

  @override
  Widget build(BuildContext context) {
    final items = service.active;
    final missing = service.missingPreparation.toList();
    final hymns = items.where((i) => i.kind == Kind.hymn).toList();
    final roles = service.roles;
    final readings = roles.where((i) => i.kind == Kind.reading);
    final needed = roles.where((i) => !i.roleFilled).length;
    final theme = Theme.of(context);

    Widget heading(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Text(title, style: theme.textTheme.titleMedium),
    );

    return DefaultTabController(
      length: 2,
      initialIndex: service.meetingComplete ? 1 : 0,
      child: Column(
        children: [
          const TabBar(
            tabs: [
              Tab(text: 'Before meeting'),
              Tab(text: 'After meeting'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                Column(
                  children: [
                    Expanded(
                      child: ListView(
                        children: [
                          if (missing.isNotEmpty)
                            ListTile(
                              leading: Icon(
                                Icons.error_outline,
                                color: theme.colorScheme.error,
                              ),
                              title: const Text('Missing in Prepare'),
                              subtitle: Text(missing.join('\n')),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: openPrepare,
                            ),
                          if (roles.isNotEmpty)
                            CheckboxListTile(
                              value: needed == 0,
                              title: Text(
                                'Volunteers · ${roles.length - needed}/${roles.length}',
                              ),
                              secondary: needed == 0
                                  ? null
                                  : const Icon(Icons.chevron_right),
                              onChanged: needed == 0
                                  ? null
                                  : (_) => openRoles(),
                            ),
                          if (hymns.isNotEmpty) ...[
                            heading('Put up hymn numbers'),
                            _hymnBoard(hymns),
                            CheckboxListTile(
                              title: const Text(
                                'Check the organist is happy with the hymns',
                              ),
                              value: service.organistConfirmed,
                              onChanged: hymns.any((i) => i.hymn == null)
                                  ? null
                                  : (v) => change(
                                      () => service.organistConfirmed = v!,
                                    ),
                            ),
                          ],
                          if (service.memorial) ...[
                            heading('Memorial meeting'),
                            CheckboxListTile(
                              title: const Text('Check the bread is out'),
                              value: service.breadOut,
                              onChanged: (v) =>
                                  change(() => service.breadOut = v!),
                            ),
                            CheckboxListTile(
                              title: const Text('Check the wine is out'),
                              value: service.wineOut,
                              onChanged: (v) =>
                                  change(() => service.wineOut = v!),
                            ),
                          ],
                          heading('Lectern Bible'),
                          CheckboxListTile(
                            title: const Text('Put out the lectern Bible'),
                            value: service.bibleOut,
                            onChanged: (v) =>
                                change(() => service.bibleOut = v!),
                          ),
                          for (final reading in readings)
                            CheckboxListTile(
                              title: Text('Bookmark · ${reading.label}'),
                              subtitle: Text(
                                service.passage(reading).trim().isEmpty
                                    ? 'Choose a passage in Prepare'
                                    : service.passage(reading),
                              ),
                              value: reading.bookmarked,
                              onChanged: service.passage(reading).trim().isEmpty
                                  ? null
                                  : (v) =>
                                        change(() => reading.bookmarked = v!),
                            ),
                        ],
                      ),
                    ),
                    if (!service.meetingStarted &&
                        service.checksComplete &&
                        items.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: FilledButton.icon(
                          onPressed: openMeeting,
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Start meeting'),
                        ),
                      ),
                  ],
                ),
                ListView(
                  children: [
                    heading('Clear up'),
                    if (hymns.isNotEmpty)
                      CheckboxListTile(
                        title: const Text('Put away the hymn numbers'),
                        subtitle: Text(
                          hymns.map((i) => i.hymn ?? '—').join(' · '),
                        ),
                        value: service.numbersAway,
                        onChanged: (v) =>
                            change(() => service.numbersAway = v!),
                      )
                    else
                      const ListTile(
                        title: Text('No hymn numbers to put away.'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _hymnBoard(List<ServiceItem> hymns) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 290),
      child: Material(
        color: const Color(0xff173b32),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: Color(0xffb9995d), width: 3),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'HYMNS',
                style: TextStyle(
                  color: Colors.white,
                  letterSpacing: 4,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            for (final hymn in hymns) ...[
              const Divider(height: 1, color: Colors.white38),
              CheckboxListTile(
                value: hymn.hymnPosted,
                side: const BorderSide(color: Colors.white70, width: 2),
                activeColor: Colors.white,
                checkColor: const Color(0xff173b32),
                secondary: const SizedBox(width: 48),
                title: Text(
                  hymn.hymn?.toString() ?? '—',
                  semanticsLabel: '${hymn.label} · ${hymn.hymn ?? "Not set"}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 34,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 3,
                  ),
                ),
                onChanged: hymn.hymn == null
                    ? null
                    : (v) => change(() => hymn.hymnPosted = v!),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
