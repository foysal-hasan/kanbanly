import 'package:kanbanly/core/core.dart';

import '../../domain/board.dart';
import '../../domain/card.dart';
import '../../domain/workspace.dart';
import '../widgets/column_editor.dart';
import '../widgets/visuals.dart';
import 'board_page.dart';

class BoardFormPage extends StatefulWidget {
  const BoardFormPage({super.key, this.board});

  final Board? board;

  @override
  State<BoardFormPage> createState() => _BoardFormPageState();
}

class _BoardFormPageState extends State<BoardFormPage> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.board?.name);
  late final _description = TextEditingController(
    text: widget.board?.description,
  );
  late int _color = widget.board?.color ?? ColorPicker.colors.first;
  late List<String> _members = widget.board?.memberIds ?? [context.me];
  BoardTemplate _template = BoardTemplate.basic;
  late List<BoardColumn> _columns =
      widget.board?.columns ?? _template.columns(newId);

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  /// Whether removing [column] leaves no card without a column.
  bool _isEmptyColumn(BoardColumn column) {
    final board = widget.board;
    return board == null ||
        !context.read<CollectionCubit<BoardCard>>().items.any(
          (c) =>
              c.boardId == board.id && c.columnId == column.id && !c.archived,
        );
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final cubit = context.read<CollectionCubit<Board>>();
    final name = _name.text.trim();
    final columnIds = {for (final c in _columns) c.id};
    final existing = widget.board;
    if (existing != null) {
      cubit.update(
        existing.copyWith(
          name: name,
          description: _description.text.trim(),
          color: _color,
          memberIds: _members,
          columns: _columns,
          rules: [
            for (final rule in existing.rules)
              if (columnIds.contains(rule.columnId)) rule,
          ],
        ),
      );
      return context.pop<void>();
    }
    final board = Board(
      id: newId(),
      key: suggestBoardKey(name, cubit.items.map((b) => b.key)),
      name: name,
      description: _description.text.trim(),
      color: _color,
      columns: _columns,
      memberIds: _members,
    );
    cubit.add(board);
    Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute(builder: (_) => BoardPage(boardId: board.id)),
    );
  }

  String? _validateName(String? value) {
    if (Validators.required(value) case final error?) return error;
    return suggestBoardKey(value!, const []).isEmpty
        ? 'Use at least one letter or number'
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final members = context.watch<CollectionCubit<Member>>().state.items;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.board == null ? 'New board' : 'Edit board'),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(Gap.lg),
        child: FilledButton(
          onPressed: _save,
          child: Text(widget.board == null ? 'Create board' : 'Save board'),
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            TextFormField(
              controller: _name,
              maxLength: 40,
              textCapitalization: TextCapitalization.sentences,
              validator: _validateName,
              decoration: const InputDecoration(labelText: 'Board name'),
            ),
            const SizedBox(height: Gap.sm),
            TextFormField(
              controller: _description,
              maxLength: 120,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Purpose'),
            ),
            const FieldLabel('Colour'),
            ColorPicker(
              value: _color,
              onChanged: (color) => setState(() => _color = color),
            ),
            if (widget.board == null) ...[
              const FieldLabel('Start from'),
              ChoiceChips<BoardTemplate>(
                values: BoardTemplate.values,
                selected: _template,
                labelOf: (t) => t.label,
                onSelected: (t) => setState(() {
                  _template = t;
                  _columns = t.columns(newId);
                }),
              ),
            ],
            const FieldLabel('Columns and limits'),
            ColumnEditor(
              columns: _columns,
              canRemove: _isEmptyColumn,
              onChanged: (columns) => setState(() => _columns = columns),
            ),
            const FieldLabel('Members'),
            Wrap(
              spacing: Gap.sm,
              runSpacing: Gap.sm,
              children: [
                for (final member in members)
                  ToggleChip(
                    label: member.name,
                    selected: _members.contains(member.id),
                    onTap: () => setState(
                      () => _members = _members.contains(member.id)
                          ? _members.where((id) => id != member.id).toList()
                          : [..._members, member.id],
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
