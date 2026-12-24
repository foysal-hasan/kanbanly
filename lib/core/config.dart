/// Compile-time configuration.
///
/// Point the app at a real backend with:
/// `flutter run --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=https://...`
abstract final class AppConfig {
  static const useMock = bool.fromEnvironment('USE_MOCK', defaultValue: true);
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.example.com/v1',
  );
}
