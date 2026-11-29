import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/plan/plan_cards.dart';
import 'package:luxsav_companion/modules/plan/plan_texts.dart';
import 'package:luxsav_companion/modules/wallet/wallet_screen.dart';
import 'package:luxsav_companion/services/pricing_service.dart';
import 'package:luxsav_companion/widgets/party_sheet.dart';

/// A trip as plain text a traveller can paste into a message or email: dates,
/// who is going, each day in order with times and who is doing what, the stay,
/// and the total.
class PlanExport {
  PlanExport._();

  static String text(TripPlan plan) {
    final quote = PricingService.current.quote(plan);
    final b = StringBuffer()
      ..writeln(plan.title)
      ..writeln(
        '${PlanTexts.date(plan.startDate)} – ${PlanTexts.date(plan.endDate)}'
        ' · ${Loc.alized.n_nights(plan.nights)} · ${partySummary(plan.party)}',
      );
    if (plan.bookingRef != null) b.writeln(plan.bookingRef);
    b.writeln();

    for (var d = 0; d < plan.days.length; d++) {
      final day = plan.days[d];
      b.writeln('${PlanTexts.day(d)} · ${PlanTexts.date(plan.dateOf(d))}');
      if (day.note.isNotEmpty) b.writeln('  ${day.note}');
      if (day.items.isEmpty) b.writeln('  –');
      for (final item in day.sorted) {
        final going = item.isEveryone(plan.party)
            ? ''
            : ' (${item.participants(plan.party).map((t) => plan.party.label(t.id)).join(', ')})';
        b.writeln(
          '  ${PlanTexts.time(item.start)}  ${item.service.name}$going',
        );
        if (item.note.isNotEmpty) b.writeln('         ${item.note}');
      }
      b.writeln();
    }

    for (final stay in plan.stays) {
      b.writeln(
        '${stay.service.name} · ${Loc.alized.n_nights(stay.nights)}'
        ' · ${Loc.alized.n_rooms(stay.rooms)}'
        '${stay.room != null ? ' · ${stay.room!.name}' : ''}',
      );
    }
    if (plan.stays.isNotEmpty) b.writeln();
    for (final t in plan.transports) {
      b.writeln(
        '${PlanTransportSection.modeLabel(t.mode)} · '
        '${t.perTrip ? Loc.alized.n_transfers(t.trips) : Loc.alized.n_days(t.days)}'
        '${t.vehicle != null ? ' · ${t.vehicle!.name}' : ''}',
      );
    }
    if (plan.transports.isNotEmpty) b.writeln();
    b.write(
      '${Loc.alized.total_label}: ${ServiceLabels.money(quote.total)}'
      ' (${ServiceLabels.money(quote.perPerson)} ${Loc.alized.unit_per_person})',
    );
    return b.toString();
  }

  /// A booked trip's voucher references, one per line, for handing to a lodge.
  static String vouchers(TripPlan plan) => [
    for (final v in Voucher.of(plan)) '${v.reference}  ${v.service.name}',
  ].join('\n');
}
