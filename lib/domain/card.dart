import 'package:kanbanly/core/core.dart';

enum CardPriority {
  urgent('Urgent'),
  high('High'),
  normal('Normal'),
  low('Low');

  const CardPriority(this.label);

  final String label;
}

class CardLabel extends Entity {
  const CardLabel({required this.id, required this.name, required this.color});

  @override
  final String id;
  final String name;
  final int color;

  @override
  List<Object?> get props => [id, name, color];
}

class CheckItem extends Equatable {
  const CheckItem(this.text, {this.done = false});

  final String text;
  final bool done;

  @override
  List<Object?> get props => [text, done];
}

/// A stay in a column, from [at] until the next visit starts.
class ColumnVisit extends Equatable {
  const ColumnVisit(this.columnId, this.at);

  final String columnId;
  final DateTime at;

  @override
  List<Object?> get props => [columnId, at];
}

class BoardCard extends Entity {
  const BoardCard({
    required this.id,
    required this.number,
    required this.boardId,
    required this.columnId,
    required this.title,
    required this.position,
    required this.visits,
    this.description = '',
    this.priority = CardPriority.normal,
    this.points = 0,
    this.labelIds = const {},
    this.memberIds = const [],
    this.checklist = const [],
    this.blockedBy = const [],
    this.due,
    this.archived = false,
  });

  @override
  final String id;

  /// Sequential within the board.
  final int number;
  final String boardId;
  final String columnId;
  final String title;
  final String description;
  final double position;
  final CardPriority priority;

  /// Effort estimate; zero when not estimated.
  final int points;
  final Set<String> labelIds;
  final List<String> memberIds;
  final List<CheckItem> checklist;

  /// Ids of cards that must be finished first.
  final List<String> blockedBy;
  final DateTime? due;
  final bool archived;

  /// Column history, oldest first. Never empty.
  final List<ColumnVisit> visits;

  int get checkedCount => checklist.where((i) => i.done).length;
  DateTime get createdAt => visits.first.at;
  DateTime get enteredColumnAt => visits.last.at;

  /// Whole days spent in the current column.
  int daysInColumn(DateTime now) => now.difference(enteredColumnAt).inDays;

  bool isLate(DateTime now) =>
      due != null && due!.dateOnly.isBefore(now.dateOnly);

  BoardCard copyWith({
    String? boardId,
    int? number,
    String? columnId,
    String? title,
    String? description,
    double? position,
    CardPriority? priority,
    int? points,
    Set<String>? labelIds,
    List<String>? memberIds,
    List<CheckItem>? checklist,
    List<String>? blockedBy,
    DateTime? Function()? due,
    bool? archived,
    List<ColumnVisit>? visits,
  }) => BoardCard(
    id: id,
    number: number ?? this.number,
    boardId: boardId ?? this.boardId,
    columnId: columnId ?? this.columnId,
    title: title ?? this.title,
    description: description ?? this.description,
    position: position ?? this.position,
    priority: priority ?? this.priority,
    points: points ?? this.points,
    labelIds: labelIds ?? this.labelIds,
    memberIds: memberIds ?? this.memberIds,
    checklist: checklist ?? this.checklist,
    blockedBy: blockedBy ?? this.blockedBy,
    due: due == null ? this.due : due(),
    archived: archived ?? this.archived,
    visits: visits ?? this.visits,
  );

  BoardCard toggleCheck(int index) => copyWith(
    checklist: [
      for (final (i, item) in checklist.indexed)
        i == index ? CheckItem(item.text, done: !item.done) : item,
    ],
  );

  @override
  List<Object?> get props => [
    id,
    number,
    boardId,
    columnId,
    title,
    description,
    position,
    priority,
    points,
    labelIds,
    memberIds,
    checklist,
    blockedBy,
    due,
    archived,
    visits,
  ];
}

List<BoardCard> cardsIn(
  Iterable<BoardCard> cards,
  String boardId,
  String columnId,
) =>
    cards
        .where(
          (c) => !c.archived && c.boardId == boardId && c.columnId == columnId,
        )
        .toList()
      ..sort((a, b) => a.position.compareTo(b.position));

/// Position that places [moving] before [before], or at the end when null.
double positionBefore(
  List<BoardCard> column,
  BoardCard? moving,
  BoardCard? before,
) {
  final others = column.where((c) => c.id != moving?.id).toList();
  final index = before == null
      ? others.length
      : others.indexWhere((c) => c.id == before.id);
  if (others.isEmpty) return 0;
  if (index < 0 || index == others.length) return others.last.position + 1;
  if (index == 0) return others.first.position - 1;
  return (others[index - 1].position + others[index].position) / 2;
}

/// The number for the next card of a board. Archived cards keep theirs.
int nextCardNumber(Iterable<BoardCard> cards, String boardId) =>
    cards
        .where((c) => c.boardId == boardId)
        .fold(0, (max, c) => c.number > max ? c.number : max) +
    1;
