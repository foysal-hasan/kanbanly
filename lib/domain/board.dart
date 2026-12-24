import 'package:kanbanly/core/core.dart';

import 'automation.dart';

class BoardColumn extends Equatable {
  const BoardColumn({required this.id, required this.name, this.limit});

  final String id;
  final String name;

  /// Most cards allowed at once. Null means unlimited.
  final int? limit;

  @override
  List<Object?> get props => [id, name, limit];
}

class Board extends Entity {
  const Board({
    required this.id,
    required this.key,
    required this.name,
    required this.color,
    required this.columns,
    this.description = '',
    this.memberIds = const [],
    this.rules = const [],
    this.starred = false,
    this.archived = false,
  });

  @override
  final String id;

  /// Prefix of card references, such as ORB in ORB-12.
  final String key;
  final String name;
  final String description;
  final int color;

  /// The first column is the backlog and the last one holds finished work.
  final List<BoardColumn> columns;
  final List<String> memberIds;
  final List<AutomationRule> rules;
  final bool starred;
  final bool archived;

  Board copyWith({
    String? key,
    String? name,
    String? description,
    int? color,
    List<BoardColumn>? columns,
    List<String>? memberIds,
    List<AutomationRule>? rules,
    bool? starred,
    bool? archived,
  }) => Board(
    id: id,
    key: key ?? this.key,
    name: name ?? this.name,
    description: description ?? this.description,
    color: color ?? this.color,
    columns: columns ?? this.columns,
    memberIds: memberIds ?? this.memberIds,
    rules: rules ?? this.rules,
    starred: starred ?? this.starred,
    archived: archived ?? this.archived,
  );

  BoardColumn? column(String columnId) =>
      columns.where((c) => c.id == columnId).firstOrNull;

  bool isDone(String columnId) =>
      columns.isNotEmpty && columns.last.id == columnId;

  bool isBacklog(String columnId) =>
      columns.isNotEmpty && columns.first.id == columnId;

  /// The column after [columnId], or null at the end.
  BoardColumn? next(String columnId) {
    final index = columns.indexWhere((c) => c.id == columnId);
    return index < 0 || index + 1 >= columns.length ? null : columns[index + 1];
  }

  @override
  List<Object?> get props => [
    id,
    key,
    name,
    description,
    color,
    columns,
    memberIds,
    rules,
    starred,
    archived,
  ];
}

/// Two or three letters taken from [name], unique among [taken].
String suggestBoardKey(String name, Iterable<String> taken) {
  final words = name
      .toUpperCase()
      .replaceAll(RegExp('[^A-Z0-9 ]'), '')
      .split(' ')
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return '';
  final base = words.length == 1
      ? words.first.substring(0, words.first.length.clamp(0, 3))
      : words.take(3).map((w) => w[0]).join();
  var key = base;
  for (var i = 2; taken.contains(key); i++) {
    key = '$base$i';
  }
  return key;
}

/// Column sets offered for new boards.
enum BoardTemplate {
  basic('Basic', ['To do', 'Doing', 'Done'], [null, 3, null]),
  software(
    'Software',
    ['Backlog', 'Ready', 'In progress', 'Review', 'Done'],
    [null, 5, 3, 3, null],
  ),
  content(
    'Content',
    ['Ideas', 'Writing', 'Editing', 'Published'],
    [null, 2, 2, null],
  ),
  hiring(
    'Hiring',
    ['Applied', 'Screening', 'Interview', 'Offer', 'Closed'],
    [null, 6, 4, 2, null],
  );

  const BoardTemplate(this.label, this.columnNames, this.limits);

  final String label;
  final List<String> columnNames;
  final List<int?> limits;

  List<BoardColumn> columns(String Function() newId) => [
    for (final (i, name) in columnNames.indexed)
      BoardColumn(id: newId(), name: name, limit: limits[i]),
  ];
}
