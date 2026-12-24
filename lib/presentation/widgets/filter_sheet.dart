import 'package:kanbanly/core/core.dart';

import '../../domain/card.dart';
import '../../domain/card_filter.dart';
import '../../domain/workspace.dart';
import 'visuals.dart';

class FilterSheet extends StatefulWidget {
  const FilterSheet({
    super.key,
    required this.initial,
    this.memberIds,
    this.showSort = false,
  });

  final CardFilter initial;

  /// Limits the people offered. Null offers everyone.
  final List<String>? memberIds;
  final bool showSort;

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late CardFilter _filter = widget.initial;

  Set<T> _toggle<T>(Set<T> values, T value) =>
      values.contains(value) ? values.difference({value}) : {...values, value};

  void _set(CardFilter next) => setState(() => _filter = next);

  @override
  Widget build(BuildContext context) {
    final members = context.watch<CollectionCubit<Member>>().state.items.where(
      (m) => widget.memberIds?.contains(m.id) ?? true,
    );
    final labels = context.watch<CollectionCubit<CardLabel>>().state.items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Filter cards', style: context.text.titleLarge),
            ),
            TextButton(
              onPressed: _filter.criteria == 0
                  ? null
                  : () => _set(
                      CardFilter(query: _filter.query, sort: _filter.sort),
                    ),
              child: const Text('Clear'),
            ),
          ],
        ),
        const FieldLabel('Assigned to'),
        Wrap(
          spacing: Gap.sm,
          runSpacing: Gap.sm,
          children: [
            for (final member in members)
              ToggleChip(
                label: member.name,
                selected: _filter.memberId == member.id,
                onTap: () => _set(
                  _filter.copyWith(
                    memberId: () =>
                        _filter.memberId == member.id ? null : member.id,
                  ),
                ),
              ),
          ],
        ),
        const FieldLabel('Label'),
        Wrap(
          spacing: Gap.sm,
          runSpacing: Gap.sm,
          children: [
            for (final label in labels)
              ToggleChip(
                label: label.name,
                selected: _filter.labelIds.contains(label.id),
                onTap: () => _set(
                  _filter.copyWith(
                    labelIds: _toggle(_filter.labelIds, label.id),
                  ),
                ),
              ),
          ],
        ),
        const FieldLabel('Priority'),
        Wrap(
          spacing: Gap.sm,
          runSpacing: Gap.sm,
          children: [
            for (final priority in CardPriority.values)
              ToggleChip(
                label: priority.label,
                selected: _filter.priorities.contains(priority),
                onTap: () => _set(
                  _filter.copyWith(
                    priorities: _toggle(_filter.priorities, priority),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: Gap.sm),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Only late cards'),
          value: _filter.lateOnly,
          onChanged: (v) => _set(_filter.copyWith(lateOnly: v)),
        ),
        if (widget.showSort) ...[
          const FieldLabel('Sort by'),
          ChoiceChips<CardSort>(
            values: CardSort.values,
            selected: _filter.sort,
            labelOf: (s) => s.label,
            onSelected: (s) => _set(_filter.copyWith(sort: s)),
          ),
          const SizedBox(height: Gap.lg),
        ],
        FilledButton(
          onPressed: () => context.pop(_filter),
          child: const Text('Show cards'),
        ),
      ],
    );
  }
}
