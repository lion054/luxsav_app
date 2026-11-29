import 'dart:convert';

import 'package:luxsav_companion/data/catalogue.dart';

/// Planning details for one service that the luxsav.com snapshot doesn't have.
class ServiceExtras {
  final DaySlot slot;
  final int startMinutes;
  final int? minAge;
  final int minPax;
  final int maxPax;
  final Thrill thrill;
  final List<ServiceStage> stages;
  final List<RoomType>? rooms;
  final BoardBasis? board;
  final int? nights;
  final List<PackageDay> itinerary;

  const ServiceExtras({
    required this.slot,
    required this.startMinutes,
    required this.minAge,
    required this.minPax,
    required this.maxPax,
    required this.thrill,
    required this.stages,
    required this.rooms,
    this.board,
    this.nights,
    this.itinerary = const [],
  });
}

/// Dummy planning data for the template.
///
/// The snapshot has no time of day, age limits or group limits (every activity
/// is "1–20 people"), so those come from two places: keyword rules below that
/// cover the whole catalogue, and `assets/fixtures/service_overlay.json`, which
/// overrides individual services and holds the hand-written activity stages.
/// Live data replaces both.
class ServiceOverlay {
  ServiceOverlay._(this._entries);

  final Map<String, Map<String, dynamic>> _entries;

  factory ServiceOverlay.parse(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    final services = (json['services'] as Map<String, dynamic>? ?? const {});
    return ServiceOverlay._({
      for (final e in services.entries) e.key: e.value as Map<String, dynamic>,
    });
  }

  static const _morning = 8 * 60;
  static const _afternoon = 13 * 60 + 30;
  static const _fullDay = 7 * 60;

  /// A day trip of this many hours or more takes the whole day.
  static const fullDayFromHours = 7;

  static final _eveningWords = RegExp(
    r'sunset|sundowner|night|dhow',
    caseSensitive: false,
  );
  static final _afternoonWords = RegExp(
    r'sightseeing|cultural|historical|aquarium|museum|gallery|gardens|'
    r'entertainment|food|culinary|wine|library|sculpture',
    caseSensitive: false,
  );

  /// (name pattern, youngest age, thrill). First match wins.
  static final _rules = <(RegExp, int?, Thrill)>[
    (RegExp(r'swing', caseSensitive: false), 14, Thrill.thrill),
    (
      RegExp(r'zipline|flying fox|skyline', caseSensitive: false),
      12,
      Thrill.thrill,
    ),
    (
      RegExp(r'rafting|kayaking|bugging', caseSensitive: false),
      12,
      Thrill.thrill,
    ),
    (RegExp(r'shark cage', caseSensitive: false), 12, Thrill.thrill),
    (RegExp(r'scuba', caseSensitive: false), 12, Thrill.moderate),
    (RegExp(r'deep sea fishing', caseSensitive: false), 12, Thrill.moderate),
    (RegExp(r'helicopter', caseSensitive: false), 2, Thrill.moderate),
    (RegExp(r'canopy|high ropes', caseSensitive: false), 8, Thrill.moderate),
    (RegExp(r'horseback', caseSensitive: false), 8, Thrill.moderate),
    (RegExp(r'ski dubai', caseSensitive: false), 4, Thrill.moderate),
    (RegExp(r'desert safari', caseSensitive: false), 4, Thrill.moderate),
    (RegExp(r'elephant', caseSensitive: false), 4, Thrill.easy),
  ];

  ServiceExtras resolve({
    required String id,
    required ServiceCategory category,
    required String subtype,
    required String name,
    required String type,
    required int? hours,
    int? minPax,
    int? maxPax,
  }) {
    final e = _entries[id] ?? const <String, dynamic>{};
    final isExperience =
        category == ServiceCategory.activity ||
        category == ServiceCategory.package;

    final slot = e['slot'] != null
        ? DaySlot.values.byName(e['slot'])
        : _slot(name, type, hours, isExperience);
    final rule = isExperience
        ? _rules.where((r) => r.$1.hasMatch(name)).firstOrNull
        : null;

    return ServiceExtras(
      slot: slot,
      startMinutes: e['start'] != null
          ? _minutes(e['start'])
          : _startFor(slot, '$name $type'),
      minAge: e.containsKey('min_age') ? e['min_age'] : rule?.$2,
      minPax: e['min_pax'] ?? minPax ?? 1,
      maxPax: e['max_pax'] ?? maxPax ?? 20,
      thrill: e['thrill'] != null
          ? Thrill.values.byName(e['thrill'])
          : rule?.$3 ?? Thrill.easy,
      stages: [
        for (final s in (e['stages'] as List? ?? const []))
          ServiceStage(s['at'], s['title'], s['detail'] ?? ''),
      ],
      rooms: e['rooms'] == null
          ? null
          : [
              for (final r in e['rooms'])
                RoomType(r['name'], (r['price'] as num).toDouble()),
            ],
      // Packages are all-inclusive unless the overlay says otherwise.
      board: e['board'] != null
          ? _board(e['board'])
          : category == ServiceCategory.package
          ? BoardBasis.fullBoard
          : null,
      nights: e['nights'] as int?,
      itinerary: [
        for (final d in (e['itinerary'] as List? ?? const []))
          PackageDay(
            day: d['day'],
            title: d['title'],
            stops: [
              for (final st in d['stops'])
                PackageStop(
                  atMinutes: _minutes(st['at']),
                  title: st['title'],
                  detail: st['detail'] ?? '',
                  kind: StopKind.values.byName(st['kind'] ?? 'activity'),
                  serviceId: st['service'],
                ),
            ],
          ),
      ],
    );
  }

  static BoardBasis _board(String name) => switch (name) {
    'half_board' => BoardBasis.halfBoard,
    'bed_and_breakfast' => BoardBasis.bedAndBreakfast,
    _ => BoardBasis.fullBoard,
  };

  static DaySlot _slot(String name, String type, int? hours, bool experience) {
    if (!experience) return DaySlot.morning;
    final text = '$name $type';
    if (_eveningWords.hasMatch(text)) return DaySlot.evening;
    if ((hours ?? 0) >= fullDayFromHours) return DaySlot.fullDay;
    if (_afternoonWords.hasMatch(text)) return DaySlot.afternoon;
    return DaySlot.morning;
  }

  static int _startFor(DaySlot slot, String text) => switch (slot) {
    DaySlot.morning => _morning,
    DaySlot.afternoon => _afternoon,
    DaySlot.evening =>
      RegExp(r'night|nightlife', caseSensitive: false).hasMatch(text)
          ? 19 * 60
          : 16 * 60 + 30,
    DaySlot.fullDay => _fullDay,
  };

  static int _minutes(String hhmm) {
    final p = hhmm.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  /// "08:00" for 480 minutes after midnight.
  static String clock(int minutes) {
    final m = minutes % (24 * 60);
    return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
  }
}
