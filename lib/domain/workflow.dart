import 'board.dart';
import 'card.dart';

/// Whether a card may enter a column.
sealed class MoveCheck {
  const MoveCheck();
}

class MoveAllowed extends MoveCheck {
  const MoveAllowed({this.warning});

  /// Shown after the move, for example when a soft limit is passed.
  final String? warning;
}

class MoveDenied extends MoveCheck {
  const MoveDenied(this.reason);

  final String reason;
}

/// Unfinished cards that [card] waits for. Archived and deleted cards no longer
/// block.
List<BoardCard> openBlockers(
  BoardCard card,
  Iterable<BoardCard> cards,
  Board board,
) => [
  for (final other in cards)
    if (card.blockedBy.contains(other.id) &&
        !other.archived &&
        !board.isDone(other.columnId))
      other,
];

MoveCheck checkMove({
  required BoardCard card,
  required Board board,
  required BoardColumn target,
  required Iterable<BoardCard> cards,
  required bool strictLimits,
}) {
  if (card.columnId == target.id) return const MoveAllowed();
  if (board.isDone(target.id)) {
    final blockers = openBlockers(card, cards, board);
    if (blockers.isNotEmpty) {
      return MoveDenied(
        'Finish ${blockers.map((b) => '${board.key}-${b.number}').join(', ')} first',
      );
    }
  }
  final limit = target.limit;
  if (limit != null && cardsIn(cards, board.id, target.id).length >= limit) {
    return strictLimits
        ? MoveDenied('${target.name} is full ($limit cards)')
        : MoveAllowed(warning: '${target.name} is over its limit of $limit');
  }
  return const MoveAllowed();
}

/// Places [card] in [columnId] and runs the board's automations for it.
BoardCard enterColumn({
  required BoardCard card,
  required Board board,
  required String columnId,
  required double position,
  required DateTime now,
}) {
  if (card.columnId == columnId) return card.copyWith(position: position);
  final moved = card.copyWith(
    columnId: columnId,
    position: position,
    visits: [...card.visits, ColumnVisit(columnId, now)],
  );
  return board.rules
      .where((r) => r.enabled && r.columnId == columnId)
      .fold(moved, (result, rule) => rule.apply(result, now));
}

/// Whether making [card] wait for [blocker] would close a loop.
bool wouldCreateCycle(
  BoardCard card,
  BoardCard blocker,
  Iterable<BoardCard> cards,
) {
  final byId = {for (final c in cards) c.id: c};
  final seen = <String>{};
  bool reaches(String id) {
    if (id == card.id) return true;
    if (!seen.add(id)) return false;
    return byId[id]?.blockedBy.any(reaches) ?? false;
  }

  return reaches(blocker.id);
}
