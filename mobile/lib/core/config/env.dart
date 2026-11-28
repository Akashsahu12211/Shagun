class Env {
  /// Android emulator reaches the laptop at 10.0.2.2. For a real phone pass:
  /// `--dart-define=API_BASE_URL=http://<laptop-ip>:8080/api/v1`
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080/api/v1',
  );
}
