import 'package:kanbanly/app.dart';
import 'package:kanbanly/data/mock_seed.dart';

import 'support/test_app.dart';

Future<void> _board(WidgetTester t) => t.open(find.text('Orbit app launch'));

Future<void> _menu(WidgetTester t, String item) async {
  await _board(t);
  await t.open(find.byTooltip('Board menu'));
  await t.open(find.text(item));
}

/// Opens the checkout card from the user's own list, which needs no sideways
/// scrolling.
Future<void> _card(WidgetTester t) async {
  await t.tab(1);
  await t.open(find.text('Rebuild checkout form'));
}

void main() => screenTour(
  name: 'kanbanly',
  seed: mockSeed,
  app: (services) => KanbanlyApp(services: services),
  shots: [
    Shot('onboarding', (t) async {}, signedIn: false),
    Shot('sign_in', (t) => t.open(find.text('Skip')), signedIn: false),
    Shot('sign_up', (t) async {
      await t.open(find.text('Skip'));
      await t.open(find.textContaining('Create an account'));
    }, signedIn: false),
    Shot('boards', (t) async {}),
    Shot('board', (t) async {
      await _board(t);
      await t.drag(find.text('Ready'), const Offset(-560, 0));
    }),
    Shot('filter', (t) async {
      await _board(t);
      await t.open(find.byTooltip('Filter cards'));
    }),
    Shot('card', _card),
    Shot('move_card', (t) async {
      await _card(t);
      await t.open(find.text('Move'));
    }),
    Shot('edit_card', (t) async {
      await _card(t);
      await t.open(find.byTooltip('Edit card'));
    }),
    Shot('automations', (t) async {
      await _board(t);
      await t.open(find.byTooltip('Automations'));
    }),
    Shot('new_rule', (t) async {
      await _board(t);
      await t.open(find.byTooltip('Automations'));
      await t.open(find.text('New rule'));
    }),
    Shot('edit_board', (t) => _menu(t, 'Edit board')),
    Shot('activity', (t) => _menu(t, 'Activity')),
    Shot('archived_cards', (t) => _menu(t, 'Archived cards')),
    Shot('new_board', (t) => t.open(find.text('New board'))),
    Shot('my_work', (t) => t.tab(1)),
    Shot('inbox', (t) => t.tab(2)),
    Shot('insights', (t) => t.tab(3)),
    Shot('flow_diagram', (t) async {
      await t.tab(3);
      await t.drag(find.text('Finished per week'), const Offset(0, -900));
    }),
    Shot('search', (t) async {
      await t.open(find.byTooltip('Search cards'));
      await t.enterText(find.byType(TextField), 'logo');
    }),
    Shot('team', (t) => t.open(find.byTooltip('Team'))),
    Shot('member', (t) async {
      await t.open(find.byTooltip('Team'));
      await t.open(find.text('Theo Park'));
    }),
    Shot('settings', (t) => t.open(find.byTooltip('Settings'))),
    Shot('labels', (t) async {
      await t.open(find.byTooltip('Settings'));
      await t.open(find.text('Labels'));
    }),
    Shot('board_dark', _board, mode: ThemeMode.dark),
  ],
);
