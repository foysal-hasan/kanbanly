import 'package:kanbanly/core/core.dart';

import '../../domain/board.dart';
import '../../domain/card.dart';
import '../../domain/workspace.dart';
import '../widgets/board_actions.dart';
import '../widgets/visuals.dart';

class CardFormPage extends StatefulWidget {
  const CardFormPage({
    super.key,
    required this.boardId,
    this.card,
    this.column,
  });

  final String boardId;
  final BoardCard? card;

  /// Column of a new card. Defaults to the first one.
  final BoardColumn? column;

  @override
  State<CardFormPage> createState() => _CardFormPageState();
}

class _CardFormPageState extends State<CardFormPage> {
  static const _points = [0, 1, 2, 3, 5, 8, 13];

  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.card?.title);
  late final _description = TextEditingController(
    text: widget.card?.description,
  );
  late CardPriority _priority = widget.card?.priority ?? CardPriority.normal;
  late int _size = widget.card?.points ?? 0;
  late Set<String> _labels = widget.card?.labelIds ?? const {};
  late List<String> _members = widget.card?.memberIds ?? [context.me];
  late DateTime? _due = widget.card?.due;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickDue() async {
    final now = DateTime.now();
    final first = DateTime(now.year - 1);
    final current = _due ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: current.isBefore(first) ? now : current,
      firstDate: first,
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null && mounted) setState(() => _due = picked);
  }

  void _save(Board board) {
    if (!_form.currentState!.validate()) return;
    final cubit = context.read<CollectionCubit<BoardCard>>();
    final column = widget.column ?? board.columns.first;
    final base =
        widget.card ??
        BoardCard(
          id: newId(),
          number: nextCardNumber(cubit.items, board.id),
          boardId: board.id,
          columnId: column.id,
          title: '',
          position: positionBefore(
            cardsIn(cubit.items, board.id, column.id),
            null,
            null,
          ),
          visits: [ColumnVisit(column.id, DateTime.now())],
        );
    final card = base.copyWith(
      title: _title.text.trim(),
      description: _description.text.trim(),
      priority: _priority,
      points: _size,
      labelIds: _labels,
      memberIds: _members,
      due: () => _due,
    );
    if (widget.card == null) {
      cubit.add(card);
      context.logActivity(card, ActivityKind.created);
    } else {
      cubit.update(card);
    }
    context.pop<void>();
  }

  @override
  Widget build(BuildContext context) {
    final board = context.watch<CollectionCubit<Board>>().byId(widget.boardId);
    if (board == null) return const Scaffold();
    final labels = context.watch<CollectionCubit<CardLabel>>().state.items;
    final members = context.watch<CollectionCubit<Member>>();
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.card == null ? 'New card' : 'Edit card'),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(Gap.lg),
        child: FilledButton(
          onPressed: () => _save(board),
          child: const Text('Save card'),
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            TextFormField(
              controller: _title,
              maxLength: 100,
              textCapitalization: TextCapitalization.sentences,
              validator: Validators.required,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: Gap.sm),
            TextFormField(
              controller: _description,
              minLines: 3,
              maxLines: 8,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Description',
                alignLabelWithHint: true,
              ),
            ),
            const FieldLabel('Assignees'),
            Wrap(
              spacing: Gap.sm,
              runSpacing: Gap.sm,
              children: [
                for (final id in {...board.memberIds, ..._members})
                  if (members.byId(id) case final member?)
                    ToggleChip(
                      label: member.name,
                      selected: _members.contains(id),
                      onTap: () => setState(
                        () => _members = _members.contains(id)
                            ? _members.where((m) => m != id).toList()
                            : [..._members, id],
                      ),
                    ),
              ],
            ),
            const FieldLabel('Priority'),
            ChoiceChips<CardPriority>(
              values: CardPriority.values,
              selected: _priority,
              labelOf: (p) => p.label,
              onSelected: (p) => setState(() => _priority = p),
            ),
            const FieldLabel('Points'),
            ChoiceChips<int>(
              values: _points,
              selected: _size,
              labelOf: (p) => p == 0 ? 'None' : '$p',
              onSelected: (p) => setState(() => _size = p),
            ),
            const FieldLabel('Due date'),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDue,
                    icon: const Icon(Icons.event_rounded),
                    label: Text(
                      _due == null ? 'Set a date' : Fmt.weekday(_due!),
                    ),
                  ),
                ),
                if (_due != null)
                  IconButton(
                    tooltip: 'Clear due date',
                    onPressed: () => setState(() => _due = null),
                    icon: const Icon(Icons.close_rounded),
                  ),
              ],
            ),
            if (labels.isNotEmpty) const FieldLabel('Labels'),
            Wrap(
              spacing: Gap.sm,
              runSpacing: Gap.sm,
              children: [
                for (final label in labels)
                  ToggleChip(
                    label: label.name,
                    selected: _labels.contains(label.id),
                    onTap: () => setState(
                      () => _labels = _labels.contains(label.id)
                          ? _labels.difference({label.id})
                          : {..._labels, label.id},
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
