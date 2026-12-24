import 'package:kanbanly/core/core.dart';

import '../../domain/board.dart';
import '../../domain/card.dart';
import '../../domain/workflow.dart';
import '../widgets/card_tile.dart';

enum WorkGroup {
  late('Late'),
  soon('Due in the next 3 days'),
  active('In progress'),
  waiting('Not started'),
  blocked('Blocked');

  const WorkGroup(this.label);

  final String label;
}

/// Open cards of the signed-in user across all boards.
class MyWorkPage extends StatelessWidget {
  const MyWorkPage({super.key});

  WorkGroup _group(BoardCard card, Board board, List<BoardCard> all) {
    final now = DateTime.now();
    if (openBlockers(card, all, board).isNotEmpty) return WorkGroup.blocked;
    if (card.isLate(now)) return WorkGroup.late;
    final limit = DateTime(now.year, now.month, now.day + 4);
    if (card.due != null && card.due!.isBefore(limit)) return WorkGroup.soon;
    return board.isBacklog(card.columnId)
        ? WorkGroup.waiting
        : WorkGroup.active;
  }

  @override
  Widget build(BuildContext context) {
    final boards = context.watch<CollectionCubit<Board>>();
    final me = context.select((AccountCubit c) => c.state.user?.id);
    return Scaffold(
      appBar: AppBar(title: const Text('My work')),
      body: CollectionView<BoardCard>(
        builder: (context, all) {
          final groups = <WorkGroup, List<(BoardCard, Board)>>{};
          var points = 0;
          for (final card in all) {
            final board = boards.byId(card.boardId);
            if (board == null ||
                board.archived ||
                card.archived ||
                !card.memberIds.contains(me) ||
                board.isDone(card.columnId)) {
              continue;
            }
            points += card.points;
            (groups[_group(card, board, all)] ??= []).add((card, board));
          }
          if (groups.isEmpty) {
            return EmptyState(
              icon: Icons.task_alt_rounded,
              title: 'Nothing assigned to you',
              message: 'Open a board and add yourself to a card.',
              actionLabel: 'Browse boards',
              onAction: () => AppShell.goTo(context, 0),
            );
          }
          final count = groups.values.fold(0, (sum, g) => sum + g.length);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              _LoadCard(groups: groups, count: count, points: points),
              for (final group in WorkGroup.values)
                if (groups[group] case final entries?) ...[
                  SectionHeader('${group.label} (${entries.length})'),
                  for (final (card, board) in entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Gap.sm),
                      child: CardTile(
                        card: card,
                        board: board,
                        showColumn: true,
                      ),
                    ),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _LoadCard extends StatelessWidget {
  const _LoadCard({
    required this.groups,
    required this.count,
    required this.points,
  });

  final Map<WorkGroup, List<(BoardCard, Board)>> groups;
  final int count;
  final int points;

  Color _color(BuildContext context, WorkGroup group) => switch (group) {
    WorkGroup.late => context.colors.error,
    WorkGroup.soon => context.colors.tertiary,
    WorkGroup.active => context.colors.primary,
    WorkGroup.waiting => context.colors.outline,
    WorkGroup.blocked => const Color(0xFF7C3AED),
  };

  @override
  Widget build(BuildContext context) => AppCard(
    child: Row(
      children: [
        DonutChart(
          size: 96,
          thickness: 13,
          center: Text('$count', style: context.text.headlineSmall),
          points: [
            for (final group in WorkGroup.values)
              ChartPoint(
                group.label,
                (groups[group]?.length ?? 0).toDouble(),
                color: _color(context, group),
              ),
          ],
        ),
        const SizedBox(width: Gap.xl),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 5,
            children: [
              Text('$points points open', style: context.text.titleMedium),
              for (final group in WorkGroup.values)
                if (groups[group] case final entries?)
                  Row(
                    spacing: Gap.sm,
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _color(context, group),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          group == WorkGroup.soon ? 'Due soon' : group.label,
                          style: context.text.bodySmall,
                        ),
                      ),
                      Text('${entries.length}', style: context.text.labelLarge),
                    ],
                  ),
            ],
          ),
        ),
      ],
    ),
  );
}
