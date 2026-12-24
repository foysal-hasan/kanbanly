import 'package:kanbanly/app.dart';
import 'package:kanbanly/data/mock_seed.dart';
import 'package:kanbanly/domain/automation.dart';
import 'package:kanbanly/domain/board.dart';
import 'package:kanbanly/domain/card.dart';
import 'package:kanbanly/domain/card_filter.dart';
import 'package:kanbanly/domain/flow.dart';
import 'package:kanbanly/domain/workflow.dart';
import 'package:kanbanly/domain/workspace.dart';

import 'support/test_app.dart';

final _now = DateTime(2026, 5, 20, 12);

DateTime _ago(int days) => _now.subtract(Duration(days: days));

const _board = Board(
  id: 'b',
  key: 'KEY',
  name: 'Board',
  color: 0,
  memberIds: ['me'],
  columns: [
    BoardColumn(id: 'todo', name: 'To do'),
    BoardColumn(id: 'doing', name: 'Doing', limit: 1),
    BoardColumn(id: 'done', name: 'Done'),
  ],
);

BoardCard _card(
  String id, {
  double position = 0,
  String column = 'todo',
  List<String> blockedBy = const [],
  List<ColumnVisit>? visits,
  DateTime? due,
  bool archived = false,
}) => BoardCard(
  id: id,
  number: id.codeUnitAt(0) - 96,
  boardId: 'b',
  columnId: column,
  title: 'Card $id',
  position: position,
  blockedBy: blockedBy,
  due: due,
  archived: archived,
  memberIds: const ['me'],
  visits: visits ?? [ColumnVisit(column, _ago(10))],
);

void main() {
  smokeTest(
    name: 'kanbanly',
    seed: mockSeed,
    app: (s) => KanbanlyApp(services: s),
  );

  group('cards', () {
    test('positions a card at the start, middle and end', () {
      final column = [_card('a', position: 1), _card('b', position: 2)];
      final moving = _card('x', position: 9);
      expect(positionBefore(column, moving, column[0]), 0);
      expect(positionBefore(column, moving, column[1]), 1.5);
      expect(positionBefore(column, moving, null), 3);
      expect(positionBefore(const [], moving, null), 0);
    });

    test('toggles a single checklist item', () {
      final updated = _card('a')
          .copyWith(checklist: const [CheckItem('one'), CheckItem('two')])
          .toggleCheck(1);
      expect(updated.checkedCount, 1);
      expect(updated.checklist.first.done, isFalse);
    });

    test('numbers continue after archived cards', () {
      expect(nextCardNumber([_card('a'), _card('c', archived: true)], 'b'), 4);
      expect(nextCardNumber(const [], 'b'), 1);
    });

    test('board keys are short and unique', () {
      expect(suggestBoardKey('Orbit app launch', const []), 'OAL');
      expect(suggestBoardKey('Help', const ['HEL']), 'HEL2');
      expect(suggestBoardKey('!!!', const []), '');
    });
  });

  group('workflow', () {
    MoveCheck check(
      BoardCard card,
      String target,
      List<BoardCard> cards, {
      bool strict = false,
    }) => checkMove(
      card: card,
      board: _board,
      target: _board.column(target)!,
      cards: cards,
      strictLimits: strict,
    );

    test('a full column warns, or refuses when limits are enforced', () {
      final cards = [_card('a', column: 'doing'), _card('b')];
      final soft = check(cards[1], 'doing', cards);
      expect((soft as MoveAllowed).warning, contains('limit of 1'));
      expect(check(cards[1], 'doing', cards, strict: true), isA<MoveDenied>());
      // Reordering inside a full column stays possible.
      expect(
        (check(cards[0], 'doing', cards, strict: true) as MoveAllowed).warning,
        isNull,
      );
    });

    test('blocked cards cannot be finished until the blocker is', () {
      final waiting = _card('b', blockedBy: ['a']);
      final denied = check(waiting, 'done', [_card('a'), waiting]);
      expect((denied as MoveDenied).reason, 'Finish KEY-1 first');
      expect(
        check(waiting, 'done', [_card('a', column: 'done'), waiting]),
        isA<MoveAllowed>(),
      );
      expect(
        check(waiting, 'done', [_card('a', archived: true), waiting]),
        isA<MoveAllowed>(),
      );
    });

    test('dependency loops are detected at any depth', () {
      final a = _card('a');
      final b = _card('b', blockedBy: ['a']);
      final c = _card('c', blockedBy: ['b']);
      expect(wouldCreateCycle(a, c, [a, b, c]), isTrue);
      expect(wouldCreateCycle(c, a, [a, b, c]), isFalse);
      expect(wouldCreateCycle(a, a, [a]), isTrue);
    });

    test('entering a column records the visit and runs enabled rules', () {
      final board = _board.copyWith(
        rules: const [
          AutomationRule(
            id: '1',
            columnId: 'doing',
            action: RuleAction.dueInDays,
            value: '3',
          ),
          AutomationRule(
            id: '2',
            columnId: 'doing',
            action: RuleAction.unassign,
            enabled: false,
          ),
          AutomationRule(
            id: '3',
            columnId: 'done',
            action: RuleAction.clearDue,
          ),
        ],
      );
      final moved = enterColumn(
        card: _card('a'),
        board: board,
        columnId: 'doing',
        position: 4,
        now: _now,
      );
      expect(moved.visits.last, ColumnVisit('doing', _now));
      expect(moved.due, DateTime(2026, 5, 23));
      expect(moved.memberIds, ['me']);
      final reordered = enterColumn(
        card: moved,
        board: board,
        columnId: 'doing',
        position: 1,
        now: _now,
      );
      expect(reordered.visits.length, 2);
    });
  });

  group('flow', () {
    final finished = _card(
      'a',
      column: 'done',
      visits: [
        ColumnVisit('todo', _ago(12)),
        ColumnVisit('doing', _ago(8)),
        ColumnVisit('done', _ago(3)),
      ],
    );

    test('cycle time starts when work leaves the backlog', () {
      expect(cycleTime(finished, _board), const Duration(days: 5));
      expect(cycleTime(_card('b'), _board), isNull);
      expect(medianCycleTime([finished, _card('b')], _board)!.inDays, 5);
      expect(medianCycleTime([_card('b')], _board), isNull);
    });

    test('throughput groups by week', () {
      expect(throughput([finished], _board, _now, weeks: 2), [0, 1]);
    });

    test('time in columns skips the backlog and the last column', () {
      final stages = timeInColumns([finished], _board, _now);
      expect(stages.single.$1.id, 'doing');
      expect(stages.single.$2, 5);
    });

    test('cumulative flow follows the card through the board', () {
      final flow = cumulativeFlow([finished], _board, _now, days: 14);
      expect(flow[0].first, 0);
      expect(flow[0][3], 1);
      expect(flow[2].last, 1);
      expect(flow[0].last + flow[1].last, 0);
    });
  });

  test('inbox lists late, blocked and foreign comments only once each', () {
    final cards = [
      _card('a', due: _ago(2)),
      _card('b', blockedBy: ['a']),
      _card('c', column: 'done', due: _ago(5)),
    ];
    Activity comment(String id, String member) => Activity(
      id: id,
      boardId: 'b',
      cardId: 'a',
      memberId: member,
      kind: ActivityKind.commented,
      at: _ago(1),
      text: 'hello',
    );
    final inbox = buildInbox(
      me: 'me',
      boards: const [_board],
      cards: cards,
      activity: [comment('1', 'me'), comment('2', 'other')],
      members: const [Member(id: 'other', name: 'Ola')],
      now: _now,
      staleDays: 3,
    );
    expect(inbox.map((i) => i.kind), [
      InboxKind.late,
      InboxKind.blocked,
      InboxKind.comment,
    ]);
    expect(inbox.last.title, startsWith('Ola'));
  });

  test('filters combine and match the card reference', () {
    final card = _card('a', due: _ago(1));
    const filter = CardFilter(query: 'key-1', lateOnly: true);
    expect(filter.matches(card, _now, reference: 'KEY-1'), isTrue);
    expect(filter.matches(card, _now, reference: 'KEY-2'), isFalse);
    expect(filter.copyWith(memberId: () => 'x').matches(card, _now), isFalse);
    expect(filter.criteria, 1);
  });

  Future<void> openBoard(WidgetTester tester) async {
    await pumpTestApp(
      tester,
      name: 'kanbanly',
      seed: mockSeed,
      app: (s) => KanbanlyApp(services: s),
    );
    await tester.open(find.text('Orbit app launch'));
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('drags a card to another column', (tester) async {
    await openBoard(tester);
    final source = find.text('Interview five beta users');
    final target = find.text('Submit to the app stores');
    final gesture = await tester.startGesture(tester.getCenter(source));
    await tester.pump(const Duration(milliseconds: 400));
    await gesture.moveTo(tester.getCenter(target));
    await tester.pump();
    await gesture.up();
    await settle(tester);
    expect(
      tester.getCenter(source).dx,
      closeTo(tester.getCenter(target).dx, 60),
    );
    expect(find.textContaining('Ready'), findsWidgets);
    await close(tester);
  });

  testWidgets('a blocked card explains why it cannot be finished', (
    tester,
  ) async {
    await openBoard(tester);
    await tester.open(find.text('Submit to the app stores'));
    await tester.tap(find.text('Move'));
    await settle(tester);
    expect(find.text('Finish ORB-8, ORB-12 first'), findsOneWidget);
    await close(tester);
  });

  testWidgets('creates a board from a template', (tester) async {
    tester.view
      ..physicalSize = const Size(1200, 2400)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await pumpTestApp(
      tester,
      name: 'kanbanly',
      seed: mockSeed,
      app: (s) => KanbanlyApp(services: s),
    );
    await tester.tap(find.text('New board'));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Hiring spring');
    await tester.tap(find.text('Hiring'));
    await settle(tester);
    await tester.tap(find.text('Create board'));
    await settle(tester);
    expect(find.text('Applied'), findsOneWidget);
    expect(find.text('0/6'), findsOneWidget);
    await close(tester);
  });
}
