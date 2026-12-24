import 'package:kanbanly/core/core.dart';

import 'board.dart';
import 'card.dart';
import 'workflow.dart';

class Member extends Entity {
  const Member({required this.id, required this.name, this.role = ''});

  @override
  final String id;
  final String name;

  /// Job title, not a permission.
  final String role;

  @override
  List<Object?> get props => [id, name, role];
}

enum ActivityKind { created, moved, commented, archived, restored }

class Activity extends Entity {
  const Activity({
    required this.id,
    required this.boardId,
    required this.cardId,
    required this.memberId,
    required this.kind,
    required this.at,
    this.text = '',
  });

  @override
  final String id;
  final String boardId;
  final String cardId;
  final String memberId;
  final ActivityKind kind;
  final DateTime at;

  /// The comment, or the column a card moved to.
  final String text;

  @override
  List<Object?> get props => [id, boardId, cardId, memberId, kind, at, text];
}

enum InboxKind { late, blocked, comment, overLimit, stale }

class InboxItem extends Equatable {
  const InboxItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.boardId,
    this.cardId,
    this.at,
  });

  final String id;
  final InboxKind kind;
  final String title;
  final String body;
  final String boardId;
  final String? cardId;
  final DateTime? at;

  @override
  List<Object?> get props => [id, kind, title, body, boardId, cardId, at];
}

/// What needs attention from the member [me], most pressing kinds first.
List<InboxItem> buildInbox({
  required String me,
  required List<Board> boards,
  required List<BoardCard> cards,
  required List<Activity> activity,
  required List<Member> members,
  required DateTime now,
  required int staleDays,
}) {
  final items = <InboxItem>[];
  final active = {
    for (final b in boards)
      if (!b.archived) b.id: b,
  };
  final names = {for (final m in members) m.id: m.name};
  for (final card in cards) {
    final board = active[card.boardId];
    if (board == null || card.archived || !card.memberIds.contains(me)) {
      continue;
    }
    InboxItem item(InboxKind kind, String body, String version) => InboxItem(
      id: '${kind.name}-${card.id}-$version',
      kind: kind,
      title: card.title,
      body: body,
      boardId: board.id,
      cardId: card.id,
    );
    if (board.isDone(card.columnId)) continue;
    if (card.isLate(now)) {
      items.add(
        item(
          InboxKind.late,
          'Was due ${Fmt.weekday(card.due!)}',
          Fmt.date(card.due!),
        ),
      );
    }
    final blockers = openBlockers(card, cards, board);
    if (blockers.isNotEmpty) {
      items.add(
        item(
          InboxKind.blocked,
          'Waiting for ${blockers.first.title}',
          blockers.map((b) => b.id).join('.'),
        ),
      );
    }
    final days = card.daysInColumn(now);
    if (!board.isBacklog(card.columnId) && days >= staleDays) {
      items.add(
        item(
          InboxKind.stale,
          '$days days in ${board.column(card.columnId)?.name ?? 'one column'}',
          '${card.visits.length}',
        ),
      );
    }
  }
  for (final board in active.values) {
    if (!board.memberIds.contains(me)) continue;
    for (final column in board.columns) {
      final count = cardsIn(cards, board.id, column.id).length;
      if (column.limit != null && count > column.limit!) {
        items.add(
          InboxItem(
            id: 'limit-${column.id}-$count',
            kind: InboxKind.overLimit,
            title: '${column.name} is over its limit',
            body: '$count cards, limit ${column.limit}, on ${board.name}',
            boardId: board.id,
          ),
        );
      }
    }
  }
  final mine = {
    for (final c in cards)
      if (c.memberIds.contains(me) && active.containsKey(c.boardId)) c.id: c,
  };
  for (final event in activity) {
    final card = mine[event.cardId];
    if (event.kind != ActivityKind.commented ||
        event.memberId == me ||
        card == null ||
        now.difference(event.at).inDays > 14) {
      continue;
    }
    items.add(
      InboxItem(
        id: 'comment-${event.id}',
        kind: InboxKind.comment,
        title: '${names[event.memberId] ?? 'Someone'} on ${card.title}',
        body: event.text,
        boardId: card.boardId,
        cardId: card.id,
        at: event.at,
      ),
    );
  }
  return items..sort((a, b) {
    final byKind = a.kind.index.compareTo(b.kind.index);
    return byKind != 0 || a.at == null || b.at == null
        ? byKind
        : b.at!.compareTo(a.at!);
  });
}
