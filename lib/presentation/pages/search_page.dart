import 'package:kanbanly/core/core.dart';

import '../../domain/board.dart';
import '../../domain/card.dart';
import '../../domain/card_filter.dart';
import '../widgets/card_tile.dart';
import '../widgets/filter_sheet.dart';

/// Search over the cards of every active board.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key, this.filter = const CardFilter()});

  final CardFilter filter;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _query = TextEditingController();
  late CardFilter _filter = widget.filter;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _openFilter() async {
    final next = await context.sheet<CardFilter>(
      (_) => FilterSheet(initial: _filter, showSort: true),
    );
    if (next != null && mounted) setState(() => _filter = next);
  }

  void _clear() {
    _query.clear();
    setState(() => _filter = CardFilter(sort: _filter.sort));
  }

  @override
  Widget build(BuildContext context) {
    final boards = {
      for (final b in context.watch<CollectionCubit<Board>>().state.items)
        if (!b.archived) b.id: b,
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: SearchField(
                    controller: _query,
                    hint: 'Title, description or ORB-12',
                    onChanged: (v) =>
                        setState(() => _filter = _filter.copyWith(query: v)),
                  ),
                ),
                const SizedBox(width: Gap.sm),
                IconButton.filledTonal(
                  tooltip: 'Filters and sorting',
                  onPressed: _openFilter,
                  icon: Badge.count(
                    count: _filter.criteria,
                    isLabelVisible: _filter.criteria > 0,
                    child: const Icon(Icons.tune_rounded),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: CollectionView<BoardCard>(
              builder: (context, cards) {
                final now = DateTime.now();
                final found =
                    cards
                        .where(
                          (c) =>
                              !c.archived &&
                              boards.containsKey(c.boardId) &&
                              _filter.matches(
                                c,
                                now,
                                reference:
                                    '${boards[c.boardId]!.key}-${c.number}',
                              ),
                        )
                        .toList()
                      ..sort(_filter.compare);
                if (found.isEmpty) {
                  return EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'No matching cards',
                    message: 'Archived cards are listed on their board.',
                    actionLabel: _filter.isActive ? 'Clear filters' : null,
                    onAction: _clear,
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: found.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(height: Gap.sm),
                  itemBuilder: (_, i) => i == 0
                      ? Text(
                          '${found.length} ${found.length == 1 ? 'card' : 'cards'}, ${_filter.sort.label.toLowerCase()}',
                          style: context.text.bodySmall?.copyWith(
                            color: context.colors.onSurfaceVariant,
                          ),
                        )
                      : CardTile(
                          card: found[i - 1],
                          board: boards[found[i - 1].boardId]!,
                          showColumn: true,
                        ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
