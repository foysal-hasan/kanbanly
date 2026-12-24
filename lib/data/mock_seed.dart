import 'package:kanbanly/core/core.dart';

import 'mock_activity.dart';

Json _column(String id, String name, [int? limit]) => {
  'id': id,
  'name': name,
  'limit': limit,
};

final _boards = <Json>[
  {
    'id': 'b1',
    'key': 'ORB',
    'name': 'Orbit app launch',
    'description': 'Everything needed for the public release of Orbit 2.',
    'color': 0xFF0284C7,
    'starred': true,
    'memberIds': ['demo', 'm1', 'm2', 'm3', 'm4'],
    'columns': [
      _column('o1', 'Backlog'),
      _column('o2', 'Ready', 4),
      _column('o3', 'In progress', 3),
      _column('o4', 'Review', 3),
      _column('o5', 'Done'),
    ],
    'rules': [
      {'id': 'r1', 'columnId': 'o4', 'action': 'assign', 'value': 'demo'},
      {'id': 'r2', 'columnId': 'o3', 'action': 'dueInDays', 'value': '4'},
      {'id': 'r3', 'columnId': 'o5', 'action': 'completeChecklist'},
      {'id': 'r4', 'columnId': 'o5', 'action': 'clearDue', 'enabled': false},
    ],
  },
  {
    'id': 'b2',
    'key': 'BR',
    'name': 'Brand refresh',
    'description': 'New logo, colours and templates across every channel.',
    'color': 0xFFC026D3,
    'starred': true,
    'memberIds': ['demo', 'm1', 'm3', 'm5'],
    'columns': [
      _column('d1', 'To do'),
      _column('d2', 'Doing', 2),
      _column('d3', 'Feedback', 3),
      _column('d4', 'Done'),
    ],
  },
  {
    'id': 'b3',
    'key': 'HC',
    'name': 'Help centre',
    'description': 'Rewrite the forty most visited articles.',
    'color': 0xFF0D9488,
    'memberIds': ['demo', 'm5', 'm4'],
    'columns': [
      _column('h1', 'Ideas'),
      _column('h2', 'Writing', 2),
      _column('h3', 'Editing', 2),
      _column('h4', 'Published'),
    ],
  },
  {
    'id': 'b4',
    'key': 'AC',
    'name': 'Autumn campaign',
    'description': 'Wrapped up in October.',
    'color': 0xFFD97706,
    'archived': true,
    'memberIds': ['demo', 'm5'],
    'columns': [_column('a1', 'To do'), _column('a2', 'Done')],
  },
];

final MockSeed mockSeed = {
  'boards': _boards,
  'cards': mockCards,
  'activity': mockActivity,
  'labels': [
    {'id': 'l1', 'name': 'Design', 'color': 0xFFC026D3},
    {'id': 'l2', 'name': 'Frontend', 'color': 0xFF0284C7},
    {'id': 'l3', 'name': 'Backend', 'color': 0xFF0D9488},
    {'id': 'l4', 'name': 'Bug', 'color': 0xFFDC2626},
    {'id': 'l5', 'name': 'Research', 'color': 0xFFD97706},
    {'id': 'l6', 'name': 'Content', 'color': 0xFF7C3AED},
  ],
  'members': [
    {'id': 'demo', 'name': DemoAccount.name, 'role': 'Product lead'},
    {'id': 'm1', 'name': 'Maya Lind', 'role': 'Designer'},
    {'id': 'm2', 'name': 'Omar Reyes', 'role': 'Frontend engineer'},
    {'id': 'm3', 'name': 'Priya Nair', 'role': 'Researcher'},
    {'id': 'm4', 'name': 'Theo Park', 'role': 'Backend engineer'},
    {'id': 'm5', 'name': 'Ines Duarte', 'role': 'Writer'},
  ],
};
