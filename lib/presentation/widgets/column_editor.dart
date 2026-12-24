import 'package:kanbanly/core/core.dart';

import '../../domain/board.dart';

/// Reorderable list of columns with names and card limits.
class ColumnEditor extends StatelessWidget {
  const ColumnEditor({
    super.key,
    required this.columns,
    required this.canRemove,
    required this.onChanged,
  });

  final List<BoardColumn> columns;
  final bool Function(BoardColumn column) canRemove;
  final ValueChanged<List<BoardColumn>> onChanged;

  Future<void> _edit(BuildContext context, [int? index]) async {
    final column = await context.sheet<BoardColumn>(
      (_) => _ColumnForm(column: index == null ? null : columns[index]),
    );
    if (column == null) return;
    final next = [...columns];
    if (index == null) {
      // New stages go before the final column.
      next.insert(next.length - 1, column);
    } else {
      next[index] = column;
    }
    onChanged(next);
  }

  void _remove(BuildContext context, int index) {
    if (columns.length <= 2) {
      return context.toast('A board needs a first and a last column');
    }
    if (!canRemove(columns[index])) {
      return context.toast('Move the cards out of this column first');
    }
    onChanged([...columns]..removeAt(index));
  }

  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorderItem: (from, to) {
            final next = [...columns];
            final moved = next.removeAt(from);
            onChanged(next..insert(to, moved));
          },
          children: [
            for (final (i, column) in columns.indexed)
              ListTile(
                key: ValueKey(column.id),
                contentPadding: const EdgeInsets.only(left: 12, right: 4),
                leading: ReorderableDragStartListener(
                  index: i,
                  child: const Icon(Icons.drag_indicator_rounded),
                ),
                title: Text(column.name),
                subtitle: Text(
                  [
                    if (i == 0) 'Backlog',
                    if (i == columns.length - 1) 'Finished work',
                    column.limit == null
                        ? 'no limit'
                        : 'up to ${column.limit} cards',
                  ].join(', '),
                ),
                onTap: () => _edit(context, i),
                trailing: IconButton(
                  tooltip: 'Remove ${column.name}',
                  onPressed: () => _remove(context, i),
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ),
          ],
        ),
        const Divider(),
        SizedBox(
          width: double.infinity,
          child: TextButton.icon(
            onPressed: () => _edit(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add column'),
          ),
        ),
      ],
    ),
  );
}

class _ColumnForm extends StatefulWidget {
  const _ColumnForm({this.column});

  final BoardColumn? column;

  @override
  State<_ColumnForm> createState() => _ColumnFormState();
}

class _ColumnFormState extends State<_ColumnForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.column?.name);
  late int? _limit = widget.column?.limit;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    context.pop(
      BoardColumn(
        id: widget.column?.id ?? newId(),
        name: _name.text.trim(),
        limit: _limit,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.column == null ? 'New column' : 'Edit column',
          style: context.text.titleLarge,
        ),
        const SizedBox(height: Gap.lg),
        TextFormField(
          controller: _name,
          maxLength: 24,
          textCapitalization: TextCapitalization.sentences,
          validator: Validators.required,
          decoration: const InputDecoration(labelText: 'Name'),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Limit cards in this column'),
          subtitle: const Text('Keeps work flowing instead of piling up'),
          value: _limit != null,
          onChanged: (on) => setState(() => _limit = on ? 3 : null),
        ),
        if (_limit case final limit?)
          Row(
            children: [
              Expanded(child: Text('At most', style: context.text.bodyLarge)),
              QuantityStepper(
                value: limit,
                onChanged: (v) => setState(() => _limit = v),
              ),
            ],
          ),
        const SizedBox(height: Gap.xl),
        FilledButton(onPressed: _save, child: const Text('Save column')),
      ],
    ),
  );
}
