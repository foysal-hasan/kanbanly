import 'package:kanbanly/core/core.dart';

import '../../domain/card.dart';

class ChecklistSection extends StatelessWidget {
  const ChecklistSection({super.key, required this.card});

  final BoardCard card;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CollectionCubit<BoardCard>>();
    final total = card.checklist.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          total == 0 ? 'Checklist' : 'Checklist ${card.checkedCount}/$total',
        ),
        if (total > 0)
          LinearProgressIndicator(
            value: card.checkedCount / total,
            minHeight: 6,
            borderRadius: BorderRadius.circular(6),
          ),
        for (final (i, item) in card.checklist.indexed)
          CheckboxListTile(
            value: item.done,
            dense: true,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(
              item.text,
              style: context.text.bodyLarge?.copyWith(
                color: item.done ? context.colors.onSurfaceVariant : null,
                decoration: item.done ? TextDecoration.lineThrough : null,
              ),
            ),
            secondary: IconButton(
              tooltip: 'Remove ${item.text}',
              icon: const Icon(Icons.close_rounded, size: 18),
              onPressed: () => cubit.update(
                card.copyWith(
                  checklist: [
                    for (final (j, other) in card.checklist.indexed)
                      if (j != i) other,
                  ],
                ),
              ),
            ),
            onChanged: (_) => cubit.update(card.toggleCheck(i)),
          ),
        const SizedBox(height: Gap.sm),
        InlineInput(
          hint: 'Add an item',
          tooltip: 'Add item',
          onSubmit: (text) => cubit.update(
            card.copyWith(checklist: [...card.checklist, CheckItem(text)]),
          ),
        ),
      ],
    );
  }
}

/// Text field with a submit button that clears itself after use.
class InlineInput extends StatefulWidget {
  const InlineInput({
    super.key,
    required this.hint,
    required this.tooltip,
    required this.onSubmit,
    this.icon = Icons.add_rounded,
  });

  final String hint;
  final String tooltip;
  final IconData icon;
  final ValueChanged<String> onSubmit;

  @override
  State<InlineInput> createState() => _InlineInputState();
}

class _InlineInputState extends State<InlineInput> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.onSubmit(text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    textCapitalization: TextCapitalization.sentences,
    onSubmitted: (_) => _submit(),
    decoration: InputDecoration(
      hintText: widget.hint,
      suffixIcon: IconButton(
        tooltip: widget.tooltip,
        onPressed: _submit,
        icon: Icon(widget.icon),
      ),
    ),
  );
}
