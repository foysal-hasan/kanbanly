import 'package:kanbanly/core/core.dart';

import '../../domain/board.dart';
import '../../domain/card.dart';
import 'board_actions.dart';
import 'card_tile.dart';
import 'quick_card_field.dart';

/// One column with its cards. Cards can be dragged between lanes.
class ColumnLane extends StatelessWidget {
  const ColumnLane({
    super.key,
    required this.board,
    required this.column,
    required this.cards,
    required this.hidden,
  });

  final Board board;
  final BoardColumn column;
  final List<BoardCard> cards;

  /// Cards in this column that the current filter hides.
  final int hidden;

  static const width = 284.0;

  @override
  Widget build(BuildContext context) {
    final color = Color(board.color);
    final total = cards.length + hidden;
    final over = column.limit != null && total > column.limit!;
    final points = cards.fold<int>(0, (sum, c) => sum + c.points);
    return DragTarget<BoardCard>(
      onAcceptWithDetails: (details) =>
          context.moveCard(details.data, board, column),
      builder: (context, candidates, _) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: width,
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: candidates.isEmpty ? 0.08 : 0.18),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: candidates.isEmpty ? Colors.transparent : color,
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 2, 4, 10),
              child: Row(
                children: [
                  if (board.isDone(column.id))
                    const Padding(
                      padding: EdgeInsets.only(right: 6),
                      child: Icon(
                        Icons.check_circle_rounded,
                        size: 18,
                        color: Color(0xFF16A34A),
                      ),
                    ),
                  Flexible(
                    child: Text(
                      column.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleMedium,
                    ),
                  ),
                  const SizedBox(width: Gap.sm),
                  Pill(
                    column.limit == null ? '$total' : '$total/${column.limit}',
                    color: over
                        ? context.colors.error
                        : context.colors.onSurfaceVariant,
                    icon: over ? Icons.warning_amber_rounded : null,
                  ),
                  const Spacer(),
                  if (points > 0)
                    Text(
                      '$points pts',
                      style: context.text.labelSmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final card in cards)
                    _DraggableCard(
                      key: ValueKey(card.id),
                      card: card,
                      board: board,
                      onDropBefore: (moving) =>
                          context.moveCard(moving, board, column, before: card),
                    ),
                  if (cards.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: Gap.xxl),
                      child: Text(
                        hidden > 0
                            ? '$hidden hidden by the filter'
                            : 'Drop a card here',
                        textAlign: TextAlign.center,
                        style: context.text.bodySmall?.copyWith(
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            QuickCardField(board: board, column: column),
          ],
        ),
      ),
    );
  }
}

class _DraggableCard extends StatelessWidget {
  const _DraggableCard({
    super.key,
    required this.card,
    required this.board,
    required this.onDropBefore,
  });

  final BoardCard card;
  final Board board;
  final ValueChanged<BoardCard> onDropBefore;

  @override
  Widget build(BuildContext context) {
    final tile = CardTile(card: card, board: board);
    return DragTarget<BoardCard>(
      onWillAcceptWithDetails: (details) => details.data.id != card.id,
      onAcceptWithDetails: (details) => onDropBefore(details.data),
      builder: (context, candidates, _) => Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: candidates.isEmpty ? 0 : 48,
            margin: EdgeInsets.only(bottom: candidates.isEmpty ? 0 : 8),
            decoration: BoxDecoration(
              color: Color(board.color).withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.sm),
            child: LongPressDraggable<BoardCard>(
              data: card,
              delay: const Duration(milliseconds: 250),
              feedback: Transform.rotate(
                angle: 0.04,
                child: SizedBox(
                  width: ColumnLane.width - 24,
                  child: Material(
                    elevation: 10,
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: tile,
                  ),
                ),
              ),
              childWhenDragging: Opacity(opacity: 0.3, child: tile),
              child: SizedBox(width: double.infinity, child: tile),
            ),
          ),
        ],
      ),
    );
  }
}
