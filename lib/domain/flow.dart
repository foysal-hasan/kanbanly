import 'board.dart';
import 'card.dart';

/// Time from first leaving the backlog to reaching the last column, or null for
/// unfinished cards.
Duration? cycleTime(BoardCard card, Board board) {
  if (!board.isDone(card.columnId)) return null;
  final started = card.visits
      .where((v) => !board.isBacklog(v.columnId))
      .firstOrNull;
  final finished = finishedAt(card, board);
  if (started == null || finished == null) return null;
  return finished.difference(started.at);
}

/// The latest arrival in the last column, for cards that are still there.
DateTime? finishedAt(BoardCard card, Board board) =>
    board.isDone(card.columnId) ? card.enteredColumnAt : null;

Duration? medianCycleTime(Iterable<BoardCard> cards, Board board) {
  final times = [for (final c in cards) ?cycleTime(c, board)]..sort();
  if (times.isEmpty) return null;
  final middle = times.length ~/ 2;
  return times.length.isOdd
      ? times[middle]
      : (times[middle - 1] + times[middle]) ~/ 2;
}

/// Finished cards per week, oldest first; the last week ends today.
List<int> throughput(
  Iterable<BoardCard> cards,
  Board board,
  DateTime now, {
  int weeks = 6,
}) {
  final counts = List.filled(weeks, 0);
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  for (final card in cards) {
    final done = finishedAt(card, board);
    if (done == null) continue;
    final week = tomorrow.difference(done).inHours ~/ (24 * 7);
    if (week < weeks) counts[weeks - 1 - week]++;
  }
  return counts;
}

/// Average days per visit in each working column. The backlog and the last
/// column are waiting areas and left out.
List<(BoardColumn, double)> timeInColumns(
  Iterable<BoardCard> cards,
  Board board,
  DateTime now,
) => [
  for (final column in board.columns)
    if (!board.isBacklog(column.id) && !board.isDone(column.id))
      (column, _averageDays(cards, column.id, now)),
];

double _averageDays(Iterable<BoardCard> cards, String columnId, DateTime now) {
  final stays = <int>[];
  for (final card in cards) {
    for (final (i, visit) in card.visits.indexed) {
      if (visit.columnId != columnId) continue;
      final end = i + 1 < card.visits.length ? card.visits[i + 1].at : now;
      stays.add(end.difference(visit.at).inMinutes);
    }
  }
  if (stays.isEmpty) return 0;
  return stays.reduce((a, b) => a + b) / stays.length / (24 * 60);
}

/// Cards per column at the end of each of the last [days] days. The outer list
/// follows the board's columns, the inner one runs oldest to newest.
List<List<int>> cumulativeFlow(
  Iterable<BoardCard> cards,
  Board board,
  DateTime now, {
  int days = 21,
}) {
  final result = [for (final _ in board.columns) List.filled(days, 0)];
  final index = {for (final (i, c) in board.columns.indexed) c.id: i};
  for (var d = 0; d < days; d++) {
    final end = DateTime(now.year, now.month, now.day - days + 2 + d);
    for (final card in cards) {
      final column = card.visits
          .where((v) => v.at.isBefore(end))
          .lastOrNull
          ?.columnId;
      final at = index[column];
      if (at != null) result[at][d]++;
    }
  }
  return result;
}
