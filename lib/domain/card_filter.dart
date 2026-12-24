import 'package:kanbanly/core/core.dart';

import 'card.dart';

enum CardSort {
  updated('Recently moved'),
  due('Due date'),
  priority('Priority'),
  points('Largest first');

  const CardSort(this.label);

  final String label;
}

class CardFilter extends Equatable {
  const CardFilter({
    this.query = '',
    this.memberId,
    this.labelIds = const {},
    this.priorities = const {},
    this.lateOnly = false,
    this.sort = CardSort.updated,
  });

  final String query;
  final String? memberId;
  final Set<String> labelIds;
  final Set<CardPriority> priorities;
  final bool lateOnly;
  final CardSort sort;

  bool get isActive => criteria > 0 || query.trim().isNotEmpty;

  int get criteria => [
    memberId != null,
    labelIds.isNotEmpty,
    priorities.isNotEmpty,
    lateOnly,
  ].where((on) => on).length;

  CardFilter copyWith({
    String? query,
    String? Function()? memberId,
    Set<String>? labelIds,
    Set<CardPriority>? priorities,
    bool? lateOnly,
    CardSort? sort,
  }) => CardFilter(
    query: query ?? this.query,
    memberId: memberId == null ? this.memberId : memberId(),
    labelIds: labelIds ?? this.labelIds,
    priorities: priorities ?? this.priorities,
    lateOnly: lateOnly ?? this.lateOnly,
    sort: sort ?? this.sort,
  );

  /// [reference] is the visible card key, such as ORB-12.
  bool matches(BoardCard card, DateTime now, {String reference = ''}) {
    final text = query.trim().toLowerCase();
    return (memberId == null || card.memberIds.contains(memberId)) &&
        (labelIds.isEmpty || card.labelIds.any(labelIds.contains)) &&
        (priorities.isEmpty || priorities.contains(card.priority)) &&
        (!lateOnly || card.isLate(now)) &&
        (text.isEmpty ||
            '$reference\n${card.title}\n${card.description}'
                .toLowerCase()
                .contains(text));
  }

  int compare(BoardCard a, BoardCard b) => switch (sort) {
    CardSort.updated => b.enteredColumnAt.compareTo(a.enteredColumnAt),
    CardSort.due => (a.due ?? DateTime(9999)).compareTo(
      b.due ?? DateTime(9999),
    ),
    CardSort.priority => a.priority.index.compareTo(b.priority.index),
    CardSort.points => b.points.compareTo(a.points),
  };

  @override
  List<Object?> get props => [
    query,
    memberId,
    labelIds,
    priorities,
    lateOnly,
    sort,
  ];
}
