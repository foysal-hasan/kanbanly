import 'package:kanbanly/core/core.dart';

import '../../domain/card.dart';
import '../../domain/workspace.dart';

extension PriorityVisuals on CardPriority {
  Color get color => switch (this) {
    CardPriority.urgent => const Color(0xFFDC2626),
    CardPriority.high => const Color(0xFFEA580C),
    CardPriority.normal => const Color(0xFF0284C7),
    CardPriority.low => const Color(0xFF64748B),
  };

  IconData get icon => switch (this) {
    CardPriority.urgent => Icons.keyboard_double_arrow_up_rounded,
    CardPriority.high => Icons.keyboard_arrow_up_rounded,
    CardPriority.normal => Icons.drag_handle_rounded,
    CardPriority.low => Icons.keyboard_arrow_down_rounded,
  };
}

extension WorkspaceContext on BuildContext {
  /// Member id of the signed-in user.
  String get me => read<AccountCubit>().state.user?.id ?? '';

  /// Lightens user-chosen colours so that text in them stays legible on dark.
  Color readable(Color color) => Theme.of(this).brightness == Brightness.dark
      ? Color.lerp(color, Colors.white, 0.4)!
      : color;

  void undoToast(String message, VoidCallback onUndo) =>
      ScaffoldMessenger.of(this)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            duration: const Duration(seconds: 5),
            persist: false,
            action: SnackBarAction(label: 'Undo', onPressed: onUndo),
          ),
        );
}

/// Overlapping avatars with a "+N" for the rest.
class MemberStack extends StatelessWidget {
  const MemberStack({
    super.key,
    required this.memberIds,
    this.size = 26,
    this.max = 3,
  });

  final List<String> memberIds;
  final double size;
  final int max;

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<CollectionCubit<Member>>();
    final members = [for (final id in memberIds) ?cubit.byId(id)];
    if (members.isEmpty) return const SizedBox.shrink();
    final shown = members.take(max).toList();
    final rest = members.length - shown.length;
    final step = size * 0.84;
    final count = shown.length + (rest > 0 ? 1 : 0);
    Widget ring(Widget child) => Container(
      padding: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: context.colors.surfaceContainerLow,
      ),
      child: child,
    );
    return Semantics(
      label: members.map((m) => m.name).join(', '),
      excludeSemantics: true,
      child: SizedBox(
        width: size + 3 + step * (count - 1),
        height: size + 3,
        child: Stack(
          children: [
            for (final (i, member) in shown.indexed)
              Positioned(
                left: step * i,
                child: ring(Avatar(member.name, size: size)),
              ),
            if (rest > 0)
              Positioned(
                left: step * shown.length,
                child: ring(
                  CircleAvatar(
                    radius: size / 2,
                    backgroundColor: context.colors.outlineVariant,
                    child: Text(
                      '+$rest',
                      style: context.text.labelSmall?.copyWith(
                        fontSize: size * 0.36,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Multi-select chip with readable text in both states.
class ToggleChip extends StatelessWidget {
  const ToggleChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => FilterChip(
    label: Text(
      label,
      style: TextStyle(
        color: selected ? context.colors.onPrimary : context.colors.onSurface,
      ),
    ),
    selected: selected,
    onSelected: (_) => onTap(),
  );
}

class ColorPicker extends StatelessWidget {
  const ColorPicker({super.key, required this.value, required this.onChanged});

  static const colors = [
    0xFF0284C7,
    0xFF4F46E5,
    0xFF7C3AED,
    0xFFC026D3,
    0xFFDC2626,
    0xFFEA580C,
    0xFFD97706,
    0xFF16A34A,
    0xFF0D9488,
    0xFF64748B,
  ];

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 10,
    children: [
      for (final color in {...colors, value})
        Semantics(
          button: true,
          selected: color == value,
          label: 'Colour',
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => onChanged(color),
            child: CircleAvatar(
              radius: 19,
              backgroundColor: Color(color),
              child: color == value
                  ? const Icon(Icons.check_rounded, color: Colors.white)
                  : null,
            ),
          ),
        ),
    ],
  );
}

/// Small heading above a form field.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 10),
    child: Text(label, style: context.text.titleSmall),
  );
}
