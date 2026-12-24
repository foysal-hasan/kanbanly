import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kanbanly/core/auth.dart';
import 'package:kanbanly/core/network.dart';
import 'package:kanbanly/core/supabase_auth.dart';
import 'package:kanbanly/core/tokens.dart';

class _MemoryStore implements TokenStore {
  String? value;

  @override
  String? read() => value;

  @override
  Future<void> write(String token) async => value = token;

  @override
  Future<void> clear() async => value = null;
}

/// Answers each request with [respond] and records it.
class _FakeSupabase implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  late FutureOr<(int, Object?)> Function(RequestOptions request) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final (status, body) = await respond(options);
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _user = {
  'id': 'u1',
  'email': 'sam@example.com',
  'user_metadata': {'name': 'Sam Reed'},
};

Json _session(String suffix) => {
  'access_token': 'access-$suffix',
  'refresh_token': 'refresh-$suffix',
  'expires_in': 3600,
  'user': _user,
};

Matcher _failsWith(String message) => throwsA(
  isA<AppFailure>().having((failure) => failure.message, 'message', message),
);

void main() {
  late _FakeSupabase server;
  late _MemoryStore store;
  late DateTime now;
  late SupabaseAuthGateway auth;

  setUp(() {
    server = _FakeSupabase()..respond = (_) => (200, _session('1'));
    store = _MemoryStore();
    now = DateTime(2026, 12, 24, 12);
    auth = SupabaseAuthGateway(
      dio: Dio(BaseOptions(baseUrl: 'https://project.supabase.test'))
        ..httpClientAdapter = server,
      store: store,
      clock: () => now,
    );
  });

  test('signs in with the password grant and keeps the session', () async {
    final user = await auth.signIn('sam@example.com', 'password1');

    expect(
      user,
      const AccountUser(id: 'u1', name: 'Sam Reed', email: 'sam@example.com'),
    );
    expect(server.requests.single.uri.path, '/auth/v1/token');
    expect(server.requests.single.uri.queryParameters, {
      'grant_type': 'password',
    });
    expect(auth.userId, 'u1');
    expect(await auth.accessToken(), 'access-1');
    expect(server.requests, hasLength(1));
  });

  test('explains wrong credentials and stores nothing', () async {
    server.respond = (_) => (400, {'error_code': 'invalid_credentials'});

    await expectLater(
      auth.signIn('sam@example.com', 'wrong-password'),
      _failsWith('Email or password is incorrect.'),
    );
    expect(auth.hasSession, isFalse);
  });

  test('sign-up sends the name as user metadata', () async {
    await auth.signUp('Sam Reed', 'sam@example.com', 'password1');

    expect((server.requests.single.data as Map)['data'], {'name': 'Sam Reed'});
    expect(auth.hasSession, isTrue);
  });

  test('sign-up asks for confirmation when no session is returned', () async {
    server.respond = (_) => (200, _user);

    await expectLater(
      auth.signUp('Sam Reed', 'sam@example.com', 'password1'),
      _failsWith('Open the link we sent to sam@example.com, then sign in.'),
    );
    expect(auth.hasSession, isFalse);
  });

  test('parallel requests share one renewal of an expired token', () async {
    await auth.signIn('sam@example.com', 'password1');
    now = now.add(const Duration(hours: 1));
    server.respond = (_) => (200, _session('2'));

    final tokens = await Future.wait([auth.accessToken(), auth.accessToken()]);

    expect(tokens, ['access-2', 'access-2']);
    expect(server.requests, hasLength(2));
    expect(server.requests.last.data, {'refresh_token': 'refresh-1'});
  });

  test('gives no token when the server refuses to renew', () async {
    await auth.signIn('sam@example.com', 'password1');
    now = now.add(const Duration(hours: 1));
    server.respond = (_) => (400, {'error_code': 'refresh_token_not_found'});

    expect(await auth.accessToken(), isNull);
  });

  test('a renewal that ends after sign-out does not restore it', () async {
    await auth.signIn('sam@example.com', 'password1');
    now = now.add(const Duration(hours: 1));
    final renewal = Completer<(int, Object?)>();
    server.respond = (request) =>
        request.path.endsWith('/token') ? renewal.future : (204, null);

    final token = auth.accessToken();
    await auth.signOut();
    renewal.complete((200, _session('2')));

    expect(await token, isNull);
    expect(auth.hasSession, isFalse);
  });

  test('signs out on this device even when the server fails', () async {
    await auth.signIn('sam@example.com', 'password1');
    server.respond = (_) => (500, null);

    await auth.signOut();

    expect(auth.hasSession, isFalse);
    expect(server.requests.last.headers['Authorization'], 'Bearer access-1');
  });

  test('deletes the account through the database function', () async {
    await auth.signIn('sam@example.com', 'password1');
    server.respond = (_) => (204, null);

    await auth.deleteAccount();

    expect(server.requests.last.path, '/rest/v1/rpc/delete_account');
  });

  group('requests to the app API', () {
    late _FakeSupabase backend;
    late ApiClient api;
    late int signOuts;

    setUp(() async {
      await auth.signIn('sam@example.com', 'password1');
      backend = _FakeSupabase()..respond = (_) => (200, <Object?>[]);
      signOuts = 0;
      api = ApiClient(
        Dio(BaseOptions(baseUrl: 'https://api.kanbanly.test'))
          ..httpClientAdapter = backend
          ..interceptors.add(SupabaseTokenInterceptor(auth)),
      )..onUnauthorized = () async => signOuts++;
    });

    test('carry a renewed token', () async {
      now = now.add(const Duration(hours: 1));
      server.respond = (_) => (200, _session('2'));

      await api.getList('/boards');

      expect(
        backend.requests.single.headers['Authorization'],
        'Bearer access-2',
      );
    });

    test('sign the user out when the session cannot be renewed', () async {
      now = now.add(const Duration(hours: 1));
      server.respond = (_) => (400, null);

      await expectLater(api.getList('/boards'), throwsA(isA<AppFailure>()));

      expect(signOuts, 1);
      expect(backend.requests, isEmpty);
    });

    test('keep the session when renewal fails offline', () async {
      now = now.add(const Duration(hours: 1));
      server.respond = (request) => throw DioException.connectionError(
        requestOptions: request,
        reason: 'offline',
      );

      await expectLater(
        api.getList('/boards'),
        throwsA(
          isA<AppFailure>().having((f) => f.isOffline, 'isOffline', isTrue),
        ),
      );

      expect(signOuts, 0);
      expect(auth.hasSession, isTrue);
    });
  });
}
