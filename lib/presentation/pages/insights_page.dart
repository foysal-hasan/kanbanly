import 'package:kanbanly/core/core.dart';

import '../../domain/board.dart';
import '../../domain/card.dart';
import '../../domain/flow.dart';
import '../widgets/flow_chart.dart';
import 'activity_page.dart';

/// Flow metrics of one board.
class InsightsPage extends StatefulWidget {
  const InsightsPage({super.key, this.boardId});

  /// Preselected board. Defaults to the first active one.
  final String? boardId;

  @override
  State<InsightsPage> createState() => _InsightsPageState();
}

class _InsightsPageState extends State<InsightsPage> {
  late String? _boardId = widget.boardId;

  @override
  Widget build(BuildContext context) {
    final boards = context
        .watch<CollectionCubit<Board>>()
        .state
        .items
        .where((b) => !b.archived || b.id == widget.boardId)
        .toList();
    final board =
        boards.where((b) => b.id == _boardId).firstOrNull ?? boards.firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Insights'),
        actions: [
          if (board != null)
            IconButton(
              tooltip: 'Activity',
              onPressed: () =>
                  context.push<void>(ActivityPage(boardId: board.id)),
              icon: const Icon(Icons.history_rounded),
            ),
        ],
      ),
      body: board == null
          ? const EmptyState(
              icon: Icons.insights_rounded,
              title: 'No boards to analyse',
            )
          : CollectionView<BoardCard>(
              builder: (context, all) => ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  ChoiceChips<String>(
                    values: [for (final b in boards) b.id],
                    selected: board.id,
                    labelOf: (id) => boards.firstWhere((b) => b.id == id).name,
                    onSelected: (id) => setState(() => _boardId = id),
                  ),
                  const SizedBox(height: Gap.lg),
                  _Metrics(
                    board: board,
                    cards: [
                      for (final c in all)
                        if (c.boardId == board.id && !c.archived) c,
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}

class _Metrics extends StatelessWidget {
  const _Metrics({required this.board, required this.cards});

  final Board board;
  final List<BoardCard> cards;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final cycle = medianCycleTime(cards, board);
    final weekly = throughput(cards, board, now);
    final wip = cards
        .where((c) => !board.isBacklog(c.columnId) && !board.isDone(c.columnId))
        .length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: Gap.md,
          children: [
            Expanded(
              child: StatTile(
                label: 'Median cycle',
                value: cycle == null
                    ? 'None'
                    : '${(cycle.inHours / 24).toStringAsFixed(1)} d',
                icon: Icons.timelapse_rounded,
              ),
            ),
            Expanded(
              child: StatTile(
                label: 'Done, 7 days',
                value: '${weekly.last}',
                icon: Icons.task_alt_rounded,
                color: const Color(0xFF16A34A),
              ),
            ),
            Expanded(
              child: StatTile(
                label: 'In flight',
                value: '$wip',
                icon: Icons.bolt_rounded,
                color: context.colors.tertiary,
              ),
            ),
          ],
        ),
        const SectionHeader('Finished per week'),
        AppCard(
          child: BarChart(
            height: 130,
            highlight: weekly.length - 1,
            color: Color(board.color),
            format: (v) => v.toStringAsFixed(0),
            points: [
              for (final (i, count) in weekly.indexed)
                ChartPoint(
                  i == weekly.length - 1
                      ? 'Now'
                      : '${weekly.length - 1 - i}w ago',
                  count.toDouble(),
                ),
            ],
          ),
        ),
        const SectionHeader('Where cards wait'),
        _Bottleneck(stages: timeInColumns(cards, board, now)),
        const SectionHeader('Flow, last 3 weeks'),
        _Flow(board: board, cards: cards, now: now),
      ],
    );
  }
}

class _Bottleneck extends StatelessWidget {
  const _Bottleneck({required this.stages});

  final List<(BoardColumn, double)> stages;

  @override
  Widget build(BuildContext context) {
    final longest = stages.fold<double>(0, (m, s) => s.$2 > m ? s.$2 : m);
    final slowest = stages.where((s) => s.$2 == longest).firstOrNull;
    if (slowest == null || longest == 0) {
      return const AppCard(
        child: Text('Move cards through the board to measure each stage.'),
      );
    }
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${slowest.$1.name} is the slowest stage.',
            style: context.text.bodyMedium,
          ),
          for (final (column, days) in stages)
            Padding(
              padding: const EdgeInsets.only(top: Gap.md),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          column.name,
                          style: context.text.labelLarge,
                        ),
                      ),
                      Text('${days.toStringAsFixed(1)} days'),
                    ],
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: days / longest,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(8),
                    color: days == longest
                        ? context.colors.tertiary
                        : context.colors.primary,
                    backgroundColor: context.colors.outlineVariant,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Flow extends StatelessWidget {
  const _Flow({required this.board, required this.cards, required this.now});

  final Board board;
  final List<BoardCard> cards;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final count = board.columns.length;
    final colors = [
      for (var i = 0; i < count; i++)
        Color.lerp(
          context.colors.surfaceContainerLow,
          Color(board.color),
          0.22 + 0.78 * i / (count - 1),
        )!,
    ];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: CumulativeFlowChart(
              series: cumulativeFlow(cards, board, now),
              colors: colors,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                Fmt.dayMonth(DateTime(now.year, now.month, now.day - 20)),
                style: context.text.labelSmall,
              ),
              Text('Today', style: context.text.labelSmall),
            ],
          ),
          const SizedBox(height: Gap.md),
          Wrap(
            spacing: Gap.lg,
            runSpacing: 6,
            children: [
              for (final (i, column) in board.columns.indexed)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: colors[i],
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    Text(column.name, style: context.text.bodySmall),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
