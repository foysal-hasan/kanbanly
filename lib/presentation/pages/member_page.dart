import 'package:kanbanly/core/core.dart';

import '../../domain/board.dart';
import '../../domain/card.dart';
import '../../domain/flow.dart';
import '../../domain/workspace.dart';
import '../widgets/card_tile.dart';
import '../widgets/member_form.dart';
import '../widgets/visuals.dart';
import 'board_page.dart';
import 'members_page.dart';

class MemberPage extends StatelessWidget {
  const MemberPage({super.key, required this.memberId});

  final String memberId;

  /// Takes the person off every card and board before deleting them.
  Future<void> _remove(BuildContext context, Member member) async {
    final confirmed = await context.confirm(
      title: 'Remove ${member.name}?',
      message: 'They are taken off their boards and cards. Comments stay.',
      action: 'Remove',
    );
    if (!confirmed || !context.mounted) return;
    final cards = context.read<CollectionCubit<BoardCard>>();
    final boards = context.read<CollectionCubit<Board>>();
    final members = context.read<CollectionCubit<Member>>();
    context.pop<void>();
    List<String> without(List<String> ids) =>
        ids.where((id) => id != memberId).toList();
    for (final card in cards.items.where(
      (c) => c.memberIds.contains(memberId),
    )) {
      await cards.update(card.copyWith(memberIds: without(card.memberIds)));
    }
    for (final board in boards.items) {
      await boards.update(
        board.copyWith(
          memberIds: without(board.memberIds),
          rules: board.rules.where((r) => r.value != memberId).toList(),
        ),
      );
    }
    await members.remove(memberId);
  }

  @override
  Widget build(BuildContext context) {
    final member = context.watch<CollectionCubit<Member>>().byId(memberId);
    if (member == null) return const Scaffold();
    final boards = context.watch<CollectionCubit<Board>>();
    final all = context.watch<CollectionCubit<BoardCard>>().state.items;
    final mine = all
        .where(
          (c) =>
              c.memberIds.contains(memberId) &&
              !c.archived &&
              !(boards.byId(c.boardId)?.archived ?? true),
        )
        .toList();
    bool isDone(BoardCard c) => boards.byId(c.boardId)!.isDone(c.columnId);
    final open = mine.where((c) => !isDone(c)).toList();
    final done = mine.where(isDone).toList()
      ..sort((a, b) => b.enteredColumnAt.compareTo(a.enteredColumnAt));
    final since = DateTime.now().subtract(const Duration(days: 30));
    final recent = done.where((c) => c.enteredColumnAt.isAfter(since)).length;
    final times = [
      for (final c in done) ?cycleTime(c, boards.byId(c.boardId)!)?.inHours,
    ];
    final average = times.isEmpty
        ? null
        : times.reduce((a, b) => a + b) / times.length / 24;
    final work = openWork(memberId, all, boards);
    return Scaffold(
      appBar: AppBar(
        actions: [
          if (memberId != context.me) ...[
            IconButton(
              tooltip: 'Edit person',
              onPressed: () =>
                  context.sheet<void>((_) => MemberForm(member: member)),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Remove person',
              onPressed: () => _remove(context, member),
              icon: const Icon(Icons.person_remove_outlined),
            ),
          ],
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Row(
            children: [
              Avatar(member.name, size: 64),
              const SizedBox(width: Gap.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(member.name, style: context.text.headlineSmall),
                    if (member.role.isNotEmpty)
                      Text(
                        member.role,
                        style: context.text.bodyLarge?.copyWith(
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.xl),
          Row(
            spacing: Gap.md,
            children: [
              Expanded(
                child: StatTile(label: 'Open points', value: '${work.points}'),
              ),
              Expanded(
                child: StatTile(label: 'Done, 30 days', value: '$recent'),
              ),
              Expanded(
                child: StatTile(
                  label: 'Avg. cycle',
                  value: average == null
                      ? 'None'
                      : '${average.toStringAsFixed(1)} d',
                ),
              ),
            ],
          ),
          const SectionHeader('Boards'),
          Wrap(
            spacing: Gap.sm,
            runSpacing: Gap.sm,
            children: [
              for (final board in boards.items)
                if (!board.archived && board.memberIds.contains(memberId))
                  ActionChip(
                    avatar: Icon(
                      Icons.view_kanban_rounded,
                      size: 17,
                      color: Color(board.color),
                    ),
                    label: Text(board.name),
                    onPressed: () =>
                        context.push<void>(BoardPage(boardId: board.id)),
                  ),
            ],
          ),
          SectionHeader('Working on (${open.length})'),
          if (open.isEmpty)
            const AppCard(
              child: Text('No open cards. Ready for something new.'),
            ),
          for (final card in [...open, ...done.take(5)]) ...[
            if (done.isNotEmpty && card == done.first)
              const SectionHeader('Recently finished'),
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.sm),
              child: CardTile(
                card: card,
                board: boards.byId(card.boardId)!,
                showColumn: true,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
