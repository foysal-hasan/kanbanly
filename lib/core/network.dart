import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef Json = Map<String, dynamic>;

/// Initial contents of the mock backend: collection name to records.
/// Every record needs a unique string `id`.
typedef MockSeed = Map<String, List<Json>>;

/// A user-presentable error raised by the data layer.
class AppFailure implements Exception {
  const AppFailure(this.message, {this.statusCode, this.isOffline = false});

  final String message;
  final int? statusCode;
  final bool isOffline;

  @override
  String toString() => message;
}

/// Thin REST client. Converts transport errors into [AppFailure].
class ApiClient {
  ApiClient(this._dio, {this.cache});

  final Dio _dio;

  /// Keeps the last good copy of each list for offline reads.
  final ResponseCache? cache;

  /// Called when the server rejects the stored token.
  Future<void> Function()? onUnauthorized;

  Future<List<Json>> getList(String path, {Json? query}) async {
    final key = Uri(
      path: path,
      queryParameters: query?.map((k, v) => MapEntry(k, '$v')),
    ).toString();
    try {
      final data = await _send('GET', path, query: query);
      await cache?.write(key, data);
      return (data as List<dynamic>).cast<Json>();
    } on AppFailure catch (failure) {
      final saved = failure.isOffline ? cache?.read(key) : null;
      if (saved == null) rethrow;
      return (saved as List<dynamic>).cast<Json>();
    }
  }

  Future<Json> get(String path, {Json? query}) async =>
      await _send('GET', path, query: query) as Json;

  Future<Json> post(String path, Json body) async =>
      await _send('POST', path, body: body) as Json;

  Future<Json> put(String path, Json body) async =>
      await _send('PUT', path, body: body) as Json;

  Future<Json> patch(String path, Json body) async =>
      await _send('PATCH', path, body: body) as Json;

  Future<void> delete(String path) => _send('DELETE', path);

  Future<Object?> _send(
    String method,
    String path, {
    Json? query,
    Json? body,
  }) async {
    try {
      final response = await _dio.request<dynamic>(
        path,
        data: body,
        queryParameters: query,
        options: Options(method: method),
      );
      return response.data as Object?;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      final data = error.response?.data;
      if (status == 401 && !path.startsWith('/auth/')) {
        await onUnauthorized?.call();
      }
      throw AppFailure(
        switch (error.type) {
          DioExceptionType.connectionTimeout ||
          DioExceptionType.receiveTimeout ||
          DioExceptionType.sendTimeout =>
            'The server took too long to respond.',
          DioExceptionType.connectionError => 'No internet connection.',
          _ when status == 404 => 'Not found.',
          _ when data is Map && data['error'] is String && status! < 500 =>
            data['error'] as String,
          _ => 'Something went wrong. Please try again.',
        },
        statusCode: status,
        isOffline: error.response == null,
      );
    }
  }
}

/// Last good response per request, persisted across launches.
class ResponseCache {
  const ResponseCache(this._preferences, this._prefix);

  final SharedPreferences _preferences;
  final String _prefix;

  Object? read(String key) {
    final stored = _preferences.getString('$_prefix$key');
    return stored == null ? null : jsonDecode(stored) as Object?;
  }

  Future<void> write(String key, Object? data) =>
      _preferences.setString('$_prefix$key', jsonEncode(data));

  Future<void> clear() async {
    for (final key
        in _preferences
            .getKeys()
            .where((key) => key.startsWith(_prefix))
            .toList()) {
      await _preferences.remove(key);
    }
  }
}

/// Credentials the mock backend accepts on first launch.
abstract final class DemoAccount {
  static const name = 'Alex Morgan';
  static const email = 'alex@example.com';
  static const password = 'demo1234';
}

/// In-memory REST backend plugged in below Dio, so the app's data layer is
/// identical for mock and production. Supports, for each seeded collection:
///
/// `GET /c` (with equality query filters), `GET /c/:id`, `POST /c`,
/// `PUT|PATCH /c/:id` and `DELETE /c/:id`. Writes persist across launches.
/// Also serves `/auth/*`, `GET /export` and `POST /demo/reset`.
class MockServer implements HttpClientAdapter {
  MockServer({
    required this.namespace,
    required MockSeed seed,
    required SharedPreferences preferences,
    this.latency = const Duration(milliseconds: 350),
  }) : _seed = seed,
       _preferences = preferences;

  /// Records of one account. The demo account and guests share the base set.
  Map<String, List<Json>> _dataOf(String account) =>
      _accounts.putIfAbsent(account, () => _load(account));

  Map<String, List<Json>> _load(String account) {
    final collections = <String, List<Json>>{};
    for (final MapEntry(key: path, :value) in _seed.entries) {
      final key = path.startsWith('/') ? path.substring(1) : path;
      final stored = _preferences.getString(_storageKey(account, key));
      final source = stored ?? jsonEncode(value);
      collections[key] = (jsonDecode(source) as List<dynamic>).cast<Json>();
    }
    return collections;
  }

  final String namespace;
  final Duration latency;
  final MockSeed _seed;
  final SharedPreferences _preferences;
  final Map<String, Map<String, List<Json>>> _accounts = {};

  String _storageKey(String account, String collection) => account.isEmpty
      ? '$namespace.mock.$collection'
      : '$namespace.mock.$account.$collection';

  static const _tokenPrefix = 'Bearer mock.';

  static String _accountOf(RequestOptions options) {
    final header = '${options.headers['Authorization'] ?? ''}';
    final id = header.startsWith(_tokenPrefix)
        ? header.substring(_tokenPrefix.length)
        : '';
    return id == 'demo' ? '' : id;
  }

  Future<void> _erase(String account) async {
    for (final collection in _dataOf(account).keys) {
      await _preferences.remove(_storageKey(account, collection));
    }
    _accounts.remove(account);
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);

    final segments = Uri.parse(
      options.path,
    ).pathSegments.where((s) => s.isNotEmpty).toList();
    final payload = options.data is Map
        ? jsonDecode(jsonEncode(options.data)) as Json
        : <String, dynamic>{};
    final account = _accountOf(options);
    switch (segments) {
      case ['auth', final action]:
        return _auth(options, action, payload);
      case ['export']:
        return _reply(200, _dataOf(account));
      case ['demo', 'reset']:
        await _erase(account);
        return _reply(200, const <String, dynamic>{});
    }

    final records = segments.isEmpty ? null : _dataOf(account)[segments.first];
    if (records == null) return _reply(404, {'error': 'Unknown collection'});

    final id = segments.length > 1 ? segments[1] : null;
    final index = id == null ? -1 : records.indexWhere((r) => r['id'] == id);
    if (id != null && index < 0 && options.method != 'PUT') {
      return _reply(404, {'error': 'Not found'});
    }

    switch (options.method) {
      case 'GET':
        if (id != null) return _reply(200, records[index]);
        final filters = options.queryParameters;
        return _reply(
          200,
          records
              .where(
                (r) =>
                    filters.entries.every((f) => '${r[f.key]}' == '${f.value}'),
              )
              .toList(),
        );
      case 'POST':
        final given = payload['id'];
        final record = {
          ...payload,
          'id': given is String && given.isNotEmpty ? given : newId(),
        };
        records.insert(0, record);
        await _persist(account, segments.first);
        return _reply(201, record);
      case 'PUT' || 'PATCH':
        final record = {
          if (options.method == 'PATCH') ...records[index],
          ...payload,
          'id': id,
        };
        index < 0 ? records.insert(0, record) : records[index] = record;
        await _persist(account, segments.first);
        return _reply(200, record);
      case 'DELETE':
        records.removeAt(index);
        await _persist(account, segments.first);
        return _reply(200, {'id': id});
      default:
        return _reply(405, {'error': 'Method not allowed'});
    }
  }

  Future<ResponseBody> _auth(
    RequestOptions options,
    String action,
    Json body,
  ) async {
    final key = '$namespace.mock.users';
    final stored = _preferences.getString(key);
    final users = stored == null
        ? [
            <String, dynamic>{
              'id': 'demo',
              'name': DemoAccount.name,
              'email': DemoAccount.email,
              'digest': _digest(DemoAccount.password),
            },
          ]
        : (jsonDecode(stored) as List<dynamic>).cast<Json>();
    Json? find(String field, Object? value) =>
        users.where((user) => user[field] == value).firstOrNull;
    Json profile(Json user) => {
      'id': user['id'],
      'name': user['name'],
      'email': user['email'],
    };
    Future<void> save() => _preferences.setString(key, jsonEncode(users));
    ResponseBody session(Json user) =>
        _reply(200, {'token': 'mock.${user['id']}', 'user': profile(user)});

    switch ((options.method, action)) {
      case ('POST', 'login'):
        final user = find('email', body['email']);
        if (user == null || user['digest'] != _digest('${body['password']}')) {
          return _reply(401, {'error': 'Email or password is incorrect.'});
        }
        return session(user);
      case ('POST', 'register'):
        if (find('email', body['email']) != null) {
          return _reply(409, {'error': 'This email already has an account.'});
        }
        final user = <String, dynamic>{
          'id': newId(),
          'name': body['name'],
          'email': body['email'],
          'digest': _digest('${body['password']}'),
        };
        users.add(user);
        await save();
        return session(user);
      case ('POST', 'forgot'):
        return _reply(200, const <String, dynamic>{});
      case ('PATCH' || 'DELETE', 'me'):
        final token = '${options.headers['Authorization']}';
        final user = find('id', token.replaceFirst(_tokenPrefix, ''));
        if (user == null) return _reply(401, {'error': 'Please sign in.'});
        if (options.method == 'DELETE') {
          users.remove(user);
          await _erase(_accountOf(options));
        } else {
          user['name'] = body['name'];
        }
        await save();
        return _reply(200, profile(user));
      default:
        return _reply(404, {'error': 'Not found'});
    }
  }

  /// Obfuscation for local demo accounts only; real hashing belongs on a server.
  static int _digest(String value) =>
      value.codeUnits.fold(17, (hash, unit) => (hash * 31 + unit) & 0x3fffffff);

  Future<void> _persist(String account, String collection) =>
      _preferences.setString(
        _storageKey(account, collection),
        jsonEncode(_dataOf(account)[collection]),
      );

  ResponseBody _reply(int status, Object body) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

int _idCounter = 0;

/// Client-generated identifier, unique within a device.
String newId() =>
    '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${(_idCounter++).toRadixString(36)}';
