import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models.dart';
import '../../state/providers.dart';
import '../../state/sync.dart';
import '../layout/breakpoints.dart';
import '../widgets/group_nav.dart';
import '../widgets/label_filter_bar.dart';
import '../widgets/quick_add_bar.dart';
import '../widgets/task_editor.dart';
import '../widgets/task_list.dart';
import 'account_screen.dart';
import 'data_transfer.dart';
import 'labels_screen.dart';
import 'manage_groups_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keeps sync running for as long as the app is open.
    ref.listen(syncControllerProvider, (_, _) {});
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = LayoutSize.fromWidth(constraints.maxWidth);
        return size == LayoutSize.expanded
            ? const _ExpandedLayout()
            : _SinglePaneLayout(size: size);
      },
    );
  }
}

/// Compact (phone portrait) and medium (phone landscape / tablet portrait).
class _SinglePaneLayout extends ConsumerWidget {
  const _SinglePaneLayout({required this.size});
  final LayoutSize size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // While typing, give the room to the tasks and the field being typed in.
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      appBar: AppBar(title: const _Title(), actions: const [_MainMenu()]),
      body: Column(
        children: [
          if (!typing) const LabelFilterBar(),
          Expanded(
            child: TaskList(size: size, onOpen: (t) => _openSheet(context, t)),
          ),
          const QuickAddBar(),
        ],
      ),
      bottomNavigationBar: typing ? null : const GroupBar(),
    );
  }

  void _openSheet(BuildContext context, TaskView task) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.85,
          child: TaskEditor(
            taskId: task.id,
            onClose: () => Navigator.of(context).pop(),
          ),
        ),
      ),
    );
  }
}

/// Tablet landscape / desktop: list rail · task list · detail pane.
class _ExpandedLayout extends ConsumerWidget {
  const _ExpandedLayout();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedId = ref.watch(selectedTaskIdProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const _Title(), actions: const [_MainMenu()]),
      body: Row(
        children: [
          const GroupRail(),
          const VerticalDivider(width: 1),
          Expanded(
            flex: 5,
            child: Column(
              children: [
                const LabelFilterBar(),
                Expanded(
                  child: TaskList(
                    size: LayoutSize.expanded,
                    onOpen: (t) =>
                        ref.read(selectedTaskIdProvider.notifier).set(t.id),
                  ),
                ),
                // No bottom bar below it here, so keep clear of the system bar.
                const SafeArea(
                  top: false,
                  child: QuickAddBar(selectAfterCreate: true),
                ),
              ],
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            flex: 4,
            child: ColoredBox(
              color: scheme.surfaceContainerLow,
              child: selectedId == null
                  ? Center(
                      child: Text(
                        'Select a task to see its details',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    )
                  : TaskEditor(
                      key: ValueKey(selectedId),
                      taskId: selectedId,
                      onClose: () =>
                          ref.read(selectedTaskIdProvider.notifier).set(null),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// App bar title: the list name, or a summary in the combined view.
class _Title extends ConsumerWidget {
  const _Title();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shown = ref.watch(currentListsProvider);
    final total = ref.watch(groupsProvider).value?.length ?? 0;
    final text = switch (shown.length) {
      0 => 'Listo',
      1 => shown.single.name,
      2 => '${shown[0].name} + ${shown[1].name}',
      final n when n == total => 'All lists',
      final n => '$n lists',
    };
    return Text(text, overflow: TextOverflow.ellipsis);
  }
}

class _MainMenu extends ConsumerWidget {
  const _MainMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showCompleted = ref.watch(showCompletedProvider);
    final hasCloud = ref.watch(cloudBackendProvider) != null;
    final user = ref.watch(currentUserProvider).value;
    final invites = ref.watch(myInvitesProvider).value?.length ?? 0;
    return PopupMenuButton<String>(
      tooltip: 'Menu',
      onSelected: (v) {
        switch (v) {
          case 'completed':
            ref.read(showCompletedProvider.notifier).set(!showCompleted);
          case 'labels':
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const LabelsScreen()),
            );
          case 'groups':
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ManageGroupsScreen(),
              ),
            );
          case 'account':
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const AccountScreen()),
            );
          case 'export':
            exportData(context, ref);
          case 'import':
            importData(context, ref);
        }
      },
      itemBuilder: (_) => [
        CheckedPopupMenuItem(
          value: 'completed',
          checked: showCompleted,
          child: const Text('Show completed'),
        ),
        const PopupMenuItem(value: 'labels', child: Text('Manage labels')),
        const PopupMenuItem(value: 'groups', child: Text('Manage lists')),
        const PopupMenuDivider(),
        if (hasCloud)
          PopupMenuItem(
            value: 'account',
            child: Text(
              user == null
                  ? 'Sign in'
                  : invites == 0
                  ? 'Account'
                  : 'Account ($invites invitation${invites == 1 ? '' : 's'})',
            ),
          ),
        const PopupMenuItem(value: 'export', child: Text('Export data')),
        const PopupMenuItem(value: 'import', child: Text('Import data')),
      ],
    );
  }
}
