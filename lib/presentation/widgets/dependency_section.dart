import 'package:kanbanly/core/core.dart';

import '../../domain/board.dart';
import '../../domain/card.dart';
import '../../domain/workflow.dart';
import '../pages/card_page.dart';

/// Cards this one waits for, and cards that wait for it.
class DependencySection extends StatelessWidget {
  const DependencySection({super.key, required this.card, required this.board});

  final BoardCard card;
  final Board board;

  Future<void> _add(BuildContext context) async {
    final cubit = context.read<CollectionCubit<BoardCard>>();
    final options = [
      for (final c in cubit.items)
        if (c.boardId == board.id &&
            !c.archived &&
            c.id != card.id &&
            !card.blockedBy.contains(c.id) &&
            !board.isDone(c.columnId) &&
            !wouldCreateCycle(card, c, cubit.items))
          c,
    ];
    if (options.isEmpty) {
      return context.toast('No other card can block this one');
    }
    final picked = await context.sheet<BoardCard>(
      (_) => _BlockerPicker(options: options, board: board),
    );
    if (picked != null) {
      await cubit.update(
        card.copyWith(blockedBy: [...card.blockedBy, picked.id]),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<CollectionCubit<BoardCard>>();
    final blockers = [for (final id in card.blockedBy) ?cubit.byId(id)];
    final blocking = cubit.items
        .where((c) => !c.archived && c.blockedBy.contains(card.id))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          'Waiting for',
          actionLabel: 'Add',
          onAction: () => _add(context),
        ),
        if (blockers.isEmpty)
          Text(
            'Nothing blocks this card.',
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        for (final other in blockers)
          _LinkRow(
            card: other,
            board: board,
            onRemove: () => cubit.update(
              card.copyWith(
                blockedBy: card.blockedBy
                    .where((id) => id != other.id)
                    .toList(),
              ),
            ),
          ),
        if (blocking.isNotEmpty) ...[
          const SectionHeader('Blocks'),
          for (final other in blocking) _LinkRow(card: other, board: board),
        ],
      ],
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.card, required this.board, this.onRemove});

  final BoardCard card;
  final Board board;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final done = board.isDone(card.columnId);
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.sm),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
        onTap: () => context.push<void>(CardPage(cardId: card.id)),
        child: Row(
          children: [
            Icon(
              done ? Icons.check_circle_rounded : Icons.pending_outlined,
              size: 20,
              color: done ? const Color(0xFF16A34A) : context.colors.tertiary,
            ),
            const SizedBox(width: Gap.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(card.title, style: context.text.titleSmall),
                  Text(
                    '${board.key}-${card.number}  ·  ${board.column(card.columnId)?.name ?? ''}',
                    style: context.text.bodySmall?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (onRemove != null)
              IconButton(
                tooltip: 'Remove ${card.title}',
                onPressed: onRemove,
                icon: const Icon(Icons.link_off_rounded, size: 20),
              )
            else
              const Padding(
                padding: EdgeInsets.all(12),
                child: Icon(Icons.chevron_right_rounded),
              ),
          ],
        ),
      ),
    );
  }
}

class _BlockerPicker extends StatelessWidget {
  const _BlockerPicker({required this.options, required this.board});

  final List<BoardCard> options;
  final Board board;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Which card comes first?', style: context.text.titleLarge),
      const SizedBox(height: Gap.sm),
      for (final option in options)
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          title: Text(option.title),
          subtitle: Text(
            '${board.key}-${option.number}  ·  ${board.column(option.columnId)?.name ?? ''}',
          ),
          onTap: () => context.pop(option),
        ),
    ],
  );
}
