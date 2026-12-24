import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'auth.dart';
import 'config.dart';
import 'network.dart';
import 'services.dart';

class AccountState extends Equatable {
  const AccountState({required this.introSeen, this.user, this.generation = 0});

  final bool introSeen;
  final AccountUser? user;

  /// Bumped to rebuild all app state after sign-out or a data reset.
  final int generation;

  @override
  List<Object?> get props => [introSeen, user, generation];
}

/// Onboarding and authentication state. Methods throw [AppFailure] with a
/// user-presentable message.
class AccountCubit extends Cubit<AccountState> {
  AccountCubit(this._services) : super(_restore(_services)) {
    _services.api.onUnauthorized = () async {
      if (_services.auth.hasSession) await signOut();
    };
  }

  final AppServices _services;

  static String introKey(String namespace) => '$namespace.introSeen';
  static String userKey(String namespace) => '$namespace.user';

  static AccountState _restore(AppServices services) {
    final stored = services.preferences.getString(userKey(services.namespace));
    return AccountState(
      introSeen:
          services.preferences.getBool(introKey(services.namespace)) ?? false,
      user: stored == null || !services.auth.hasSession
          ? null
          : AccountUser.fromJson(jsonDecode(stored) as Json),
    );
  }

  Future<void> completeIntro() async {
    emit(
      AccountState(
        introSeen: true,
        user: state.user,
        generation: state.generation,
      ),
    );
    await _services.preferences.setBool(introKey(_services.namespace), true);
  }

  Future<void> signIn(String email, String password) async =>
      _store(await _services.auth.signIn(_normalize(email), password));

  Future<void> signUp(String name, String email, String password) async =>
      _store(
        await _services.auth.signUp(name.trim(), _normalize(email), password),
      );

  Future<void> requestPasswordReset(String email) =>
      _services.auth.requestPasswordReset(_normalize(email));

  Future<void> updateName(String name) async =>
      _store(await _services.auth.updateName(state.user!, name.trim()));

  Future<void> signOut() async {
    await _services.auth.signOut();
    await _services.preferences.remove(userKey(_services.namespace));
    if (isClosed) return;
    emit(
      AccountState(
        introSeen: state.introSeen,
        generation: state.generation + 1,
      ),
    );
  }

  Future<void> deleteAccount() async {
    await _services.auth.deleteAccount();
    // Boards still live in the mock server, which must forget this user too.
    if (AppConfig.useMock) await _services.api.post('/demo/reset', const {});
    await signOut();
  }

  /// Restores the demo backend to its initial records.
  Future<void> resetDemoData() async {
    await _services.api.post('/demo/reset', const {});
    emit(
      AccountState(
        introSeen: state.introSeen,
        user: state.user,
        generation: state.generation + 1,
      ),
    );
  }

  /// Everything the backend holds for this user, as indented JSON.
  Future<String> exportData() async => const JsonEncoder.withIndent(
    '  ',
  ).convert(await _services.api.get('/export'));

  static String _normalize(String email) => email.trim().toLowerCase();

  Future<void> _store(AccountUser user) async {
    await _services.preferences.setString(
      userKey(_services.namespace),
      jsonEncode(user.toJson()),
    );
    emit(
      AccountState(
        introSeen: state.introSeen,
        user: user,
        generation: state.generation,
      ),
    );
  }
}
