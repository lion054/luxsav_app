/// Build-time settings, passed with `--dart-define`. Nothing secret lives in
/// the source: a build without a define behaves as a normal production build.
///
///   flutter build apk --release \
///     --dart-define=SENTRY_DSN=https://...            # crash reports on
///     --dart-define=LUXSAV_API=http://10.0.2.2:8000   # point at a local luxsav.com
///     --dart-define=LUXSAV_API=                        # no network: bundled sample data
class AppConfig {
  AppConfig._();

  /// luxsav.com, which fronts the tsokaportal backend. Empty means "use the
  /// bundled sample data everywhere" (see `TsokaTripService.isLive`).
  static const apiBase = String.fromEnvironment(
    'LUXSAV_API',
    defaultValue: 'https://luxsav.com',
  );

  /// Where crash reports go. Empty turns reporting off.
  static const sentryDsn = String.fromEnvironment('SENTRY_DSN');

  /// Shown on crash reports so a beta's crashes aren't mixed with production's.
  static const environment = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'production',
  );

  static bool get crashReporting => sentryDsn.isNotEmpty;

  /// Map tiles. By default OpenStreetMap's, through luxsav.com's tile cache
  /// (OpenStreetMap's own servers may not be used by an app directly). A
  /// build can pass a provider's address with LuxSav's key instead, e.g.
  ///   --dart-define=MAP_TILES=https://api.maptiler.com/maps/streets-v2/{z}/{x}/{y}.png?key=KEY
  ///   --dart-define=MAP_ATTRIBUTION="© MapTiler © OpenStreetMap contributors"
  static const mapTiles = String.fromEnvironment(
    'MAP_TILES',
    defaultValue: 'https://luxsav.com/tiles/{z}/{x}/{y}',
  );
  static const mapAttribution = String.fromEnvironment(
    'MAP_ATTRIBUTION',
    defaultValue: '© OpenStreetMap contributors',
  );

  /// Google sign-in (Google Cloud console > Credentials, project luxsavcom):
  /// the Web client id, which Google puts in every ID token it gives the app
  /// on Android, and on iOS the iOS client id. Without them the Google button
  /// is not shown. LuxSav's are in dart_defines.json at the repo root:
  ///   flutter build appbundle --release --dart-define-from-file=dart_defines.json
  /// iOS also needs the reversed iOS client id as a URL scheme: put
  /// GOOGLE_REVERSED_CLIENT_ID=com.googleusercontent.apps.123-def in
  /// ios/Flutter/GoogleSignIn.xcconfig.
  static const googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );
  static const googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );

  /// The site that serves the app's https links (/t trips, /s listings).
  static const linkHost = 'luxsav.com';
}

/// Parts of the app that are only shown once they really work. Nothing is
/// offered to a traveller before the server side behind it exists.
class Features {
  Features._();

  /// The concierge chats (Tanova and each destination) answer from LuxSav's
  /// own AI through luxsav.com (`/api/chat`). Off in design builds, which have
  /// no server to ask.
  static bool concierge = const String.fromEnvironment(
    'LUXSAV_API',
    defaultValue: 'https://luxsav.com',
  ).isNotEmpty;
}
