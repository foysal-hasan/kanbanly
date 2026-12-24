import 'package:kanbanly/core/core.dart';

import '../../domain/workspace.dart';

class MemberForm extends StatefulWidget {
  const MemberForm({super.key, this.member});

  final Member? member;

  @override
  State<MemberForm> createState() => _MemberFormState();
}

class _MemberFormState extends State<MemberForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.member?.name);
  late final _role = TextEditingController(text: widget.member?.role);

  @override
  void dispose() {
    _name.dispose();
    _role.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final cubit = context.read<CollectionCubit<Member>>();
    final member = Member(
      id: widget.member?.id ?? newId(),
      name: _name.text.trim(),
      role: _role.text.trim(),
    );
    widget.member == null ? cubit.add(member) : cubit.update(member);
    context.pop<void>();
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.member == null ? 'Add a person' : 'Edit person',
          style: context.text.titleLarge,
        ),
        const SizedBox(height: Gap.lg),
        TextFormField(
          controller: _name,
          maxLength: 40,
          textCapitalization: TextCapitalization.words,
          validator: Validators.required,
          decoration: const InputDecoration(labelText: 'Full name'),
        ),
        const SizedBox(height: Gap.sm),
        TextFormField(
          controller: _role,
          maxLength: 40,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Role'),
        ),
        const SizedBox(height: Gap.md),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    ),
  );
}
