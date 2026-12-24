import 'package:kanbanly/core/core.dart';

import '../../domain/board.dart';
import '../../domain/card.dart';
import '../../domain/workflow.dart';
import '../../domain/workspace.dart';
import '../cubits/workspace_cubit.dart';
import 'visuals.dart';

/// Card operations that keep the activity log in step.
extension BoardActions on BuildContext {
  Future<bool> logActivity(
    BoardCard card,
    ActivityKind kind, [
    String text = '',
  ]) => read<CollectionCubit<Activity>>().add(
    Activity(
      id: newId(),
      boardId: card.boardId,
      cardId: card.id,
      memberId: me,
      kind: kind,
      at: DateTime.now(),
      text: text,
    ),
  );

  /// Moves [card] to [target], before [before] or to the end. Returns whether
  /// the board's rules allowed it.
  bool moveCard(
    BoardCard card,
    Board board,
    BoardColumn target, {
    BoardCard? before,
  }) {
    final cubit = read<CollectionCubit<BoardCard>>();
    final check = checkMove(
      card: card,
      board: board,
      target: target,
      cards: cubit.items,
      strictLimits: read<WorkspaceCubit>().state.strictLimits,
    );
    switch (check) {
      case MoveDenied(:final reason):
        toast(reason);
        return false;
      case MoveAllowed(:final warning):
        cubit.update(
          enterColumn(
            card: card,
            board: board,
            columnId: target.id,
            position: positionBefore(
              cardsIn(cubit.items, board.id, target.id),
              card,
              before,
            ),
            now: DateTime.now(),
          ),
        );
        if (card.columnId == target.id) return true;
        logActivity(card, ActivityKind.moved, target.name);
        undoToast(
          warning ?? 'Moved to ${target.name}',
          () => cubit.update(card),
        );
        return true;
    }
  }

  void archiveCard(BoardCard card) {
    final cubit = read<CollectionCubit<BoardCard>>()
      ..update(card.copyWith(archived: true));
    logActivity(card, ActivityKind.archived);
    undoToast('Card archived', () => cubit.update(card));
  }

  void restoreCard(BoardCard card, Board board) {
    final cubit = read<CollectionCubit<BoardCard>>();
    // The column may have been removed while the card was archived.
    final column = board.column(card.columnId) ?? board.columns.first;
    cubit.update(
      card.copyWith(
        archived: false,
        columnId: column.id,
        position: positionBefore(
          cardsIn(cubit.items, board.id, column.id),
          card,
          null,
        ),
      ),
    );
    logActivity(card, ActivityKind.restored);
    toast('Restored to ${column.name}');
  }
}
