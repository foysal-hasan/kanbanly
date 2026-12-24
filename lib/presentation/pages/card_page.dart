import 'package:kanbanly/core/core.dart';

import '../../domain/board.dart';
import '../../domain/card.dart';
import '../../domain/workspace.dart';
import '../widgets/board_actions.dart';
import '../widgets/card_facts.dart';
import '../widgets/checklist_section.dart';
import '../widgets/dependency_section.dart';
import '../widgets/move_sheet.dart';
import '../widgets/visuals.dart';
import 'activity_page.dart';
import 'board_page.dart';
import 'card_form_page.dart';

enum _Action { duplicate, archive, delete }

class CardPage extends StatelessWidget {
  const CardPage({super.key, required this.cardId});

  final String cardId;

  void _duplicate(BuildContext context, BoardCard card) {
    final cubit = context.read<CollectionCubit<BoardCard>>();
    final copy = BoardCard(
      id: newId(),
      number: nextCardNumber(cubit.items, card.boardId),
      boardId: card.boardId,
      columnId: card.columnId,
      title: '${card.title} (copy)',
      description: card.description,
      position: card.position + 0.001,
      priority: card.priority,
      points: card.points,
      labelIds: card.labelIds,
      memberIds: card.memberIds,
      checklist: [for (final i in card.checklist) CheckItem(i.text)],
      visits: [ColumnVisit(card.columnId, DateTime.now())],
    );
    cubit.add(copy);
    context.logActivity(copy, ActivityKind.created);
    Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute(builder: (_) => CardPage(cardId: copy.id)),
    );
  }

  void _run(BuildContext context, _Action action, BoardCard card) {
    switch (action) {
      case _Action.duplicate:
        _duplicate(context, card);
      case _Action.archive:
        context
          ..archiveCard(card)
          ..pop<void>();
      case _Action.delete:
        final cubit = context.read<CollectionCubit<BoardCard>>()
          ..remove(card.id);
        context
          ..undoToast('Card deleted', () => cubit.add(card))
          ..pop<void>();
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = context.watch<CollectionCubit<BoardCard>>().byId(cardId);
    final board = context.watch<CollectionCubit<Board>>().byId(
      card?.boardId ?? '',
    );
    if (card == null || board == null) return const Scaffold();
    final labels = context.watch<CollectionCubit<CardLabel>>();
    final next = board.next(card.columnId);
    return Scaffold(
      appBar: AppBar(
        title: Text('${board.key}-${card.number}'),
        actions: [
          IconButton(
            tooltip: 'Edit card',
            onPressed: () =>
                context.push<void>(CardFormPage(boardId: board.id, card: card)),
            icon: const Icon(Icons.edit_outlined),
          ),
          PopupMenuButton<_Action>(
            tooltip: 'Card menu',
            onSelected: (action) => _run(context, action, card),
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: _Action.duplicate,
                child: Text('Duplicate'),
              ),
              if (!card.archived)
                const PopupMenuItem(
                  value: _Action.archive,
                  child: Text('Archive'),
                ),
              const PopupMenuItem(value: _Action.delete, child: Text('Delete')),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(Gap.lg),
        child: card.archived
            ? FilledButton(
                onPressed: () => context.restoreCard(card, board),
                child: const Text('Restore card'),
              )
            : Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => showMoveSheet(context, card, board),
                      child: const Text('Move'),
                    ),
                  ),
                  if (next != null) ...[
                    const SizedBox(width: Gap.md),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        onPressed: () => context.moveCard(card, board, next),
                        icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                        label: Text(
                          next.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          InkWell(
            onTap: () => context.push<void>(BoardPage(boardId: board.id)),
            child: Text(
              '${board.name}  /  ${board.column(card.columnId)?.name ?? ''}',
              style: context.text.labelLarge?.copyWith(
                color: context.readable(Color(board.color)),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(card.title, style: context.text.headlineSmall),
          if (card.labelIds.isNotEmpty) ...[
            const SizedBox(height: Gap.md),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final id in card.labelIds)
                  if (labels.byId(id) case final label?)
                    Pill(
                      label.name,
                      color: context.readable(Color(label.color)),
                    ),
              ],
            ),
          ],
          if (card.description.isNotEmpty) ...[
            const SizedBox(height: Gap.md),
            Text(
              card.description,
              style: context.text.bodyLarge?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: Gap.lg),
          CardFacts(card: card, board: board),
          DependencySection(card: card, board: board),
          ChecklistSection(card: card),
          _History(card: card),
        ],
      ),
    );
  }
}

/// Comments and events of the card, with a comment field.
class _History extends StatelessWidget {
  const _History({required this.card});

  final BoardCard card;

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<CollectionCubit<Activity>>();
    final events = cubit.items.where((a) => a.cardId == card.id).toList()
      ..sort((a, b) => b.at.compareTo(a.at));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Discussion and history'),
        InlineInput(
          hint: 'Write a comment',
          tooltip: 'Send comment',
          icon: Icons.send_rounded,
          onSubmit: (text) =>
              context.logActivity(card, ActivityKind.commented, text),
        ),
        const SizedBox(height: Gap.sm),
        for (final event in events)
          ActivityRow(
            event: event,
            trailing:
                event.kind == ActivityKind.commented &&
                    event.memberId == context.me
                ? IconButton(
                    tooltip: 'Delete comment',
                    onPressed: () {
                      cubit.remove(event.id);
                      context.undoToast(
                        'Comment deleted',
                        () => cubit.add(event),
                      );
                    },
                    icon: const Icon(Icons.close_rounded, size: 18),
                  )
                : null,
          ),
      ],
    );
  }
}
