import 'dart:async';
import 'dart:math';

import 'package:luxsav_companion/services/analytics_service.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/services/customer_api.dart';

/// One thing to book on the portal, from what the traveller chose.
class BookingRequest {
  const BookingRequest({
    required this.service,
    required this.start,
    required this.adults,
    this.children = 0,
    this.extras = const {},
    this.extraQty = const {},
    this.notes = '',
  });

  final ServiceItem service;
  final DateTime start;
  final int adults;
  final int children;

  /// The chosen options, by their key on the tour.
  final Set<int> extras;

  /// How many take a per-person option, when not everyone does.
  final Map<int, int> extraQty;
  final String notes;
}

/// Booking on the portal and paying on the business's own payment page, for the things the portal can
/// book: activities, day trips and packages (its tours). Everything else in a
/// plan (a stay, a transfer, a meal) is arranged with LuxSav rather than sold
/// here, and isn't pretended to be.
class PortalCheckout {
  PortalCheckout._();

  /// The portal's own id for a tour, from the catalogue id (`activity-29`,
  /// `day_trip-1`, `package-466`), or null for anything that isn't one.
  static int? tourId(ServiceItem s) {
    if (s.category != ServiceCategory.activity &&
        s.category != ServiceCategory.package) {
      return null;
    }
    final m = RegExp(r'^(activity|day_trip|package)-(\d+)$').firstMatch(s.id);
    return m == null ? null : int.parse(m.group(2)!);
  }

  static bool isBookable(ServiceItem s) => tourId(s) != null;

  /// A key that stays the same for the same booking, so that trying again after
  /// a dropped connection returns the booking that was made instead of a second.
  static String newAttemptKey() {
    final r = Random.secure();
    return '${DateTime.now().millisecondsSinceEpoch}-'
        '${List.generate(6, (_) => r.nextInt(36).toRadixString(36)).join()}';
  }

  /// Makes the bookings on the portal, one per request. Each carries its own
  /// idempotency key (the attempt's, plus its place), so a retry of the same
  /// attempt finds the ones already made.
  ///
  /// If one is refused (sold out, not running that day) the ones already made
  /// are cancelled again, so the traveller is not left holding seats for half a
  /// trip. A dropped connection is different: they stay, and trying again with
  /// the same attempt key finds them.
  static Future<List<PortalBooking>> create(
    String token,
    List<BookingRequest> requests,
    String attemptKey,
  ) async {
    final made = <PortalBooking>[];
    try {
      for (var i = 0; i < requests.length; i++) {
        final r = requests[i];
        made.add(
          await CustomerApi.createBooking(
            token,
            serviceType: 'tour',
            serviceId: tourId(r.service)!,
            start: r.start,
            adults: r.adults,
            children: r.children,
            extras: r.extras,
            extraQty: r.extraQty,
            notes: r.notes,
            returnUrl: 'luxsav://booking',
            idempotencyKey: '$attemptKey-$i',
          ),
        );
      }
    } on CustomerApiException catch (e) {
      if (!e.isOffline) await cancelAll(token, made);
      rethrow;
    }
    return made;
  }

  /// The payment pages for one booking or several, in order. If the portal
  /// cannot start them (seats taken, no payment method) the bookings are
  /// cancelled so nothing stays held; a dropped connection leaves them.
  static Future<List<PaymentStart>> startPayment(
    String token,
    List<PortalBooking> bookings,
  ) async {
    try {
      final steps = bookings.length == 1
          ? [await CustomerApi.pay(token, bookings.single.code)]
          : await CustomerApi.payAll(token, [for (final b in bookings) b.code]);
      unawaited(
        AnalyticsService.beginCheckout(AnalyticsService.itemsOf(bookings)),
      );
      return steps;
    } on CustomerApiException catch (e) {
      if (!e.isOffline && !e.isSignedOut) await cancelAll(token, bookings);
      rethrow;
    }
  }

  /// Best effort: cancels each unpaid booking; one that cannot be (already
  /// cancelled by the portal, say) does not stop the rest.
  static Future<void> cancelAll(
    String token,
    List<PortalBooking> bookings,
  ) async {
    for (final b in bookings) {
      try {
        await CustomerApi.cancel(token, b.code);
      } on CustomerApiException {
        // Nothing more can be done from here; My bookings shows what is left.
      }
    }
  }
}
