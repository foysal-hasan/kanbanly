# Kanbanly

Kanban boards that show where work gets stuck, and stop it from piling up.

## Features

**Boards**
- Starred, active and archived boards with a live miniature of every column
- Templates for software, content and hiring, with editable, reorderable columns
- Card limits per column that warn, or refuse the move when limits are enforced
- Long-press drag and drop between lanes, snapping scroll, inline card entry

**Cards**
- References such as `ORB-12`, priority, points, assignees, labels, due date and checklist
- Dependencies: a card cannot be finished while another one blocks it, and loops are refused
- Discussion and full history on every card, duplicate, archive and restore
- Moves, deletions and archiving can be undone

**Automation**
- Rules that run when a card enters a column: assign or clear people, label, prioritise, set or clear the date, tick the checklist

**People and focus**
- My work groups your cards into late, due soon, in progress, not started and blocked
- Inbox with late, blocked and stuck cards, over-limit columns and comments on your work
- Team page with open points per person, and a profile with cycle time and recent work

**Insights**
- Median cycle time, throughput per week, slowest stage and a cumulative flow diagram per board
- Search across boards with filters for person, label, priority and lateness

<!-- screenshots:start -->
## Screenshots

<table>
<tr><td align="center" valign="top" width="25%"><img src="screenshots/01_onboarding.png" alt="Onboarding" width="200"><br><sub>Onboarding</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/02_sign_in.png" alt="Sign in" width="200"><br><sub>Sign in</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/03_sign_up.png" alt="Sign up" width="200"><br><sub>Sign up</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/04_boards.png" alt="Boards" width="200"><br><sub>Boards</sub></td></tr>
<tr><td align="center" valign="top" width="25%"><img src="screenshots/05_board.png" alt="Board" width="200"><br><sub>Board</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/06_filter.png" alt="Filter" width="200"><br><sub>Filter</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/07_card.png" alt="Card" width="200"><br><sub>Card</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/08_move_card.png" alt="Move card" width="200"><br><sub>Move card</sub></td></tr>
<tr><td align="center" valign="top" width="25%"><img src="screenshots/09_edit_card.png" alt="Edit card" width="200"><br><sub>Edit card</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/10_automations.png" alt="Automations" width="200"><br><sub>Automations</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/11_new_rule.png" alt="New rule" width="200"><br><sub>New rule</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/12_edit_board.png" alt="Edit board" width="200"><br><sub>Edit board</sub></td></tr>
<tr><td align="center" valign="top" width="25%"><img src="screenshots/13_activity.png" alt="Activity" width="200"><br><sub>Activity</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/14_archived_cards.png" alt="Archived cards" width="200"><br><sub>Archived cards</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/15_new_board.png" alt="New board" width="200"><br><sub>New board</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/16_my_work.png" alt="My work" width="200"><br><sub>My work</sub></td></tr>
<tr><td align="center" valign="top" width="25%"><img src="screenshots/17_inbox.png" alt="Inbox" width="200"><br><sub>Inbox</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/18_insights.png" alt="Insights" width="200"><br><sub>Insights</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/19_flow_diagram.png" alt="Flow diagram" width="200"><br><sub>Flow diagram</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/20_search.png" alt="Search" width="200"><br><sub>Search</sub></td></tr>
<tr><td align="center" valign="top" width="25%"><img src="screenshots/21_team.png" alt="Team" width="200"><br><sub>Team</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/22_member.png" alt="Member" width="200"><br><sub>Member</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/23_settings.png" alt="Settings" width="200"><br><sub>Settings</sub></td><td align="center" valign="top" width="25%"><img src="screenshots/24_labels.png" alt="Labels" width="200"><br><sub>Labels</sub></td></tr>
<tr><td align="center" valign="top" width="25%"><img src="screenshots/25_board_dark.png" alt="Board dark" width="200"><br><sub>Board dark</sub></td></tr>
</table>

<!-- screenshots:end -->

## Getting started

```
flutter pub get
flutter run
```

Demo account: `alex@example.com` / `demo1234` (filled in for you).

## Architecture

```
lib/
  domain/        board, card, workflow (move rules), automation, flow (metrics), workspace (inbox)
  data/          JSON mappers and the demo seed
  presentation/  cubits, pages (one file per screen), shared widgets
  core/          REST client, mock server, account, theme, charts
```

More in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Connect your backend

```
flutter run --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=https://api.example.com/v1
```

| Collection | Fields |
|---|---|
| `/boards` | `id, key, name, description, color, columns[]{id, name, limit?}, memberIds[], rules[]{id, columnId, action, value, enabled}, starred, archived` |
| `/cards` | `id, number, boardId, columnId, title, description, position, priority, points, labelIds[], memberIds[], checklist[]{text, done}, blockedBy[], due?, archived, visits[]{columnId, at}` |
| `/labels` | `id, name, color` |
| `/members` | `id, name, role` |
| `/activity` | `id, boardId, cardId, memberId, kind, at, text` |

Each collection needs `GET`, `POST`, `PUT /:id` and `DELETE /:id`. Sign-in uses `/auth/*`. The user's `id` must match a member `id`; the app adds the member when it is missing.

## Sign in with Supabase

Accounts can use a Supabase project instead of the demo login:

```
flutter run --dart-define=SUPABASE_URL=https://<project>.supabase.co --dart-define=SUPABASE_KEY=<publishable key>
```

1. Create a project and keep the email provider switched on.
2. Run `supabase/migrations/20261224000000_delete_account.sql` in the SQL editor. The app needs it to delete accounts.
3. Use the publishable key only. A secret key must never be part of an app.

Boards stay on the device for now, separate for each account. With `USE_MOCK=false`, your API receives the Supabase access token as a bearer token and must verify it.

## Testing

```
flutter test
UPDATE_SCREENSHOTS=true flutter test test/screenshots_test.dart
```

Unit tests cover positions, limits, dependencies, automations, flow metrics, the inbox and filters. Flow tests drag a card, try to finish a blocked card and create a board from a template. The screenshot tour opens every screen on two phone sizes.

## Limitations

- The default backend is simulated on the device, so there is no live collaboration.
- With Supabase, the password reset link opens the site URL of your project; the app has no screen for choosing the new password yet.
- The session is stored in unencrypted preferences. Use the Keychain and Keystore before a public release.
- Team members other than you are records, not accounts; no invitations are sent.
- Inbox items appear inside the app only; push notifications are not wired up.
- Card numbers and automations are computed by the app. A multi-user backend should own both.
