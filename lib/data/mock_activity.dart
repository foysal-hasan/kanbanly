import 'package:kanbanly/core/core.dart';

import 'mock_card.dart';
import 'mock_orbit_cards.dart';
import 'mock_other_cards.dart';

final List<Json> mockCards = [...orbitCards, ...otherCards];

Json _comment(int n, String card, String member, num days, String text) => {
  'id': 'cm$n',
  'boardId': card.split('-').first,
  'cardId': card,
  'memberId': member,
  'kind': 'commented',
  'at': mockAgo(days),
  'text': text,
};

const _columnNames = {
  'o2': 'Ready',
  'o3': 'In progress',
  'o4': 'Review',
  'o5': 'Done',
  'd2': 'Doing',
  'd3': 'Feedback',
  'd4': 'Done',
  'h2': 'Writing',
  'h3': 'Editing',
  'h4': 'Published',
  'a2': 'Done',
};

/// Comments plus one entry for every column change of [mockCards].
final List<Json> mockActivity = [
  _comment(
    1,
    'b1-8',
    'm2',
    0.12,
    'Error states are in. Can you check the wording for declined cards?',
  ),
  _comment(
    2,
    'b1-8',
    'demo',
    0.9,
    'Please keep the pay button visible on small phones.',
  ),
  _comment(
    3,
    'b1-9',
    'm4',
    0.3,
    'Found it: the route layer is disposed twice. Fix is on a branch.',
  ),
  _comment(
    4,
    'b1-11',
    'm4',
    1.2,
    'Load test runs tonight, results tomorrow morning.',
  ),
  _comment(5, 'b1-12', 'm1', 1.6, 'Uploaded all 48 icons in two weights.'),
  _comment(6, 'b2-6', 'm3', 2.4, 'Nine replies so far, option B is ahead.'),
  _comment(
    7,
    'b3-3',
    'm5',
    0.6,
    'I need one screenshot of the sync status page.',
  ),
  for (final card in mockCards)
    for (final (i, visit)
        in (card['visits'] as List<Map<String, String>>).indexed)
      {
        'id': 'ev-${card['id']}-$i',
        'boardId': card['boardId'],
        'cardId': card['id'],
        'memberId': (card['memberIds'] as List<String>).firstOrNull ?? 'demo',
        'kind': i == 0 ? 'created' : 'moved',
        'at': visit['at'],
        'text': _columnNames[visit['columnId']] ?? '',
      },
];
