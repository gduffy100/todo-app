import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/label_filter.dart';
import '../../state/providers.dart';

/// Label filter chips, wrapping onto more lines, with an Any/All toggle.
class LabelFilterBar extends ConsumerWidget {
  const LabelFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final labels = ref.watch(labelsProvider).value ?? const [];
    if (labels.isEmpty) return const SizedBox.shrink();
    final filter = ref.watch(labelFilterProvider);
    final notifier = ref.read(labelFilterProvider.notifier);

    // Wraps onto more lines, up to a quarter of the screen, then scrolls.
    return ConstrainedBox(
      constraints: BoxConstraints(
        // Of the space left above the keyboard, not the whole screen.
        maxHeight:
            (MediaQuery.sizeOf(context).height -
                MediaQuery.viewInsetsOf(context).bottom) /
            4,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (filter.isActive) ...[
                ActionChip(
                  avatar: const Icon(Icons.close, size: 16),
                  label: const Text('Clear'),
                  onPressed: () =>
                      notifier.set(LabelFilter(match: filter.match)),
                ),
                ChoiceChip(
                  label: Text(filter.match == LabelMatch.any ? 'Any' : 'All'),
                  tooltip: 'Match any or all selected labels',
                  selected: true,
                  showCheckmark: false,
                  onSelected: (_) => notifier.set(
                    filter.withMatch(
                      filter.match == LabelMatch.any
                          ? LabelMatch.all
                          : LabelMatch.any,
                    ),
                  ),
                ),
              ],
              for (final l in labels)
                FilterChip(
                  key: ValueKey('filter-${l.id}'),
                  avatar: CircleAvatar(
                    backgroundColor: Color(l.color),
                    radius: 6,
                  ),
                  label: Text(l.name),
                  selected: filter.labelIds.contains(l.id),
                  selectedColor: Color(l.color).withValues(alpha: 0.35),
                  onSelected: (_) => notifier.set(filter.toggle(l.id)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
