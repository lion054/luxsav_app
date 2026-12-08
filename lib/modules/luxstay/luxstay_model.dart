import 'package:flutter/material.dart';

/// A fully inclusive (full board) luxury stay, shaped like the contracts the
/// lodges send us: seasons, suites priced per person sharing or per unit, a
/// child policy, a conservation levy, what the rate includes, the
/// experiences guests choose from each day, paid extras, and offers.
///
/// Design preview only: the template lodges live in the app
/// ([LuxStaySample]); in phase 2 the portal sends these and this model reads
/// them.
class LuxStay {
  const LuxStay({
    required this.id,
    required this.name,
    required this.place,
    required this.country,
    required this.tagline,
    required this.story,
    required this.photos,
    required this.seasons,
    required this.suites,
    required this.included,
    required this.dayRhythm,
    required this.experiences,
    required this.extras,
    required this.offers,
    required this.goodToKnow,
    required this.levyAdult,
    required this.levyChild,
    required this.style,
    required this.promise,
    required this.storyTitle,
    required this.rhythmTitle,
    this.leisure = 'Pool, spa, your terrace',
    this.deposit = 300,
    this.minNights = 2,
    this.offeredBy,
    this.placePhoto,
    this.sample = false,
  });

  final String id;
  final String name;
  final String place;
  final String country;

  /// A photograph of [place] itself, for where lodges are browsed by place.
  final String? placePhoto;
  final String tagline;

  /// What kind of place it is, in two or three words: "Safari lodge".
  final String style;

  /// One line on what full board means here, in this lodge's own terms.
  final String promise;

  /// The heading over [story], and over [dayRhythm].
  final String storyTitle;
  final String rhythmTitle;
  final String story;

  /// What a free morning or afternoon looks like here.
  final String leisure;
  final List<String> photos;
  final List<StaySeason> seasons;
  final List<Suite> suites;
  final List<Inclusion> included;
  final List<(String, String)> dayRhythm;
  final List<StayExperience> experiences;
  final List<StayExtra> extras;
  final List<StayOffer> offers;
  final List<(String, String)> goodToKnow;

  /// Conservation contribution per night, charged on top of the rate.
  final double levyAdult;
  final double levyChild;

  /// The part payment that can go with a request instead of the whole
  /// price; the balance is then due soon after the lodge confirms.
  final double deposit;
  final int minNights;
  final String? offeredBy;

  /// A design sample: shown with a "Preview" mark and never booked.
  final bool sample;

  /// The lowest per-person-sharing rate of the year, for "from".
  double get fromPrice => suites
      .where((s) => s.basis == RateBasis.perPerson)
      .expand((s) => s.rates.values)
      .fold(double.infinity, (a, b) => b < a ? b : a);

  StaySeason seasonOn(DateTime day) =>
      seasons.firstWhere((s) => s.covers(day), orElse: () => seasons.last);

  /// Whether [query] names this lodge or where it is.
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return [
      name,
      place,
      country,
      style,
    ].any((t) => t.toLowerCase().contains(q));
  }
}

/// Peak, High, Mid…: a name and the days of the year it covers, any year.
class StaySeason {
  const StaySeason(this.id, this.name, this.ranges, {this.green = false});

  final String id;
  final String name;

  /// (from month, from day, to month, to day); a range may cross New Year.
  final List<(int, int, int, int)> ranges;

  /// The quiet months the lodges discount (Stay 3, pay 2…).
  final bool green;

  bool covers(DateTime d) {
    final k = d.month * 100 + d.day;
    for (final (fm, fd, tm, td) in ranges) {
      final a = fm * 100 + fd, b = tm * 100 + td;
      if (a <= b ? (k >= a && k <= b) : (k >= a || k <= b)) return true;
    }
    return false;
  }
}

enum RateBasis { perPerson, perUnit }

class Suite {
  const Suite({
    required this.id,
    required this.name,
    required this.summary,
    required this.photo,
    required this.basis,
    required this.rates,
    required this.sleeps,
    required this.features,
    this.size,
    this.bed,
    this.maxAdults = 2,
    this.units,
    this.privileges = const [],
    this.photos = const [],
    this.amenities = const [],
  });

  final String id;
  final String name;
  final String summary;
  final String photo;
  final RateBasis basis;

  /// Season id → USD. Per person sharing per night, or per unit per night.
  final Map<String, double> rates;
  final int sleeps;
  final int maxAdults;
  final String? size;
  final String? bed;
  final int? units;
  final List<String> features;

  /// What this suite adds to the lodge's inclusions (a private vehicle…).
  final List<String> privileges;

  /// More photographs of the suite, after [photo].
  final List<String> photos;

  /// Everything in the suite, grouped: ("Bathroom", ["Rain shower", …]).
  final List<(String, List<String>)> amenities;

  List<String> get gallery => [
    photo,
    for (final p in photos)
      if (p != photo) p,
  ];

  /// The lowest nightly rate of the year.
  double get fromRate => rates.values.reduce((a, b) => a < b ? a : b);
}

class Inclusion {
  const Inclusion(this.icon, this.title, this.detail);
  final IconData icon;
  final String title;
  final String detail;
}

enum DaySlot { morning, afternoon, evening }

/// Something guests do at the lodge at no extra cost, chosen day by day.
class StayExperience {
  const StayExperience({
    required this.id,
    required this.title,
    required this.detail,
    required this.photo,
    required this.slots,
    required this.duration,
    this.minAge = 0,
    this.oncePerStay = false,
  });

  final String id;
  final String title;
  final String detail;
  final String photo;
  final Set<DaySlot> slots;
  final String duration;
  final int minAge;

  /// Included once (the Falls tour, the river cruise); more on request.
  final bool oncePerStay;
}

enum ExtraUnit { perStay, perPerson, perNight, perBooking }

/// Paid on top of the inclusive rate: a private vehicle, a helicopter…
class StayExtra {
  const StayExtra({
    required this.id,
    required this.title,
    required this.detail,
    required this.price,
    required this.unit,
    required this.icon,
    this.photo,
    this.maxCount = 1,
  });

  final String id;
  final String title;
  final String detail;
  final double price;
  final ExtraUnit unit;
  final IconData icon;
  final String? photo;

  /// How many can be added (private cruises: one per night…).
  final int maxCount;
}

enum OfferKind { payLess, honeymoon }

class StayOffer {
  const StayOffer({
    required this.id,
    required this.title,
    required this.detail,
    required this.kind,
    this.stay = 0,
    this.pay = 0,
    this.greenOnly = false,
    this.notPeak = false,
    this.perPersonOnly = true,
  });

  final String id;
  final String title;
  final String detail;
  final OfferKind kind;

  /// Stay [stay] nights, pay [pay].
  final int stay;
  final int pay;
  final bool greenOnly;
  final bool notPeak;
  final bool perPersonOnly;
}

/// Who is coming: adults, and each child's age (the lodges price by age).
class StayParty {
  const StayParty({this.adults = 2, this.childAges = const []});

  final int adults;
  final List<int> childAges;

  int get size => adults + childAges.length;
  int get youngest =>
      childAges.isEmpty ? 99 : childAges.reduce((a, b) => a < b ? a : b);

  StayParty copyWith({int? adults, List<int>? childAges}) => StayParty(
    adults: adults ?? this.adults,
    childAges: childAges ?? this.childAges,
  );
}

/// One night of the stay and what it costs.
class NightLine {
  const NightLine(this.date, this.season, this.amount);
  final DateTime date;
  final StaySeason season;
  final double amount;
}

/// The price of a suite for some nights and a party, worked out the way the
/// lodges' rate sheets say: children 0–5 free, 6–16 half, a lone adult pays
/// a 50% single supplement; the levy per head per night; the best offer the
/// dates qualify for, and the honeymoon offer on top when asked.
class StayQuote {
  StayQuote._({
    required this.nights,
    required this.offer,
    required this.offerSaving,
    required this.honeymoonSaving,
    required this.levy,
    required this.singleSupplement,
    required this.fits,
  });

  final List<NightLine> nights;
  final StayOffer? offer;
  final double offerSaving;
  final double honeymoonSaving;
  final double levy;
  final bool singleSupplement;

  /// False when the party is too big for the suite.
  final bool fits;

  double get rooms => nights.fold(0, (a, n) => a + n.amount);
  double get total => rooms - offerSaving - honeymoonSaving + levy;

  static StayQuote of(
    LuxStay stay,
    Suite suite,
    DateTime checkIn,
    int nightCount,
    StayParty party, {
    bool honeymoon = false,
  }) {
    final adultsPaying = party.adults;
    final halfChildren = party.childAges.where((a) => a >= 6 && a <= 16).length;
    final adultChildren = party.childAges.where((a) => a > 16).length;
    final single =
        suite.basis == RateBasis.perPerson &&
        party.adults == 1 &&
        halfChildren + adultChildren == 0;
    final fits =
        party.size <= suite.sleeps &&
        party.adults + adultChildren <= suite.maxAdults;

    final nights = <NightLine>[];
    for (var i = 0; i < nightCount; i++) {
      final d = DateTime(checkIn.year, checkIn.month, checkIn.day + i);
      final s = stay.seasonOn(d);
      final r = suite.rates[s.id] ?? 0;
      final amount = suite.basis == RateBasis.perUnit
          ? r
          : single
          ? r * 1.5
          : r * (adultsPaying + adultChildren) + r * 0.5 * halfChildren;
      nights.add(NightLine(d, s, amount));
    }

    // The best "stay N, pay M" the dates allow: the cheapest nights are free.
    StayOffer? best;
    var bestSaving = 0.0;
    for (final o in stay.offers.where((o) => o.kind == OfferKind.payLess)) {
      if (o.perPersonOnly && suite.basis != RateBasis.perPerson) continue;
      if (nightCount < o.stay) continue;
      if (o.greenOnly && !nights.every((n) => n.season.green)) continue;
      if (o.notPeak && nights.any((n) => n.season.id == 'peak')) continue;
      final free = (nightCount ~/ o.stay) * (o.stay - o.pay);
      final cheapest = [for (final n in nights) n.amount]..sort();
      final saving = cheapest.take(free).fold(0.0, (a, b) => a + b);
      if (saving > bestSaving) {
        best = o;
        bestSaving = saving;
      }
    }

    // Honeymoon: two adults on their own; one pays half, on what is left
    // after the offer, so a quarter of the suite comes off.
    var honey = 0.0;
    if (honeymoon &&
        stay.offers.any((o) => o.kind == OfferKind.honeymoon) &&
        suite.basis == RateBasis.perPerson &&
        party.adults == 2 &&
        party.childAges.isEmpty &&
        nightCount >= stay.minNights) {
      honey = (nights.fold(0.0, (a, n) => a + n.amount) - bestSaving) * 0.25;
    }

    final levy =
        nightCount *
        ((party.adults + adultChildren) * stay.levyAdult +
            (party.childAges.length - adultChildren) * stay.levyChild);

    return StayQuote._(
      nights: nights,
      offer: best,
      offerSaving: bestSaving,
      honeymoonSaving: honey,
      levy: levy,
      singleSupplement: single,
      fits: fits,
    );
  }
}

/// What the stay is for. A honeymoon can carry the lodge's offer; the others
/// tell the lodge what to prepare.
enum StayOccasion { none, honeymoon, anniversary, birthday, proposal, family }

/// What goes with the request: the whole price, or a deposit with the
/// balance due within [StayDraft.hoursToSettle] hours of the lodge
/// confirming. Either way the lodge confirms the dates before the stay is
/// the traveller's.
enum StayPayment { full, deposit }

/// A stay being put together, carried from one step of the booking path to
/// the next: dates, party, suite, occasion, each day, extras, how to pay.
class StayDraft {
  StayDraft({
    required this.stay,
    required this.suite,
    required this.checkIn,
    required this.nights,
    required this.party,
    this.occasion = StayOccasion.none,
    this.note = '',
    this.payment = StayPayment.deposit,
    StayPlan? plan,
  }) : plan = plan ?? StayPlan();

  final LuxStay stay;
  final Suite suite;
  final DateTime checkIn;
  final int nights;
  final StayParty party;
  StayOccasion occasion;

  /// Anything the lodge should know (a diet, a surprise).
  String note;
  StayPayment payment;
  final StayPlan plan;

  DateTime get checkOut =>
      DateTime(checkIn.year, checkIn.month, checkIn.day + nights);

  /// The lodge's honeymoon offer: two adults on their own, in a suite
  /// priced per person.
  bool get honeymoonEligible =>
      stay.offers.any((o) => o.kind == OfferKind.honeymoon) &&
      party.adults == 2 &&
      party.childAges.isEmpty &&
      suite.basis == RateBasis.perPerson &&
      nights >= stay.minNights;

  StayQuote get quote => StayQuote.of(
    stay,
    suite,
    checkIn,
    nights,
    party,
    honeymoon: occasion == StayOccasion.honeymoon,
  );

  double get extras => plan.extrasTotal(stay, party, nights);
  double get total => quote.total + extras;

  /// The parts of [day] there is time for: arrival has the afternoon and
  /// evening, departure the morning, the days between all three.
  List<DaySlot> slotsOn(int day) => day == 0
      ? const [DaySlot.afternoon, DaySlot.evening]
      : day == nights
      ? const [DaySlot.morning]
      : DaySlot.values;

  /// Whether the party may do [e] at all (its youngest is old enough).
  bool allows(StayExperience e) => e.minAge == 0 || party.youngest >= e.minAge;

  /// Fills every part of the stay still at leisure with something the rate
  /// includes, spread over the dates: nothing twice in a day, nothing
  /// repeated while something else is untried, the once-per-stay ones once.
  /// What the traveller chose by hand is kept; what an earlier touch placed
  /// is dealt again, differently for each [turn]. Returns how many it placed.
  int magicTouch({int turn = 0}) {
    plan.placed
      ..forEach(plan.picks.remove)
      ..clear();
    final used = <String, int>{};
    for (final id in plan.picks.values) {
      used[id] = (used[id] ?? 0) + 1;
    }
    final all = stay.experiences;
    for (var day = 0; day <= nights; day++) {
      for (final slot in slotsOn(day)) {
        if (plan.picks.containsKey((day, slot))) continue;
        final today = {for (final s in DaySlot.values) ?plan.picks[(day, s)]};
        final options = [
          for (var i = 0; i < all.length; i++)
            if (all[i].slots.contains(slot) &&
                allows(all[i]) &&
                !today.contains(all[i].id) &&
                !(all[i].oncePerStay && (used[all[i].id] ?? 0) > 0))
              i,
        ];
        if (options.isEmpty) continue;
        int rank(int i) => (i + turn) % all.length;
        options.sort((a, b) {
          final least = (used[all[a].id] ?? 0).compareTo(used[all[b].id] ?? 0);
          if (least != 0) return least;
          // The ones a stay has only once are what people come for.
          final once =
              (all[b].oncePerStay ? 1 : 0) - (all[a].oncePerStay ? 1 : 0);
          return once != 0 ? once : rank(a).compareTo(rank(b));
        });
        final id = all[options.first].id;
        plan.picks[(day, slot)] = id;
        plan.placed.add((day, slot));
        used[id] = (used[id] ?? 0) + 1;
      }
    }
    return plan.placed.length;
  }

  /// How long there is to pay a deposit's balance once the lodge confirms.
  static const hoursToSettle = 24;

  /// What is paid with the request: everything, or the deposit.
  double get dueWithRequest => payment == StayPayment.full
      ? total
      : (stay.deposit < total ? stay.deposit : total);

  /// What a deposit leaves, due within [hoursToSettle] hours of the lodge
  /// confirming; nothing when the request was paid in full.
  double get balance => total - dueWithRequest;
}

/// What the traveller chose for each day, and the extras they added.
class StayPlan {
  StayPlan();

  /// (day index, slot) → experience id; absent = at leisure.
  final Map<(int, DaySlot), String> picks = {};

  /// The picks "Magic touch" made, as opposed to the traveller's own.
  final Set<(int, DaySlot)> placed = {};

  /// Extra id → how many.
  final Map<String, int> extras = {};

  double extrasTotal(LuxStay stay, StayParty party, int nights) {
    var t = 0.0;
    for (final e in stay.extras) {
      final n = extras[e.id] ?? 0;
      if (n == 0) continue;
      t +=
          n *
          switch (e.unit) {
            ExtraUnit.perStay || ExtraUnit.perBooking => e.price,
            ExtraUnit.perPerson => e.price * party.size,
            ExtraUnit.perNight => e.price * nights,
          };
    }
    return t;
  }
}
