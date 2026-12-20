import 'package:flutter/material.dart';

import 'service.dart';

class WelfareTab extends StatelessWidget {
  const WelfareTab({super.key, required this.items, required this.change});

  final List<ServiceItem> items;
  final ValueChanged<VoidCallback> change;

  Future<void> _remove(
    BuildContext context,
    ServiceItem item,
    WelfareNotice notice,
  ) async {
    if (notice.text.trim().isNotEmpty) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          scrollable: true,
          title: const Text('Remove welfare notice?'),
          content: Text(notice.text),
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
      if (confirmed != true || !context.mounted) return;
    }
    change(() => item.notices.remove(notice));
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        for (final item in items) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                item.label,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          SliverReorderableList(
            proxyDecorator: (child, index, animation) =>
                Material(elevation: 4, child: child),
            key: ObjectKey(item),

            itemCount: item.notices.length,
            onReorderItem: (from, to) => change(() {
              final moved = item.notices.removeAt(from);
              item.notices.insert(to, moved);
            }),
            itemBuilder: (context, index) {
              final notice = item.notices[index];
              return Padding(
                key: ObjectKey(notice),
                padding: const EdgeInsets.only(top: 14),
                child: Row(
                  children: [
                    ReorderableDragStartListener(
                      index: index,
                      child: const Padding(
                        padding: EdgeInsets.only(right: 8, top: 12, bottom: 12),
                        child: Icon(Icons.drag_indicator),
                      ),
                    ),
                    Expanded(
                      child: TextFormField(
                        initialValue: notice.text,
                        autofocus:
                            notice.text.isEmpty &&
                            index == item.notices.length - 1,
                        minLines: 2,
                        maxLines: null,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          border: const OutlineInputBorder(),
                          labelText: 'Notice ${index + 1}',
                        ),
                        onChanged: (v) => change(() => notice.text = v),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove notice ${index + 1}',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _remove(context, item, notice),
                    ),
                  ],
                ),
              );
            },
          ),
          SliverToBoxAdapter(
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () =>
                    change(() => item.notices.add(WelfareNotice())),
                icon: const Icon(Icons.add),
                label: const Text('Add notice'),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}
