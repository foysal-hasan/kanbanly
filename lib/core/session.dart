import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'network.dart';
import 'services.dart';

class AccountUser extends Equatable {
  const AccountUser({
    required this.id,
    required this.name,
    required this.email,
  });

  factory AccountUser.fromJson(Json json) => AccountUser(
    id: json['id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
  );

  final String id;
  final String name;
  final String email;

  Json toJson() => {'id': id, 'name': name, 'email': email};

  @override
  List<Object?> get props => [id, name, email];
}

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
      if (_services.tokens.read() != null) await signOut();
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
      user: stored == null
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

  Future<void> signIn(String email, String password) => _authenticate(
    '/auth/login',
    {'email': email.trim().toLowerCase(), 'password': password},
  );

  Future<void> signUp(String name, String email, String password) =>
      _authenticate('/auth/register', {
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'password': password,
      });

  Future<void> requestPasswordReset(String email) =>
      _services.api.post('/auth/forgot', {'email': email.trim().toLowerCase()});

  Future<void> updateName(String name) async {
    final json = await _services.api.patch('/auth/me', {
      'id': state.user!.id,
      'name': name.trim(),
    });
    await _store(AccountUser.fromJson(json));
  }

  Future<void> signOut() async {
    await _services.tokens.clear();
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
    await _services.api.delete('/auth/me');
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

  Future<void> _authenticate(String path, Json body) async {
    final json = await _services.api.post(path, body);
    await _services.tokens.write(json['token'] as String);
    await _store(AccountUser.fromJson(json['user'] as Json));
  }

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
