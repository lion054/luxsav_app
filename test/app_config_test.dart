import 'package:flutter_test/flutter_test.dart';
import 'package:luxsav_companion/config/app_config.dart';

void main() {
  // A plain `flutter test` passes no --dart-define, so these are the defaults
  // a normal production build ships with.
  test('a build with no flags points at luxsav.com', () {
    expect(AppConfig.apiBase, 'https://luxsav.com');
  });

  test('crash reporting is off unless a DSN is supplied', () {
    expect(AppConfig.sentryDsn, isEmpty);
    expect(AppConfig.crashReporting, isFalse);
  });

  test('builds are production unless they say otherwise', () {
    expect(AppConfig.environment, 'production');
  });
}
