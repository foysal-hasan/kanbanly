import 'package:kanbanly/core/core.dart';

import '../domain/automation.dart';
import '../domain/board.dart';
import '../domain/card.dart';
import '../domain/workspace.dart';

List<Json> _list(Object? value) =>
    (value as List<dynamic>? ?? const []).cast<Json>();

List<String> _strings(Object? value) =>
    (value as List<dynamic>? ?? const []).cast<String>();

Board boardFromJson(Json json) => Board(
  id: json['id'] as String,
  key: json['key'] as String,
  name: json['name'] as String,
  description: json['description'] as String? ?? '',
  color: (json['color'] as num).toInt(),
  columns: [
    for (final c in _list(json['columns']))
      BoardColumn(
        id: c['id'] as String,
        name: c['name'] as String,
        limit: (c['limit'] as num?)?.toInt(),
      ),
  ],
  memberIds: _strings(json['memberIds']),
  rules: [
    for (final r in _list(json['rules']))
      AutomationRule(
        id: r['id'] as String,
        columnId: r['columnId'] as String,
        action: RuleAction.values.byName(r['action'] as String),
        value: r['value'] as String? ?? '',
        enabled: r['enabled'] as bool? ?? true,
      ),
  ],
  starred: json['starred'] as bool? ?? false,
  archived: json['archived'] as bool? ?? false,
);

Json boardToJson(Board board) => {
  'id': board.id,
  'key': board.key,
  'name': board.name,
  'description': board.description,
  'color': board.color,
  'columns': [
    for (final c in board.columns)
      {'id': c.id, 'name': c.name, 'limit': c.limit},
  ],
  'memberIds': board.memberIds,
  'rules': [
    for (final r in board.rules)
      {
        'id': r.id,
        'columnId': r.columnId,
        'action': r.action.name,
        'value': r.value,
        'enabled': r.enabled,
      },
  ],
  'starred': board.starred,
  'archived': board.archived,
};

BoardCard cardFromJson(Json json) => BoardCard(
  id: json['id'] as String,
  number: (json['number'] as num).toInt(),
  boardId: json['boardId'] as String,
  columnId: json['columnId'] as String,
  title: json['title'] as String,
  description: json['description'] as String? ?? '',
  position: (json['position'] as num).toDouble(),
  priority: CardPriority.values.byName(json['priority'] as String),
  points: (json['points'] as num? ?? 0).toInt(),
  labelIds: _strings(json['labelIds']).toSet(),
  memberIds: _strings(json['memberIds']),
  checklist: [
    for (final i in _list(json['checklist']))
      CheckItem(i['text'] as String, done: i['done'] as bool),
  ],
  blockedBy: _strings(json['blockedBy']),
  due: json['due'] == null ? null : DateTime.parse(json['due'] as String),
  archived: json['archived'] as bool? ?? false,
  visits: [
    for (final v in _list(json['visits']))
      ColumnVisit(v['columnId'] as String, DateTime.parse(v['at'] as String)),
  ],
);

Json cardToJson(BoardCard card) => {
  'id': card.id,
  'number': card.number,
  'boardId': card.boardId,
  'columnId': card.columnId,
  'title': card.title,
  'description': card.description,
  'position': card.position,
  'priority': card.priority.name,
  'points': card.points,
  'labelIds': card.labelIds.toList(),
  'memberIds': card.memberIds,
  'checklist': [
    for (final i in card.checklist) {'text': i.text, 'done': i.done},
  ],
  'blockedBy': card.blockedBy,
  'due': card.due?.toIso8601String(),
  'archived': card.archived,
  'visits': [
    for (final v in card.visits)
      {'columnId': v.columnId, 'at': v.at.toIso8601String()},
  ],
};

CardLabel labelFromJson(Json json) => CardLabel(
  id: json['id'] as String,
  name: json['name'] as String,
  color: (json['color'] as num).toInt(),
);

Json labelToJson(CardLabel label) => {
  'id': label.id,
  'name': label.name,
  'color': label.color,
};

Member memberFromJson(Json json) => Member(
  id: json['id'] as String,
  name: json['name'] as String,
  role: json['role'] as String? ?? '',
);

Json memberToJson(Member member) => {
  'id': member.id,
  'name': member.name,
  'role': member.role,
};

Activity activityFromJson(Json json) => Activity(
  id: json['id'] as String,
  boardId: json['boardId'] as String,
  cardId: json['cardId'] as String,
  memberId: json['memberId'] as String,
  kind: ActivityKind.values.byName(json['kind'] as String),
  at: DateTime.parse(json['at'] as String),
  text: json['text'] as String? ?? '',
);

Json activityToJson(Activity activity) => {
  'id': activity.id,
  'boardId': activity.boardId,
  'cardId': activity.cardId,
  'memberId': activity.memberId,
  'kind': activity.kind.name,
  'at': activity.at.toIso8601String(),
  'text': activity.text,
};
