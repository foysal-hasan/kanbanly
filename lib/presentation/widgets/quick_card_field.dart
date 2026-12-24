import 'package:kanbanly/core/core.dart';

import '../../domain/board.dart';
import '../../domain/card.dart';
import '../../domain/workspace.dart';
import '../pages/card_form_page.dart';
import 'board_actions.dart';

/// Inline "Add card" at the bottom of a lane.
class QuickCardField extends StatefulWidget {
  const QuickCardField({super.key, required this.board, required this.column});

  final Board board;
  final BoardColumn column;

  @override
  State<QuickCardField> createState() => _QuickCardFieldState();
}

class _QuickCardFieldState extends State<QuickCardField> {
  final _title = TextEditingController();
  bool _open = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _add() {
    final title = _title.text.trim();
    if (title.isEmpty) return setState(() => _open = false);
    final cubit = context.read<CollectionCubit<BoardCard>>();
    final card = BoardCard(
      id: newId(),
      number: nextCardNumber(cubit.items, widget.board.id),
      boardId: widget.board.id,
      columnId: widget.column.id,
      title: title,
      position: positionBefore(
        cardsIn(cubit.items, widget.board.id, widget.column.id),
        null,
        null,
      ),
      visits: [ColumnVisit(widget.column.id, DateTime.now())],
    );
    cubit.add(card);
    context.logActivity(card, ActivityKind.created);
    _title.clear();
  }

  @override
  Widget build(BuildContext context) => _open
      ? Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: TextField(
            controller: _title,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            onEditingComplete: _add,
            onTapOutside: (_) => setState(() => _open = false),
            decoration: InputDecoration(
              hintText: 'Card title',
              suffixIcon: IconButton(
                tooltip: 'Add card',
                onPressed: _add,
                icon: const Icon(Icons.send_rounded, size: 20),
              ),
            ),
          ),
        )
      : Row(
          children: [
            Expanded(
              child: TextButton.icon(
                onPressed: () => setState(() => _open = true),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add card'),
              ),
            ),
            IconButton(
              tooltip: 'Add with details',
              onPressed: () => context.push<void>(
                CardFormPage(boardId: widget.board.id, column: widget.column),
              ),
              icon: const Icon(Icons.post_add_rounded, size: 20),
            ),
          ],
        );
}
