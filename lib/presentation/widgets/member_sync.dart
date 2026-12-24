import 'package:kanbanly/core/core.dart';

import '../../domain/workspace.dart';

/// Keeps the signed-in user in the team list, under their current name.
class MemberSync extends StatelessWidget {
  const MemberSync({super.key, required this.child});

  final Widget child;

  void _sync(BuildContext context) {
    final cubit = context.read<CollectionCubit<Member>>();
    final user = context.read<AccountCubit>().state.user;
    if (user == null || cubit.state.status != LoadStatus.ready) return;
    final member = cubit.byId(user.id);
    if (member == null) {
      cubit.add(Member(id: user.id, name: user.name));
    } else if (member.name != user.name) {
      cubit.update(Member(id: user.id, name: user.name, role: member.role));
    }
  }

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<CollectionCubit<Member>, CollectionState<Member>>(
        listenWhen: (a, b) => a.status != b.status,
        listener: (context, _) => _sync(context),
      ),
      BlocListener<AccountCubit, AccountState>(
        listener: (context, _) => _sync(context),
      ),
    ],
    child: child,
  );
}
