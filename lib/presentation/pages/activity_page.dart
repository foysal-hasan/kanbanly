import 'package:kanbanly/core/core.dart';

import '../../domain/board.dart';
import '../../domain/card.dart';
import '../../domain/workspace.dart';
import 'card_page.dart';

class ActivityPage extends StatelessWidget {
  const ActivityPage({super.key, required this.boardId});

  final String boardId;

  @override
  Widget build(BuildContext context) {
    final board = context.watch<CollectionCubit<Board>>().byId(boardId);
    final cards = context.watch<CollectionCubit<BoardCard>>();
    return Scaffold(
      appBar: AppBar(title: Text(board?.name ?? 'Activity')),
      body: CollectionView<Activity>(
        builder: (context, all) {
          final events = all.where((a) => a.boardId == boardId).toList()
            ..sort((a, b) => b.at.compareTo(a.at));
          if (events.isEmpty) {
            return const EmptyState(
              icon: Icons.history_rounded,
              title: 'No activity yet',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            itemCount: events.length,
            itemBuilder: (context, i) {
              final event = events[i];
              final newDay = i == 0 || !event.at.isSameDay(events[i - 1].at);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (newDay)
                    SectionHeader(
                      Fmt.weekday(event.at),
                      padding: EdgeInsets.only(top: i == 0 ? 4 : 20, bottom: 8),
                    ),
                  ActivityRow(
                    event: event,
                    card: cards.byId(event.cardId),
                    boardKey: board?.key,
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

/// One line of history. Shows the card's name when [card] is given.
class ActivityRow extends StatelessWidget {
  const ActivityRow({
    super.key,
    required this.event,
    this.card,
    this.boardKey,
    this.trailing,
  });

  final Activity event;
  final BoardCard? card;
  final String? boardKey;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final name =
        context.watch<CollectionCubit<Member>>().byId(event.memberId)?.name ??
        'Former member';
    final subject = card == null
        ? 'this card'
        : '$boardKey-${card!.number} ${card!.title}';
    final action = switch (event.kind) {
      ActivityKind.created => 'created $subject',
      ActivityKind.moved => 'moved $subject to ${event.text}',
      ActivityKind.archived => 'archived $subject',
      ActivityKind.restored => 'restored $subject',
      ActivityKind.commented =>
        card == null ? 'commented' : 'commented on $subject',
    };
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: card == null
          ? null
          : () => context.push<void>(CardPage(cardId: card!.id)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Avatar(name, size: 30),
            const SizedBox(width: Gap.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: name, style: context.text.titleSmall),
                        TextSpan(text: ' $action'),
                      ],
                    ),
                    style: context.text.bodyMedium,
                  ),
                  if (event.kind == ActivityKind.commented)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: context.colors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(event.text, style: context.text.bodyMedium),
                    ),
                  Text(
                    Fmt.ago(event.at),
                    style: context.text.bodySmall?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
