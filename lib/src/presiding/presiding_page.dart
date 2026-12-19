import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'hymns.dart';
import 'service.dart';

class PresidingPage extends StatefulWidget {
  const PresidingPage({super.key});
  @override
  State<PresidingPage> createState() => _PresidingPageState();
}

class _PresidingPageState extends State<PresidingPage> {
  static const keyName = 'presiding.services.v1';
  late final SharedPreferences prefs;
  late final HymnBook book;
  late final Future<void> ready = _load();
  List<Service> services = [Service.example()];
  int selected = 0;
  Service get service => services[selected];

  Future<void> _load() async {
    final assets = DefaultAssetBundle.of(context);
    prefs = await SharedPreferences.getInstance();
    book = HymnBook.decode(await assets.loadString('assets/green_hymns.json'));
    final saved = prefs.getString(keyName);
    if (saved == null) return;
    final data = jsonDecode(saved);
    services = [for (final row in data['services']) Service.fromJson(row)];
    selected = data['selected'];
  }

  Future<void> _change(VoidCallback update) async {
    setState(update);
    try {
      if (await prefs.setString(
        keyName,
        jsonEncode({'selected': selected, 'services': services}),
      )) {
        return;
      }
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

  Future<void> _manage(String action) async {
    if (action == 'Delete') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Delete “${service.name}”?'),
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
      if (mounted && confirmed == true) {
        _change(() {
          services.removeAt(selected);
          if (services.isEmpty) services.add(Service.example());
          selected = 0;
        });
      }
      return;
    }
    final rename = action == 'Rename';
    var name = rename ? service.name : '';
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) {
          final duplicate = services.any(
            (s) =>
                (!rename || s != service) &&
                s.name.toLowerCase() == name.toLowerCase(),
          );
          return AlertDialog(
            title: Text(action),
            scrollable: true,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (action == 'Reuse order')
                  const Text(
                    'Keep the order and labels. Start with blank hymns, names and details.',
                  ),
                TextFormField(
                  autofocus: true,
                  initialValue: name,
                  decoration: InputDecoration(
                    labelText: 'Service name',
                    hintText: 'Ecclesia and date',
                    errorText: duplicate ? 'Name already in use' : null,
                  ),
                  onChanged: (v) => refresh(() => name = v.trim()),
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
    if (result == null || !mounted) return;
    _change(() {
      if (rename) {
        service.name = result;
        return;
      }
      services.add(
        action == 'Reuse order' ? service.fresh(result) : Service(result, []),
      );
      selected = services.length - 1;
    });
  }

  Future<void> _edit([ServiceItem? item]) async {
    final next = await showDialog<ServiceItem>(
      context: context,
      builder: (_) => _ItemDialog(item),
    );
    if (!mounted || next == null) return;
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
    final number = await Navigator.push<int>(
      context,
      MaterialPageRoute(builder: (_) => _Picker(book, item.hymn)),
    );
    if (number != null && mounted) {
      _change(() => item.hymn = number == 0 ? null : number);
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
                                    services[i].name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (i) {
                              if (i != null) _change(() => selected = i);
                            },
                          ),
                        ),
                        PopupMenuButton<String>(
                          tooltip: 'Manage services',
                          onSelected: _manage,
                          itemBuilder: (_) => [
                            for (final action in [
                              'New service',
                              'Reuse order',
                              'Rename',
                              'Delete',
                            ])
                              PopupMenuItem(value: action, child: Text(action)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Order of service',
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
                  const Divider(height: 1),
                  Expanded(
                    child: service.items.isEmpty
                        ? const Center(
                            child: Text('Add the first item to your service.'),
                          )
                        : ReorderableListView.builder(
                            key: ObjectKey(service),
                            buildDefaultDragHandles: false,
                            itemCount: service.items.length,
                            onReorderItem: (from, to) => _change(() {
                              final moved = service.items.removeAt(from);
                              service.items.insert(to, moved);
                            }),
                            itemBuilder: (context, i) => _row(i),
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

  Widget _row(int i) {
    final item = service.items[i];
    final number = item.hymn;
    final music = item.kind == Kind.hymn;
    final hint = switch (item.kind) {
      Kind.hymn => 'Choose hymn',
      Kind.reading => 'Assign reader',
      Kind.prayer => 'Assign prayer',
      Kind.other => '',
    };
    final details = [
      if (number != null) book.hymns[number - 1].opening,
      if (item.details.isNotEmpty) item.details,
      if (item.person.isNotEmpty) item.person,
      if (number == null && item.person.isEmpty && hint.isNotEmpty) hint,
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
      title: Text(number == null ? item.label : '${item.label} · $number'),
      subtitle: details.isEmpty ? null : Text(details),
      onTap: () => music ? _pick(item) : _edit(item),
      trailing: IconButton(
        tooltip: 'Edit ${item.label}',
        icon: const Icon(Icons.edit_outlined),
        onPressed: () => _edit(item),
      ),
    );
  }
}

class _ItemDialog extends StatefulWidget {
  final ServiceItem? item;
  const _ItemDialog(this.item);
  @override
  State<_ItemDialog> createState() => _ItemDialogState();
}

class _ItemDialogState extends State<_ItemDialog> {
  late Kind kind = widget.item?.kind ?? Kind.hymn;
  late String label = widget.item?.label ?? '';
  late String person = widget.item?.person ?? '';
  late String details = widget.item?.details ?? '';

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.item == null ? 'Add item' : 'Edit item'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.item == null)
          DropdownButtonFormField<Kind>(
            initialValue: kind,
            decoration: const InputDecoration(labelText: 'Type'),
            items: [
              for (final k in Kind.values)
                DropdownMenuItem(value: k, child: Text(k.label)),
            ],
            onChanged: (k) => setState(() => kind = k!),
          ),
        TextFormField(
          initialValue: label,
          decoration: InputDecoration(labelText: 'Label', hintText: kind.label),
          onChanged: (v) => label = v.trim(),
        ),
        if (kind != Kind.hymn) ...[
          TextFormField(
            initialValue: person,
            autofocus: widget.item != null,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: kind == Kind.reading ? 'Reader' : 'Assigned to',
            ),
            onChanged: (v) => person = v.trim(),
          ),
          TextFormField(
            initialValue: details,
            decoration: InputDecoration(
              labelText: kind == Kind.reading ? 'Bible passage' : 'Notes',
            ),
            onChanged: (v) => details = v.trim(),
          ),
        ],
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
            person: kind == Kind.hymn ? '' : person,
            details: kind == Kind.hymn ? '' : details,
            hymn: widget.item?.hymn,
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
