import 'package:kanbanly/core/core.dart';

import '../../domain/board.dart';
import '../../domain/card.dart';
import '../../domain/flow.dart';
import '../../domain/workspace.dart';
import '../pages/member_page.dart';
import 'visuals.dart';

/// Assignees, dates, priority and timing of a card.
class CardFacts extends StatelessWidget {
  const CardFacts({super.key, required this.card, required this.board});

  final BoardCard card;
  final Board board;

  String _duration(Duration d) =>
      d.inDays > 0 ? '${d.inDays} days' : '${d.inHours} hours';

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final members = context.watch<CollectionCubit<Member>>();
    final people = [for (final id in card.memberIds) ?members.byId(id)];
    final cycle = cycleTime(card, board);
    final done = board.isDone(card.columnId);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (people.isEmpty)
            Text(
              'Nobody is assigned',
              style: context.text.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            )
          else
            Wrap(
              spacing: Gap.md,
              runSpacing: Gap.sm,
              children: [
                for (final person in people)
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () =>
                        context.push<void>(MemberPage(memberId: person.id)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Avatar(person.name, size: 28),
                        const SizedBox(width: Gap.sm),
                        Text(person.name, style: context.text.titleSmall),
                      ],
                    ),
                  ),
              ],
            ),
          const Divider(height: 25),
          Row(
            children: [
              _Fact(
                label: 'Priority',
                value: card.priority.label,
                color: card.priority.color,
              ),
              _Fact(
                label: 'Due',
                value: card.due == null ? 'None' : Fmt.dayMonth(card.due!),
                color: card.isLate(now) && !done ? context.colors.error : null,
              ),
              _Fact(
                label: 'Points',
                value: card.points == 0 ? 'None' : '${card.points}',
              ),
              _Fact(
                label: cycle == null ? 'In column' : 'Cycle time',
                value: _duration(cycle ?? now.difference(card.enteredColumnAt)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: context.text.titleSmall?.copyWith(
              color: color == null ? null : context.readable(color!),
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.text.labelSmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );
}
