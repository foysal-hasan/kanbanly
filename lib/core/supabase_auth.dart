import 'dart:convert';

import 'package:dio/dio.dart';

import 'auth.dart';
import 'network.dart';
import 'tokens.dart';

/// Signs in with email and password through the Supabase Auth REST API.
///
/// [dio] needs the project URL as base URL and the publishable key in the
/// `apikey` header. [store] holds the whole session as JSON.
class SupabaseAuthGateway implements AuthGateway {
  SupabaseAuthGateway({
    required Dio dio,
    required TokenStore store,
    DateTime Function() clock = DateTime.now,
  }) : _dio = dio,
       _store = store,
       _clock = clock;

  final Dio _dio;
  final TokenStore _store;
  final DateTime Function() _clock;

  /// Renew slightly early so a token cannot expire while a request travels.
  static const _expiryMargin = Duration(seconds: 30);

  Future<String?>? _refreshing;

  Json? get _session {
    final stored = _store.read();
    return stored == null ? null : jsonDecode(stored) as Json;
  }

  @override
  bool get hasSession => _store.read() != null;

  /// Id of the signed-in user, available offline.
  String? get userId => _session?['userId'] as String?;

  @override
  Future<AccountUser> signIn(String email, String password) async {
    final json = await _send(
      'POST',
      '/auth/v1/token',
      query: {'grant_type': 'password'},
      body: {'email': email, 'password': password},
    );
    await _save(json);
    return _user(json['user'] as Json);
  }

  @override
  Future<AccountUser> signUp(String name, String email, String password) async {
    final json = await _send(
      'POST',
      '/auth/v1/signup',
      body: {
        'email': email,
        'password': password,
        'data': {'name': name},
      },
    );
    // Projects that require email confirmation return no session yet.
    if (json['access_token'] == null) {
      throw AppFailure('Open the link we sent to $email, then sign in.');
    }
    await _save(json);
    return _user(json['user'] as Json);
  }

  @override
  Future<void> requestPasswordReset(String email) =>
      _send('POST', '/auth/v1/recover', body: {'email': email});

  @override
  Future<AccountUser> updateName(AccountUser user, String name) async => _user(
    await _send(
      'PUT',
      '/auth/v1/user',
      body: {
        'data': {'name': name},
      },
      token: await _requireToken(),
    ),
  );

  /// Calls the `delete_account` function from `supabase/migrations`, because
  /// Supabase Auth has no endpoint that lets users delete themselves.
  @override
  Future<void> deleteAccount() async => _send(
    'POST',
    '/rest/v1/rpc/delete_account',
    body: const {},
    token: await _requireToken(),
  );

  @override
  Future<void> signOut() async {
    final token = _session?['accessToken'] as String?;
    await _store.clear();
    if (token == null) return;
    try {
      await _send(
        'POST',
        '/auth/v1/logout',
        query: {'scope': 'local'},
        token: token,
      );
    } on AppFailure {
      // Offline or already revoked: the session is gone from this device.
    }
  }

  /// A token that is valid now, renewed when needed. Null when there is no
  /// session or the server refuses to renew it.
  Future<String?> accessToken() async {
    final session = _session;
    if (session == null) return null;
    final expiresAt = DateTime.fromMillisecondsSinceEpoch(
      session['expiresAt'] as int,
    );
    if (_clock().add(_expiryMargin).isBefore(expiresAt)) {
      return session['accessToken'] as String;
    }
    // Refresh tokens work once, so parallel requests must share one renewal.
    return _refreshing ??= _refresh(
      session,
    ).whenComplete(() => _refreshing = null);
  }

  Future<String?> _refresh(Json session) async {
    final Json json;
    try {
      json = await _send(
        'POST',
        '/auth/v1/token',
        query: {'grant_type': 'refresh_token'},
        body: {'refresh_token': session['refreshToken']},
      );
    } on AppFailure catch (failure) {
      final status = failure.statusCode;
      if (status == 400 || status == 401 || status == 403) return null;
      rethrow;
    }
    // The user may have signed out while the request was running.
    if (_session?['refreshToken'] != session['refreshToken']) return null;
    await _save(json);
    return json['access_token'] as String;
  }

  Future<String> _requireToken() async =>
      await accessToken() ??
      (throw const AppFailure('Please sign in again.', statusCode: 401));

  Future<void> _save(Json json) => _store.write(
    jsonEncode({
      'accessToken': json['access_token'],
      'refreshToken': json['refresh_token'],
      'expiresAt': _clock()
          .add(Duration(seconds: json['expires_in'] as int))
          .millisecondsSinceEpoch,
      'userId': (json['user'] as Json)['id'],
    }),
  );

  static AccountUser _user(Json json) {
    final email = json['email'] as String? ?? '';
    final name = (json['user_metadata'] as Json?)?['name'];
    return AccountUser(
      id: json['id'] as String,
      name: name is String && name.isNotEmpty ? name : email.split('@').first,
      email: email,
    );
  }

  Future<Json> _send(
    String method,
    String path, {
    Json? query,
    Json? body,
    String? token,
  }) async {
    try {
      final response = await _dio.request<dynamic>(
        path,
        data: body,
        queryParameters: query,
        options: Options(
          method: method,
          headers: {if (token != null) 'Authorization': 'Bearer $token'},
        ),
      );
      final data = response.data;
      return data is Json ? data : const {};
    } on DioException catch (error) {
      throw _failure(error);
    }
  }

  static AppFailure _failure(DioException error) {
    final response = error.response;
    if (response == null) {
      return AppFailure(switch (error.type) {
        DioExceptionType.connectionError => 'No internet connection.',
        DioExceptionType.connectionTimeout ||
        DioExceptionType.receiveTimeout ||
        DioExceptionType.sendTimeout => 'The server took too long to respond.',
        _ => 'Something went wrong. Please try again.',
      }, isOffline: true);
    }
    final data = response.data;
    final code = data is Map ? data['error_code'] : null;
    return AppFailure(switch (code) {
      'invalid_credentials' => 'Email or password is incorrect.',
      'email_not_confirmed' => 'Open the link in your email first.',
      'user_already_exists' ||
      'email_exists' => 'This email already has an account.',
      'weak_password' => 'Choose a stronger password.',
      'signup_disabled' => 'New accounts are closed at the moment.',
      _ when response.statusCode == 429 =>
        'Too many attempts. Wait a minute and try again.',
      _ => 'Something went wrong. Please try again.',
    }, statusCode: response.statusCode);
  }
}

/// Adds the current access token to requests sent to the app's own API.
class SupabaseTokenInterceptor extends Interceptor {
  SupabaseTokenInterceptor(this._auth);

  final SupabaseAuthGateway _auth;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final String? token;
    try {
      token = await _auth.accessToken();
    } on AppFailure {
      // Reported as a lost connection so that lists fall back to their cache.
      return handler.reject(
        DioException.connectionError(
          requestOptions: options,
          reason: 'The session could not be renewed',
        ),
      );
    }
    if (token == null) {
      // Same outcome as a rejected token: ApiClient signs the user out.
      return handler.reject(
        DioException.badResponse(
          statusCode: 401,
          requestOptions: options,
          response: Response(requestOptions: options, statusCode: 401),
        ),
      );
    }
    options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }
}
