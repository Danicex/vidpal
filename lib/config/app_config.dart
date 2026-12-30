/// App settings. Keys and URLs come from config/dev.json or config/prod.json:
///   flutter run --dart-define-from-file=config/dev.json
/// Never put secret keys here: anything in an app can be extracted.
class AppConfig {
  static const appName = 'App Template';
  static const clerkPublishableKey = String.fromEnvironment(
    'CLERK_PUBLISHABLE_KEY',
  );
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
}
