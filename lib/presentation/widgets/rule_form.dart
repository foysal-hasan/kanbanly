import 'package:kanbanly/core/core.dart';

import '../../domain/automation.dart';
import '../../domain/board.dart';
import '../../domain/card.dart';
import '../../domain/workspace.dart';

/// Sheet that pops with the finished rule.
class RuleForm extends StatefulWidget {
  const RuleForm({super.key, required this.board, this.rule});

  final Board board;
  final AutomationRule? rule;

  @override
  State<RuleForm> createState() => _RuleFormState();
}

class _RuleFormState extends State<RuleForm> {
  final _form = GlobalKey<FormState>();
  late String _columnId = widget.rule?.columnId ?? widget.board.columns.last.id;
  late RuleAction _action = widget.rule?.action ?? RuleAction.assign;
  late String? _value = widget.rule?.value;

  List<(String, String)> _options() => switch (_action) {
    RuleAction.assign => [
      for (final m in context.read<CollectionCubit<Member>>().items)
        if (widget.board.memberIds.contains(m.id)) (m.id, m.name),
    ],
    RuleAction.addLabel => [
      for (final l in context.read<CollectionCubit<CardLabel>>().items)
        (l.id, l.name),
    ],
    RuleAction.priority => [
      for (final p in CardPriority.values) (p.name, p.label),
    ],
    RuleAction.dueInDays => [
      for (final days in const [0, 1, 2, 3, 4, 5, 7, 14])
        ('$days', days == 0 ? 'The same day' : 'In $days days'),
    ],
    _ => const [],
  };

  void _save() {
    if (!_form.currentState!.validate()) return;
    context.pop(
      AutomationRule(
        id: widget.rule?.id ?? newId(),
        columnId: _columnId,
        action: _action,
        value: _action.needsValue ? _value! : '',
        enabled: widget.rule?.enabled ?? true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final options = _options();
    final known = options.any((o) => o.$1 == _value);
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.rule == null ? 'New rule' : 'Edit rule',
            style: context.text.titleLarge,
          ),
          const SizedBox(height: Gap.lg),
          DropdownButtonFormField<String>(
            initialValue: _columnId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'When a card enters'),
            items: [
              for (final column in widget.board.columns)
                DropdownMenuItem(value: column.id, child: Text(column.name)),
            ],
            onChanged: (id) => _columnId = id!,
          ),
          const SizedBox(height: Gap.md),
          DropdownButtonFormField<RuleAction>(
            initialValue: _action,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Then'),
            items: [
              for (final action in RuleAction.values)
                DropdownMenuItem(value: action, child: Text(action.label)),
            ],
            onChanged: (action) => setState(() {
              _action = action!;
              _value = null;
            }),
          ),
          if (_action.needsValue) ...[
            const SizedBox(height: Gap.md),
            DropdownButtonFormField<String>(
              key: ValueKey(_action),
              initialValue: known ? _value : null,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: switch (_action) {
                  RuleAction.assign => 'Who',
                  RuleAction.addLabel => 'Label',
                  RuleAction.priority => 'Priority',
                  _ => 'When',
                },
              ),
              validator: (v) => v == null ? 'Choose one' : null,
              items: [
                for (final (value, label) in options)
                  DropdownMenuItem(value: value, child: Text(label)),
              ],
              onChanged: (value) => _value = value,
            ),
          ],
          const SizedBox(height: Gap.xl),
          FilledButton(onPressed: _save, child: const Text('Save rule')),
        ],
      ),
    );
  }
}
