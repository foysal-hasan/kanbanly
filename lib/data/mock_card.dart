import 'package:kanbanly/core/core.dart';

const _columns = {
  'b1': ['o1', 'o2', 'o3', 'o4', 'o5'],
  'b2': ['d1', 'd2', 'd3', 'd4'],
  'b3': ['h1', 'h2', 'h3', 'h4'],
  'b4': ['a1', 'a2'],
};

String mockAgo(num days) {
  final now = DateTime.now();
  final whole = days.floor();
  if (whole == 0) {
    return now
        .subtract(Duration(minutes: (days * 24 * 60).round()))
        .toIso8601String();
  }
  return DateTime(
    now.year,
    now.month,
    now.day - whole,
    9 + (days * 10).round() % 8,
    (days * 100).round() % 60,
  ).toIso8601String();
}

final Map<String, int> _numbers = {};

/// [stays] lists how many days ago the card entered each column in turn, so the
/// last entry decides where it is now.
Json mockCard(
  String board,
  String title,
  List<num> stays, {
  List<String> labels = const [],
  List<String> people = const [],
  String text = '',
  List<String> checklist = const [],
  int checked = 0,
  int? due,
  String priority = 'normal',
  int points = 0,
  List<String> blockedBy = const [],
  bool archived = false,
}) {
  final now = DateTime.now();
  final number = _numbers.update(board, (n) => n + 1, ifAbsent: () => 1);
  final columns = _columns[board]!;
  return {
    'id': '$board-$number',
    'number': number,
    'boardId': board,
    'columnId': columns[stays.length - 1],
    'title': title,
    'description': text,
    'position': number,
    'priority': priority,
    'points': points,
    'labelIds': labels,
    'memberIds': people,
    'checklist': [
      for (final (i, item) in checklist.indexed)
        {'text': item, 'done': i < checked},
    ],
    'blockedBy': blockedBy,
    'due': due == null
        ? null
        : DateTime(now.year, now.month, now.day + due).toIso8601String(),
    'archived': archived,
    'visits': [
      for (final (i, days) in stays.indexed)
        {'columnId': columns[i], 'at': mockAgo(days)},
    ],
  };
}
