import 'dart:convert';
import 'dart:io';

import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';

/// A trip as a short code: what a QR carries, and what a friend pastes or scans
/// to get the same plan in their own app.
///
/// The code holds the plan itself, not a link to a server, so it works with no
/// signal and nothing about the trip leaves the phone. It is compact: services
/// are named by their catalogue id, people are numbered rather than given ids,
/// and the JSON is gzipped. Only first names travel, and never contact details
/// or a booking reference: a shared trip arrives as the friend's own draft.
class TripShare {
  TripShare._();

  /// What a code starts with, so a scan can tell it is a LuxSav trip.
  static const prefix = 'luxsav://trip/';

  /// The same code as a web link: opens the app where it is installed and a
  /// page with the stores where it is not. The code sits after the "#", which
  /// a browser never sends to the server, so the trip still never leaves the
  /// two phones.
  static const webPrefix = 'https://luxsav.com/t#';

  /// [plan] as a link to send.
  static String link(TripPlan plan) => linkFor(encode(plan));

  /// A code (from [encode]) as a link.
  static String linkFor(String code) =>
      webPrefix + code.substring(prefix.length);

  static const _version = 1;

  /// The most a version-40 QR code can hold at the lowest error correction.
  /// A longer code is still good to copy and paste, just not to scan.
  static const maxQrLength = 2900;

  /// The code for [plan].
  static String encode(TripPlan plan) {
    final party = plan.party.travellers;
    int? whoIndex(String id) {
      final i = party.indexWhere((t) => t.id == id);
      return i < 0 ? null : i;
    }

    List<dynamic> item(PlanItem i) => [
      i.service.id,
      i.slot.index,
      i.startMinutes,
      if (i.who != null)
        [for (final id in i.who!) whoIndex(id) ?? -1]
      else
        null,
      i.vehicle == null ? null : i.service.vehicles.indexOf(i.vehicle!),
      i.note.isEmpty ? null : i.note,
      i.locked ? 1 : 0,
    ];

    final json = {
      'v': _version,
      't': plan.title,
      'd': plan.destination.id,
      's': _date(plan.startDate),
      if (plan.style != null) 'y': plan.style!.index,
      if (plan.budget != null) 'b': plan.budget!.round(),
      'p': [
        for (final t in party)
          [t.firstName, t.isChild ? 1 : 0, t.age, t.isLead ? 1 : 0],
      ],
      'n': [
        for (final d in plan.days)
          [
            d.note.isEmpty ? null : d.note,
            [for (final i in d.items) item(i)],
          ],
      ],
      if (plan.unscheduled.isNotEmpty)
        'u': [for (final i in plan.unscheduled) item(i)],
      if (plan.stays.isNotEmpty)
        'h': [
          for (final s in plan.stays)
            [
              s.service.id,
              s.room == null ? null : s.service.rooms.indexOf(s.room!),
              s.rooms,
              s.fromNight,
              s.nights,
            ],
        ],
      if (plan.transports.isNotEmpty)
        'x': [
          for (final t in plan.transports)
            [
              t.service.id,
              t.vehicle == null ? null : t.service.vehicles.indexOf(t.vehicle!),
              t.days,
              t.trips,
            ],
        ],
    };
    final bytes = gzip.encode(utf8.encode(jsonEncode(json)));
    return '$prefix${base64Url.encode(bytes).replaceAll('=', '')}';
  }

  /// The plan a code describes, as a new draft with its own id, or null when the
  /// text is not a LuxSav trip code. Services that are no longer in the
  /// catalogue are skipped.
  static TripPlan? decode(String text, {DateTime? now}) {
    try {
      var code = text.trim();
      final web = RegExp(r'luxsav\.com/t/?#').firstMatch(code);
      if (web != null) {
        code = code.substring(web.end).split(RegExp(r'\s')).first;
      } else {
        final at = code.indexOf(prefix);
        if (at < 0) return null;
        code = code.substring(at + prefix.length).split(RegExp(r'\s')).first;
      }
      final padded = code.padRight((code.length + 3) ~/ 4 * 4, '=');
      final j =
          jsonDecode(utf8.decode(gzip.decode(base64Url.decode(padded))))
              as Map<String, dynamic>;
      if (j['v'] != _version) return null;

      final party = Party([
        for (final (i, p) in (j['p'] as List).indexed)
          Traveller(
            id: 't${i + 1}',
            name: p[0] as String,
            kind: p[1] == 1 ? TravellerKind.child : TravellerKind.adult,
            age: p[2] as int?,
            isLead: p[3] == 1,
          ),
      ]);

      PlanItem? item(List<dynamic> r) {
        final service = Catalogue.service(r[0] as String);
        if (service == null) return null;
        final who = r[3] as List?;
        final v = r[4] as int?;
        return PlanItem(
          id: PlanIds.next(),
          service: service,
          slot: DaySlot.values[r[1] as int],
          startMinutes: r[2] as int?,
          who: who == null
              ? null
              : {
                  for (final i in who)
                    if (i is int && i >= 0 && i < party.size)
                      party.travellers[i].id,
                },
          vehicle: v == null || v < 0 || v >= service.vehicles.length
              ? null
              : service.vehicles[v],
          note: (r[5] as String?) ?? '',
          locked: r[6] == 1,
        );
      }

      List<PlanItem> items(List<dynamic>? rows) => [
        for (final r in rows ?? const [])
          if (item(r as List<dynamic>) case final i?) i,
      ];

      final start = DateTime.parse(j['s'] as String);
      final destination = Catalogue.destination(j['d'] as int);
      final plan = TripPlan(
        id: PlanIds.next('shared-'),
        title: j['t'] as String,
        destination: destination,
        startDate: DateTime(start.year, start.month, start.day),
        party: party,
        days: [
          for (final d in j['n'] as List)
            PlanDay(
              note: ((d as List)[0] as String?) ?? '',
              items: items(d[1] as List),
            ),
        ],
        unscheduled: items(j['u'] as List?),
        stays: [
          for (final r in j['h'] as List? ?? const [])
            if (Catalogue.service((r as List)[0] as String) case final s?)
              PlanStay(
                service: s,
                room: r[1] == null || (r[1] as int) >= s.rooms.length
                    ? null
                    : s.rooms[r[1] as int],
                rooms: r[2] as int,
                fromNight: r[3] as int,
                nights: r[4] as int,
              ),
        ],
        transports: [
          for (final r in j['x'] as List? ?? const [])
            if (Catalogue.service((r as List)[0] as String) case final s?)
              PlanTransport(
                service: s,
                vehicle: r[1] == null || (r[1] as int) >= s.vehicles.length
                    ? null
                    : s.vehicles[r[1] as int],
                days: r[2] as int,
                trips: r[3] as int,
              ),
        ],
        budget: (j['b'] as num?)?.toDouble(),
        style: j['y'] == null ? null : PlanStyle.values[j['y'] as int],
      );
      return plan;
    } catch (_) {
      return null;
    }
  }

  static String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
