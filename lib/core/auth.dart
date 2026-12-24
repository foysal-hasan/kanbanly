import 'package:equatable/equatable.dart';

import 'network.dart';
import 'tokens.dart';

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

/// Identity provider of the app. Methods throw [AppFailure] with a
/// user-presentable message.
abstract interface class AuthGateway {
  Future<AccountUser> signIn(String email, String password);
  Future<AccountUser> signUp(String name, String email, String password);
  Future<void> requestPasswordReset(String email);
  Future<AccountUser> updateName(AccountUser user, String name);
  Future<void> deleteAccount();

  /// Forgets the session on this device. Never throws.
  Future<void> signOut();

  /// Whether a session is stored on this device.
  bool get hasSession;
}

/// Signs in through the `/auth/*` endpoints of the app's own API.
class RestAuthGateway implements AuthGateway {
  const RestAuthGateway({required this.api, required this.tokens});

  final ApiClient api;
  final TokenStore tokens;

  @override
  bool get hasSession => tokens.read() != null;

  @override
  Future<AccountUser> signIn(String email, String password) =>
      _authenticate('/auth/login', {'email': email, 'password': password});

  @override
  Future<AccountUser> signUp(String name, String email, String password) =>
      _authenticate('/auth/register', {
        'name': name,
        'email': email,
        'password': password,
      });

  @override
  Future<void> requestPasswordReset(String email) =>
      api.post('/auth/forgot', {'email': email});

  @override
  Future<AccountUser> updateName(AccountUser user, String name) async =>
      AccountUser.fromJson(
        await api.patch('/auth/me', {'id': user.id, 'name': name}),
      );

  @override
  Future<void> deleteAccount() => api.delete('/auth/me');

  @override
  Future<void> signOut() => tokens.clear();

  Future<AccountUser> _authenticate(String path, Json body) async {
    final json = await api.post(path, body);
    await tokens.write(json['token'] as String);
    return AccountUser.fromJson(json['user'] as Json);
  }
}
