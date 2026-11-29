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

  /// Map tiles. OpenStreetMap's own servers are for light use only; a store
  /// build passes a provider's address with LuxSav's key, e.g.
  ///   --dart-define=MAP_TILES=https://api.maptiler.com/maps/streets-v2/{z}/{x}/{y}.png?key=KEY
  ///   --dart-define=MAP_ATTRIBUTION="© MapTiler © OpenStreetMap contributors"
  static const mapTiles = String.fromEnvironment(
    'MAP_TILES',
    defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  );
  static const mapAttribution = String.fromEnvironment(
    'MAP_ATTRIBUTION',
    defaultValue: '© OpenStreetMap contributors',
  );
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
