import 'package:kanbanly/core/core.dart';

import '../../domain/board.dart';
import '../../domain/card.dart';
import '../../domain/workspace.dart';
import '../widgets/member_form.dart';
import 'member_page.dart';

/// Open work of a member across active boards.
({int cards, int points}) openWork(
  String memberId,
  List<BoardCard> cards,
  CollectionCubit<Board> boards,
) {
  var count = 0;
  var points = 0;
  for (final card in cards) {
    final board = boards.byId(card.boardId);
    if (board == null ||
        board.archived ||
        card.archived ||
        board.isDone(card.columnId) ||
        !card.memberIds.contains(memberId)) {
      continue;
    }
    count++;
    points += card.points;
  }
  return (cards: count, points: points);
}

class MembersPage extends StatelessWidget {
  const MembersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cards = context.watch<CollectionCubit<BoardCard>>().state.items;
    final boards = context.watch<CollectionCubit<Board>>();
    final me = context.select((AccountCubit c) => c.state.user?.id);
    return Scaffold(
      appBar: AppBar(title: const Text('Team')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_member',
        onPressed: () => context.sheet<void>((_) => const MemberForm()),
        icon: const Icon(Icons.person_add_alt_rounded),
        label: const Text('Add person'),
      ),
      body: CollectionView<Member>(
        builder: (context, members) {
          final work = {
            for (final m in members) m.id: openWork(m.id, cards, boards),
          };
          final most = work.values.fold(
            1,
            (max, w) => w.points > max ? w.points : max,
          );
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
            children: [
              Text(
                'Open points show who has room for more.',
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: Gap.md),
              for (final member in members)
                Padding(
                  padding: const EdgeInsets.only(bottom: Gap.sm),
                  child: AppCard(
                    onTap: () =>
                        context.push<void>(MemberPage(memberId: member.id)),
                    child: Row(
                      children: [
                        Avatar(member.name, size: 46),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                member.id == me
                                    ? '${member.name} (you)'
                                    : member.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.text.titleMedium,
                              ),
                              if (member.role.isNotEmpty)
                                Text(
                                  member.role,
                                  style: context.text.bodySmall?.copyWith(
                                    color: context.colors.onSurfaceVariant,
                                  ),
                                ),
                              const SizedBox(height: Gap.sm),
                              LinearProgressIndicator(
                                value: work[member.id]!.points / most,
                                minHeight: 6,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: Gap.lg),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${work[member.id]!.points} pts',
                              style: context.text.titleSmall,
                            ),
                            Text(
                              '${work[member.id]!.cards} cards',
                              style: context.text.bodySmall?.copyWith(
                                color: context.colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
