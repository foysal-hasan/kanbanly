import 'package:kanbanly/core/core.dart';

import '../../domain/card.dart';
import '../../domain/card_filter.dart';
import '../widgets/visuals.dart';
import 'search_page.dart';

class LabelsPage extends StatelessWidget {
  const LabelsPage({super.key});

  Future<void> _delete(BuildContext context, CardLabel label) async {
    final labels = context.read<CollectionCubit<CardLabel>>();
    final cards = context.read<CollectionCubit<BoardCard>>();
    final affected = cards.items
        .where((c) => c.labelIds.contains(label.id))
        .toList();
    context.undoToast('Deleted ${label.name}', () async {
      await labels.add(label);
      for (final card in affected) {
        await cards.update(card);
      }
    });
    for (final card in affected) {
      await cards.update(
        card.copyWith(labelIds: card.labelIds.difference({label.id})),
      );
    }
    await labels.remove(label.id);
  }

  @override
  Widget build(BuildContext context) {
    final cards = context.watch<CollectionCubit<BoardCard>>().state.items;
    return Scaffold(
      appBar: AppBar(title: const Text('Labels')),
      floatingActionButton: FloatingActionButton(
        heroTag: 'add_label',
        tooltip: 'New label',
        onPressed: () => context.sheet<void>((_) => const LabelForm()),
        child: const Icon(Icons.add_rounded),
      ),
      body: CollectionView<CardLabel>(
        empty: const EmptyState(
          icon: Icons.sell_outlined,
          title: 'No labels yet',
          message: 'Labels work across all boards.',
        ),
        builder: (context, labels) => ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          itemCount: labels.length,
          separatorBuilder: (_, _) => const SizedBox(height: Gap.sm),
          itemBuilder: (context, i) {
            final label = labels[i];
            final count = cards
                .where((c) => !c.archived && c.labelIds.contains(label.id))
                .length;
            return AppCard(
              padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
              onTap: () => context.push<void>(
                SearchPage(filter: CardFilter(labelIds: {label.id})),
              ),
              child: Row(
                children: [
                  Pill(label.name, color: context.readable(Color(label.color))),
                  const SizedBox(width: Gap.md),
                  Expanded(
                    child: Text(
                      '$count ${count == 1 ? 'card' : 'cards'}',
                      style: context.text.bodyMedium?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit ${label.name}',
                    onPressed: () =>
                        context.sheet<void>((_) => LabelForm(label: label)),
                    icon: const Icon(Icons.edit_outlined, size: 20),
                  ),
                  IconButton(
                    tooltip: 'Delete ${label.name}',
                    onPressed: () => _delete(context, label),
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class LabelForm extends StatefulWidget {
  const LabelForm({super.key, this.label});

  final CardLabel? label;

  @override
  State<LabelForm> createState() => _LabelFormState();
}

class _LabelFormState extends State<LabelForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.label?.name);
  late int _color = widget.label?.color ?? ColorPicker.colors.first;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String? _validate(String? value) {
    if (Validators.required(value) case final error?) return error;
    final name = value!.trim().toLowerCase();
    final taken = context.read<CollectionCubit<CardLabel>>().items.any(
      (l) => l.id != widget.label?.id && l.name.toLowerCase() == name,
    );
    return taken ? 'This label already exists' : null;
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final cubit = context.read<CollectionCubit<CardLabel>>();
    final label = CardLabel(
      id: widget.label?.id ?? newId(),
      name: _name.text.trim(),
      color: _color,
    );
    widget.label == null ? cubit.add(label) : cubit.update(label);
    context.pop<void>();
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.label == null ? 'New label' : 'Edit label',
          style: context.text.titleLarge,
        ),
        const SizedBox(height: Gap.lg),
        TextFormField(
          controller: _name,
          maxLength: 20,
          validator: _validate,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Name'),
        ),
        const SizedBox(height: Gap.sm),
        ColorPicker(
          value: _color,
          onChanged: (color) => setState(() => _color = color),
        ),
        const SizedBox(height: Gap.xl),
        FilledButton(onPressed: _save, child: const Text('Save label')),
      ],
    ),
  );
}
