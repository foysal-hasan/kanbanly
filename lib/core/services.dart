import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth.dart';
import 'config.dart';
import 'network.dart';
import 'tokens.dart';

/// Infrastructure created once at startup.
class AppServices {
  const AppServices({
    required this.api,
    required this.preferences,
    required this.namespace,
    required this.auth,
  });

  final ApiClient api;
  final SharedPreferences preferences;
  final AuthGateway auth;

  /// Prefix for keys stored in [preferences].
  final String namespace;

  static Future<AppServices> create({
    required String namespace,
    required MockSeed seed,
    Duration latency = const Duration(milliseconds: 350),
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
      ),
    )..transformer = SyncTransformer();
    final tokens = PreferencesTokenStore(preferences, '$namespace.token');
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = tokens.read();
          if (token != null) options.headers['Authorization'] = 'Bearer $token';
          handler.next(options);
        },
      ),
    );
    if (AppConfig.useMock) {
      dio.httpClientAdapter = MockServer(
        namespace: namespace,
        seed: seed,
        preferences: preferences,
        latency: latency,
      );
    }
    final api = ApiClient(
      dio,
      cache: AppConfig.useMock
          ? null
          : ResponseCache(preferences, '$namespace.cache.'),
    );
    return AppServices(
      api: api,
      auth: RestAuthGateway(api: api, tokens: tokens),
      preferences: preferences,
      namespace: namespace,
    );
  }
}
