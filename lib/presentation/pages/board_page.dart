import 'package:kanbanly/core/core.dart';

import '../../domain/board.dart';
import '../../domain/card.dart';
import '../../domain/card_filter.dart';
import '../widgets/column_lane.dart';
import '../widgets/filter_sheet.dart';
import '../widgets/lane_physics.dart';
import '../widgets/visuals.dart';
import 'activity_page.dart';
import 'archive_page.dart';
import 'automations_page.dart';
import 'board_form_page.dart';
import 'insights_page.dart';

enum _Action {
  edit,
  automations,
  insights,
  activity,
  archived,
  archive,
  delete,
}

class BoardPage extends StatefulWidget {
  const BoardPage({super.key, required this.boardId});

  final String boardId;

  @override
  State<BoardPage> createState() => _BoardPageState();
}

class _BoardPageState extends State<BoardPage> {
  CardFilter _filter = const CardFilter();

  Future<void> _openFilter(Board board) async {
    final next = await context.sheet<CardFilter>(
      (_) => FilterSheet(initial: _filter, memberIds: board.memberIds),
    );
    if (next != null && mounted) setState(() => _filter = next);
  }

  Future<void> _delete(Board board) async {
    final cards = context.read<CollectionCubit<BoardCard>>();
    final boards = context.read<CollectionCubit<Board>>();
    final own = cards.items.where((c) => c.boardId == board.id).toList();
    final confirmed = await context.confirm(
      title: 'Delete ${board.name}?',
      message: 'Its ${own.length} cards are deleted too.',
      action: 'Delete',
    );
    if (!confirmed || !mounted) return;
    context.pop<void>();
    for (final card in own) {
      await cards.remove(card.id);
    }
    await boards.remove(board.id);
  }

  void _toggleArchived(Board board) {
    final cubit = context.read<CollectionCubit<Board>>()
      ..update(board.copyWith(archived: !board.archived));
    context.undoToast(
      board.archived ? 'Board restored' : 'Board archived',
      () => cubit.update(board),
    );
  }

  void _run(_Action action, Board board) => switch (action) {
    _Action.edit => context.push<void>(BoardFormPage(board: board)),
    _Action.automations => context.push<void>(
      AutomationsPage(boardId: board.id),
    ),
    _Action.insights => context.push<void>(InsightsPage(boardId: board.id)),
    _Action.activity => context.push<void>(ActivityPage(boardId: board.id)),
    _Action.archived => context.push<void>(ArchivePage(boardId: board.id)),
    _Action.archive => _toggleArchived(board),
    _Action.delete => _delete(board),
  };

  @override
  Widget build(BuildContext context) {
    final board = context.watch<CollectionCubit<Board>>().byId(widget.boardId);
    if (board == null) return const Scaffold();
    final all = context.watch<CollectionCubit<BoardCard>>().state.items;
    final now = DateTime.now();
    final active = board.rules.where((r) => r.enabled).length;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(board.name),
        actions: [
          IconButton(
            tooltip: 'Automations',
            onPressed: () => _run(_Action.automations, board),
            icon: Badge.count(
              count: active,
              isLabelVisible: active > 0,
              backgroundColor: context.colors.primary,
              textColor: context.colors.onPrimary,
              child: const Icon(Icons.bolt_rounded),
            ),
          ),
          PopupMenuButton<_Action>(
            tooltip: 'Board menu',
            onSelected: (action) => _run(action, board),
            itemBuilder: (_) => [
              for (final (action, label) in [
                (_Action.edit, 'Edit board'),
                (_Action.insights, 'Insights'),
                (_Action.activity, 'Activity'),
                (_Action.archived, 'Archived cards'),
                (
                  _Action.archive,
                  board.archived ? 'Restore board' : 'Archive board',
                ),
                (_Action.delete, 'Delete board'),
              ])
                PopupMenuItem(value: action, child: Text(label)),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(
              children: [
                InkWell(
                  onTap: () => _run(_Action.edit, board),
                  borderRadius: BorderRadius.circular(20),
                  child: MemberStack(
                    memberIds: board.memberIds,
                    size: 28,
                    max: 4,
                  ),
                ),
                const Spacer(),
                ToggleChip(
                  label: 'Mine',
                  selected: _filter.memberId == context.me,
                  onTap: () => setState(
                    () => _filter = _filter.copyWith(
                      memberId: () =>
                          _filter.memberId == context.me ? null : context.me,
                    ),
                  ),
                ),
                const SizedBox(width: Gap.sm),
                IconButton.filledTonal(
                  tooltip: 'Filter cards',
                  onPressed: () => _openFilter(board),
                  icon: Badge.count(
                    count: _filter.criteria,
                    isLabelVisible: _filter.criteria > 0,
                    child: const Icon(Icons.filter_list_rounded),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const LanePhysics(extent: ColumnLane.width + Gap.md),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: board.columns.length,
              separatorBuilder: (_, _) => const SizedBox(width: Gap.md),
              itemBuilder: (_, i) {
                final column = board.columns[i];
                final cards = cardsIn(all, board.id, column.id);
                final visible = cards
                    .where(
                      (c) => _filter.matches(
                        c,
                        now,
                        reference: '${board.key}-${c.number}',
                      ),
                    )
                    .toList();
                return ColumnLane(
                  board: board,
                  column: column,
                  cards: visible,
                  hidden: cards.length - visible.length,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
