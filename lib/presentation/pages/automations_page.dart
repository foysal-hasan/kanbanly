import 'package:kanbanly/core/core.dart';

import '../../domain/automation.dart';
import '../../domain/board.dart';
import '../../domain/card.dart';
import '../../domain/workspace.dart';
import '../widgets/rule_form.dart';
import '../widgets/visuals.dart';

class AutomationsPage extends StatelessWidget {
  const AutomationsPage({super.key, required this.boardId});

  final String boardId;

  void _setRules(
    BuildContext context,
    Board board,
    List<AutomationRule> rules,
  ) => context.read<CollectionCubit<Board>>().update(
    board.copyWith(rules: rules),
  );

  Future<void> _edit(
    BuildContext context,
    Board board, [
    AutomationRule? rule,
  ]) async {
    final saved = await context.sheet<AutomationRule>(
      (_) => RuleForm(board: board, rule: rule),
    );
    if (saved == null || !context.mounted) return;
    _setRules(context, board, [
      for (final r in board.rules) r.id == saved.id ? saved : r,
      if (rule == null) saved,
    ]);
  }

  void _delete(BuildContext context, Board board, AutomationRule rule) {
    final cubit = context.read<CollectionCubit<Board>>();
    _setRules(
      context,
      board,
      board.rules.where((r) => r.id != rule.id).toList(),
    );
    context.undoToast('Automation deleted', () => cubit.update(board));
  }

  @override
  Widget build(BuildContext context) {
    final board = context.watch<CollectionCubit<Board>>().byId(boardId);
    if (board == null) return const Scaffold();
    return Scaffold(
      appBar: AppBar(title: const Text('Automations')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_rule',
        onPressed: () => _edit(context, board),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New rule'),
      ),
      body: board.rules.isEmpty
          ? const EmptyState(
              icon: Icons.bolt_rounded,
              title: 'Let the board do the chores',
              message:
                  'Assign a reviewer or set a due date whenever a card enters '
                  'a column.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              children: [
                Text(
                  'Rules run in this order when a card enters the column.',
                  style: context.text.bodyMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                for (final column in board.columns)
                  if (board.rules.any((r) => r.columnId == column.id)) ...[
                    SectionHeader('Enters ${column.name}'),
                    for (final rule in board.rules)
                      if (rule.columnId == column.id)
                        Padding(
                          padding: const EdgeInsets.only(bottom: Gap.sm),
                          child: _RuleTile(
                            rule: rule,
                            onTap: () => _edit(context, board, rule),
                            onDelete: () => _delete(context, board, rule),
                            onToggle: () => _setRules(context, board, [
                              for (final r in board.rules)
                                r.id == rule.id ? r.toggled() : r,
                            ]),
                          ),
                        ),
                  ],
              ],
            ),
    );
  }
}

class _RuleTile extends StatelessWidget {
  const _RuleTile({
    required this.rule,
    required this.onTap,
    required this.onToggle,
    required this.onDelete,
  });

  final AutomationRule rule;
  final VoidCallback onTap;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  String _describe(BuildContext context) {
    final members = context.watch<CollectionCubit<Member>>();
    final labels = context.watch<CollectionCubit<CardLabel>>();
    return switch (rule.action) {
      RuleAction.assign =>
        'Assign ${members.byId(rule.value)?.name ?? 'a former member'}',
      RuleAction.addLabel =>
        'Add label ${labels.byId(rule.value)?.name ?? 'that was deleted'}',
      RuleAction.priority =>
        'Set priority to ${CardPriority.values.byName(rule.value).label}',
      RuleAction.dueInDays =>
        rule.value == '0' ? 'Due the same day' : 'Due in ${rule.value} days',
      final action => action.label,
    };
  }

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
    onTap: onTap,
    child: Row(
      children: [
        Icon(
          Icons.bolt_rounded,
          color: rule.enabled
              ? context.colors.tertiary
              : context.colors.outlineVariant,
        ),
        const SizedBox(width: Gap.md),
        Expanded(
          child: Text(_describe(context), style: context.text.titleSmall),
        ),
        Switch(value: rule.enabled, onChanged: (_) => onToggle()),
        IconButton(
          tooltip: 'Delete rule',
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline_rounded, size: 20),
        ),
      ],
    ),
  );
}
