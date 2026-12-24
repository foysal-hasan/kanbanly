import 'package:kanbanly/core/core.dart';

import '../../domain/board.dart';
import '../../domain/card.dart';
import '../../domain/workflow.dart';
import '../cubits/workspace_cubit.dart';
import '../pages/card_page.dart';
import 'visuals.dart';

class CardTile extends StatelessWidget {
  const CardTile({
    super.key,
    required this.card,
    required this.board,
    this.showColumn = false,
  });

  final BoardCard card;
  final Board board;

  /// Adds the board and column, for lists that mix them.
  final bool showColumn;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<WorkspaceCubit>().state;
    final labels = context.watch<CollectionCubit<CardLabel>>();
    final muted = context.colors.onSurfaceVariant;
    final done = board.isDone(card.columnId);
    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: () => context.push<void>(CardPage(cardId: card.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                done ? Icons.check_circle_rounded : card.priority.icon,
                size: 16,
                semanticLabel: '${card.priority.label} priority',
                color: done ? const Color(0xFF16A34A) : card.priority.color,
              ),
              const SizedBox(width: 4),
              Text(
                '${board.key}-${card.number}',
                style: context.text.labelSmall?.copyWith(
                  color: muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (showColumn)
                Expanded(
                  child: Text(
                    '  ·  ${board.column(card.columnId)?.name ?? 'Archived'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.labelSmall?.copyWith(color: muted),
                  ),
                )
              else
                const Spacer(),
              if (card.points > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: context.colors.outlineVariant),
                  ),
                  child: Text(
                    '${card.points}',
                    semanticsLabel: '${card.points} points',
                    style: context.text.labelSmall,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            card.title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: context.text.titleSmall,
          ),
          if (!settings.compactCards && card.labelIds.isNotEmpty) ...[
            const SizedBox(height: Gap.sm),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final id in card.labelIds)
                  if (labels.byId(id) case final label?)
                    Pill(
                      label.name,
                      color: context.readable(Color(label.color)),
                    ),
              ],
            ),
          ],
          _Footer(card: card, board: board, staleDays: settings.staleDays),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.card,
    required this.board,
    required this.staleDays,
  });

  final BoardCard card;
  final Board board;
  final int staleDays;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final muted = context.colors.onSurfaceVariant;
    final error = context.colors.error;
    final done = board.isDone(card.columnId);
    final blocked = openBlockers(
      card,
      context.watch<CollectionCubit<BoardCard>>().state.items,
      board,
    ).isNotEmpty;
    final days = card.daysInColumn(now);
    final working = !done && !board.isBacklog(card.columnId);
    final late = card.isLate(now) && !done;
    final facts = [
      if (blocked && !done) (Icons.block_rounded, 'Blocked', error),
      if (card.due != null)
        (Icons.schedule_rounded, Fmt.dayMonth(card.due!), late ? error : muted),
      if (card.checklist.isNotEmpty)
        (
          Icons.check_box_outlined,
          '${card.checkedCount}/${card.checklist.length}',
          muted,
        ),
      if (working && days >= staleDays)
        (
          Icons.hourglass_bottom_rounded,
          '${days}d here',
          context.readable(const Color(0xFFB45309)),
        ),
    ];
    if (facts.isEmpty && card.memberIds.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 10,
              runSpacing: 4,
              children: [
                for (final (icon, label, color) in facts)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 3,
                    children: [
                      Icon(icon, size: 14, color: color),
                      Text(
                        label,
                        style: context.text.labelSmall?.copyWith(color: color),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          MemberStack(memberIds: card.memberIds, size: 24),
        ],
      ),
    );
  }
}
