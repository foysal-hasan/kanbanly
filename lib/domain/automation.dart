import 'package:kanbanly/core/core.dart';

import 'card.dart';

enum RuleAction {
  assign('Assign someone'),
  unassign('Remove everyone'),
  addLabel('Add a label'),
  priority('Set the priority'),
  dueInDays('Set a due date'),
  clearDue('Clear the due date'),
  completeChecklist('Tick the whole checklist');

  const RuleAction(this.label);

  final String label;

  bool get needsValue => switch (this) {
    assign || addLabel || priority || dueInDays => true,
    unassign || clearDue || completeChecklist => false,
  };
}

/// "When a card enters [columnId], do [action]".
class AutomationRule extends Equatable {
  const AutomationRule({
    required this.id,
    required this.columnId,
    required this.action,
    this.value = '',
    this.enabled = true,
  });

  final String id;
  final String columnId;
  final RuleAction action;

  /// Member id, label id, priority name or number of days, by [action].
  final String value;
  final bool enabled;

  AutomationRule toggled() => AutomationRule(
    id: id,
    columnId: columnId,
    action: action,
    value: value,
    enabled: !enabled,
  );

  BoardCard apply(BoardCard card, DateTime now) => switch (action) {
    RuleAction.assign =>
      card.memberIds.contains(value)
          ? card
          : card.copyWith(memberIds: [...card.memberIds, value]),
    RuleAction.unassign => card.copyWith(memberIds: const []),
    RuleAction.addLabel => card.copyWith(labelIds: {...card.labelIds, value}),
    RuleAction.priority => card.copyWith(
      priority: CardPriority.values.byName(value),
    ),
    RuleAction.dueInDays => card.copyWith(
      due: () => DateTime(now.year, now.month, now.day + int.parse(value)),
    ),
    RuleAction.clearDue => card.copyWith(due: () => null),
    RuleAction.completeChecklist => card.copyWith(
      checklist: [
        for (final i in card.checklist) CheckItem(i.text, done: true),
      ],
    ),
  };

  @override
  List<Object?> get props => [id, columnId, action, value, enabled];
}
