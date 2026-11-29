/// A restaurant LuxSav recommends at a destination, from the portal's
/// restaurants (cuisine, price, hours and website already read out of the
/// portal's description text). Not bookable here: it is somewhere to eat.
class Restaurant {
  const Restaurant({
    required this.id,
    required this.name,
    required this.destinationId,
    this.summary = '',
    this.cuisine,
    this.priceText,
    this.priceEstimate,
    this.opens,
    this.closes,
    this.url,
    this.offeredBy,
    this.isPartner = false,
  });

  final int id;
  final String name;
  final int destinationId;
  final String summary;
  final String? cuisine;

  /// As the portal writes it, in whatever currency it quotes ("ZAR 90 per person").
  final String? priceText;

  /// A per-person figure in US dollars, when the price was quoted in dollars.
  final double? priceEstimate;

  /// "HH:mm", 24 hour.
  final String? opens;
  final String? closes;
  final String? url;
  final String? offeredBy;
  final bool isPartner;

  String? get hours =>
      opens != null && closes != null ? '$opens–$closes' : null;

  static int? _minutes(String? hhmm) {
    if (hhmm == null) return null;
    final p = hhmm.split(':');
    if (p.length != 2) return null;
    final h = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    return h == null || m == null ? null : h * 60 + m;
  }

  int? get opensMinutes => _minutes(opens);
  int? get closesMinutes => _minutes(closes);

  /// Whether the doors are open at [minutes] after midnight. Unknown hours
  /// count as open. Hours past midnight (18:00–01:00) are handled.
  bool isOpenAt(int minutes) {
    final o = opensMinutes;
    final c = closesMinutes;
    if (o == null || c == null) return true;
    return c > o ? minutes >= o && minutes < c : minutes >= o || minutes < c;
  }

  /// Open for at least part of [fromMinutes]–[toMinutes].
  bool isOpenDuring(int fromMinutes, int toMinutes) {
    for (var m = fromMinutes; m <= toMinutes; m += 30) {
      if (isOpenAt(m)) return true;
    }
    return false;
  }

  /// A short line for a card: "Chinese · US$23 per person".
  String get subtitle => [?cuisine, ?priceText].join(' · ');

  factory Restaurant.fromJson(Map<String, dynamic> j, int destinationId) =>
      Restaurant(
        id: (j['id'] as num).toInt(),
        name: (j['name'] as String).trim(),
        destinationId: destinationId,
        summary: (j['summary'] as String? ?? '').trim(),
        cuisine: _clean(j['cuisine']),
        priceText: _clean(j['price_text']),
        priceEstimate: (j['price_estimate'] as num?)?.toDouble(),
        opens: _clean(j['opens']),
        closes: _clean(j['closes']),
        url: _clean(j['url']),
        offeredBy: _clean(j['offered_by']),
        isPartner: j['is_partner'] == true,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'summary': summary,
    'cuisine': cuisine,
    'price_text': priceText,
    'price_estimate': priceEstimate,
    'opens': opens,
    'closes': closes,
    'url': url,
    'offered_by': offeredBy,
    'is_partner': isPartner,
  };

  static String? _clean(Object? v) {
    final s = (v as String?)?.trim();
    return s == null || s.isEmpty ? null : s;
  }
}
