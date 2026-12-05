import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/plan/plan_texts.dart';
import 'package:luxsav_companion/services/customer_api.dart';

/// One voucher: a booked activity or stay, who it is for, and a scannable code.
class Voucher {
  const Voucher({
    required this.reference,
    required this.service,
    required this.when,
    required this.who,
    this.dayIndex,
    this.at,
    this.pickup,
    this.checkedIn = false,
    this.live = false,
    this.ref,
    this.link,
    this.details,
  });

  /// The team, the driver on the way, the meeting point, the pass and the
  /// room, when the portal gave them.
  final BookingVoucher? details;

  final String reference;

  /// The short reference printed under the code ("KDR-4821"), when the
  /// portal gave one.
  final String? ref;

  /// The ticket's link, when the portal gave one.
  final String? link;

  /// What the QR code holds: the ticket's link, so any phone camera opens
  /// the ticket (and LuxSav's team the check-in card).
  String get qrData => link ?? reference;

  /// What is written under the code and read out at the desk.
  String get shown => ref ?? reference;
  final ServiceItem service;

  /// "Sat 14 Nov · Morning 08:30", or the stay's dates.
  final String when;

  /// "Everyone", "Sam, Tariro", or "3 going".
  final String who;

  /// Which day of the trip, for grouping. Null for a stay.
  final int? dayIndex;

  /// When it starts, for a wallet pass to surface at the right moment.
  final DateTime? at;

  /// Where the traveller is collected, when the portal records it.
  final String? pickup;

  /// Checked in by LuxSav's team (scanned with the operator app).
  final bool checkedIn;

  /// A real Tanova booking: [reference] is its own code, the one LuxSav's
  /// team scans. False for a design build's sample trip.
  final bool live;

  /// The voucher of a paid Tanova booking: its own code as the QR.
  static Voucher fromBooking(PortalBooking b) {
    final v = b.voucher!;
    final start = b.startDate;
    final stay = b.serviceType == 'hotel';
    final mins = _minutes(v.startTime);
    return Voucher(
      reference: v.code,
      service: _serviceOf(b),
      when: start == null
          ? ''
          : stay && b.endDate != null
          ? '${PlanTexts.date(start)} – ${PlanTexts.date(b.endDate!)}'
          : '${PlanTexts.date(start)}${mins == null ? '' : ' · ${PlanTexts.time(mins)}'}',
      who: Loc.alized.n_adults(b.guests < 1 ? 1 : b.guests),
      at: start == null
          ? null
          : DateTime(
              start.year,
              start.month,
              start.day,
              (mins ?? 0) ~/ 60,
              (mins ?? 0) % 60,
            ),
      pickup: v.pickup,
      checkedIn: v.checkedIn,
      live: true,
      ref: v.ref,
      link: v.ticketUrl,
      details: v,
    );
  }

  static int? _minutes(String? hhmm) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(hhmm ?? '');
    return m == null ? null : int.parse(m[1]!) * 60 + int.parse(m[2]!);
  }

  /// The catalogue's listing for a booking; a plain one from its title when
  /// the catalogue no longer has it.
  static ServiceItem _serviceOf(PortalBooking b) {
    final stay = b.serviceType == 'hotel';
    for (final s in Catalogue.services()) {
      final m = RegExp(r'-(\d+)$').firstMatch(s.id);
      if (m == null || int.parse(m[1]!) != b.serviceId) continue;
      if (stay == (s.category == ServiceCategory.stay)) return s;
    }
    return ServiceItem(
      id: 'booking-${b.code}',
      category: stay ? ServiceCategory.stay : ServiceCategory.activity,
      subtype: '',
      name: b.title.isEmpty ? b.reference : b.title,
      destinationId: Catalogue.destinations.first.id,
      price: 0,
      priceUnit: '',
    );
  }

  /// The voucher for one item of a booked trip, or null.
  static Voucher? forItem(TripPlan plan, String itemId) {
    final ref = plan.bookingRef ?? '';
    for (var d = 0; d < plan.days.length; d++) {
      final items = plan.days[d].sorted;
      for (var i = 0; i < items.length; i++) {
        if (items[i].id != itemId) continue;
        return Voucher.of(
          plan,
        ).firstWhere((v) => v.reference == '$ref/D${d + 1}-${i + 1}');
      }
    }
    return null;
  }

  /// Every voucher of a booked trip: one per activity or transport item, one
  /// per stay. The reference is the trip's booking reference plus the day and
  /// position, so a gate or lodge can tell them apart.
  static List<Voucher> of(TripPlan plan) {
    final ref = plan.bookingRef ?? '';
    final out = <Voucher>[];
    for (var d = 0; d < plan.days.length; d++) {
      final items = plan.days[d].sorted;
      for (var i = 0; i < items.length; i++) {
        final item = items[i];
        final date = plan.dateOf(d);
        out.add(
          Voucher(
            reference: '$ref/D${d + 1}-${i + 1}',
            service: item.service,
            when:
                '${PlanTexts.date(date)} · ${PlanTexts.slot(item.slot)} ${PlanTexts.time(item.start)}',
            who: PlanTexts.going(plan, item),
            dayIndex: d,
            at: DateTime(
              date.year,
              date.month,
              date.day,
              item.start ~/ 60,
              item.start % 60,
            ),
          ),
        );
      }
    }
    for (var i = 0; i < plan.stays.length; i++) {
      final stay = plan.stays[i];
      final checkIn = plan.dateOf(stay.fromNight);
      out.add(
        Voucher(
          reference: '$ref/STAY-${i + 1}',
          service: stay.service,
          when:
              '${PlanTexts.date(checkIn)} – ${PlanTexts.date(plan.dateOf(stay.fromNight + stay.nights))}',
          who: Loc.alized.n_rooms(stay.rooms),
          at: checkIn,
        ),
      );
    }
    for (var i = 0; i < plan.transports.length; i++) {
      final t = plan.transports[i];
      out.add(
        Voucher(
          reference: '$ref/TRANSPORT-${i + 1}',
          service: t.service,
          when: t.perTrip
              ? Loc.alized.n_transfers(t.trips)
              : Loc.alized.n_days(t.days),
          who: t.vehicle?.name ?? Loc.alized.everyone,
          // Collected with the first day's tickets.
          dayIndex: 0,
          at: plan.startDate,
        ),
      );
    }
    return out;
  }
}
