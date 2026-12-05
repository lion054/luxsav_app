import 'package:luxsav_companion/config/app_config.dart';
import 'package:luxsav_companion/models/geo.dart';

/// A club a traveller can visit for a day pass or join as a member.
///
/// Nothing here is hard-coded as real inventory. Seed data is behind the
/// `CLUBS_SEED_ENABLED` environment constant and clearly marked as placeholders
/// until the portal supplies club data.
class Club {
  const Club({
    required this.id,
    required this.name,
    required this.place,
    required this.type,
    required this.visitorPolicy,
    this.dayPassPrice,
    required this.membershipTiers,
    this.joiningFee,
    required this.requirements,
    required this.contact,
    required this.applyRoute,
    this.location,
    this.image,
  });

  final String id;
  final String name;

  /// The town/city the club is in (e.g. "Harare").
  final String place;

  /// e.g. "Boating club", "Golf club", "Tennis club", "Nightclub".
  final String type;

  /// e.g. "Visitors welcome", "Members and guests only", "18+, cover at the door".
  final String visitorPolicy;

  /// Price for a one-day pass, in US dollars. Null when a pass isn't sold.
  final double? dayPassPrice;

  /// Named membership tiers with prices, e.g. "Full: US\$400/yr".
  final List<String> membershipTiers;

  /// One-off joining fee. Null when none.
  final double? joiningFee;

  /// Documents needed to join, e.g. "Passport or national ID".
  final String requirements;

  /// Phone / email / website, " · "-joined.
  final String contact;

  /// Deep link or contact for applying / enquiring.
  final String applyRoute;
  final GeoPoint? location;
  final String? image;

  /// Straight-line distance from [from], in km.
  double? distanceKm(GeoPoint? from) {
    if (from == null || location == null) return null;
    return from.distanceKm(location!);
  }
}

/// Seed data used only in design builds and tests (no server configured), or
/// when `CLUBS_SEED_ENABLED=true` is passed. A build that talks to the portal
/// never shows it: those clubs and their apply links are placeholders.
class ClubSeed {
  ClubSeed._();

  static bool get enabled =>
      const bool.fromEnvironment('CLUBS_SEED_ENABLED') ||
      AppConfig.apiBase.isEmpty;

  static List<Club> all() => [
    Club(
      id: 'club-boating',
      name: 'Harare Boating Club',
      place: 'Harare',
      type: 'Boating club',
      visitorPolicy: 'Visitors welcome',
      dayPassPrice: 15,
      membershipTiers: ['Full: US\$400/yr', 'Social: US\$150/yr'],
      joiningFee: 100,
      requirements: 'Passport or national ID',
      contact: 'boating@club.co.zw · +263 4 700 000',
      applyRoute: 'https://example.com/apply/harare-boating',
      location: const GeoPoint(-17.8292, 31.0522),
      image: null,
    ),
    Club(
      id: 'club-golf',
      name: 'Harare Golf Club',
      place: 'Harare',
      type: 'Golf club',
      visitorPolicy: 'Members and guests only',
      dayPassPrice: 30,
      membershipTiers: ['Full: US\$700/yr', 'Weekday: US\$300/yr'],
      joiningFee: 200,
      requirements: 'Proposer and seconder, ID',
      contact: 'proshop@hararegolf.co.zw · +263 4 700 001',
      applyRoute: 'https://example.com/apply/harare-golf',
      location: const GeoPoint(-17.8050, 31.0400),
      image: null,
    ),
    Club(
      id: 'club-tennis',
      name: 'Harare Tennis Club',
      place: 'Harare',
      type: 'Tennis club',
      visitorPolicy: 'Visitors welcome',
      dayPassPrice: 10,
      membershipTiers: ['Full: US\$200/yr'],
      joiningFee: 50,
      requirements: 'ID',
      contact: 'tennis@club.co.zw · +263 4 700 002',
      applyRoute: 'https://example.com/apply/harare-tennis',
      location: const GeoPoint(-17.8150, 31.0450),
      image: null,
    ),
    Club(
      id: 'club-leos',
      name: "Leo's Nightclub",
      place: 'Harare',
      type: 'Nightclub',
      visitorPolicy: '18+, cover at the door',
      dayPassPrice: null,
      membershipTiers: [],
      joiningFee: null,
      requirements: 'ID, 18+',
      contact: 'info@leos.co.zw · +263 4 700 003',
      applyRoute: 'https://example.com/apply/leos',
      location: const GeoPoint(-17.8200, 31.0500),
      image: null,
    ),
  ];
}
