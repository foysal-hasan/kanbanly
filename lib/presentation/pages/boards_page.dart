import 'package:kanbanly/core/core.dart';

import '../../domain/board.dart';
import '../../domain/card.dart';
import '../widgets/visuals.dart';
import 'board_form_page.dart';
import 'board_page.dart';
import 'members_page.dart';
import 'search_page.dart';
import 'workspace_settings_page.dart';

class BoardsPage extends StatelessWidget {
  const BoardsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final name = context.select((AccountCubit c) => c.state.user?.name) ?? '';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Boards'),
        actions: [
          IconButton(
            tooltip: 'Search cards',
            onPressed: () => context.push<void>(const SearchPage()),
            icon: const Icon(Icons.search_rounded),
          ),
          IconButton(
            tooltip: 'Team',
            onPressed: () => context.push<void>(const MembersPage()),
            icon: const Icon(Icons.group_outlined),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: () => context.push<void>(const WorkspaceSettingsPage()),
            icon: Avatar(name, size: 30),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'new_board',
        onPressed: () => context.push<void>(const BoardFormPage()),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New board'),
      ),
      body: CollectionView<Board>(
        empty: const EmptyState(
          icon: Icons.view_kanban_outlined,
          title: 'No boards yet',
          message: 'Create one from a template and start moving cards.',
        ),
        builder: (context, boards) {
          final active = boards.where((b) => !b.archived);
          final starred = active.where((b) => b.starred).toList();
          final others = active.where((b) => !b.starred).toList();
          final archived = boards.where((b) => b.archived).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
            children: [
              if (starred.isNotEmpty) ...[
                const SectionHeader(
                  'Starred',
                  padding: EdgeInsets.only(top: 4, bottom: 12),
                ),
                for (final board in starred) _BoardCard(board: board),
              ],
              if (others.isNotEmpty) ...[
                SectionHeader(starred.isEmpty ? 'All boards' : 'More boards'),
                for (final board in others) _BoardCard(board: board),
              ],
              if (archived.isNotEmpty) ...[
                const SectionHeader('Archived'),
                for (final board in archived) _BoardCard(board: board),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _BoardCard extends StatelessWidget {
  const _BoardCard({required this.board});

  final Board board;

  @override
  Widget build(BuildContext context) {
    final cards = context
        .watch<CollectionCubit<BoardCard>>()
        .state
        .items
        .where((c) => c.boardId == board.id && !c.archived)
        .toList();
    final now = DateTime.now();
    final late = cards
        .where((c) => c.isLate(now) && !board.isDone(c.columnId))
        .length;
    final open = cards.where((c) => !board.isDone(c.columnId)).length;
    final color = Color(board.color);
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.md),
      child: AppCard(
        padding: EdgeInsets.zero,
        onTap: () => context.push<void>(BoardPage(boardId: board.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
              color: color.withValues(alpha: board.archived ? 0.5 : 1),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      board.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleLarge?.copyWith(
                        color: Colors.white,
                        fontSize: 19,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: board.starred
                        ? 'Unstar ${board.name}'
                        : 'Star ${board.name}',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => context
                        .read<CollectionCubit<Board>>()
                        .update(board.copyWith(starred: !board.starred)),
                    icon: Icon(
                      board.starred
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (board.description.isNotEmpty) ...[
                    Text(
                      board.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodyMedium?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: Gap.md),
                  ],
                  FlowStrip(board: board, cards: cards),
                  const SizedBox(height: Gap.md),
                  Row(
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            text: '$open open',
                            children: [
                              if (late > 0)
                                TextSpan(
                                  text: '  ·  $late late',
                                  style: TextStyle(color: context.colors.error),
                                ),
                            ],
                          ),
                          style: context.text.labelLarge,
                        ),
                      ),
                      MemberStack(memberIds: board.memberIds, max: 4),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Miniature of a board: one block per card, grouped by column.
class FlowStrip extends StatelessWidget {
  const FlowStrip({super.key, required this.board, required this.cards});

  final Board board;
  final List<BoardCard> cards;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 6,
    children: [
      for (final (i, column) in board.columns.indexed)
        Expanded(
          child: Builder(
            builder: (context) {
              final count = cardsIn(cards, board.id, column.id).length;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: count == 0
                          ? context.colors.outlineVariant
                          : Color(board.color).withValues(
                              alpha:
                                  0.35 + 0.65 * (i + 1) / board.columns.length,
                            ),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$count',
                    style: context.text.titleSmall?.copyWith(height: 1.2),
                  ),
                  Text(
                    column.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.labelSmall?.copyWith(
                      fontSize: 10,
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
    ],
  );
}
