import 'package:kanbanly/core/core.dart';

import '../../domain/board.dart';
import '../../domain/card.dart';
import '../../domain/workspace.dart';
import '../cubits/workspace_cubit.dart';
import 'board_page.dart';
import 'card_page.dart';

/// Inbox of the signed-in user. Rebuilds [context] when it may change.
List<InboxItem> watchInbox(BuildContext context) => buildInbox(
  me: context.watch<AccountCubit>().state.user?.id ?? '',
  boards: context.watch<CollectionCubit<Board>>().state.items,
  cards: context.watch<CollectionCubit<BoardCard>>().state.items,
  activity: context.watch<CollectionCubit<Activity>>().state.items,
  members: context.watch<CollectionCubit<Member>>().state.items,
  now: DateTime.now(),
  staleDays: context.watch<WorkspaceCubit>().state.staleDays,
);

int unreadInbox(BuildContext context) {
  final read = context.watch<WorkspaceCubit>().state.readInbox;
  return watchInbox(context).where((i) => !read.contains(i.id)).length;
}

extension on InboxKind {
  IconData get icon => switch (this) {
    InboxKind.late => Icons.schedule_rounded,
    InboxKind.blocked => Icons.block_rounded,
    InboxKind.comment => Icons.chat_bubble_outline_rounded,
    InboxKind.overLimit => Icons.speed_rounded,
    InboxKind.stale => Icons.hourglass_bottom_rounded,
  };

  Color get color => switch (this) {
    InboxKind.late => const Color(0xFFDC2626),
    InboxKind.blocked => const Color(0xFF7C3AED),
    InboxKind.comment => const Color(0xFF0284C7),
    InboxKind.overLimit => const Color(0xFFEA580C),
    InboxKind.stale => const Color(0xFFB45309),
  };
}

class InboxPage extends StatefulWidget {
  const InboxPage({super.key});

  @override
  State<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends State<InboxPage> {
  bool _commentsOnly = false;

  void _open(InboxItem item, List<InboxItem> all) {
    context.read<WorkspaceCubit>().markRead([item.id], all.map((i) => i.id));
    context.push<void>(
      item.cardId == null
          ? BoardPage(boardId: item.boardId)
          : CardPage(cardId: item.cardId!),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = watchInbox(context);
    final read = context.watch<WorkspaceCubit>().state.readInbox;
    final items = [
      for (final item in all)
        if (!_commentsOnly || item.kind == InboxKind.comment) item,
    ];
    final unread = all.where((i) => !read.contains(i.id)).length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inbox'),
        actions: [
          TextButton(
            onPressed: unread == 0
                ? null
                : () {
                    final ids = all.map((i) => i.id);
                    context.read<WorkspaceCubit>().markRead(ids, ids);
                  },
            child: const Text('Mark all read'),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ChoiceChips<bool>(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            values: const [false, true],
            selected: _commentsOnly,
            labelOf: (v) => v ? 'Comments' : 'Everything',
            onSelected: (v) => setState(() => _commentsOnly = v),
          ),
          Expanded(
            child: items.isEmpty
                ? const EmptyState(
                    icon: Icons.mark_email_read_outlined,
                    title: 'All caught up',
                    message:
                        'Late, blocked and stuck cards appear here, along with '
                        'comments on your work.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: Gap.sm),
                    itemBuilder: (_, i) => _InboxTile(
                      item: items[i],
                      unread: !read.contains(items[i].id),
                      onTap: () => _open(items[i], all),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _InboxTile extends StatelessWidget {
  const _InboxTile({
    required this.item,
    required this.unread,
    required this.onTap,
  });

  final InboxItem item;
  final bool unread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(14),
    onTap: onTap,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 19,
          backgroundColor: item.kind.color.withValues(alpha: 0.13),
          child: Icon(item.kind.icon, size: 19, color: item.kind.color),
        ),
        const SizedBox(width: Gap.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.text.titleSmall?.copyWith(
                  fontWeight: unread ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                [
                  item.body,
                  if (item.at != null) Fmt.ago(item.at!),
                ].join('  ·  '),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: context.text.bodySmall?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (unread)
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(left: Gap.sm, top: 6),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.colors.primary,
            ),
          ),
      ],
    ),
  );
}
