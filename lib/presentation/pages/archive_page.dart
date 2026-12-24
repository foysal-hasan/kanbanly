import 'package:kanbanly/core/core.dart';

import '../../domain/board.dart';
import '../../domain/card.dart';
import '../widgets/board_actions.dart';
import '../widgets/visuals.dart';

/// Archived cards of one board.
class ArchivePage extends StatelessWidget {
  const ArchivePage({super.key, required this.boardId});

  final String boardId;

  void _delete(BuildContext context, BoardCard card) {
    final cubit = context.read<CollectionCubit<BoardCard>>()..remove(card.id);
    context.undoToast('Card deleted', () => cubit.add(card));
  }

  @override
  Widget build(BuildContext context) {
    final board = context.watch<CollectionCubit<Board>>().byId(boardId);
    if (board == null) return const Scaffold();
    return Scaffold(
      appBar: AppBar(title: const Text('Archived cards')),
      body: CollectionView<BoardCard>(
        builder: (context, all) {
          final cards = all
              .where((c) => c.boardId == boardId && c.archived)
              .toList();
          if (cards.isEmpty) {
            return const EmptyState(
              icon: Icons.archive_outlined,
              title: 'Nothing archived',
              message: 'Archive finished cards to keep the board light.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: cards.length,
            separatorBuilder: (_, _) => const SizedBox(height: Gap.sm),
            itemBuilder: (context, i) {
              final card = cards[i];
              return AppCard(
                padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(card.title, style: context.text.titleSmall),
                          Text(
                            '${board.key}-${card.number}  ·  was in ${board.column(card.columnId)?.name ?? 'a removed column'}',
                            style: context.text.bodySmall?.copyWith(
                              color: context.colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Restore ${card.title}',
                      onPressed: () => context.restoreCard(card, board),
                      icon: const Icon(Icons.unarchive_outlined),
                    ),
                    IconButton(
                      tooltip: 'Delete ${card.title}',
                      onPressed: () => _delete(context, card),
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
