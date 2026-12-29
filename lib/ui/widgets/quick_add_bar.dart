import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/providers.dart';

/// "Add a task" field under the task list. Enter adds the task and keeps the
/// field open for the next one. With several lists shown, a menu picks which
/// list new tasks go in.
class QuickAddBar extends ConsumerStatefulWidget {
  const QuickAddBar({super.key, this.selectAfterCreate = false});

  /// Opens each new task in the detail pane (expanded layout).
  final bool selectAfterCreate;

  @override
  ConsumerState<QuickAddBar> createState() => _QuickAddBarState();
}

class _QuickAddBarState extends ConsumerState<QuickAddBar> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  String? _listId;

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit(String listId) async {
    final title = _controller.text.trim();
    if (title.isEmpty) return;
    // New tasks pick up the active label filter so they stay visible.
    final filter = ref.read(labelFilterProvider);
    final selection = ref.read(selectedTaskIdProvider.notifier);
    _controller.clear();
    _focus.requestFocus();
    final id = await ref
        .read(databaseProvider)
        .tasksDao
        .createTask(title: title, groupId: listId, labelIds: filter.labelIds);
    if (widget.selectAfterCreate) selection.set(id);
  }

  @override
  Widget build(BuildContext context) {
    final lists = ref.watch(currentListsProvider);
    if (lists.isEmpty) return const SizedBox.shrink();
    final target =
        lists.firstWhereOrNull((l) => l.id == _listId) ?? lists.first;
    final scheme = Theme.of(context).colorScheme;

    return Material(
      color: scheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 4, 6),
        child: Row(
          children: [
            if (lists.length > 1)
              PopupMenuButton<String>(
                tooltip: 'Choose the list for new tasks',
                initialValue: target.id,
                onSelected: (id) => setState(() => _listId = id),
                itemBuilder: (_) => [
                  for (final l in lists)
                    PopupMenuItem(value: l.id, child: Text(l.name)),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 110),
                        child: Text(
                          target.name,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: scheme.primary),
                        ),
                      ),
                      Icon(Icons.arrow_drop_down, color: scheme.primary),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: TextField(
                key: const ValueKey('quick-add'),
                controller: _controller,
                focusNode: _focus,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                inputFormatters: [LengthLimitingTextInputFormatter(500)],
                decoration: InputDecoration(
                  hintText: lists.length > 1
                      ? 'Add a task'
                      : 'Add a task to ${target.name}',
                  prefixIcon: lists.length > 1 ? null : const Icon(Icons.add),
                  filled: true,
                  fillColor: scheme.surface,
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
                // Keep the keyboard up for the next task.
                onSubmitted: (_) => _submit(target.id),
                onEditingComplete: () {},
              ),
            ),
            ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => IconButton(
                tooltip: 'Add task',
                icon: const Icon(Icons.arrow_upward),
                onPressed: _controller.text.trim().isEmpty
                    ? null
                    : () => _submit(target.id),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
