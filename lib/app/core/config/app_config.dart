/// Runtime configuration. Production is the default host from the API contract.
///
/// Local server:
/// `--dart-define=API_BASE_URL=http://127.0.0.1:8080`
/// `--dart-define=WS_BASE_URL=ws://127.0.0.1:8080/api/v1/chat/ws`
///
/// Android emulator loopback is `10.0.2.2`, not `127.0.0.1`.
abstract final class AppConfig {
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://iuqt.novainpk.com',
  );

  static const wsBaseUrl = String.fromEnvironment(
    'WS_BASE_URL',
    defaultValue: 'wss://iuqt.novainpk.com/api/v1/chat/ws',
  );

  static const connectTimeout = Duration(seconds: 15);
  static const receiveTimeout = Duration(seconds: 30);
  static const sendTimeout = Duration(seconds: 45);
}
