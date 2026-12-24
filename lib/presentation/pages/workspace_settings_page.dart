import 'package:kanbanly/core/core.dart';

import '../cubits/workspace_cubit.dart';
import 'labels_page.dart';
import 'members_page.dart';

class WorkspaceSettingsPage extends StatelessWidget {
  const WorkspaceSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<WorkspaceCubit>();
    final settings = cubit.state;
    return SettingsPage(
      appName: 'Kanbanly',
      privacy: const [
        'Boards, cards and comments are visible to members of your workspace.',
        'Inbox items are worked out on this device from your own boards.',
        'Kanbanly contains no advertising or analytics trackers.',
        'Export or delete everything from Settings at any time.',
      ],
      sections: [
        SettingsSection(
          title: 'Boards',
          children: [
            SwitchListTile(
              title: const Text('Enforce column limits'),
              subtitle: const Text('Refuse moves into a full column'),
              value: settings.strictLimits,
              onChanged: (v) => cubit.save(settings.copyWith(strictLimits: v)),
            ),
            SwitchListTile(
              title: const Text('Compact cards'),
              subtitle: const Text('Hide labels to fit more on screen'),
              value: settings.compactCards,
              onChanged: (v) => cubit.save(settings.copyWith(compactCards: v)),
            ),
            ListTile(
              title: const Text('Stuck after'),
              subtitle: Text(
                '${settings.staleDays} ${settings.staleDays == 1 ? 'day' : 'days'} in one column',
              ),
              trailing: QuantityStepper(
                value: settings.staleDays,
                max: 30,
                onChanged: (v) => cubit.save(settings.copyWith(staleDays: v)),
              ),
            ),
          ],
        ),
        SettingsSection(
          title: 'Workspace',
          children: [
            ListTile(
              leading: const Icon(Icons.group_outlined),
              title: const Text('Team'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push<void>(const MembersPage()),
            ),
            ListTile(
              leading: const Icon(Icons.sell_outlined),
              title: const Text('Labels'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push<void>(const LabelsPage()),
            ),
          ],
        ),
      ],
    );
  }
}
