import 'package:get/get.dart';
import 'package:luxsav_companion/models/geo.dart';
import 'package:luxsav_companion/modules/today/clubs.dart';

/// Loads clubs for the place the traveller is in and re-ranks by distance when
/// the place changes. Reuses NearYouController's place rather than re-locating.
class ClubsController extends GetxController {
  static ClubsController find() => Get.isRegistered<ClubsController>()
      ? Get.find<ClubsController>()
      : Get.put(ClubsController(), permanent: true);

  /// Clubs for the current place, nearest first.
  List<Club> clubs = const [];

  /// The place these clubs are for.
  String? place;

  /// Whether a load is in flight.
  bool loading = false;

  Future<void> ensureLoaded({
    required String place,
    required GeoPoint? at,
  }) async {
    if (place == this.place && clubs.isNotEmpty) return;
    loading = true;
    this.place = place;
    update();
    try {
      final all = ClubSeed.enabled ? ClubSeed.all() : const <Club>[];
      clubs =
          [
            for (final c in all)
              if (c.place.toLowerCase() == place.toLowerCase()) c,
          ]..sort((a, b) {
            final da = a.distanceKm(at);
            final db = b.distanceKm(at);
            if (da == null && db == null) return 0;
            if (da == null) return 1;
            if (db == null) return -1;
            return da.compareTo(db);
          });
    } finally {
      loading = false;
      update();
    }
  }
}
