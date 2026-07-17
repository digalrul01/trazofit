class AppConfig {
  const AppConfig({
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    required this.authRedirectUrl,
    required this.environment,
  });

  const AppConfig.fromEnvironment()
      : supabaseUrl = const String.fromEnvironment('SUPABASE_URL'),
        supabaseAnonKey = const String.fromEnvironment('SUPABASE_ANON_KEY'),
        authRedirectUrl = const String.fromEnvironment(
          'AUTH_REDIRECT_URL',
          defaultValue: 'io.supabase.trazofit://login-callback',
        ),
        environment = const String.fromEnvironment(
          'APP_ENV',
          defaultValue: 'dev',
        );

  final String supabaseUrl;
  final String supabaseAnonKey;
  final String authRedirectUrl;
  final String environment;

  bool get hasSupabaseConfig {
    return supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;
  }
}
