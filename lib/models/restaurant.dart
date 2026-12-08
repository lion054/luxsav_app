import 'package:luxsav_companion/models/cuisine_photo.dart';

/// A dish or drink on a restaurant's menu, as the portal records it.
class MenuDish {
  const MenuDish({
    required this.name,
    this.description,
    this.course,
    this.price,
    this.dietary = const [],
  });

  final String name;
  final String? description;

  /// starter, main, dessert, drink, side.
  final String? course;
  final double? price;
  final List<String> dietary;

  factory MenuDish.fromJson(Map<String, dynamic> j) => MenuDish(
    name: (j['name'] as String? ?? '').trim(),
    description: Restaurant._clean(j['description']),
    course: Restaurant._clean(j['course']),
    price: (j['price'] as num?)?.toDouble(),
    dietary: [for (final d in (j['dietary'] as List? ?? const [])) '$d'],
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'description': description,
    'course': course,
    'price': price,
    'dietary': dietary,
  };
}

/// Somewhere to eat at a destination: one of LuxSav's own restaurants (from
/// the portal, cuisine, price, hours and website read out of its description),
/// or a restaurant or café OpenStreetMap knows nearby ([isOpenData]). Not
/// bookable here: guests see its photos, menu and hours, find their way there,
/// and plans suggest it for a meal.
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
    this.hoursText,
    this.hoursByDay,
    this.lat,
    this.lng,
    this.phone,
    this.whatsapp,
    this.email,
    this.instagram,
    this.menuUrl,
    this.image,
    this.logo,
    this.gallery = const [],
    this.menuImages = const [],
    this.menu = const [],
    this.dietary = const [],
    this.priceBand,
    this.delivery = false,
    this.takeaway = false,
    this.outdoor = false,
    this.source = 'own',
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

  /// What the portal says of the hours when it can't give one opening and
  /// closing time ("varies by day", or OpenStreetMap's own words).
  final String? hoursText;

  /// "mon" … "sun" to "08:00-22:00", or null on a day it is shut. Null when
  /// only [opens] and [closes] (or nothing) are known.
  final Map<String, String?>? hoursByDay;

  final double? lat;
  final double? lng;
  final String? phone;
  final String? whatsapp;
  final String? email;
  final String? instagram;

  /// A page with the menu, when the restaurant has one online.
  final String? menuUrl;

  /// Cover photo, then the rest; [logo] stands in when there is no photo.
  final String? image;
  final String? logo;
  final List<String> gallery;

  /// Photos of the printed menu. Menus and prices may have changed since.
  final List<String> menuImages;
  final List<MenuDish> menu;
  final List<String> dietary;

  /// 1–4, "\$" to "\$\$\$\$".
  final int? priceBand;
  final bool delivery;
  final bool takeaway;
  final bool outdoor;

  /// "own" (the company's) or "openstreetmap".
  final String source;

  bool get isOpenData => source == 'openstreetmap';

  /// Every photo, cover first, without repeats.
  List<String> get photos => {?image, ...gallery}.toList();

  /// A photo of the kind of food it serves, for when it has none of its own.
  CuisinePhoto get cuisinePhoto => CuisinePhoto.of(cuisine, name: name);

  /// What a card shows on top: its own photo, else a typical dish.
  String cardImage({int width = 600}) =>
      photos.firstOrNull ?? cuisinePhoto.url(width: width);

  String? get hours =>
      opens != null &&
          closes != null &&
          (hoursText == null || hoursText!.contains('–'))
      ? '$opens–$closes'
      : hoursText;

  static const weekdays = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

  /// The hours on [day] ("08:00-22:00"), null when shut, or the usual
  /// opening and closing when the days aren't known apart.
  String? hoursOn(DateTime day) {
    final byDay = hoursByDay;
    if (byDay != null) return byDay[weekdays[day.weekday - 1]];
    return opens != null && closes != null ? '$opens-$closes' : null;
  }

  /// Whether it opens at all on [day]; true when that isn't known.
  bool opensOn(DateTime day) {
    final byDay = hoursByDay;
    return byDay == null || byDay[weekdays[day.weekday - 1]] != null;
  }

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
        hoursText: _clean(j['hours']),
        hoursByDay: j['hours_by_day'] is Map
            ? {
                for (final e in (j['hours_by_day'] as Map).entries)
                  '${e.key}': _clean(e.value),
              }
            : null,
        lat: (j['lat'] as num?)?.toDouble(),
        lng: (j['lng'] as num?)?.toDouble(),
        phone: _clean(j['phone']),
        whatsapp: _clean(j['whatsapp']),
        email: _clean(j['email']),
        instagram: _clean(j['instagram']),
        menuUrl: _clean(j['menu_url']),
        image: _clean(j['image']),
        logo: _clean(j['logo']),
        gallery: _strings(j['gallery']),
        menuImages: _strings(j['menu_images']),
        menu: [
          for (final m in (j['menu'] as List? ?? const []))
            if (m is Map<String, dynamic> && (m['name'] ?? '') != '')
              MenuDish.fromJson(m),
        ],
        dietary: _strings(j['dietary']),
        priceBand: (j['price_band'] as num?)?.toInt(),
        delivery: j['delivery'] == true,
        takeaway: j['takeaway'] == true,
        outdoor: j['outdoor'] == true,
        source: _clean(j['source']) ?? 'own',
      );

  static List<String> _strings(Object? v) => [
    for (final x in (v as List? ?? const []))
      if (x is String && x.trim().isNotEmpty) x.trim(),
  ];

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
    'hours': hoursText,
    'hours_by_day': hoursByDay,
    'lat': lat,
    'lng': lng,
    'phone': phone,
    'whatsapp': whatsapp,
    'email': email,
    'instagram': instagram,
    'menu_url': menuUrl,
    'image': image,
    'logo': logo,
    'gallery': gallery,
    'menu_images': menuImages,
    'menu': [for (final m in menu) m.toJson()],
    'dietary': dietary,
    'price_band': priceBand,
    'delivery': delivery,
    'takeaway': takeaway,
    'outdoor': outdoor,
    'source': source,
  };

  static String? _clean(Object? v) {
    final s = (v as String?)?.trim();
    return s == null || s.isEmpty ? null : s;
  }
}
