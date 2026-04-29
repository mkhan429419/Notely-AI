/// Backend base URL (no trailing slash).
///
/// Override per run, e.g.:
/// `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000`
/// (Android emulator → host machine)
class ApiConfig {
  ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:3000',
  );
}
