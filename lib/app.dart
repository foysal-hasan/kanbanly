import 'package:kanbanly/core/core.dart';

import 'data/mappers.dart';
import 'domain/board.dart';
import 'domain/card.dart';
import 'domain/workspace.dart';
import 'presentation/cubits/workspace_cubit.dart';
import 'presentation/pages/boards_page.dart';
import 'presentation/pages/inbox_page.dart';
import 'presentation/pages/insights_page.dart';
import 'presentation/pages/my_work_page.dart';
import 'presentation/widgets/intro_art.dart';
import 'presentation/widgets/member_sync.dart';

class KanbanlyApp extends StatelessWidget {
  const KanbanlyApp({super.key, required this.services});

  final AppServices services;

  static const _brand = Brand(
    color: Color(0xFF0284C7),
    accent: Color(0xFFF97316),
    font: BrandFont.plusJakartaSans,
    radius: 12,
    lightBackground: Color(0xFFEFF6FB),
  );

  CollectionCubit<T> _collection<T extends Entity>(
    String path,
    T Function(Json json) fromJson,
    Json Function(T item) toJson,
  ) => CollectionCubit<T>(
    RestRepository<T>(
      api: services.api,
      path: path,
      fromJson: fromJson,
      toJson: toJson,
    ),
  );

  @override
  Widget build(BuildContext context) => BrandedApp(
    services: services,
    title: 'Kanbanly',
    brand: _brand,
    requiresAccount: true,
    authArtwork: const BoardArt(),
    intro: const [
      IntroSlide(
        icon: Icons.view_kanban_rounded,
        title: 'Work you can see',
        body: 'Drag cards across the board and everyone knows what is next.',
        artwork: BoardArt(),
      ),
      IntroSlide(
        icon: Icons.speed_rounded,
        title: 'Finish more by starting less',
        body: 'Column limits and blocked cards keep work from piling up.',
      ),
      IntroSlide(
        icon: Icons.bolt_rounded,
        title: 'Hand off the chores',
        body:
            'Rules assign reviewers, set dates and tick checklists as cards '
            'move.',
      ),
    ],
    providers: [
      BlocProvider<CollectionCubit<Board>>(
        lazy: false,
        create: (_) =>
            _collection<Board>('/boards', boardFromJson, boardToJson),
      ),
      BlocProvider<CollectionCubit<BoardCard>>(
        lazy: false,
        create: (_) =>
            _collection<BoardCard>('/cards', cardFromJson, cardToJson),
      ),
      BlocProvider<CollectionCubit<CardLabel>>(
        lazy: false,
        create: (_) =>
            _collection<CardLabel>('/labels', labelFromJson, labelToJson),
      ),
      BlocProvider<CollectionCubit<Member>>(
        lazy: false,
        create: (_) =>
            _collection<Member>('/members', memberFromJson, memberToJson),
      ),
      BlocProvider<CollectionCubit<Activity>>(
        lazy: false,
        create: (_) => _collection<Activity>(
          '/activity',
          activityFromJson,
          activityToJson,
        ),
      ),
      BlocProvider<WorkspaceCubit>(create: (_) => WorkspaceCubit(services)),
    ],
    home: const MemberSync(
      child: AppShell(
        tabs: [
          ShellTab(
            label: 'Boards',
            icon: Icons.view_kanban_outlined,
            selectedIcon: Icons.view_kanban_rounded,
            page: BoardsPage(),
          ),
          ShellTab(
            label: 'My work',
            icon: Icons.task_alt_rounded,
            page: MyWorkPage(),
          ),
          ShellTab(
            label: 'Inbox',
            icon: Icons.inbox_outlined,
            selectedIcon: Icons.inbox_rounded,
            page: InboxPage(),
            badge: unreadInbox,
          ),
          ShellTab(
            label: 'Insights',
            icon: Icons.insights_rounded,
            page: InsightsPage(),
          ),
        ],
      ),
    ),
  );
}
