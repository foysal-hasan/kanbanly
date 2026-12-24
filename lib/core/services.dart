import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth.dart';
import 'config.dart';
import 'network.dart';
import 'supabase_auth.dart';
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
    final dio = _dio(AppConfig.baseUrl);
    final tokens = PreferencesTokenStore(preferences, '$namespace.token');
    final supabase = AppConfig.useSupabase
        ? SupabaseAuthGateway(
            dio: _dio(AppConfig.supabaseUrl)
              ..options.headers['apikey'] = AppConfig.supabaseKey,
            store: PreferencesTokenStore(preferences, '$namespace.supabase'),
          )
        : null;
    if (supabase != null && !AppConfig.useMock) {
      dio.interceptors.add(SupabaseTokenInterceptor(supabase));
    } else {
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            // The mock server keeps separate records for each account id.
            final token = supabase == null
                ? tokens.read()
                : 'mock.${supabase.userId}';
            if (token != null) {
              options.headers['Authorization'] = 'Bearer $token';
            }
            handler.next(options);
          },
        ),
      );
    }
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
      auth: supabase ?? RestAuthGateway(api: api, tokens: tokens),
      preferences: preferences,
      namespace: namespace,
    );
  }

  static Dio _dio(String baseUrl) => Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
    ),
  )..transformer = SyncTransformer();
}
