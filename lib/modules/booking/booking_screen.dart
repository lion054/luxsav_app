import 'dart:async';
import 'package:luxsav_companion/widgets/addon_sheet.dart';
import 'package:luxsav_companion/widgets/addon_tile.dart';
import 'package:luxsav_companion/services/push_service.dart';
import 'package:luxsav_companion/services/payment_page.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:luxsav_companion/logic/controllers/notifications_controller.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/widgets/lux_pickers.dart';
import 'package:luxsav_companion/widgets/traveller_avatar.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/modules/booking/booking_confirmation_screen.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/models/traveller.dart';
import 'package:luxsav_companion/modules/tanova/tanova_controller.dart';
import 'package:luxsav_companion/services/pricing_service.dart';
import 'package:luxsav_companion/widgets/party_sheet.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/modules/auth/auth_sheet.dart';
import 'package:luxsav_companion/modules/booking/payment_wait_sheet.dart';
import 'package:luxsav_companion/modules/booking/plan_ground_section.dart';
import 'package:luxsav_companion/modules/booking/portal_checkout.dart';
import 'package:luxsav_companion/modules/plan/add_to_plan_sheet.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';

/// A single line in the booking price breakdown.
typedef BookingLine = ({String label, double amount});

/// The booking step every Tanova plan and every service funnels through.
///
/// The form adapts to what is being booked:
/// * **stay** — check-in/out dates, room type, guests;
/// * **activity / day trip** — one date (plus a time window for day trips),
///   party size;
/// * **car / transport** — pickup and drop-off dates, vehicle, driver;
/// * **package** — the fixed Tanova package lines and total.
///
/// Payment itself happens on luxsav.com — the app never handles card details —
/// so this screen collects the traveller and confirms, then hands back a
/// reference.
class BookingScreen extends StatefulWidget {
  const BookingScreen({
    super.key,
    required this.title,
    required this.subtitle,
    this.lines = const [],
    this.total = 0,
    this.item,
    this.plan,
    this.extras,
    this.extraQty = const {},
  });

  final String title;
  final String subtitle;
  final List<BookingLine> lines;
  final double total;
  final ServiceItem? item;

  /// Set when booking a whole trip plan: confirming saves it as booked.
  final TripPlan? plan;

  /// Options already chosen on the listing (and for how many), so they are
  /// not asked again.
  final Set<int>? extras;
  final Map<int, int> extraQty;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final _name = TextEditingController();
  final _contact = TextEditingController();
  final _driver = TextEditingController();

  // Start from whoever the traveller already told the planner is coming.
  late Party _party = Get.isRegistered<TanovaController>()
      ? Get.find<TanovaController>().party
      : Party.adults(2);
  Vehicle? _vehicle;
  RoomType? _room;
  DateTimeRange? _dateRange;
  DateTime? _date;
  DayWindow? _window;

  /// The experience's options the traveller has chosen (a boat, a meal, a
  /// longer flight), by key: the free pick-one one to start with.
  late Set<int> _extras =
      widget.extras ?? AddonChoice.defaults(widget.item?.addons ?? const []);

  /// How many take a per-person option, when not everyone does.
  late final Map<int, int> _extraQty = {...widget.extraQty};

  /// [_extraQty] as booked: only real choices, only counts under the party.
  Map<int, int> get _qtyToSend => AddonChoice.qtyToSend(
    widget.item?.addons ?? const [],
    _extras,
    _partySize,
    _extraQty,
  );

  int get _adults => _party.adults == 0 ? _party.size : _party.adults;
  int get _children => _party.adults == 0 ? 0 : _party.children;

  /// An experience's guests at its own adult and child prices; one with no
  /// child price counts a child as the planner does.
  double get _activityGuests {
    final item = widget.item!;
    final child = item.childPrice;
    return child == null
        ? item.price * _partyFactor
        : item.price * _adults + child * _children;
  }

  ServiceCategory? get _type => widget.item?.category;
  bool get _isPackage => widget.item == null;
  bool get _isDayTrip => widget.item?.subtype == 'day_trip';
  int get _partySize => _party.size;

  /// Adult prices the party pays: a 9-year-old counts as half.
  double get _partyFactor => PricingRules.partyFactor(_party);

  int get _nights => _dateRange == null
      ? 0
      : _dateRange!.end.difference(_dateRange!.start).inDays;
  int get _days => _nights + 1;

  /// A whole plan booked as luxsav.com books it: getting around and pick-ups.
  PlanGround? _ground;

  /// How LuxSav takes payment (its own switched-on methods), shown before
  /// paying. Null until known; nothing is shown if it cannot be fetched.
  PaymentOptions? _payOptions;

  Future<void> _loadPayOptions() async {
    try {
      final o = await CustomerApi.paymentOptions(currency: 'USD');
      if (mounted) setState(() => _payOptions = o);
    } on CustomerApiException {
      // The note above still says payment is on a secure page.
    }
  }

  static String _methodLabel(String id, String name) => switch (id) {
    'stripe' => 'Card',
    'paypal' => 'PayPal',
    'paystack' => 'Card / mobile money',
    'paynow' => 'EcoCash · OneMoney',
    'pesapal' => 'M-Pesa · Airtel · MTN',
    'selcom' => 'Mobile money',
    _ => name,
  };

  /// The total with getting around added, as Tanova will bill it.
  double get _shownTotal => _displayTotal + (_ground?.estimate ?? 0);

  @override
  void initState() {
    super.initState();
    if (TsokaTripService.isLive) _loadPayOptions();
    final plan = widget.plan;
    if (plan != null && TsokaTripService.isLive) {
      _ground = PlanGround(plan)
        ..addListener(() {
          if (mounted) setState(() {});
        })
        ..load();
    }
    _carrySearch();
    _syncItemGround();
    if (Get.isRegistered<AccountController>()) {
      final a = Get.find<AccountController>();
      if (a.signedIn) {
        _name.text = a.name;
        _contact.text = a.contact;
      }
    }
  }

  /// The date, nights and time of day already given in a search for this
  /// place, so booking from its results never asks for them again; they show
  /// filled in and can still be changed.
  void _carrySearch() {
    final item = widget.item;
    if (item == null || widget.plan != null) return;
    if (!Get.isRegistered<TanovaController>()) return;
    final c = Get.find<TanovaController>();
    if (c.destination?.id != item.destinationId) return;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (item.category == ServiceCategory.stay) {
      final r = c.dateRange;
      if (r != null && !r.start.isBefore(today)) _dateRange = r;
      return;
    }
    final day = c.day ?? c.dateRange?.start;
    if (day != null && !day.isBefore(today)) {
      _date = DateTime(day.year, day.month, day.day);
    }
    final w = c.dayWindow;
    if (w != null && w.id != 'full_day') {
      _window = TanovaController.dayWindows
          .where((x) => x.id == w.id)
          .firstOrNull;
    }
  }

  @override
  void dispose() {
    _ground
      ?..removeListener(_onGround)
      ..dispose();
    _name.dispose();
    _contact.dispose();
    _driver.dispose();
    super.dispose();
  }

  String _reference() {
    final now = DateTime.now();
    final stamp = (now.millisecondsSinceEpoch % 1000000).toString().padLeft(
      6,
      '0',
    );
    return 'TSK-${now.year}-$stamp';
  }

  String _windowLabel(DayWindow w) => switch (w.id) {
    'morning' => Loc.alized.morning_window,
    'afternoon' => Loc.alized.afternoon_window,
    _ => Loc.alized.full_day_window,
  };

  /// Whether the form has enough to confirm, per booking type.
  bool get _valid {
    if (_name.text.trim().isEmpty || _contact.text.trim().isEmpty) return false;
    if (_partyProblem != null) return false;
    switch (_type) {
      case ServiceCategory.stay:
        return _dateRange != null;
      case ServiceCategory.activity:
        return _date != null && (!_isDayTrip || _window != null);
      case ServiceCategory.transport:
        return _dateRange != null;
      case ServiceCategory.package:
        // A package is booked for a day; the portal needs to know which.
        return !TsokaTripService.isLive || _date != null;
      default:
        return true;
    }
  }

  /// Why this party can't take this activity, or null. Stays and transport
  /// have no age or group limits.
  String? get _partyProblem {
    final item = widget.item;
    if (item == null || !item.isExperience) return null;
    for (final t in _party.travellers) {
      if (item.minAge != null && t.effectiveAge < item.minAge!) {
        return Loc.alized.not_for_traveller(
          t.name.isEmpty ? Loc.alized.kind_child : t.firstName,
          item.minAge!,
        );
      }
    }
    if (_party.size > item.maxPax) return Loc.alized.max_group(item.maxPax);
    if (_party.size < item.minPax) return Loc.alized.min_group(item.minPax);
    return null;
  }

  Future<void> _editParty() async {
    final edited = await PartySheet.show(context, _party);
    if (edited != null && mounted) {
      setState(() {
        _party = edited;
        _syncItemGround();
      });
    }
  }

  double get _unitPrice {
    final item = widget.item!;
    return switch (_type) {
      ServiceCategory.stay => _room?.price ?? item.price,
      ServiceCategory.transport => item.price + (_vehicle?.extra ?? 0),
      _ => item.price,
    };
  }

  double get _displayTotal {
    if (_isPackage) return widget.total;
    final item = widget.item!;
    switch (_type) {
      case ServiceCategory.stay:
        return _unitPrice * (_nights > 0 ? _nights : 1) * _party.suggestedRooms;
      case ServiceCategory.activity:
        return _activityGuests +
            AddonChoice.cost(item.addons, _extras, _partySize, qty: _extraQty);
      case ServiceCategory.transport:
        final perDay = item.priceUnit == 'per day';
        return _unitPrice * (perDay ? _days : 1);
      default:
        return item.price;
    }
  }

  List<BookingLine> get _displayLines {
    if (_isPackage) return widget.lines;
    final item = widget.item!;
    switch (_type) {
      case ServiceCategory.stay:
        final nights = _nights > 0 ? _nights : 1;
        final rooms = _party.suggestedRooms;
        return [
          (
            label:
                '${_room?.name ?? item.name} · ${Loc.alized.n_nights(nights)}'
                '${rooms > 1 ? ' × $rooms' : ''}',
            amount: _unitPrice * nights * rooms,
          ),
        ];
      case ServiceCategory.activity:
        final child = item.childPrice;
        final included = [
          for (final a in item.addons)
            if (_extras.contains(a.key) && a.price == 0) a.name,
        ];
        final what = included.isEmpty ? '' : ' · ${included.join(', ')}';
        return [
          if (child == null)
            (
              label: '${item.name}$what × $_partySize',
              amount: item.price * _partyFactor,
            )
          else ...[
            (
              label:
                  '${item.name}$what · ${_adults == 1 ? 'adult' : 'adults'} × $_adults',
              amount: item.price * _adults,
            ),
            if (_children > 0)
              (
                label: '${_children == 1 ? 'Child' : 'Children'} × $_children',
                amount: child * _children,
              ),
          ],
          for (final a in item.addons)
            if (_extras.contains(a.key) && a.price > 0)
              (
                label: a.perPerson
                    ? '${a.name} × ${AddonChoice.takers(a, _partySize, _extraQty)}'
                    : a.name,
                amount:
                    a.price *
                    (a.perPerson
                        ? AddonChoice.takers(a, _partySize, _extraQty)
                        : 1),
              ),
        ];
      case ServiceCategory.transport:
        final perDay = item.priceUnit == 'per day';
        final days = perDay ? _days : 1;
        return [
          (label: item.name, amount: item.price * days),
          if (_vehicle != null)
            (label: _vehicle!.name, amount: _vehicle!.extra * days),
        ];
      default:
        return [(label: item.name, amount: item.price)];
    }
  }

  // Booking on the portal -------------------------------------------------------

  bool _busy = false;

  /// Kept across a retry so that trying again after a dropped connection finds
  /// the bookings already made instead of making them twice.
  String _attempt = PortalCheckout.newAttemptKey();

  /// What of this booking the portal can take: the activities, day trips and
  /// packages. A single service is one request; a plan is one per bookable stop.
  List<BookingRequest> _portalRequests() {
    final item = widget.item;
    if (item != null) {
      final start = _date ?? _dateRange?.start;
      if (start == null || !PortalCheckout.isBookable(item)) return const [];
      return [
        BookingRequest(
          service: item,
          start: start,
          adults: _adults,
          children: _children,
          extras: item.addons.isEmpty ? const {} : _extras,
          extraQty: _qtyToSend,
          notes: _notes(),
        ),
      ];
    }
    final plan = widget.plan;
    if (plan == null) return const [];
    return [
      for (var d = 0; d < plan.days.length; d++)
        for (final i in plan.days[d].sorted)
          if (PortalCheckout.isBookable(i.service))
            BookingRequest(
              service: i.service,
              start: DateTime(
                plan.startDate.year,
                plan.startDate.month,
                plan.startDate.day + d,
              ),
              adults: plan.party.adults == 0
                  ? plan.party.size
                  : plan.party.adults,
              children: plan.party.adults == 0 ? 0 : plan.party.children,
              extras: i.extras,
              notes: _notes(day: d + 1),
            ),
    ];
  }

  /// What the vendor should know that the booking form has no field for.
  String _notes({int? day}) {
    final plan = widget.plan;
    final lines = <String>[
      if (plan != null)
        'Part of "${plan.title}"${day == null ? '' : ', day $day'} (booked in the LuxSav app).'
      else
        'Booked in the LuxSav app.',
      if (_window != null)
        'Time of day: ${_window!.id} (${_window!.start}-${_window!.end}).',
      'Lead traveller: ${_name.text.trim()}, ${_contact.text.trim()}.',
      if (plan != null)
        for (final stay in plan.stays)
          'Stay wanted: ${stay.service.name}, ${stay.nights} nights.',
    ];
    return lines.join(' ');
  }

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _confirm() async {
    // Against the portal a booking is a real one, made and paid there.
    if (TsokaTripService.isLive) return _confirmOnPortal();

    // Design builds and tests: a local reference, nothing is sent anywhere.
    final reference = _reference();
    final plan = widget.plan;
    if (plan != null) {
      // The trip is now booked: it keeps its reference, shows up as Booked in
      // Trips, and its vouchers appear in Wallet.
      final booked = plan.copyWith(
        status: PlanStatus.booked,
        bookingRef: reference,
      );
      await Get.find<PlansController>().save(booked);
      await NotificationsController.find().bookingConfirmed(booked, reference);
    }
    Get.off(
      () => BookingConfirmationScreen(
        title: widget.title,
        reference: reference,
        total: _displayTotal,
        meetAt: _meetAt,
      ),
    );
  }

  /// A whole plan, booked as luxsav.com books it: its stay and every experience
  /// on one bill with getting around and pick-ups, as the signed-in customer's
  /// own, then paid on the trip page.
  Future<void> _bookPlan(PlanGround ground) async {
    final missing = ground.missingPickup;
    if (missing != null) {
      HapticFeedback.heavyImpact();
      return _snack('Where should we collect you for ${missing.name}?');
    }
    final account = Get.find<AccountController>();
    if (!account.signedIn) {
      final ok = await AuthSheet.show(
        context,
        reason: Loc.alized.book_signin_reason,
      );
      if (!ok || !mounted) return;
    }
    final token = account.token;
    if (token == null) return;
    HapticFeedback.mediumImpact();
    await _checkoutOnTanova(token, {...ground.body(), 'notes': _notes()});
  }

  /// A stay on its own, booked as luxsav.com books one: Tanova finds a room
  /// for the party on those nights, prices it and bills it.
  Future<void> _bookStay(ServiceItem item) async {
    final range = _dateRange;
    final id = RegExp(r'-(\d+)$').firstMatch(item.id)?.group(1);
    if (range == null || _nights < 1) return _snack(Loc.alized.book_pick_date);
    if (id == null) return _snack(Loc.alized.book_not_bookable);
    final token = await _signedInToken();
    if (token == null) return;
    HapticFeedback.mediumImpact();
    await _checkoutOnTanova(token, {
      'items': [
        {
          'type': 'stay',
          'id': int.parse(id),
          'name': item.name,
          'date': DateFormat('yyyy-MM-dd').format(range.start),
          'nights': _nights,
          'guests': _partySize < 1 ? 1 : _partySize,
        },
      ],
      'notes': _notes(),
    });
  }

  /// The signed-in customer's key, asking them to sign in first if needed.
  Future<String?> _signedInToken() async {
    final account = Get.find<AccountController>();
    if (!account.signedIn) {
      final ok = await AuthSheet.show(
        context,
        reason: Loc.alized.book_signin_reason,
      );
      if (!ok || !mounted) return null;
    }
    return account.token;
  }

  /// Books on Tanova as luxsav.com does (one bill for everything in it),
  /// then pays that bill. Nothing shows as booked until the payment is in.
  Future<void> _checkoutOnTanova(
    String token,
    Map<String, Object?> body,
  ) async {
    setState(() => _busy = true);
    List<PortalBooking> bookings = const [];
    try {
      final booked = await CustomerApi.tripCheckout(
        token,
        body,
        idempotencyKey: _attempt,
      );
      bookings = [
        for (final code in booked.codes) await CustomerApi.booking(token, code),
      ];
      if (bookings.isEmpty) {
        throw const CustomerApiException('not_booked', '');
      }
    } on CustomerApiException catch (e) {
      HapticFeedback.heavyImpact();
      if (!mounted) return;
      setState(() => _busy = false);
      if (!e.isOffline) _attempt = PortalCheckout.newAttemptKey();
      if (e.isSignedOut) await Get.find<AccountController>().signOut();
      return _snack(
        e.message.isEmpty ? Loc.alized.book_not_bookable : e.message,
      );
    }
    if (!mounted) return;
    await _payAndFinish(token, bookings);
  }

  /// Opens the payment page for bookings already made, waits for it and
  /// finishes once the portal says they're paid. Bookings left unpaid stay
  /// in My bookings, where they can be paid later.
  Future<void> _payAndFinish(String token, List<PortalBooking> bookings) async {
    setState(() => _busy = true);
    try {
      final steps = await PortalCheckout.startPayment(token, bookings);
      if (!mounted) return;
      final opened = await PaymentPage.open(steps.first.url);
      if (!mounted) return;
      setState(() => _busy = false);
      if (!opened) return _snack(Loc.alized.payment_open_failed);

      final paid = await PaymentWaitSheet.show(
        context,
        token: token,
        steps: steps,
        bookings: bookings,
      );
      if (!mounted) return;
      _attempt = PortalCheckout.newAttemptKey();
      if (paid == null) return _awaitingPayment(bookings);
      await _finish(paid);
    } on CustomerApiException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      if (!e.isOffline) _attempt = PortalCheckout.newAttemptKey();
      if (e.isSignedOut) await Get.find<AccountController>().signOut();
      _snack(e.message);
    }
  }

  /// The option in full, to read before taking it and say for how many.
  Future<void> _openAddon(ServiceAddon a) async {
    final item = widget.item!;
    final on = _extras.contains(a.key);
    final pick = await AddonSheet.show(
      context,
      addon: a,
      fallback: item.image,
      fallbackSizes: item.imageSizes,
      selected: on,
      people: AddonChoice.takers(a, _partySize, _extraQty),
      partySize: _partySize,
    );
    if (pick == null || !mounted) return;
    final next = pick.take == on
        ? _extras
        : AddonChoice.toggle(item.addons, _extras, a);
    setState(() {
      _extras = next;
      if (pick.take && pick.people < _partySize) {
        _extraQty[a.key] = pick.people;
      } else {
        _extraQty.remove(a.key);
      }
      _syncItemGround();
    });
  }

  /// One experience they get to on their own: the confirmation shows where.
  ServiceItem? get _meetAt {
    final item = widget.item;
    if (widget.plan != null || item == null || !item.isExperience) return null;
    final g = _ground;
    return g == null || g.mode == GroundMode.own ? item : null;
  }

  void _onGround() {
    if (mounted) setState(() {});
  }

  /// One experience booked on its own asks how the traveller gets there, as
  /// luxsav.com does before paying: it is booked as a one-day plan, so its
  /// transfer, car or pass is priced and billed with it. Rebuilt when the
  /// date, party, options or time change, keeping what was chosen.
  void _syncItemGround() {
    final item = widget.item;
    if (item == null ||
        widget.plan != null ||
        !TsokaTripService.isLive ||
        item.category != ServiceCategory.activity ||
        PortalCheckout.tourId(item) == null) {
      return;
    }
    final now = DateTime.now();
    final date = _date ?? DateTime(now.year, now.month, now.day + 1);
    final window = _window;
    int? minutes(String hm) {
      final p = hm.split(':');
      return p.length == 2 && int.tryParse(p[0]) != null
          ? int.parse(p[0]) * 60 + (int.tryParse(p[1]) ?? 0)
          : null;
    }

    final plan = TripPlan(
      id: 'single-${item.id}',
      title: item.name,
      destination: item.destination,
      startDate: date,
      party: _party,
      days: [
        PlanDay(
          items: [
            PlanItem(
              id: 'single',
              service: item,
              slot: item.slot,
              startMinutes: window == null ? null : minutes(window.start),
              extras: item.addons.isEmpty ? const {} : _extras,
              extraQty: _qtyToSend,
            ),
          ],
        ),
      ],
    );
    final old = _ground;
    final next = old == null ? PlanGround(plan) : PlanGround.carry(old, plan);
    next.addListener(_onGround);
    if (old == null || old.loading) next.load();
    old
      ?..removeListener(_onGround)
      ..dispose();
    _ground = next;
  }

  /// The getting-there choice in a sheet, for a traveller who went straight
  /// to Confirm & pay: true once they have chosen and want to go on.
  Future<bool> _askGettingThere(PlanGround ground) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        maxChildSize: 0.95,
        builder: (ctx, scroll) => Column(
          children: [
            Expanded(
              child: ListView(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  PlanGroundSection(
                    ground: ground,
                    title: 'How are you getting there?',
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: ListenableBuilder(
                  listenable: ground,
                  builder: (ctx, _) => SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: () {
                        ground.asked = true;
                        Navigator.pop(ctx, true);
                      },
                      child: Text(
                        ground.estimate > 0
                            ? 'Continue · ${ServiceLabels.money(ground.estimate)} transport'
                            : 'Continue',
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (mounted) setState(() {});
    return ok == true;
  }

  Future<void> _confirmOnPortal() async {
    final ground = _ground;
    // A plan with a stay or an experience, or one experience with its getting
    // there, is booked whole on Tanova.
    if (ground != null &&
        (ground.stops.isNotEmpty || ground.plan.stays.isNotEmpty)) {
      if (widget.plan != null) return _bookPlan(ground);
      // One experience is priced for tomorrow until a date is picked.
      if (_date == null) {
        HapticFeedback.heavyImpact();
        return _snack(Loc.alized.book_pick_date);
      }
      // Asked before paying, never assumed: how they get there.
      if (!ground.loading && ground.hasChoice && !ground.asked) {
        final go = await _askGettingThere(ground);
        if (!go || !mounted) return;
      }
      // Getting there on their own is the experience alone, checked for
      // space as before; anything else is billed with it on Tanova.
      if (ground.mode != GroundMode.own) return _bookPlan(ground);
    }
    final item = widget.item;
    if (item != null && item.category == ServiceCategory.stay) {
      return _bookStay(item);
    }
    final requests = _portalRequests();
    if (requests.isEmpty) {
      // Getting around comes with a trip; a plan of meals has nothing to pay
      // ahead (meals are paid at the table).
      if (item != null && item.category == ServiceCategory.transport) {
        return AddToPlanSheet.show(context, item);
      }
      if (item == null || !PortalCheckout.isBookable(item)) {
        return _nothingToBook();
      }
      return _snack(Loc.alized.book_pick_date);
    }

    final account = Get.find<AccountController>();
    if (!account.signedIn) {
      final ok = await AuthSheet.show(
        context,
        reason: Loc.alized.book_signin_reason,
      );
      if (!ok || !mounted) return;
    }
    final token = account.token;
    if (token == null) return;

    setState(() => _busy = true);
    try {
      final bookings = await PortalCheckout.create(token, requests, _attempt);
      final steps = await PortalCheckout.startPayment(token, bookings);
      if (!mounted) return;
      final opened = await PaymentPage.open(steps.first.url);
      if (!mounted) return;
      if (!opened) {
        setState(() => _busy = false);
        return _snack(Loc.alized.payment_open_failed);
      }
      setState(() => _busy = false);

      final paid = await PaymentWaitSheet.show(
        context,
        token: token,
        steps: steps,
        bookings: bookings,
      );
      if (!mounted) return;
      if (paid == null) {
        // Bookings are made and waiting: they can be paid from My bookings.
        _attempt = PortalCheckout.newAttemptKey();
        return _awaitingPayment(bookings);
      }
      await _finish(paid);
    } on CustomerApiException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      // Whatever was made has been cancelled, so the next try starts afresh; a
      // dropped connection keeps the key, and finds what was made.
      if (!e.isOffline) _attempt = PortalCheckout.newAttemptKey();
      if (e.isSignedOut) await account.signOut();
      if (e.code == 'sold_out' && requests.length == 1) {
        return _offerWaitlist(token, requests.single, e.message);
      }
      _snack(e.message);
    }
  }

  /// A full day is not a dead end: they can ask to be told when it has room.
  Future<void> _offerWaitlist(
    String token,
    BookingRequest request,
    String why,
  ) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundColor,
        title: Text(
          Loc.alized.waitlist_title,
          style: TextStyles(ctx).heading(fontSize: 24),
        ),
        content: Text('$why\n\n${Loc.alized.waitlist_offer}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(Loc.alized.waitlist_no),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(Loc.alized.waitlist_yes),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    try {
      await CustomerApi.joinWaitlist(
        token,
        tourId: PortalCheckout.tourId(request.service)!,
        date: request.start,
        party: request.adults + request.children,
      );
      if (mounted) _snack(Loc.alized.waitlist_joined);
    } on CustomerApiException catch (e) {
      if (mounted) _snack(e.message);
    }
  }

  /// Booked but not paid yet (a bank transfer, or "pay later"): the trip goes
  /// into Trips as awaiting payment, and turns booked by itself once LuxSav
  /// has the money (see [PlansController.syncPayments]).
  Future<void> _awaitingPayment(List<PortalBooking> bookings) async {
    final plan = widget.plan;
    if (plan != null && bookings.isNotEmpty) {
      await Get.find<PlansController>().save(
        plan.copyWith(
          status: PlanStatus.awaitingPayment,
          bookingRef: bookings.first.reference,
          bookingCodes: [for (final b in bookings) b.code],
        ),
      );
    }
    final token = Get.find<AccountController>().token;
    if (token != null) unawaited(PushService.askAndRegister(token));
    if (mounted) _snack(Loc.alized.payment_later_note);
  }

  /// Everything paid: the trip keeps the portal's reference and shows as booked.
  Future<void> _finish(List<PortalBooking> paid) async {
    final reference = paid.first.reference;
    // Now there is something to hear about: ask, once, for notifications.
    final token = Get.find<AccountController>().token;
    if (token != null) unawaited(PushService.askAndRegister(token));
    final plan = widget.plan;
    if (plan != null) {
      final booked = plan.copyWith(
        status: PlanStatus.booked,
        bookingRef: reference,
        bookingCodes: [for (final b in paid) b.code],
      );
      await Get.find<PlansController>().save(booked);
      await NotificationsController.find().bookingConfirmed(booked, reference);
    }
    if (!mounted) return;
    Get.off(
      () => BookingConfirmationScreen(
        title: widget.title,
        reference: reference,
        total: paid.fold<double>(0, (sum, b) => sum + b.total),
        currency: paid.first.currency,
        meetAt: _meetAt,
      ),
    );
  }

  /// Nothing in it that Tanova sells ahead (a plan of meals only): say so,
  /// rather than send the traveller off to e-mail.
  Future<void> _nothingToBook() => showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppTheme.backgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              Loc.alized.book_not_here_title,
              style: TextStyles(ctx).heading(fontSize: 24),
            ),
            const SizedBox(height: 8),
            Text(
              Loc.alized.book_not_here_body,
              style: TextStyles(ctx).description().copyWith(fontSize: 14),
            ),
            const SizedBox(height: 22),
            CommonButton(
              buttonText: Loc.alized.book_not_here_ok,
              onTap: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await LuxDatePicker.pickRange(
      context,
      first: now,
      last: now.add(const Duration(days: 540)),
      initial: _dateRange,
    );
    if (picked != null) setState(() => _dateRange = picked);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await LuxDatePicker.pickDay(
      context,
      first: now,
      last: now.add(const Duration(days: 540)),
      initial: _date ?? now.add(const Duration(days: 7)),
    );
    if (picked != null) {
      setState(() {
        _date = picked;
        _syncItemGround();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      appBar: LuxAppBar(title: Loc.alized.book_now),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
        children: [
          Text(widget.title, style: TextStyles(context).heading(fontSize: 30)),
          const SizedBox(height: 4),
          Text(
            widget.subtitle,
            style: TextStyles(context).description().copyWith(fontSize: 14),
          ),
          if (!_isPackage) ...[
            const SizedBox(height: 22),
            ..._typeFields(context),
          ],
          // How they get there comes before the price, so the total already
          // has the transfer or car in it when they reach Confirm & pay.
          if (_ground != null) ...[
            const SizedBox(height: 28),
            PlanGroundSection(
              ground: _ground!,
              title: widget.plan == null
                  ? 'How are you getting there?'
                  : 'Getting around',
            ),
          ],
          const SizedBox(height: 22),
          _breakdown(context),
          if (widget.plan != null && widget.plan!.party.size > 1) ...[
            const SizedBox(height: 22),
            _shares(context, widget.plan!),
          ],
          const SizedBox(height: 26),
          SectionHeader(
            title: 'Traveller',
            padding: const EdgeInsets.only(bottom: 10),
          ),
          _field(context, _name, 'Full name'),
          const SizedBox(height: 12),
          _field(context, _contact, 'Phone or email'),
          const SizedBox(height: 26),
          SectionHeader(
            title: 'Payment',
            padding: const EdgeInsets.only(bottom: 10),
          ),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.isLightMode
                  ? LuxColors.tint
                  : LuxColors.darkSurface,
              borderRadius: BorderRadius.circular(LuxRadius.card),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.lock_outline,
                  size: 18,
                  color: AppTheme.accentTextColor,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    TsokaTripService.isLive
                        ? Loc.alized.payment_secure_note
                        : 'Payment is completed securely on luxsav.com. Nothing is charged until you confirm.',
                    style: TextStyles(
                      context,
                    ).description().copyWith(fontSize: 12.5),
                  ),
                ),
              ],
            ),
          ),
          if (_payOptions case final o? when o.online || o.bankTransfer)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final w in o.wallets)
                    _PayChip(w == 'apple_pay' ? 'Apple Pay' : 'Google Pay'),
                  for (final (id, name) in o.methods)
                    _PayChip(_methodLabel(id, name)),
                  if (o.bankTransfer) _PayChip(Loc.alized.pay_bank_transfer),
                ],
              ),
            ),
          // What is charged is not an estimate: say so when the price above
          // has been converted for display.
          if (TsokaTripService.isLive &&
              Get.find<CurrencyController>().currency.code != 'USD')
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                Loc.alized.book_charged_usd_note(
                  CurrencyController.charged(_displayTotal, 'USD'),
                ),
                style: TextStyles(
                  context,
                ).description().copyWith(fontSize: 12.5),
              ),
            ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(
          24,
          12,
          24,
          12 + MediaQuery.of(context).padding.bottom,
        ),
        decoration: BoxDecoration(
          color: AppTheme.backgroundColor,
          border: Border(top: BorderSide(color: AppTheme.cardBorderColor)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total',
                    style: TextStyles(
                      context,
                    ).description().copyWith(fontSize: 12),
                  ),
                  Text(
                    ServiceLabels.money(_shownTotal),
                    style: TextStyles(context).price(fontSize: 24),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 170, maxWidth: 220),
              child: Opacity(
                opacity: _valid ? 1 : 0.45,
                child: CommonButton(
                  buttonText: _busy
                      ? Loc.alized.book_busy
                      : TsokaTripService.isLive
                      ? Loc.alized.book_pay_now
                      : 'Confirm booking',
                  isClickable: _valid && !_busy,
                  onTap: _valid && !_busy ? () => _confirm() : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The fields unique to each booking type.
  List<Widget> _typeFields(BuildContext context) {
    final item = widget.item!;
    switch (_type) {
      case ServiceCategory.stay:
        return [
          _label(context, Loc.alized.dates_label),
          const SizedBox(height: 8),
          _dateRangeField(
            context,
            text: _dateRange == null
                ? Loc.alized.choose_dates
                : _formatRange(_dateRange!),
            icon: Icons.calendar_today_outlined,
            onTap: _pickRange,
          ),
          if (item.rooms.isNotEmpty) ...[
            const SizedBox(height: 22),
            _label(context, Loc.alized.room_types),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in item.rooms)
                  _choiceChip(
                    context,
                    label: r.name,
                    trailing: ServiceLabels.money(r.price),
                    selected: _room == r,
                    onTap: () => setState(() => _room = _room == r ? null : r),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 22),
          _label(context, Loc.alized.travellers_label),
          const SizedBox(height: 10),
          PartySummaryCard(party: _party, onTap: _editParty),
          const SizedBox(height: 6),
          Text(
            '${_party.suggestedRooms} ${_party.suggestedRooms == 1 ? 'room' : 'rooms'}',
            style: TextStyles(context).description().copyWith(fontSize: 12.5),
          ),
        ];
      case ServiceCategory.activity:
        return [
          _label(context, Loc.alized.dates_label),
          const SizedBox(height: 8),
          _dateRangeField(
            context,
            text: _date == null
                ? Loc.alized.choose_day
                : DateFormat('EEE d MMM').format(_date!),
            icon: Icons.calendar_today_outlined,
            onTap: _pickDate,
          ),
          if (_isDayTrip) ...[
            const SizedBox(height: 22),
            _label(context, Loc.alized.time_of_day_label),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final w in TanovaController.dayWindows)
                  _choiceChip(
                    context,
                    label: '${_windowLabel(w)}  ${w.start}–${w.end}',
                    selected: _window?.id == w.id,
                    onTap: () => setState(() {
                      _window = _window == w ? null : w;
                      _syncItemGround();
                    }),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 22),
          _label(context, Loc.alized.travellers_label),
          const SizedBox(height: 10),
          PartySummaryCard(
            party: _party,
            problem: _partyProblem,
            onTap: _editParty,
          ),
          // Its options, each with its picture and what it is; the price
          // below follows every choice.
          if (widget.item!.addons.isNotEmpty) ...[
            const SizedBox(height: 22),
            _label(context, 'Options'),
            const SizedBox(height: 10),
            for (final a in widget.item!.addons)
              AddonTile(
                addon: a,
                fallback: widget.item!.image,
                fallbackSizes: widget.item!.imageSizes,
                selected: _extras.contains(a.key),
                people: a.perPerson && _extras.contains(a.key)
                    ? AddonChoice.takers(a, _partySize, _extraQty)
                    : null,
                partySize: _partySize,
                onTap: () => _openAddon(a),
              ),
          ],
        ];
      case ServiceCategory.package:
        // Only asked for against the portal, which books it for a day.
        if (!TsokaTripService.isLive) return const [];
        return [
          _label(context, Loc.alized.dates_label),
          const SizedBox(height: 8),
          _dateRangeField(
            context,
            text: _date == null
                ? Loc.alized.choose_day
                : DateFormat('EEE d MMM').format(_date!),
            icon: Icons.calendar_today_outlined,
            onTap: _pickDate,
          ),
          const SizedBox(height: 22),
          _label(context, Loc.alized.travellers_label),
          const SizedBox(height: 10),
          PartySummaryCard(party: _party, onTap: _editParty),
        ];
      case ServiceCategory.transport:
        return [
          _label(context, Loc.alized.dates_label),
          const SizedBox(height: 8),
          _dateRangeField(
            context,
            text: _dateRange == null
                ? Loc.alized.choose_dates
                : _formatRange(_dateRange!),
            icon: Icons.calendar_today_outlined,
            onTap: _pickRange,
          ),
          const SizedBox(height: 6),
          Text(
            '${Loc.alized.pickup_label} – ${Loc.alized.dropoff_label}',
            style: TextStyles(context).description().copyWith(fontSize: 12.5),
          ),
          if (item.vehicles.isNotEmpty) ...[
            const SizedBox(height: 22),
            _label(context, Loc.alized.vehicles),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final v in item.vehicles)
                  _choiceChip(
                    context,
                    label:
                        '${v.name}${v.capacity != null ? ' · ${Loc.alized.n_seats(v.capacity!)}' : ''}',
                    // The car's whole day rate, as on the listing.
                    trailing: Loc.alized.car_day_rate(
                      ServiceLabels.money(item.price + v.extra),
                    ),
                    selected: _vehicle == v,
                    onTap: () =>
                        setState(() => _vehicle = _vehicle == v ? null : v),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 22),
          _label(context, Loc.alized.driver_label),
          const SizedBox(height: 8),
          _field(context, _driver, Loc.alized.driver_label),
        ];
      default:
        return const [];
    }
  }

  String _formatRange(DateTimeRange range) {
    final fmt = DateFormat('d MMM');
    return '${fmt.format(range.start)} – ${fmt.format(range.end)}';
  }

  /// What each traveller pays: their own activities plus an equal share of the
  /// stay and transport.
  Widget _shares(BuildContext context, TripPlan plan) {
    final quote = PricingService.current.quote(plan);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: Loc.alized.cost_split,
          padding: const EdgeInsets.only(bottom: 10),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          decoration: BoxDecoration(
            color: AppTheme.backgroundColor,
            borderRadius: BorderRadius.circular(LuxRadius.card),
            border: AppTheme.hairlineBorder,
          ),
          child: Column(
            children: [
              for (var i = 0; i < plan.party.size; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      TravellerAvatar(
                        traveller: plan.party.travellers[i],
                        index: i,
                        size: 28,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          plan.party.label(plan.party.travellers[i].id),
                          style: TextStyles(
                            context,
                          ).regular().copyWith(fontSize: 14.5),
                        ),
                      ),
                      Text(
                        ServiceLabels.money(
                          quote.forTraveller(plan.party.travellers[i].id),
                        ),
                        style: TextStyles(context).regular().copyWith(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _breakdown(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Price breakdown',
          padding: const EdgeInsets.only(bottom: 10),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          decoration: BoxDecoration(
            color: AppTheme.backgroundColor,
            borderRadius: BorderRadius.circular(LuxRadius.card),
            border: AppTheme.hairlineBorder,
          ),
          child: Column(
            children: [
              for (final l in _displayLines)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l.label,
                          style: TextStyles(
                            context,
                          ).regular().copyWith(fontSize: 14.5),
                        ),
                      ),
                      Text(
                        ServiceLabels.money(l.amount),
                        style: TextStyles(context).regular().copyWith(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              // Getting there, so the total adds up on screen.
              if (_ground case final g? when !g.loading)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          switch (g.mode) {
                            GroundMode.transfers =>
                              'Transfers, return included',
                            GroundMode.car => g.car?.name ?? 'Car',
                            GroundMode.pass => g.car?.name ?? 'Transport pass',
                            GroundMode.own => 'Own transport',
                          },
                          style: TextStyles(
                            context,
                          ).regular().copyWith(fontSize: 14.5),
                        ),
                      ),
                      Text(
                        g.estimate <= 0
                            ? Loc.alized.no_charge
                            : ServiceLabels.money(g.estimate),
                        style: TextStyles(context).regular().copyWith(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              Divider(height: 1, color: AppTheme.dividerColor),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Total',
                        style: TextStyles(
                          context,
                        ).bold().copyWith(fontSize: 16),
                      ),
                    ),
                    Text(
                      ServiceLabels.money(_shownTotal),
                      style: TextStyles(context).price(fontSize: 24),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _dateRangeField(
    BuildContext context, {
    required String text,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(LuxRadius.card),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(LuxRadius.control + 4),
          border: Border.all(color: AppTheme.cardBorderColor),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppTheme.secondaryTextColor),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: TextStyles(
                  context,
                ).regular().copyWith(fontSize: 15, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(BuildContext context, String text) =>
      Text(text, style: TextStyles(context).bold().copyWith(fontSize: 15));

  Widget _choiceChip(
    BuildContext context, {
    required String label,
    String? trailing,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(LuxRadius.control),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryColor : AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(LuxRadius.control),
          border: Border.all(
            color: selected ? AppTheme.primaryColor : AppTheme.cardBorderColor,
          ),
        ),
        child: Text(
          trailing == null ? label : '$label  ·  $trailing',
          style: TextStyles(context).regular().copyWith(
            fontSize: 14,
            color: selected
                ? AppTheme.onPrimaryColor
                : AppTheme.primaryTextColor,
          ),
        ),
      ),
    );
  }

  Widget _field(BuildContext context, TextEditingController c, String hint) {
    return TextField(
      controller: c,
      onChanged: (_) => setState(() {}),
      style: TextStyles(context).regular().copyWith(fontSize: 16),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyles(context).description().copyWith(fontSize: 16),
        filled: true,
        fillColor: AppTheme.backgroundColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(LuxRadius.control + 4),
          borderSide: BorderSide(color: AppTheme.cardBorderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(LuxRadius.control + 4),
          borderSide: BorderSide(color: AppTheme.cardBorderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(LuxRadius.control + 4),
          borderSide: BorderSide(color: AppTheme.primaryColor, width: 1.5),
        ),
      ),
    );
  }
}

/// One way to pay, as a quiet chip.
class _PayChip extends StatelessWidget {
  const _PayChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      border: AppTheme.hairlineBorder,
    ),
    child: Text(
      label,
      style: TextStyles(context).regular().copyWith(fontSize: 12.5),
    ),
  );
}
