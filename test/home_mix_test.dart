import 'package:flutter_test/flutter_test.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Catalogue.load();
  });

  test('experiences are under five hours, day trips over six', () {
    final exp = Catalogue.homeMix(dayTrips: false);
    final trips = Catalogue.homeMix(dayTrips: true);
    expect(exp.every((s) => s.durationHours! < 5), isTrue);
    expect(trips.every((s) => s.durationHours! > 6), isTrue);
    expect(exp.length, lessThanOrEqualTo(10));
  });

  test('about 60% are where the traveller is when there are enough', () {
    final pool = Catalogue.services()
        .where((s) => Catalogue.isExperience(s) && (s.image ?? '').isNotEmpty)
        .toList();
    final counts = <int, int>{};
    for (final s in pool) {
      if (s.destinationId case final d?) counts[d] = (counts[d] ?? 0) + 1;
    }
    final here = counts.entries.where((e) => e.value >= 6).firstOrNull?.key;
    if (here == null || pool.length - counts[here]! < 4) {
      markTestSkipped('catalogue too small for the 60% check');
      return;
    }
    final mix = Catalogue.homeMix(dayTrips: false, hereId: here);
    expect(mix.length, 10);
    expect(mix.where((s) => s.destinationId == here).length, 6);
  });

  test('shuffled keeps every item and the same order within a run', () {
    final a = Catalogue.shuffled(List.generate(20, (i) => i), 5);
    final b = Catalogue.shuffled(List.generate(20, (i) => i), 5);
    expect(a, b);
    expect(a.toSet(), Set.of(List.generate(20, (i) => i)));
  });
}
