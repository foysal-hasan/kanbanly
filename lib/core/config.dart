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

  /// Project URL and publishable key. Accounts use Supabase when both are set.
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseKey = String.fromEnvironment('SUPABASE_KEY');
  static const useSupabase = supabaseUrl != '' && supabaseKey != '';

  /// Whether the built-in demo account can sign in.
  static const hasDemoAccount = useMock && !useSupabase;
}
