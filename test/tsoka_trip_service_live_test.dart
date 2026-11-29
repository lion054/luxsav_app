// Manual verification against a locally-served luxsav.com + tsokaportal
// (see project chat history / SESSION notes). Not part of the normal CI
// suite — hits a real local HTTP server, so it's excluded by name; run
// explicitly with:
//   flutter test test/tsoka_trip_service_live_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/data/portal_catalogue.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';

/// Is luxsav.com itself (not just something) answering on :8000? Its own
/// occasions route says so; another server on the port answers a redirect or a
/// page.
Future<bool> luxsavIsUp() async {
  try {
    final client = HttpClient();
    final request = await client
        .getUrl(Uri.parse('http://127.0.0.1:8000/api/tanova/occasions'))
        .timeout(const Duration(seconds: 2));
    request.followRedirects = false;
    final response = await request.close().timeout(const Duration(seconds: 4));
    await response.drain<void>();
    client.close();
    return response.statusCode == 200;
  } catch (_) {
    return false;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // TestWidgetsFlutterBinding installs a fake HttpOverrides that returns 400
  // for every request, to keep normal tests hermetic — this one specifically
  // needs a real network call to the local luxsav.com server.
  HttpOverrides.global = null;

  test('generate() returns real packages from a live luxsav.com', () async {
    SharedPreferences.setMockInitialValues({});
    TsokaTripService.baseUrl = 'http://127.0.0.1:8000';

    // Skip (not fail) when the local dev servers aren't up — this test needs
    // `php artisan serve` running for both tsokatravel/luxsav (:8000) and
    // tsokatravel/tsokaportal/bc-cms (:8123), which routine `flutter test`
    // runs won't have.
    if (!await luxsavIsUp()) {
      markTestSkipped('local luxsav.com server is not running on :8000');
      return;
    }

    // The places come from the portal, with the portal's own ids.
    Catalogue.usePortal(
      PortalParser.parse(await PortalCatalogueService.fetch()),
    );
    final destination = Catalogue.destinations.firstWhere(
      (d) => d.name == 'Victoria Falls',
    );
    final options = await TsokaTripService.generate(
      destination: destination,
      days: 3,
      party: Party.adults(2),
      budget: 6000,
      start: DateTime.now().add(const Duration(days: 30)),
    );

    expect(options, isNotNull, reason: 'call to local luxsav.com failed');
    expect(options!.length, greaterThan(0));

    final first = options.first;
    expect(first.plan.days, isNotEmpty);
    expect(first.plan.destination.id, destination.id);

    // Every scheduled item must resolve back through Catalogue — proves
    // registerLiveServices() actually ran, not just that JSON parsed.
    for (final day in first.plan.days) {
      for (final item in day.items) {
        expect(
          Catalogue.service(item.service.id),
          isNotNull,
          reason: '${item.service.id} did not round-trip through Catalogue',
        );
      }
    }

    // ignore: avoid_print
    print(
      'OK: ${options.length} packages, first has ${first.plan.days.length} '
      'days, total US\$${first.total.toStringAsFixed(0)}',
    );
  });
}
