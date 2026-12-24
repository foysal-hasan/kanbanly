import 'package:kanbanly/core/core.dart';

import '../../domain/board.dart';
import '../../domain/card.dart';
import '../../domain/workflow.dart';
import '../cubits/workspace_cubit.dart';
import 'board_actions.dart';

/// Lists the board's columns with their load and moves [card] to the choice.
Future<void> showMoveSheet(
  BuildContext context,
  BoardCard card,
  Board board,
) async {
  final target = await context.sheet<BoardColumn>(
    (_) => _MoveSheet(card: card, board: board),
  );
  if (target != null && context.mounted) {
    context.moveCard(card, board, target);
  }
}

class _MoveSheet extends StatelessWidget {
  const _MoveSheet({required this.card, required this.board});

  final BoardCard card;
  final Board board;

  @override
  Widget build(BuildContext context) {
    final cards = context.watch<CollectionCubit<BoardCard>>().state.items;
    final strict = context.watch<WorkspaceCubit>().state.strictLimits;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Move to', style: context.text.titleLarge),
        const SizedBox(height: Gap.sm),
        for (final column in board.columns)
          _ColumnOption(
            column: column,
            count: cardsIn(cards, board.id, column.id).length,
            isCurrent: column.id == card.columnId,
            rules: board.rules
                .where((r) => r.enabled && r.columnId == column.id)
                .length,
            check: checkMove(
              card: card,
              board: board,
              target: column,
              cards: cards,
              strictLimits: strict,
            ),
          ),
      ],
    );
  }
}

class _ColumnOption extends StatelessWidget {
  const _ColumnOption({
    required this.column,
    required this.count,
    required this.isCurrent,
    required this.rules,
    required this.check,
  });

  final BoardColumn column;
  final int count;
  final bool isCurrent;
  final int rules;
  final MoveCheck check;

  @override
  Widget build(BuildContext context) {
    final note = switch (check) {
      _ when isCurrent => 'The card is here now',
      MoveDenied(:final reason) => reason,
      MoveAllowed(:final warning?) => warning,
      _ when rules > 0 =>
        'Runs $rules ${rules == 1 ? 'automation' : 'automations'}',
      _ => null,
    };
    final denied = check is MoveDenied;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      enabled: !isCurrent && !denied,
      leading: Icon(
        isCurrent
            ? Icons.radio_button_checked_rounded
            : denied
            ? Icons.block_rounded
            : Icons.radio_button_off_rounded,
      ),
      title: Text(column.name),
      subtitle: note == null ? null : Text(note),
      trailing: Text(
        column.limit == null ? '$count' : '$count/${column.limit}',
        style: context.text.labelLarge,
      ),
      onTap: () => context.pop(column),
    );
  }
}
