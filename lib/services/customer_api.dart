import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';

/// Someone signed in: who they are on the portal.
class CustomerProfile {
  const CustomerProfile({
    required this.id,
    required this.first,
    required this.last,
    required this.email,
    this.phone = '',
  });

  final int id;
  final String first;
  final String last;
  final String email;
  final String phone;

  factory CustomerProfile.fromJson(Map<String, dynamic> j) => CustomerProfile(
    id: (j['id'] as num).toInt(),
    first: '${j['first_name'] ?? ''}',
    last: '${j['last_name'] ?? ''}',
    email: '${j['email'] ?? ''}',
    phone: '${j['phone'] ?? ''}',
  );
}

class CustomerSession {
  const CustomerSession(this.token, this.profile);

  final String token;
  final CustomerProfile profile;
}

/// Where a booking stands, in the portal's own words made plain.
enum BookingStatus {
  /// Made, and waiting to be paid.
  awaitingPayment,

  /// Some of it is paid; [PortalBooking.balance] is what is left.
  partiallyPaid,

  /// The gateway has confirmed the payment.
  paid,

  /// The vendor has confirmed it.
  confirmed,
  completed,
  cancelled,
  unknown;

  static BookingStatus parse(String? s) => switch (s) {
    'awaiting_payment' => awaitingPayment,
    'partially_paid' => partiallyPaid,
    'paid' => paid,
    'confirmed' => confirmed,
    'completed' => completed,
    'cancelled' => cancelled,
    _ => unknown,
  };

  /// Money has been taken (or the vendor has gone further).
  bool get isPaid => this == paid || this == confirmed || this == completed;

  /// Still owes money the traveller can pay now.
  bool get isOpen => this == awaitingPayment || this == partiallyPaid;
}

/// A booking as the portal holds it: the one record the vendor and the
/// traveller both see.
class PortalBooking {
  const PortalBooking({
    required this.code,
    required this.status,
    required this.total,
    required this.paid,
    required this.balance,
    required this.currency,
    required this.serviceType,
    required this.serviceId,
    required this.title,
    this.startDate,
    this.endDate,
    this.guests = 0,
    this.createdAt,
    this.voucher,
    this.canReview = false,
    this.cancellation,
    this.raw = const {},
  });

  final String code;
  final BookingStatus status;
  final double total;
  final double paid;

  /// What is still owed.
  final double balance;
  final String currency;
  final String serviceType;
  final int serviceId;
  final String title;
  final DateTime? startDate;
  final DateTime? endDate;
  final int guests;
  final DateTime? createdAt;

  /// What the traveller shows on the day; null until it is paid.
  final BookingVoucher? voucher;

  /// Paid, has happened, and not reviewed yet: the app asks how it was.
  final bool canReview;

  /// What cancelling would cost today; null when LuxSav set no terms.
  final CancellationQuote? cancellation;

  /// The portal's answer as it came, kept so the wallet works offline.
  final Map<String, dynamic> raw;

  /// What the traveller quotes: the first characters of the portal's code, in
  /// capitals, which is enough to find it and short enough to read out.
  /// The portal's short reference once paid ("KDR-4821").
  String get reference =>
      voucher?.ref ??
      (code.length <= 8 ? code : code.substring(0, 8).toUpperCase());

  factory PortalBooking.fromJson(Map<String, dynamic> j) {
    final service = (j['service'] as Map?) ?? const {};
    DateTime? date(Object? v) => v is String ? DateTime.tryParse(v) : null;
    final total = (j['total'] as num?)?.toDouble() ?? 0;
    final paid = (j['paid'] as num?)?.toDouble() ?? 0;
    return PortalBooking(
      code: '${j['code']}',
      status: BookingStatus.parse(j['status'] as String?),
      total: total,
      paid: paid,
      balance: (j['balance'] as num?)?.toDouble() ?? (total - paid),
      currency: '${j['currency'] ?? 'USD'}',
      serviceType: '${service['type'] ?? ''}',
      serviceId: (service['id'] as num?)?.toInt() ?? 0,
      title: '${service['title'] ?? ''}',
      startDate: date(j['start_date']),
      endDate: date(j['end_date']),
      guests: (j['guests'] as num?)?.toInt() ?? 0,
      createdAt: date(j['created_at']),
      voucher: j['voucher'] is Map
          ? BookingVoucher.fromJson(
              Map<String, dynamic>.from(j['voucher'] as Map),
            )
          : null,
      canReview: j['can_review'] == true,
      cancellation: j['cancellation'] is Map
          ? CancellationQuote.fromJson(
              Map<String, dynamic>.from(j['cancellation'] as Map),
            )
          : null,
      raw: j,
    );
  }
}

/// A paid booking's voucher, from the portal: the code the company's app
/// scans at check-in, when and where the traveller is collected, and whether
/// they have been checked in. Unknown parts are null.
class BookingVoucher {
  const BookingVoucher({
    required this.code,
    this.ref,
    this.ticketUrl,
    this.startTime,
    this.pickup,
    this.returnTo,
    this.checkedInAt,
    this.team = const [],
    this.onTheWay,
    this.meetAt,
    this.meetMapUrl,
    this.passName,
    this.passUntil,
    this.ridesLeft,
    this.room,
    this.parking,
    this.wifiName,
    this.wifiPassword,
    this.arrivalEta,
    this.idsGiven = 0,
    this.partySize = 0,
    this.detailsUrl,
    this.pickedUpAt,
    this.droppedOffAt,
    this.canTip = false,
    this.tipGiven = 0,
    this.tipSuggested = const [],
    this.timeline = const [],
    this.partners = const [],
  });

  /// The booking step by step (paid, guide, brief, driver on the way,
  /// checked in, finished, review), as the business recorded it.
  final List<TimelineStep> timeline;

  /// Parts of the trip another company delivers (a cruise, a lunch).
  final List<PartnerStop> partners;

  /// Where to park, for guests who come on their own.
  final String? parking;

  /// A stay's Wi-Fi, shown once they are checked in.
  final String? wifiName;
  final String? wifiPassword;

  /// Before a stay: the arrival time given, how many of the party have their
  /// passport or ID in, and the link to add them.
  final String? arrivalEta;
  final int idsGiven;
  final int partySize;
  final String? detailsUrl;

  /// A transfer's two moments.
  final DateTime? pickedUpAt;
  final DateTime? droppedOffAt;

  /// Tipping the team: whether it can be done now, what was given, and the
  /// amounts to offer.
  final bool canTip;
  final double tipGiven;
  final List<int> tipSuggested;

  final String code;

  /// Who looks after them: guide, driver and vehicle (with its plate).
  final List<TicketPerson> team;

  /// Who is on the way to collect them ("Tendai · Toyota Quantum"), while
  /// they are on the way.
  final String? onTheWay;

  /// Where to meet when nobody collects them, and its map link.
  final String? meetAt;
  final String? meetMapUrl;

  /// A transport pass held on the trip: its name, its last day, and the
  /// rides left (null: unlimited).
  final String? passName;
  final DateTime? passUntil;
  final int? ridesLeft;

  /// The room a stay holds, once the front desk has given one.
  final String? room;

  /// The short reference people read out ("KDR-4821").
  final String? ref;

  /// What the ticket's QR code holds: the ticket's link. Staff who scan it
  /// get the check-in card; anyone else sees the ticket.
  final String? ticketUrl;

  /// "16:30"
  final String? startTime;
  final String? pickup;
  final String? returnTo;
  final DateTime? checkedInAt;

  bool get checkedIn => checkedInAt != null;

  factory BookingVoucher.fromJson(Map<String, dynamic> j) {
    String? text(Object? v) => v is String && v.trim().isNotEmpty ? v : null;
    return BookingVoucher(
      code: '${j['code']}',
      ref: text(j['ref']),
      ticketUrl: text(j['ticket_url']),
      startTime: text(j['start_time']),
      pickup: text(j['pickup']),
      returnTo: text(j['return_to']),
      checkedInAt: j['checked_in_at'] is String
          ? DateTime.tryParse(j['checked_in_at'] as String)
          : null,
      team: [
        for (final t in (j['team'] is List ? j['team'] as List : const []))
          if (t is Map && text(t['name']) != null)
            TicketPerson(
              kind: t['type'] == 'vehicle'
                  ? 'vehicle'
                  : t['role'] == 'driver'
                  ? 'driver'
                  : 'guide',
              name: [
                text(t['name']),
                text(t['plate']),
              ].whereType<String>().join(' · '),
              photoUrl: text(t['photo_url']),
            ),
      ],
      onTheWay: j['on_the_way'] is Map
          ? text((j['on_the_way'] as Map)['by'])
          : null,
      meetAt: j['meet_at'] is Map
          ? text((j['meet_at'] as Map)['address'])
          : null,
      meetMapUrl: j['meet_at'] is Map
          ? text((j['meet_at'] as Map)['map_url'])
          : null,
      passName: j['pass'] is Map ? text((j['pass'] as Map)['name']) : null,
      passUntil: j['pass'] is Map && (j['pass'] as Map)['until'] is String
          ? DateTime.tryParse((j['pass'] as Map)['until'] as String)
          : null,
      ridesLeft: j['pass'] is Map && (j['pass'] as Map)['rides_left'] is num
          ? ((j['pass'] as Map)['rides_left'] as num).toInt()
          : null,
      room: text(j['room']),
      parking: j['meet_at'] is Map
          ? text((j['meet_at'] as Map)['parking'])
          : null,
      wifiName: j['wifi'] is Map ? text((j['wifi'] as Map)['name']) : null,
      wifiPassword: j['wifi'] is Map
          ? text((j['wifi'] as Map)['password'])
          : null,
      arrivalEta: j['arrival'] is Map
          ? text((j['arrival'] as Map)['eta'])
          : null,
      idsGiven: j['arrival'] is Map && (j['arrival'] as Map)['ids_given'] is num
          ? ((j['arrival'] as Map)['ids_given'] as num).toInt()
          : 0,
      partySize: j['arrival'] is Map && (j['arrival'] as Map)['guests'] is num
          ? ((j['arrival'] as Map)['guests'] as num).toInt()
          : 0,
      detailsUrl: j['arrival'] is Map
          ? text((j['arrival'] as Map)['details_url'])
          : null,
      pickedUpAt:
          j['ride'] is Map && (j['ride'] as Map)['picked_up_at'] is String
          ? DateTime.tryParse(
              (j['ride'] as Map)['picked_up_at'] as String,
            )?.toLocal()
          : null,
      droppedOffAt:
          j['ride'] is Map && (j['ride'] as Map)['dropped_off_at'] is String
          ? DateTime.tryParse(
              (j['ride'] as Map)['dropped_off_at'] as String,
            )?.toLocal()
          : null,
      canTip: j['tip'] is Map && (j['tip'] as Map)['can_tip'] == true,
      tipGiven: j['tip'] is Map && (j['tip'] as Map)['given'] is num
          ? ((j['tip'] as Map)['given'] as num).toDouble()
          : 0,
      tipSuggested: [
        if (j['tip'] is Map)
          for (final a in ((j['tip'] as Map)['suggested'] as List? ?? const []))
            if (a is num) a.toInt(),
      ],
      timeline: [
        for (final t
            in (j['timeline'] is List ? j['timeline'] as List : const []))
          if (t is Map && t['key'] is String)
            TimelineStep(
              key: t['key'] as String,
              state: '${t['state'] ?? 'next'}',
              at: t['at'] is String
                  ? DateTime.tryParse(t['at'] as String)?.toLocal()
                  : null,
            ),
      ],
      partners: [
        for (final p
            in (j['partners'] is List ? j['partners'] as List : const []))
          if (p is Map && text(p['service']) != null)
            PartnerStop(
              service: p['service'] as String,
              by: text(p['by']),
              date: p['date'] is String
                  ? DateTime.tryParse(p['date'] as String)
                  : null,
              time: text(p['time']),
              status: text(p['status']),
            ),
      ],
    );
  }
}

/// One step of a booking's timeline.
class TimelineStep {
  const TimelineStep({required this.key, required this.state, this.at});

  /// paid, team, brief, on_the_way, checked_in, finished or review
  final String key;

  /// done, now (the next to happen), next, skipped (passed unrecorded) or
  /// missed (a no-show)
  final String state;
  final DateTime? at;

  bool get done => state == 'done';
}

/// A part of the trip another company delivers, and whether the guest was
/// checked in there.
class PartnerStop {
  const PartnerStop({
    required this.service,
    this.by,
    this.date,
    this.time,
    this.status,
  });

  final String service;
  final String? by;
  final DateTime? date;
  final String? time;

  /// checked_in, no_show, or null: still to come
  final String? status;
}

/// One of the people (or the vehicle) looking after a booking.
class TicketPerson {
  const TicketPerson({required this.kind, required this.name, this.photoUrl});

  /// guide, driver or vehicle
  final String kind;
  final String name;

  /// Their photo, when the business added one.
  final String? photoUrl;
}

/// One payment to make: a booking's invoice, on the business's own payment
/// page. A trip of several bookings is several of these, paid one after another.
class PaymentStart {
  const PaymentStart({
    required this.code,
    required this.url,
    required this.amount,
    required this.currency,
  });

  final String code;

  /// The invoice's payment page, where the traveller chooses how to pay.
  final String url;
  final double amount;
  final String currency;

  static PaymentStart fromJson(Map<String, dynamic> j) {
    final url = (j['pay_url'] ?? j['approval_url']) as String?;
    if (url == null || url.isEmpty) {
      throw const CustomerApiException(
        'payment_failed',
        'We could not start the payment. Nothing was charged.',
      );
    }
    return PaymentStart(
      code: '${j['code']}',
      url: url,
      amount: (j['amount'] as num?)?.toDouble() ?? 0,
      currency: '${j['currency'] ?? ''}',
    );
  }
}

/// What the gateway said about the latest payment on a booking.
enum PaymentState {
  paid,

  /// Not confirmed yet: ask again shortly.
  pending,
  failed,

  /// No payment was ever started.
  none;

  static PaymentState parse(String? s) => switch (s) {
    'paid' => paid,
    'pending' => pending,
    'failed' => failed,
    _ => none,
  };
}

/// The booking after asking the gateway, and what it said.
class PaymentCheck {
  const PaymentCheck(this.booking, this.state);

  final PortalBooking booking;
  final PaymentState state;
}

/// Someone asked to be told when a full day has room again.
class WaitlistEntry {
  const WaitlistEntry({
    required this.id,
    required this.tourId,
    required this.title,
    required this.date,
    required this.partySize,
    required this.told,
  });

  final int id;
  final int tourId;
  final String title;
  final DateTime? date;
  final int partySize;

  /// LuxSav has already told them a place opened.
  final bool told;

  factory WaitlistEntry.fromJson(Map<String, dynamic> j) => WaitlistEntry(
    id: (j['id'] as num).toInt(),
    tourId: (j['tour_id'] as num?)?.toInt() ?? 0,
    title: '${j['title'] ?? ''}',
    date: j['date'] is String ? DateTime.tryParse(j['date'] as String) : null,
    partySize: (j['party_size'] as num?)?.toInt() ?? 1,
    told: j['told_at'] != null,
  );
}

/// Why a customer call did not work, in a form a screen can show.
class CustomerApiException implements Exception {
  const CustomerApiException(this.code, this.message, {this.fields = const {}});

  /// invalid_credentials · email_taken · unauthenticated · validation ·
  /// payment_unavailable · offline · … (the portal's own codes).
  final String code;
  final String message;

  /// Field → what is wrong with it, for a form.
  final Map<String, String> fields;

  bool get isOffline => code == 'offline';
  bool get isSignedOut => code == 'unauthenticated';

  @override
  String toString() => 'CustomerApiException($code: $message)';
}

/// The traveller's account and bookings, on the portal through luxsav.com
/// (`/api/account/...` and `/api/customer/bookings/...`). The app never holds
/// a payment detail or the vendor's key: it holds the traveller's own token, and
/// payment is made on the business's own payment page.
class CustomerApi {
  CustomerApi._();

  static const _timeout = Duration(seconds: 20);

  // Account -------------------------------------------------------------------

  static Future<CustomerSession> register({
    required String first,
    required String last,
    required String email,
    required String password,
    String phone = '',
  }) async {
    final data = await _send('POST', '/api/account/register', {
      'first_name': first,
      'last_name': last,
      'email': email,
      'password': password,
      if (phone.isNotEmpty) 'phone': phone,
      'terms': true,
      'device_name': 'LuxSav app',
    });
    return _session(data);
  }

  /// Sends a sign-in code to a phone: by WhatsApp from LuxSav's number, else
  /// to the email of the account the phone belongs to.
  static Future<PhoneCodeSent> phoneStart(String phone) async =>
      PhoneCodeSent.fromJson(
        (await _send('POST', '/api/account/phone/start', {'phone': phone}))
                as Map<String, dynamic>? ??
            const {},
      );

  /// Signs in with the code. A new number also sends name, email and terms.
  static Future<CustomerSession> phoneVerify(
    String phone,
    String code, {
    String? first,
    String? last,
    String? email,
    bool terms = false,
  }) async {
    final data = await _send('POST', '/api/account/phone/verify', {
      'phone': phone,
      'code': code,
      'device_name': 'LuxSav app',
      'first_name': ?first,
      'last_name': ?last,
      'email': ?email,
      if (terms) 'terms': true,
    });
    return _session(data);
  }

  /// Signs in with the ID token Google or Apple gave this phone. A traveller
  /// new to LuxSav gets an account; Apple shares their name only the first
  /// time, so it is passed along then.
  static Future<CustomerSession> social(
    String provider,
    String idToken, {
    String? first,
    String? last,
  }) async {
    final data = await _send('POST', '/api/account/social', {
      'provider': provider,
      'id_token': idToken,
      'device_name': 'LuxSav app',
      if (first != null && first.isNotEmpty) 'first_name': first,
      if (last != null && last.isNotEmpty) 'last_name': last,
    });
    return _session(data);
  }

  /// Which one-tap sign-ins LuxSav has set up (`google`, `apple`).
  /// How many of each room of stay [hotelId] are free for every night from
  /// [checkIn] to [checkOut], by room id, every rate of the same rooms counted
  /// once. Null when it can't be checked (offline): then every room is shown
  /// and the booking itself has the last word.
  static Future<Map<int, int>?> freeRooms(
    int hotelId,
    DateTime checkIn,
    DateTime checkOut,
  ) async {
    String day(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    try {
      final data = await _send(
        'GET',
        '/api/stays/$hotelId/free-rooms?check_in=${day(checkIn)}&check_out=${day(checkOut)}',
        null,
      );
      final rows = (data as Map?)?['rooms'] as List?;
      if (rows == null) return null;
      return {
        for (final r in rows)
          if (r is Map && r['room_id'] is num)
            (r['room_id'] as num).toInt(): (r['free'] as num?)?.toInt() ?? 0,
      };
    } catch (_) {
      return null;
    }
  }

  static Future<Set<String>> signInOptions() async {
    final data = await _send('GET', '/api/account/sign-in-options', null);
    return {
      for (final p
          in (data is Map ? data['providers'] as List? : null) ?? const [])
        '$p',
    };
  }

  /// What the traveller has hearted, kept with their account (oldest first).
  static Future<List<String>> saved(String token) async {
    final data = await _send('GET', '/api/customer/saved', null, token: token);
    return [
      for (final id in (data is Map ? data['ids'] as List? : null) ?? const [])
        '$id',
    ];
  }

  /// The account's #LuxuryClub membership: {member, expires_at, verified}.
  static Future<Map<String, dynamic>> club(String token) async {
    final data = await _send('GET', '/api/customer/club', null, token: token);
    return data is Map ? Map<String, dynamic>.from(data) : const {};
  }

  /// Tells LuxSav about a store purchase of the club; it checks it with the
  /// store when it can and answers as [club] does.
  static Future<Map<String, dynamic>> clubJoin(
    String token,
    Map<String, dynamic> purchase,
  ) async {
    final data = await _send(
      'POST',
      '/api/customer/club',
      purchase,
      token: token,
    );
    return data is Map ? Map<String, dynamic>.from(data) : const {};
  }

  /// Sets the account's saved list (oldest first). With [merge], [ids] are
  /// added to what the account already has; the full list comes back.
  static Future<List<String>> putSaved(
    String token,
    List<String> ids, {
    bool merge = false,
  }) async {
    final data = await _send('PUT', '/api/customer/saved', {
      'ids': ids,
      if (merge) 'merge': true,
    }, token: token);
    return [
      for (final id in (data is Map ? data['ids'] as List? : null) ?? const [])
        '$id',
    ];
  }

  /// The people the traveller travels with, kept with their account: as the
  /// portal sends it ({companions, groups, travelling_with}).
  static Future<Map<String, dynamic>> companions(String token) async {
    final data = await _send(
      'GET',
      '/api/customer/companions',
      null,
      token: token,
    );
    return data is Map<String, dynamic> ? data : const {};
  }

  /// Sets them. With [merge] the phone's people are added to the account's
  /// (the account keeps its own where both have one); the whole set comes back.
  static Future<Map<String, dynamic>> putCompanions(
    String token,
    Map<String, dynamic> set, {
    bool merge = false,
  }) async {
    final data = await _send('PUT', '/api/customer/companions', {
      ...set,
      if (merge) 'merge': true,
    }, token: token);
    return data is Map<String, dynamic> ? data : const {};
  }

  /// Which wallets LuxSav can make passes for now ({google, apple}).
  static Future<({bool google, bool apple})> walletStatus() async {
    final d = await _send('GET', '/api/wallet/status', null);
    return (
      google: d is Map && d['google'] == true,
      apple: d is Map && d['apple'] == true,
    );
  }

  /// The address that puts booking [code]'s ticket in [target]'s wallet
  /// ("google" or "apple"): a save link, or a signed pass to open in Safari.
  static Future<String> walletPass(
    String token,
    String target,
    String code,
  ) async {
    final d = await _send(
      'POST',
      '/api/wallet/$target/${Uri.encodeComponent(code)}',
      const {},
      token: token,
    );
    final url = d is Map ? d['url'] : null;
    if (url is! String || url.isEmpty) throw StateError('no pass');
    return url;
  }

  /// The oldest app version LuxSav still serves, the newest, and the stores.
  static Future<AppVersionInfo> appConfig() async => AppVersionInfo.fromJson(
    (await _send('GET', '/api/app/config', null)) as Map<String, dynamic>? ??
        const {},
  );

  static Future<CustomerSession> login(String email, String password) async {
    final data = await _send('POST', '/api/account/login', {
      'email': email,
      'password': password,
      'device_name': 'LuxSav app',
    });
    return _session(data);
  }

  static Future<CustomerProfile> me(String token) async =>
      CustomerProfile.fromJson(
        (await _send('GET', '/api/account/me', null, token: token))
            as Map<String, dynamic>,
      );

  static Future<CustomerProfile> updateProfile(
    String token, {
    String? first,
    String? last,
    String? phone,
  }) async => CustomerProfile.fromJson(
    (await _send('PUT', '/api/account/me', {
          'first_name': ?first,
          'last_name': ?last,
          'phone': ?phone,
        }, token: token))
        as Map<String, dynamic>,
  );

  static Future<void> logout(String token) async {
    await _send('POST', '/api/account/logout', const {}, token: token);
  }

  /// Sends a reset link. Answers the same whether or not the email has an
  /// account, so it cannot be used to find out who does.
  static Future<void> forgotPassword(String email) async {
    await _send('POST', '/api/account/forgot-password', {'email': email});
  }

  /// Deletes the account. [confirmation] is the password, or, for a
  /// traveller who signs in with phone, Google or Apple and has none, the
  /// account's email typed out.
  static Future<void> deleteAccount(String token, String confirmation) async {
    // A password may hold an "@" too: the portal accepts whichever matches.
    await _send('DELETE', '/api/account/me', {
      'password': confirmation,
      if (confirmation.contains('@')) 'confirm_email': confirmation.trim(),
    }, token: token);
  }

  // Bookings ------------------------------------------------------------------

  /// Books [serviceId] (the portal's own id for the tour or hotel) for the
  /// party; [more] carries the fields a kind of booking adds. [idempotencyKey] makes a retry after a dropped connection return the
  /// same booking instead of a second one.
  static Future<PortalBooking> createBooking(
    String token, {
    required String serviceType,
    required int serviceId,
    required DateTime start,
    DateTime? end,
    required int adults,
    int children = 0,
    Set<int> extras = const {},
    Map<int, int> extraQty = const {},
    String notes = '',
    String? returnUrl,
    Map<String, Object?> more = const {},
    required String idempotencyKey,
  }) async => PortalBooking.fromJson(
    (await _send(
          'POST',
          '/api/customer/bookings',
          {
            'service_type': serviceType,
            'service_id': serviceId,
            'start_date': _date(start),
            'end_date': ?(end == null ? null : _date(end)),
            'adults': adults,
            'children': children,
            // The chosen options, as the tour's own booking form sends them.
            if (extras.isNotEmpty)
              'extra_price': {
                for (final k in extras)
                  '$k': {'enable': 1, 'qty': ?extraQty[k]},
              },
            if (notes.isNotEmpty) 'notes': notes,
            'return_url': ?returnUrl,
            // The currency the traveller reads prices in: LuxSav bills one it
            // keeps at par with the dollar in it (£100, not \$100).
            'currency': ?CurrencyController.preferredCode,
            // What a kind of booking needs besides (a stay's rooms, a
            // LuxStay's child ages and extras…).
            ...more,
          },
          token: token,
          idempotencyKey: idempotencyKey,
        ))
        as Map<String, dynamic>,
  );

  /// Books a whole plan as luxsav.com does: its stay and every experience on
  /// one bill, with how the traveller gets around and each activity's start
  /// time and pick-up. The bookings are the signed-in customer's own; the
  /// answer carries their codes, the total and the page to pay it on.
  static Future<TripCheckout> tripCheckout(
    String token,
    Map<String, Object?> body, {
    required String idempotencyKey,
  }) async => TripCheckout.fromJson(
    (await _send(
          'POST',
          '/api/customer/trip/checkout',
          {'currency': ?CurrencyController.preferredCode, ...body},
          token: token,
          idempotencyKey: idempotencyKey,
        ))
        as Map<String, dynamic>,
  );

  /// A destination's transfer (return included) and the cars it hires out.
  static Future<GroundOptions> ground(int locationId) async =>
      GroundOptions.fromJson(
        (await _send('GET', '/api/ground?location_id=$locationId', null)
                as Map<String, dynamic>?) ??
            const {},
      );

  static Future<List<PortalBooking>> bookings(String token) async => [
    for (final j
        in (await _send('GET', '/api/customer/bookings', null, token: token))
            as List)
      PortalBooking.fromJson(j as Map<String, dynamic>),
  ];

  static Future<PortalBooking> booking(String token, String code) async =>
      PortalBooking.fromJson(
        (await _send('GET', '/api/customer/bookings/$code', null, token: token))
            as Map<String, dynamic>,
      );

  /// Starts paying what is owed on one booking and returns where to pay. The
  /// invoice is the business's own, so nothing is charged by this call, and
  /// asking twice returns the same invoice. The booking shows as paid once the
  /// gateway has confirmed: ask with [check].
  static Future<PaymentStart> pay(String token, String code) async =>
      PaymentStart.fromJson(
        await _send(
              'POST',
              '/api/customer/bookings/$code/pay',
              const {},
              token: token,
            )
            as Map<String, dynamic>,
      );

  /// Several bookings (a trip's activities): one payment page each, in the
  /// order given, because an invoice is paid one at a time.
  static Future<List<PaymentStart>> payAll(
    String token,
    List<String> codes,
  ) async {
    final data =
        await _send('POST', '/api/customer/bookings/pay', {
              'codes': codes,
            }, token: token)
            as Map<String, dynamic>;
    final items = data['items'];
    if (items is List && items.isNotEmpty) {
      return [
        for (final i in items) PaymentStart.fromJson(i as Map<String, dynamic>),
      ];
    }
    return [PaymentStart.fromJson(data)];
  }

  /// Asks the portal, which asks the gateway, whether a payment went through.
  /// Only the gateway's answer moves a booking, never the app's say-so.
  static Future<PaymentCheck> check(String token, String code) async {
    final data =
        await _send(
              'POST',
              '/api/customer/bookings/$code/check',
              const {},
              token: token,
            )
            as Map<String, dynamic>;
    return PaymentCheck(
      PortalBooking.fromJson(data),
      PaymentState.parse(data['payment'] as String?),
    );
  }

  /// Rates a booking that has happened: a real review on the portal, published
  /// or kept for LuxSav to approve. Returns "approved" or "pending".
  static Future<String> review(
    String token,
    String code, {
    required int stars,
    String comment = '',
  }) async {
    final data =
        await _send('POST', '/api/customer/bookings/$code/review', {
              'stars': stars,
              if (comment.trim().isNotEmpty) 'comment': comment.trim(),
            }, token: token)
            as Map<String, dynamic>?;
    return '${data?['status'] ?? 'pending'}';
  }

  /// A tip for the team who looked after them: a bill of its own on the
  /// business's payment page, never part of the booking's price.
  static Future<PaymentStart> tip(
    String token,
    String code,
    double amount,
  ) async => PaymentStart.fromJson(
    await _send('POST', '/api/customer/bookings/$code/tip', {
          'amount': amount,
        }, token: token)
        as Map<String, dynamic>,
  );

  static Future<PortalBooking> cancel(String token, String code) async =>
      PortalBooking.fromJson(
        (await _send(
              'POST',
              '/api/customer/bookings/$code/cancel',
              const {},
              token: token,
            ))
            as Map<String, dynamic>,
      );

  // Waitlist ------------------------------------------------------------------

  /// Asks to be told when [date] has room for [party] again. Asking twice for
  /// the same day returns the same entry. Refused with `seats_available` when
  /// there is room after all: book it instead.
  static Future<WaitlistEntry> joinWaitlist(
    String token, {
    required int tourId,
    required DateTime date,
    required int party,
  }) async => WaitlistEntry.fromJson(
    (await _send('POST', '/api/customer/waitlist', {
          'tour_id': tourId,
          'date': _date(date),
          'party_size': party,
        }, token: token))
        as Map<String, dynamic>,
  );

  static Future<List<WaitlistEntry>> waitlist(String token) async => [
    for (final j
        in (await _send('GET', '/api/customer/waitlist', null, token: token))
            as List)
      WaitlistEntry.fromJson(j as Map<String, dynamic>),
  ];

  static Future<void> leaveWaitlist(String token, int id) async {
    await _send('DELETE', '/api/customer/waitlist/$id', null, token: token);
  }

  // Plumbing ------------------------------------------------------------------

  static String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static CustomerSession _session(Object? data) {
    final m = data as Map<String, dynamic>;
    return CustomerSession(
      m['token'] as String,
      CustomerProfile.fromJson(m['profile'] as Map<String, dynamic>),
    );
  }

  /// One call. Returns the answer's `data`, or throws a [CustomerApiException]
  /// worded for the traveller.
  /// How LuxSav's guests can pay (its own switched-on methods). No sign-in.
  static Future<PaymentOptions> paymentOptions({String? currency}) async =>
      PaymentOptions.fromJson(
        (await _send(
                  'GET',
                  '/api/customer/payment-options'
                      '${currency == null ? '' : '?currency=$currency'}',
                  null,
                ))
                as Map<String, dynamic>? ??
            const {},
      );

  /// LuxSav's exchange rates: units of each currency per US dollar.
  static Future<Map<String, double>> rates(List<String> codes) async {
    final data =
        await _send('GET', '/api/customer/rates?to=${codes.join(',')}', null)
            as Map<String, dynamic>?;
    final rates = data?['rates'];
    return {
      if (rates is Map)
        for (final e in rates.entries)
          if (e.value is num && (e.value as num) > 0)
            '${e.key}': (e.value as num).toDouble(),
    };
  }

  /// Registers this phone for LuxSav's notifications about the account's
  /// bookings (its Firebase messaging token).
  static Future<void> registerDevice(
    String token,
    String fcmToken, {
    String? platform,
  }) async {
    await _send('POST', '/api/customer/device', {
      'token': fcmToken,
      'platform': ?platform,
    }, token: token);
  }

  /// This phone stops receiving the account's notifications.
  static Future<void> forgetDevice(String token, String fcmToken) async {
    await _send('DELETE', '/api/customer/device', {
      'token': fcmToken,
    }, token: token);
  }

  /// The concierge: LuxSav's own AI through luxsav.com, told what LuxSav sells
  /// at [destinationId] and (signed in) the traveller's own bookings.
  static Future<ConciergeReply> chat(
    List<(bool fromUser, String text)> messages, {
    int? destinationId,
    String? trip,
    String? lang,
    String? token,
  }) async => ConciergeReply.fromJson(
    (await _send('POST', '/api/chat', {
              'messages': [
                for (final (fromUser, text)
                    in messages.length > 20
                        ? messages.sublist(messages.length - 20)
                        : messages)
                  {
                    'role': fromUser ? 'user' : 'assistant',
                    'content': text.length > 1500
                        ? text.substring(0, 1500)
                        : text,
                  },
              ],
              'destination_id': ?destinationId,
              'trip': ?trip,
              'lang': ?lang,
            }, token: token))
            as Map<String, dynamic>? ??
        const {},
  );

  static Future<Object?> _send(
    String method,
    String path,
    Map<String, Object?>? body, {
    String? token,
    String? idempotencyKey,
  }) async {
    final client = TsokaTripService.clientFactory();
    try {
      final uri = Uri.parse('${TsokaTripService.baseUrl}$path');
      final request = http.Request(method, uri)
        ..headers.addAll({
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'X-Customer-Token': ?token,
          'Idempotency-Key': ?idempotencyKey,
        });
      if (body != null) request.body = jsonEncode(body);

      final response = await http.Response.fromStream(
        await client.send(request).timeout(_timeout),
      );
      Object? json;
      try {
        json = jsonDecode(utf8.decode(response.bodyBytes));
      } catch (_) {}

      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          json is Map) {
        return json['data'];
      }
      throw _failure(response.statusCode, json);
    } on CustomerApiException {
      rethrow;
    } catch (_) {
      throw const CustomerApiException(
        'offline',
        'We could not reach LuxSav. Check your connection and try again.',
      );
    } finally {
      client.close();
    }
  }

  static CustomerApiException _failure(int status, Object? json) {
    if (json is Map) {
      final error = json['error'];
      if (error is Map && error['code'] != null) {
        return CustomerApiException(
          '${error['code']}',
          '${error['message'] ?? ''}',
        );
      }
      final errors = json['errors'];
      if (status == 422 && errors is Map && errors.isNotEmpty) {
        final fields = {
          for (final e in errors.entries)
            '${e.key}': (e.value is List && (e.value as List).isNotEmpty)
                ? '${(e.value as List).first}'
                : '${e.value}',
        };
        return CustomerApiException(
          'validation',
          fields.values.first,
          fields: fields,
        );
      }
    }
    return const CustomerApiException(
      'unavailable',
      'LuxSav is not reachable right now. Please try again.',
    );
  }
}

/// What booking a whole plan gave back.
class TripCheckout {
  const TripCheckout({
    required this.codes,
    required this.total,
    required this.checkoutUrl,
  });

  final List<String> codes;
  final double total;

  /// The trip page on luxsav.com: the whole bill, paid once.
  final String checkoutUrl;

  factory TripCheckout.fromJson(Map<String, dynamic> j) => TripCheckout(
    codes: [for (final c in (j['codes'] as List? ?? const [])) '$c'],
    total: (j['total'] as num?)?.toDouble() ?? 0,
    checkoutUrl: j['checkout_url'] as String? ?? '',
  );
}

/// One vehicle of a car hire, with what it adds to the day rate.
class GroundVehicle {
  const GroundVehicle(
    this.value,
    this.name,
    this.supplement,
    this.perPerson, {
    this.capacity,
  });

  final String value;
  final String name;
  final double supplement;
  final bool perPerson;

  /// Seats (passengers, with a driver); null when not known.
  final int? capacity;
}

/// One of a transfer's routes (airport to town, town to a lodge…): its own
/// price for each transfer, return included.
class GroundRoute {
  const GroundRoute(this.id, this.name, this.price, {this.minutes});

  final int id;
  final String name;
  final double price;
  final int? minutes;
}

/// A car a traveller can have on some or all days (with a driver, or
/// self-drive), or a transport pass for the trip's days; each with its options.
class GroundCar {
  const GroundCar({
    required this.id,
    required this.selfDrive,
    required this.name,
    required this.perDay,
    required this.vehicles,
  });

  final int id;
  final bool selfDrive;
  final String name;
  final double perDay;
  final List<GroundVehicle> vehicles;
}

/// How a destination can be got around, as Tanova sells it.
class GroundOptions {
  const GroundOptions({
    this.transferId,
    this.transferPrice = 0,
    this.transferName = '',
    this.routes = const [],
    this.cars = const [],
    this.passes = const [],
  });

  /// The destination's transfer, charged once per activity, return included.
  /// With [routes], [transferPrice] is their average (what Tanova charges
  /// until one is chosen) and each route is its own price.
  final int? transferId;
  final double transferPrice;
  final String transferName;
  final List<GroundRoute> routes;

  /// Self-drive hire first, then chauffeured.
  final List<GroundCar> cars;
  final List<GroundCar> passes;

  List<GroundCar> get selfDrive => [
    for (final c in cars)
      if (c.selfDrive) c,
  ];
  List<GroundCar> get chauffeured => [
    for (final c in cars)
      if (!c.selfDrive) c,
  ];

  bool get isEmpty => transferId == null && cars.isEmpty && passes.isEmpty;

  factory GroundOptions.fromJson(Map<String, dynamic> j) {
    final t = j['transfer'] as Map<String, dynamic>?;
    return GroundOptions(
      transferId: (t?['id'] as num?)?.toInt(),
      transferPrice: (t?['price'] as num?)?.toDouble() ?? 0,
      transferName: '${t?['name'] ?? ''}',
      routes: [
        for (final r in (t?['routes'] as List? ?? const []))
          if (r is Map<String, dynamic> && r['id'] is num)
            GroundRoute(
              (r['id'] as num).toInt(),
              '${r['name'] ?? 'Route'}',
              (r['price'] as num?)?.toDouble() ?? 0,
              minutes: (r['minutes'] as num?)?.toInt(),
            ),
      ],
      cars: _cars(j['cars']),
      passes: _cars(j['passes']),
    );
  }

  static List<GroundCar> _cars(Object? list) => [
    for (final c in (list as List? ?? const []))
      if (c is Map<String, dynamic>)
        GroundCar(
          id: (c['id'] as num).toInt(),
          selfDrive: c['type'] == 'car_hire',
          name: '${c['name'] ?? ''}',
          perDay: (c['per_day'] as num?)?.toDouble() ?? 0,
          vehicles: [
            for (final o in (c['options'] as List? ?? const []))
              if (o is Map<String, dynamic>)
                GroundVehicle(
                  '${o['value']}',
                  '${o['name']}',
                  (o['supplement'] as num?)?.toDouble() ?? 0,
                  o['per_person'] == true,
                  capacity: (o['capacity'] as num?)?.toInt(),
                ),
          ],
        ),
  ];
}

/// How a traveller can pay LuxSav: the payment methods it switched on, by
/// name. Apple Pay and Google Pay come through Stripe's page when it is on.
class PaymentOptions {
  const PaymentOptions({
    this.methods = const [],
    this.wallets = const [],
    this.bankTransfer = false,
  });

  /// (id, name), e.g. ("stripe", "Card (Stripe)").
  final List<(String, String)> methods;

  /// "apple_pay", "google_pay".
  final List<String> wallets;
  final bool bankTransfer;

  bool get online => methods.isNotEmpty;

  factory PaymentOptions.fromJson(Map<String, dynamic> j) => PaymentOptions(
    methods: [
      for (final m in (j['methods'] as List? ?? const []))
        if (m is Map && m['id'] != null)
          ('${m['id']}', '${m['name'] ?? m['id']}'),
    ],
    wallets: [for (final w in (j['wallets'] as List? ?? const [])) '$w'],
    bankTransfer: j['bank_transfer'] == true,
  );
}

/// The concierge's answer: its words, the LuxSav listings it named (to show
/// as cards) and whether the traveller asked for a person.
class ConciergeReply {
  const ConciergeReply({
    required this.text,
    this.ids = const [],
    this.handoff = false,
  });

  final String text;
  final List<String> ids;
  final bool handoff;

  factory ConciergeReply.fromJson(Map<String, dynamic> j) => ConciergeReply(
    text: '${j['text'] ?? ''}',
    ids: [for (final i in (j['ids'] as List? ?? const [])) '$i'],
    handoff: j['handoff'] == true,
  );
}

/// LuxSav's cancellation terms for a booking, and what they mean today.
class CancellationQuote {
  const CancellationQuote({
    required this.text,
    required this.feePercent,
    required this.fee,
    required this.refundDue,
  });

  final String text;
  final double feePercent;
  final double fee;
  final double refundDue;

  factory CancellationQuote.fromJson(Map<String, dynamic> j) =>
      CancellationQuote(
        text: '${j['text'] ?? ''}',
        feePercent: (j['fee_percent'] as num?)?.toDouble() ?? 0,
        fee: (j['fee'] as num?)?.toDouble() ?? 0,
        refundDue: (j['refund_due'] as num?)?.toDouble() ?? 0,
      );
}

/// Where a phone sign-in code went.
class PhoneCodeSent {
  const PhoneCodeSent({
    required this.channel,
    required this.to,
    required this.newAccount,
  });

  /// whatsapp · email
  final String channel;

  /// Masked: "+276 ••• 115", "a•••@example.com".
  final String to;

  /// The number has no account yet: ask for name and email too.
  final bool newAccount;

  factory PhoneCodeSent.fromJson(Map<String, dynamic> j) => PhoneCodeSent(
    channel: '${j['channel'] ?? 'whatsapp'}',
    to: '${j['to'] ?? ''}',
    newAccount: j['new_account'] == true,
  );
}

/// What `/api/app/config` says about app versions.
class AppVersionInfo {
  const AppVersionInfo({
    required this.minVersion,
    required this.latestVersion,
    this.androidStore,
    this.iosStore,
  });

  final String minVersion;
  final String latestVersion;
  final String? androidStore;
  final String? iosStore;

  factory AppVersionInfo.fromJson(Map<String, dynamic> j) {
    final stores = j['stores'] is Map ? j['stores'] as Map : const {};
    return AppVersionInfo(
      minVersion: '${j['min_version'] ?? '0.0.0'}',
      latestVersion: '${j['latest_version'] ?? j['min_version'] ?? '0.0.0'}',
      androidStore: stores['android'] as String?,
      iosStore: stores['ios'] as String?,
    );
  }
}
