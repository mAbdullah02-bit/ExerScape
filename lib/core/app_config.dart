/// Which backend the app talks to.
enum BackendMode { firebase, mock }

/// Build-time configuration.
///
/// Run against Firebase (default):
///   flutter run
/// Run fully offline with generated mock data:
///   flutter run --dart-define=EXERSCAPE_BACKEND=mock
class AppConfig {
  AppConfig._();

  static const String _backend =
      String.fromEnvironment('EXERSCAPE_BACKEND', defaultValue: 'firebase');

  static BackendMode get requestedBackend =>
      _backend == 'mock' ? BackendMode.mock : BackendMode.firebase;

  /// The backend actually in use. Set once in main(): falls back to mock if
  /// Firebase fails to initialise (e.g. no google-services config).
  static BackendMode activeBackend = requestedBackend;

  /// Shows the "Demo tools" section in Profile (seed history, simulate a VR
  /// upload, clear data). Useful for the December frontend demo.
  static const bool enableDemoTools =
      bool.fromEnvironment('EXERSCAPE_DEMO_TOOLS', defaultValue: true);

  /// Session documents written by the app use this schema version.
  /// Must match the Unity VR app (see docs/DATA_CONTRACT.md).
  static const int sessionSchemaVersion = 1;

  /// A headset is shown as "Online" if it synced within this window.
  static const Duration deviceOnlineWindow = Duration(minutes: 15);
}
