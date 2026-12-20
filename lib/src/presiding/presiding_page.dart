import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../bindings/bindings.dart' show GetVerseTexts;
import '../christadelphian_readings.dart';
import '../tutor/progress_sync.dart';
import 'hymns.dart';
import 'meeting_checks.dart';
import 'memorial_reading.dart';
import 'presiding_store.dart';
import 'role_field.dart';
import 'service.dart';
import 'welfare_tab.dart';

enum _Mode {
  edit('Edit', 'Edit order and items'),
  prepare('Prepare', 'Prepare meeting details'),
  welfare('Welfare', 'Welfare announcements'),
  roles('Roles', 'Assign volunteers'),
  checks('Checks', 'Before and after the meeting'),
  view('View', 'View order of service');

  const _Mode(this.label, this.description);
  final String label;
  final String description;
}

class PresidingPage extends StatefulWidget {
  const PresidingPage({super.key, this.sendVerseRequest});
  final ValueChanged<GetVerseTexts>? sendVerseRequest;
  @override
  State<PresidingPage> createState() => _PresidingPageState();
}

class _PresidingPageState extends State<PresidingPage> {
  PresidingStore? _store;
  PresidingStore get store => _store!;
  late final HymnBook book;
  late final Future<void> ready = _load();
  List<Service> get services => store.services;
  int get selected => store.selected;
  set selected(int value) => store.selected = value;
  _Mode mode = _Mode.edit;
  ServiceItem? pickedItem;
  int pickerRevision = 0;
  Service get service => services[selected];
  bool get hasWelfare =>
      service.active.any((item) => item.kind == Kind.welfare);

  void _checkMode() {
    if (service.template || (mode == _Mode.welfare && !hasWelfare)) {
      mode = _Mode.edit;
    }
  }

  Future<void> _load() async {
    final assets = DefaultAssetBundle.of(context);
    book = HymnBook.decode(await assets.loadString('assets/green_hymns.json'));
    final local = await PresidingStore.load();
    if (!mounted) return;
    _store = local;
    store.addListener(_synced);
    if (progressSyncReady) unawaited(syncProgressNow());
  }

  void _synced() {
    if (!mounted) return;
    setState(_checkMode);
  }

  @override
  void dispose() {
    _store?.removeListener(_synced);
    super.dispose();
  }

  Future<void> _change(VoidCallback update) async {
    setState(update);
    try {
      if (store.capture() && progressSyncReady) scheduleProgressSync();
      if (await store.save()) return;
    } catch (_) {
      // Offer to retry with the latest state.
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Could not save changes on this device.'),
          action: SnackBarAction(
            label: 'Retry',
            onPressed: () => _change(() {}),
          ),
        ),
      );
    }
  }

  String _title(Service s) {
    if (s.template) return 'Template · ${s.name}';
    final when = s.date == null
        ? 'Set date'
        : MaterialLocalizations.of(context).formatShortDate(s.date!);
    return '$when · ${s.name}';
  }

  // A sync can replace the open meeting while a dialog is up. Never apply
  // a stale edit (especially a deletion) to the replacement.
  bool _stillEditing(Service original) {
    if (!mounted) return false;
    if (identical(service, original)) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Service changed during sync. Please reopen the item.'),
      ),
    );
    return false;
  }

  Future<void> _manage(String action) async {
    final original = service;
    if (action == 'Delete') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Delete “${_title(service)}”?'),
          content: const Text(
            'This will remove the order and all assignments.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      if (confirmed == true && _stillEditing(original)) {
        _change(() {
          services.removeAt(selected);
          if (services.isEmpty) {
            services.add(Service('New order', [], template: true));
          }
          selected = 0;
        });
      }
      return;
    }
    final rename = action == 'Rename' || action == 'Edit name and date';
    final template = rename
        ? service.template
        : action == 'New template' || action == 'Save as template';
    final copy = [
      'Reuse order',
      'Use template',
      'Save as template',
    ].contains(action);
    var name = rename || copy ? service.name : '';
    var date = template
        ? null
        : (rename ? service.date : null) ?? DateUtils.dateOnly(DateTime.now());
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) {
          final duplicate = services.any(
            (s) =>
                s.template == template &&
                DateUtils.isSameDay(s.date, date) &&
                (!rename || s != service) &&
                s.name.toLowerCase() == name.toLowerCase(),
          );
          return AlertDialog(
            title: Text(action),
            scrollable: true,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (copy && !service.template)
                  const Text(
                    'Keep the full order, including skipped items. Clear names, passages, hymns, notes and collection causes.',
                  ),
                TextFormField(
                  autofocus: name.isEmpty,
                  initialValue: name,
                  decoration: InputDecoration(
                    labelText: template ? 'Template name' : 'Service name',
                    hintText: template
                        ? 'Ecclesia and meeting type'
                        : 'Ecclesia or event',
                    errorText: duplicate
                        ? (template
                              ? 'Name already in use'
                              : 'Already saved for this date')
                        : null,
                  ),
                  onChanged: (v) => refresh(() => name = v.trim()),
                ),
                if (!template)
                  TextButton.icon(
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: Text(
                      MaterialLocalizations.of(ctx).formatFullDate(date!),
                    ),
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: date,
                        firstDate: DateTime(1900),
                        lastDate: DateTime(2200, 12, 31),
                      );
                      if (picked != null && ctx.mounted) {
                        refresh(() => date = picked);
                      }
                    },
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: duplicate || name.isEmpty
                    ? null
                    : () => Navigator.pop(ctx, name),
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
    if (result == null || !_stillEditing(original)) return;
    _change(() {
      if (rename) {
        service.name = result;
        service.date = date;
        return;
      }
      services.add(
        copy
            ? service.fresh(result, template: template, date: date)
            : Service(result, [], template: template, date: date),
      );
      selected = services.length - 1;
    });
  }

  Future<void> _restore() async {
    final original = service;
    final item = await showDialog<ServiceItem>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Restore skipped item'),
        children: [
          for (final item in service.items.where((i) => i.skipped))
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, item),
              child: Text(
                [
                  item.label,
                  if (item.hymn != null) 'Hymn ${item.hymn}',
                  item.details,
                  item.person,
                ].where((s) => s.isNotEmpty).join(' · '),
              ),
            ),
        ],
      ),
    );
    if (item != null && _stillEditing(original)) {
      _change(() => item.skipped = false);
    }
  }

  Future<void> _edit([ServiceItem? item]) async {
    final original = service;
    final next = await showDialog<ServiceItem>(
      context: context,
      builder: (_) => _ItemDialog(item, service.template, service.memorial),
    );
    if (next == null || !_stillEditing(original)) return;
    _change(() {
      if (item == null) {
        service.items.add(next);
      } else if (next.label.isEmpty) {
        service.items.remove(item);
      } else {
        service.items[service.items.indexOf(item)] = next;
      }
    });
  }

  Future<void> _pick(ServiceItem item) async {
    final original = service;
    final number = await Navigator.push<int>(
      context,
      MaterialPageRoute(builder: (_) => _Picker(book, item.hymn)),
    );
    if (number != null && _stillEditing(original)) {
      _change(() {
        item.setHymn(number == 0 ? null : number);
        pickedItem = item;
        pickerRevision++;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Presiding')),
    body: SafeArea(
      child: FutureBuilder<void>(
        future: ready,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to open the saved services or hymn index.'),
            );
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final visible = service.active;
          final skipped = service.items.length - visible.length;
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 740),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: DropdownButton<int>(
                            isExpanded: true,
                            value: selected,
                            items: [
                              for (var i = 0; i < services.length; i++)
                                DropdownMenuItem(
                                  value: i,
                                  child: Text(
                                    _title(services[i]),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (i) {
                              if (i == null) return;
                              _change(() {
                                selected = i;
                                _checkMode();
                              });
                            },
                          ),
                        ),
                        if (mode == _Mode.edit)
                          PopupMenuButton<String>(
                            tooltip: 'Manage services',
                            onSelected: _manage,
                            itemBuilder: (_) => [
                              for (final action in [
                                'New service',
                                'New template',
                                if (!service.template) 'Reuse order',
                                if (!service.template) 'Save as template',
                                service.template
                                    ? 'Rename'
                                    : 'Edit name and date',
                                'Delete',
                              ])
                                PopupMenuItem(
                                  value: action,
                                  child: Text(action),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  if (!service.template)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: SegmentedButton<_Mode>(
                        expandedInsets: EdgeInsets.zero,
                        showSelectedIcon: false,
                        style: SegmentedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                        ),
                        segments: [
                          for (final m in _Mode.values)
                            if (m != _Mode.welfare || hasWelfare)
                              ButtonSegment(
                                value: m,
                                label: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(m.label),
                                ),
                                tooltip: m.description,
                              ),
                        ],
                        selected: {mode},
                        onSelectionChanged: (m) {
                          FocusScope.of(context).unfocus();
                          setState(() => mode = m.single);
                        },
                      ),
                    ),
                  if (mode == _Mode.edit)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              service.template
                                  ? 'Order of service'
                                  : 'Meeting order',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => _edit(),
                            icon: const Icon(Icons.add),
                            label: const Text('Add item'),
                          ),
                        ],
                      ),
                    ),
                  if (service.template)
                    FilledButton.icon(
                      onPressed: () => _manage('Use template'),
                      icon: const Icon(Icons.add),
                      label: const Text('Use template'),
                    ),
                  if (mode == _Mode.edit &&
                      !service.template &&
                      service.date == null)
                    TextButton(
                      onPressed: () => _manage('Edit name and date'),
                      child: const Text('Set date'),
                    ),
                  if (mode == _Mode.edit && skipped > 0)
                    TextButton.icon(
                      onPressed: _restore,
                      icon: const Icon(Icons.undo),
                      label: Text('Skipped ($skipped) · Restore'),
                    ),
                  const Divider(height: 1),
                  Expanded(
                    child: mode != _Mode.edit
                        ? _meeting(visible)
                        : visible.isEmpty
                        ? const Center(
                            child: Text('Add items to build your order.'),
                          )
                        : ReorderableListView.builder(
                            key: ObjectKey(service),
                            buildDefaultDragHandles: false,
                            itemCount: visible.length,
                            onReorderItem: (from, to) => _change(() {
                              service.reorder(from, to);
                            }),
                            itemBuilder: (context, i) => _row(i, visible[i]),
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );

  Widget _meeting(List<ServiceItem> visible) {
    if (mode == _Mode.welfare) {
      return WelfareTab(
        key: ObjectKey(service),
        items: visible.where((i) => i.kind == Kind.welfare).toList(),
        change: _change,
      );
    }
    if (mode == _Mode.checks) {
      return MeetingChecks(
        key: ObjectKey(service),
        service: service,
        change: _change,
        openPrepare: () => setState(() => mode = _Mode.prepare),
        openRoles: () => setState(() => mode = _Mode.roles),
        openMeeting: () => setState(() => mode = _Mode.view),
      );
    }
    final items = switch (mode) {
      _Mode.roles => service.roles,
      _Mode.view => service.runningOrder,
      _Mode.prepare =>
        visible
            .where(
              (item) =>
                  item.kind == Kind.hymn ||
                  item.kind == Kind.introduction ||
                  item.kind == Kind.lectureAnnouncements ||
                  item.kind == Kind.collection ||
                  item.kind == Kind.reading,
            )
            .toList(),
      _ => visible,
    };
    if (items.isEmpty) {
      return Center(
        child: Text(switch (mode) {
          _Mode.prepare => 'No items to prepare in this meeting.',
          _Mode.roles => 'No volunteer roles in this meeting.',
          _ => 'No items in this meeting.',
        }),
      );
    }
    final locked =
        mode == _Mode.view &&
        !service.meetingStarted &&
        !service.checksComplete;
    final steps = items.where((item) => !item.emptyWelfare).toList();
    final next = steps.where((item) => !item.completed).firstOrNull;
    final total = steps.length;
    final done = steps.where((item) => item.completed).length;
    final remaining = items.where((i) => !i.roleFilled).length;
    return Column(
      children: [
        if (locked)
          FilledButton.tonalIcon(
            onPressed: _openChecks,
            icon: const Icon(Icons.lock_outline),
            label: const Text('Complete checks to start'),
          )
        else if (mode == _Mode.view) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    total == 0
                        ? 'No items to complete'
                        : next == null
                        ? 'Meeting complete'
                        : 'Next · ${next.viewLabel}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (total > 0) Text('$done of $total done'),
              ],
            ),
          ),
          if (total > 0) LinearProgressIndicator(value: done / total),
          if (total > 0 && next == null && service.clearUpNeeded)
            Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: FilledButton.icon(
                  onPressed: _openChecks,
                  icon: const Icon(Icons.checklist),
                  label: const Text('Complete post-meeting checklist'),
                ),
              ),
            ),
        ] else
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                mode == _Mode.prepare
                    ? 'Prepare meeting details'
                    : remaining == 0
                    ? 'All roles assigned'
                    : 'Roles to assign · $remaining',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              ListView.separated(
                key: ValueKey((service, mode)),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                itemCount: items.length,
                separatorBuilder: (_, _) => mode == _Mode.roles
                    ? const SizedBox(height: 4)
                    : const Divider(height: 1),
                itemBuilder: (_, i) => mode == _Mode.view
                    ? _row(
                        steps.indexOf(items[i]),
                        items[i],
                        isNext: !locked && items[i] == next,
                        locked: locked,
                      )
                    : _field(items[i], i == items.length - 1),
              ),
              if (locked) const _NotReadyWatermark(),
            ],
          ),
        ),
      ],
    );
  }

  int? _number(String text) {
    final n = int.tryParse(text);
    return n != null && n > 0 && n <= book.hymns.length ? n : null;
  }

  Future<void> _choosePassage(ServiceItem item) async {
    final original = service;
    final date = service.date;
    final portion = item is ReadingPortion ? item : null;
    var custom = item.details;
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(item.label),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (date != null) ...[
              Text(
                'Daily readings · ${MaterialLocalizations.of(ctx).formatShortDate(date)}',
                style: Theme.of(ctx).textTheme.titleSmall,
              ),
              for (final (index, reading) in christadelphianReadingsFor(
                date,
              ).indexed)
                if (portion == null || portion.index == index)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    selected: reading.reference == service.passage(item),
                    title: Text(reading.reference),
                    onTap: () => Navigator.pop(
                      ctx,
                      portion == null ? reading.reference : '',
                    ),
                  ),
            ] else
              const Text(
                'Set the meeting date in Edit to see the daily readings.',
              ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: custom,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Custom passage',
                hintText: 'e.g. Daniel 3:1–18',
              ),
              onChanged: (value) => custom = value.trim(),
              onFieldSubmitted: (value) => Navigator.pop(ctx, value.trim()),
            ),
          ],
        ),
        actions: [
          if (item.details.isNotEmpty)
            TextButton(
              onPressed: () => Navigator.pop(ctx, ''),
              child: const Text('Clear'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, custom),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != null && _stillEditing(original)) {
      _change(() {
        if (item.details != result) item.bookmarked = false;
        item.details = result;
      });
    }
  }

  Widget _field(ServiceItem item, bool last) {
    if (mode == _Mode.roles) {
      return RoleField(
        key: ObjectKey(item),
        service: service,
        item: item,
        last: last,
        onChanged: (name) => _change(() => item.person = name),
      );
    }
    if (item.kind == Kind.introduction) {
      return Padding(
        key: ObjectKey(item),
        padding: const EdgeInsets.all(16),
        child: _passageSelector(
          item.introduction,
          item.splitIntroduction,
          item.afterPrayers,
          (p, split, after) => _change(
            () => item.configureIntroduction(p, split, afterPrayers: after),
          ),
        ),
      );
    }
    if (item.portions.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              item.label,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          for (final portion in item.portions)
            ListTile(
              title: Text(portion.label),
              subtitle: Text(
                service.passage(portion).isEmpty
                    ? 'Choose a passage'
                    : service.passage(portion),
              ),
              onTap: () => _choosePassage(portion),
              trailing: Semantics(
                label: 'Include ${portion.label}',
                child: Switch(
                  value: !portion.skipped,
                  onChanged: (v) => _change(() => portion.skipped = !v),
                ),
              ),
            ),
        ],
      );
    }
    if (item.kind == Kind.lectureAnnouncements) {
      return Padding(
        key: ObjectKey(item),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.label, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: item.details,
              decoration: const InputDecoration(
                labelText: 'Next week’s subject',
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              onChanged: (v) => _change(() => item.details = v.trim()),
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: item.person,
              decoration: const InputDecoration(
                labelText: 'Next week’s speaker',
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.words,
              onChanged: (v) => _change(() => item.person = v.trim()),
            ),
          ],
        ),
      );
    }
    if (mode == _Mode.prepare && item.kind == Kind.reading) {
      return ListTile(
        title: Text(item.label),
        subtitle: Text(
          item.details.isEmpty
              ? 'Choose daily reading or custom passage'
              : item.details,
        ),
        trailing: const Icon(Icons.menu_book_outlined),
        onTap: () => _choosePassage(item),
      );
    }
    if (item.kind == Kind.collection) {
      return Padding(
        key: ObjectKey(item),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.label, style: Theme.of(context).textTheme.titleMedium),
            for (final (index, slot) in item.collections.indexed)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: ObjectKey(slot),
                        enabled: slot.enabled,
                        initialValue: slot.cause,
                        decoration: InputDecoration(
                          border: const OutlineInputBorder(),
                          labelText: 'Cause ${index + 1}',
                          isDense: true,
                        ),
                        textCapitalization: TextCapitalization.sentences,
                        onChanged: (value) =>
                            _change(() => slot.cause = value.trim()),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Semantics(
                      label: 'Enable cause ${index + 1}',
                      child: Switch(
                        value: slot.enabled,
                        onChanged: (value) =>
                            _change(() => slot.enabled = value),
                      ),
                    ),
                  ],
                ),
              ),
            TextButton.icon(
              onPressed: () =>
                  _change(() => item.collections.add(CollectionCause())),
              icon: const Icon(Icons.add),
              label: const Text('Add cause'),
            ),
          ],
        ),
      );
    }
    final number = item.hymn;
    return Padding(
      key: ValueKey((item, item == pickedItem ? pickerRevision : 0)),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: TextFormField(
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        autovalidateMode: AutovalidateMode.onUserInteraction,
        validator: (text) =>
            text != null && text.isNotEmpty && _number(text) == null
            ? 'Enter 1–${book.hymns.length}'
            : null,
        initialValue: number?.toString() ?? '',
        keyboardType: TextInputType.number,
        textInputAction: last ? TextInputAction.done : TextInputAction.next,
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          labelText: item.label,
          floatingLabelBehavior: FloatingLabelBehavior.always,
          hintText: 'Hymn number',
          helperText: number == null ? null : book.hymns[number - 1].opening,
          helperMaxLines: 3,
          suffixIcon: IconButton(
            tooltip: 'Search green hymnbook',
            icon: const Icon(Icons.search),
            onPressed: () => _pick(item),
          ),
        ),
        onChanged: (value) => _change(() => item.setHymn(_number(value))),
      ),
    );
  }

  void _openChecks() => setState(() => mode = _Mode.checks);

  Widget _row(
    int i,
    ServiceItem item, {
    bool isNext = false,
    bool locked = false,
  }) {
    final number = item.hymn;
    final music = item.kind == Kind.hymn;
    final collection = item.kind == Kind.collection;
    if (mode == _Mode.view) {
      final theme = Theme.of(context);
      final colors = theme.colorScheme;
      if (item.emptyWelfare) {
        return ListTile(
          enabled: false,
          leading: const Icon(Icons.remove),
          title: Text(
            item.label,
            style: theme.textTheme.titleLarge?.copyWith(
              color: colors.onSurface.withValues(alpha: 0.5),
            ),
          ),
          subtitle: const Text('No welfare notices'),
        );
      }
      final textColor = item.completed
          ? colors.onSurface.withValues(alpha: 0.5)
          : isNext
          ? colors.onPrimaryContainer
          : colors.onSurface;
      final dark = theme.brightness == Brightness.dark;
      TextStyle accent(Color light, Color night, double size) => TextStyle(
        color: item.completed ? textColor : (dark ? night : light),
        fontWeight: FontWeight.bold,
        fontSize: size,
      );
      final hymnStyle = accent(
        const Color(0xff883600),
        const Color(0xffffc184),
        26,
      );
      final passageStyle = accent(
        const Color(0xff074c91),
        const Color(0xffa0ceff),
        18,
      );
      final nameStyle = accent(
        const Color(0xff712269),
        const Color(0xffffb4ec),
        18,
      );
      final details = <TextSpan>[];
      void add(String text, {TextStyle? style, bool newLine = false}) {
        if (text.isEmpty) return;
        if (details.isNotEmpty) {
          details.add(TextSpan(text: newLine ? '\n' : ' · '));
        }
        details.add(TextSpan(text: text, style: style));
      }

      if (item.portions.isNotEmpty) {
        for (final portion in item.enabledPortions) {
          add(portion.label, newLine: true);
          add(service.passage(portion).trim(), style: passageStyle);
          add(portion.person, style: nameStyle);
        }
      } else if (item.kind == Kind.lectureAnnouncements) {
        add(
          'Next week’s subject: ${item.details.isEmpty ? '…' : item.details}',
        );
        add(
          'Speaker: ${item.person.isEmpty ? '…' : item.person}',
          style: nameStyle,
          newLine: true,
        );
      } else if (collection) {
        add(item.collectionSummary);
      } else {
        if (number != null) add(book.hymns[number - 1].opening);
        if (item.kind == Kind.prayer && item.details.isNotEmpty) {
          add('Prayer for ${item.details}');
        } else {
          add(
            item.details,
            style: item.kind == Kind.reading ? passageStyle : null,
          );
        }
        add(item.person, style: nameStyle);
        if (item.kind == Kind.welfare) add(item.welfareSummary, newLine: true);
      }

      return Semantics(
        checked: item.completed,
        onTapHint: locked
            ? 'Open pre-meeting checks'
            : item.completed
            ? 'Mark unfinished'
            : 'Mark complete',
        child: Material(
          color: isNext ? colors.primaryContainer : Colors.transparent,
          child: ListTile(
            onTap: locked
                ? _openChecks
                : () => _change(() => item.completed = !item.completed),
            leading: item.completed
                ? Icon(Icons.check_circle_outline, color: textColor)
                : Text(
                    '${i + 1}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: textColor,
                    ),
                  ),
            title: Text.rich(
              TextSpan(
                text: item.viewLabel,
                children: [
                  if (number != null) ...[
                    const TextSpan(text: ' · '),
                    TextSpan(text: '$number', style: hymnStyle),
                  ],
                ],
              ),
              style: theme.textTheme.titleLarge?.copyWith(color: textColor),
            ),
            subtitle: item.kind == Kind.introduction
                ? Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.tonalIcon(
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (_) => MemorialReading(
                          passage: item.readingRange,
                          prefs: store.prefs,
                          send: widget.sendVerseRequest,
                        ),
                      ),
                      icon: const Icon(Icons.menu_book_outlined),
                      label: Text(item.readingRange.reference),
                    ),
                  )
                : details.isEmpty
                ? null
                : Text.rich(
                    TextSpan(children: details),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: textColor,
                    ),
                  ),
          ),
        ),
      );
    }
    final title = number == null ? item.label : '${item.label} · $number';
    final details = item.portions.isNotEmpty
        ? service.portionSummary(item)
        : collection
        ? (service.template ? '' : item.collectionSummary)
        : [
            if (number != null) book.hymns[number - 1].opening,
            if (item.kind == Kind.introduction)
              item.splitIntroduction
                  ? _splitReferences(item.introduction)
                  : item.afterPrayers == null
                  ? item.introduction.reference
                  : '${item.introduction.reference}\nAfter prayers\n${_spokenReferences(item.afterPrayers!)}',
            if (item.details.isNotEmpty)
              switch (item.kind) {
                Kind.prayer => 'Prayer for ${item.details}',

                _ => item.details,
              },
            if (item.person.isNotEmpty) item.person,
            if (item.kind == Kind.welfare && item.welfareSummary.isNotEmpty)
              item.welfareSummary,
            if (!service.template) ...[
              if (music && number == null) 'Choose hymn',
              if (item.kind == Kind.reading && item.details.isEmpty)
                'Enter passage',
              if (item.kind == Kind.reading && !item.roleFilled)
                'Assign reader',
              if (item.kind == Kind.prayer && !item.roleFilled) 'Assign prayer',
              if (item.kind == Kind.weeklyAnnouncements && !item.roleFilled)
                'Assign volunteer',
            ],
          ].join(' · ');
    return ListTile(
      key: ObjectKey(item),
      contentPadding: const EdgeInsets.only(left: 12, right: 4),
      leading: ReorderableDragStartListener(
        index: i,
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Icon(Icons.drag_indicator),
        ),
      ),
      title: Text(title),
      subtitle: details.isEmpty ? null : Text(details),
      onTap: () => music && !service.template ? _pick(item) : _edit(item),
      trailing: IconButton(
        tooltip: 'Edit ${item.label}',
        icon: const Icon(Icons.edit_outlined),
        onPressed: () => _edit(item),
      ),
    );
  }
}

class _NotReadyWatermark extends StatelessWidget {
  const _NotReadyWatermark();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IgnorePointer(
      child: Center(
        child: FractionallySizedBox(
          widthFactor: 0.88,
          child: Transform.rotate(
            angle: -0.22,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: colors.surface.withValues(alpha: 0.88),
                  border: Border.all(color: colors.error, width: 3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'NOT READY TO START',
                  style: TextStyle(
                    color: colors.error,
                    fontSize: 48,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _splitReferences(MemorialPassage passage) =>
    'Bread · ${passage.bread.reference}\nWine · ${passage.wine.reference}';

String _spokenReferences(MemorialPassage passage) =>
    'Bread · ${passage.spokenBread.reference}\nWine · ${passage.spokenWine.reference}';

enum _ReadingOrder {
  whole('Whole before bread'),
  split('Split before prayers'),
  both('Whole + after prayers');

  const _ReadingOrder(this.label);
  final String label;
}

Widget _passageSelector(
  MemorialPassage selected,
  bool split,
  MemorialPassage? after,
  void Function(MemorialPassage, bool, MemorialPassage?) select,
) {
  final order = after != null
      ? _ReadingOrder.both
      : split
      ? _ReadingOrder.split
      : _ReadingOrder.whole;
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DropdownButtonFormField<MemorialPassage>(
        isExpanded: true,
        initialValue: selected,
        decoration: const InputDecoration(
          labelText: 'Bread and wine introduction',
          border: OutlineInputBorder(),
        ),
        items: [
          for (final passage in MemorialPassage.values)
            DropdownMenuItem(value: passage, child: Text(passage.reference)),
        ],
        onChanged: (value) {
          if (value != null) {
            select(value, split && value.wineVerse != null, after);
          }
        },
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<_ReadingOrder>(
        key: ValueKey(order),
        isExpanded: true,
        initialValue: order,
        decoration: const InputDecoration(
          labelText: 'Reading order',
          border: OutlineInputBorder(),
        ),
        items: [
          for (final option in _ReadingOrder.values)
            if (option != _ReadingOrder.split || selected.wineVerse != null)
              DropdownMenuItem(value: option, child: Text(option.label)),
        ],
        onChanged: (value) {
          if (value == null) return;
          select(
            selected,
            value == _ReadingOrder.split,
            value == _ReadingOrder.both
                ? after ??
                      (selected == MemorialPassage.lukeShort
                          ? MemorialPassage.matthew
                          : MemorialPassage.lukeShort)
                : null,
          );
        },
      ),
      if (after != null) ...[
        const SizedBox(height: 12),
        DropdownButtonFormField<MemorialPassage>(
          isExpanded: true,
          initialValue: after,
          decoration: const InputDecoration(
            labelText: 'Short readings after prayers',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final passage in const [
              MemorialPassage.lukeShort,
              MemorialPassage.matthew,
              MemorialPassage.mark,
              MemorialPassage.paul,
            ])
              DropdownMenuItem(value: passage, child: Text(passage.reference)),
          ],
          onChanged: (value) {
            if (value != null) select(selected, false, value);
          },
        ),
      ],
      const SizedBox(height: 8),
      Text(switch (order) {
        _ReadingOrder.whole =>
          selected.wineVerse == null
              ? 'Read together because verse 16 mentions both the cup and the bread.'
              : 'Read the whole passage before the bread.',
        _ReadingOrder.split => _splitReferences(selected),
        _ReadingOrder.both =>
          'Read the full introduction first, then only Jesus’ words after each prayer.\n${_spokenReferences(after!)}',
      }),
    ],
  );
}

class _ItemDialog extends StatefulWidget {
  final ServiceItem? item;
  final bool template;
  final bool memorial;
  const _ItemDialog(this.item, this.template, this.memorial);
  @override
  State<_ItemDialog> createState() => _ItemDialogState();
}

class _ItemDialogState extends State<_ItemDialog> {
  late Kind kind = widget.item?.kind ?? Kind.hymn;
  late String label = widget.item?.label ?? '';
  late String person = widget.item?.person ?? '';
  late String details = widget.item?.details ?? '';
  late MemorialPassage introduction =
      widget.item?.introduction ?? MemorialPassage.paul;
  late MemorialPassage? afterPrayers = widget.item?.afterPrayers;
  late bool splitIntroduction = widget.item?.splitIntroduction ?? false;
  bool skipped = false;
  late final portions = widget.item?.portions ?? <ReadingPortion>[];
  late final included = [for (final p in portions) !p.skipped];
  bool get grouped => kind == Kind.reading && portions.isNotEmpty;

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.item == null ? 'Add item' : 'Edit item'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DropdownButtonFormField<Kind>(
          isExpanded: true,
          initialValue: kind,
          decoration: const InputDecoration(labelText: 'Type'),
          items: [
            for (final k in Kind.values)
              if ((k != Kind.weeklyAnnouncements && k != Kind.introduction) ||
                  widget.memorial ||
                  widget.item?.kind == k)
                DropdownMenuItem(
                  value: k,
                  child: Text(k.label, overflow: TextOverflow.ellipsis),
                ),
          ],
          onChanged: (k) => setState(() {
            if (k == null || k == kind) return;
            if (label == kind.label) label = '';
            kind = k;
            details = widget.item?.kind == kind ? widget.item!.details : '';
          }),
        ),
        TextFormField(
          key: ValueKey('label-${kind.name}'),
          initialValue: label,
          maxLines: kind == Kind.other ? null : 1,
          decoration: InputDecoration(
            labelText: kind == Kind.other ? 'Text' : 'Label',
            hintText: kind == Kind.other
                ? 'Welcome or announcements'
                : kind.label,
          ),
          onChanged: (v) => label = v.trim(),
        ),
        if (grouped)
          for (final (i, portion) in portions.indexed)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(portion.label),
              value: included[i],
              onChanged: (v) => setState(() => included[i] = v),
            ),
        if (kind == Kind.introduction)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: _passageSelector(
              introduction,
              splitIntroduction,
              afterPrayers,
              (p, split, after) => setState(() {
                afterPrayers = after;
                introduction = p;
                splitIntroduction = split;
              }),
            ),
          ),
        if (kind != Kind.introduction &&
            !grouped &&
            !widget.template &&
            kind != Kind.hymn &&
            kind != Kind.collection)
          TextFormField(
            initialValue: person,
            autofocus: widget.item != null,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: switch (kind) {
                Kind.reading => 'Reader',
                Kind.prayer => 'Prayer by',
                Kind.weeklyAnnouncements => 'Announcements by',
                Kind.lectureAnnouncements => 'Next week’s speaker',
                _ => 'Assigned to',
              },
              hintText: kind == Kind.prayer ? 'Bro. …' : null,
            ),
            onChanged: (v) => person = v.trim(),
          ),
        if (kind == Kind.welfare && !widget.template)
          const Text('Add individual notices in Welfare.'),
        if (kind == Kind.collection && !widget.template)
          const Text('Enter causes or switch them off in Prepare.'),
        if (kind == Kind.prayer ||
            (kind != Kind.introduction &&
                !grouped &&
                !widget.template &&
                kind != Kind.hymn &&
                kind != Kind.collection))
          TextFormField(
            key: ValueKey('details-${kind.name}'),
            initialValue: details,
            decoration: InputDecoration(
              labelText: switch (kind) {
                Kind.reading => 'Bible passage',
                Kind.prayer => 'Prayer for',
                Kind.lectureAnnouncements => 'Next week’s subject',

                _ => 'Notes',
              },
            ),
            onChanged: (v) => details = v.trim(),
          ),
        if (!widget.template && widget.item != null)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Skip this meeting'),
            value: skipped,
            onChanged: (v) => setState(() => skipped = v),
          ),
      ],
    ),
    actions: [
      if (widget.item != null)
        IconButton(
          tooltip: 'Remove item',
          icon: const Icon(Icons.delete_outline),
          onPressed: () async {
            final remove = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text('Remove ${widget.item!.label}?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Remove'),
                  ),
                ],
              ),
            );
            if (remove == true && context.mounted) {
              Navigator.pop(context, ServiceItem(kind, ''));
            }
          },
        ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(
          context,
          ServiceItem(
            kind,
            label.isEmpty ? kind.label : label,
            introduction: introduction,
            splitIntroduction: splitIntroduction,
            afterPrayers: afterPrayers,
            breadCompleted:
                afterPrayers == widget.item?.afterPrayers &&
                (widget.item?.breadStep?.completed ?? false),
            wineCompleted:
                afterPrayers == widget.item?.afterPrayers &&
                (widget.item?.wineStep?.completed ??
                    widget.item?.completed ??
                    false),
            person:
                kind == Kind.hymn ||
                    kind == Kind.collection ||
                    kind == Kind.introduction
                ? ''
                : person,
            details: kind == Kind.hymn ? '' : details,
            hymn: kind == Kind.hymn ? widget.item?.hymn : null,
            portions: [
              if (grouped)
                for (final (i, p) in portions.indexed)
                  ReadingPortion(
                    i,
                    skipped: !included[i],
                    details: p.details,
                    person: p.person,
                    bookmarked: p.bookmarked,
                    completed: p.completed,
                  ),
            ],
            notices: kind == Kind.welfare ? widget.item?.notices : null,
            collections: widget.item?.kind == Kind.collection
                ? widget.item!.collections
                : null,
            skipped: skipped,
            completed:
                (widget.item?.completed ?? false) &&
                (splitIntroduction ||
                    widget.item?.splitIntroduction != true ||
                    (widget.item?.wineStep?.completed ?? true)),
            hymnPosted: kind == Kind.hymn && (widget.item?.hymnPosted ?? false),
            bookmarked:
                kind == Kind.reading &&
                widget.item?.details == details &&
                (widget.item?.bookmarked ?? false),
          ),
        ),
        child: const Text('Save'),
      ),
    ],
  );
}

class _Picker extends StatefulWidget {
  final HymnBook book;
  final int? selected;
  const _Picker(this.book, this.selected);
  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  late List<Hymn> results = widget.book.hymns;
  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Green hymnbook'),
      actions: [
        if (widget.selected != null)
          TextButton(
            onPressed: () => Navigator.pop(context, 0),
            child: const Text('Clear'),
          ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              autofocus: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                labelText: 'Hymn number or words',
              ),
              onChanged: (query) {
                if (scroll.hasClients) scroll.jumpTo(0);
                setState(() => results = widget.book.search(query));
              },
            ),
          ),
          Expanded(
            child: results.isEmpty
                ? const Center(
                    child: Text('Try a hymn number or a distinctive word.'),
                  )
                : ListView.builder(
                    controller: scroll,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    itemCount: results.length,
                    itemBuilder: (context, i) {
                      final h = results[i];
                      return ListTile(
                        leading: CircleAvatar(child: Text('${h.number}')),
                        title: Text(h.opening),
                        selected: h.number == widget.selected,
                        onTap: () => Navigator.pop(context, h.number),
                      );
                    },
                  ),
          ),
        ],
      ),
    ),
  );
}
