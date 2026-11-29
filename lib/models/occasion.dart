/// A date worth marking in a country: a public holiday or a major festival.
///
/// Fixed dates (`year` null) repeat every year — Christmas, a national day.
/// Movable ones (Eid, Chinese New Year, Diwali) don't fall on the same date
/// each year, so they're curated for one specific year in
/// `assets/fixtures/occasions.json` and need updating when that year passes,
/// the same upkeep `country_facts.json` already needs.
class Occasion {
  final String name;
  final int month;
  final int day;

  /// Set only for a movable occasion, curated for that one year.
  final int? year;

  const Occasion({
    required this.name,
    required this.month,
    required this.day,
    this.year,
  });

  bool get isMovable => year != null;

  /// The next time this occasion falls on or after [from]: this year (or next,
  /// if it's already passed) for a fixed date; its curated date for a movable
  /// one, or null once that year is behind us.
  DateTime? nextOn(DateTime from) {
    final today = DateTime(from.year, from.month, from.day);
    if (isMovable) {
      final d = DateTime(year!, month, day);
      return d.isBefore(today) ? null : d;
    }
    final thisYear = DateTime(from.year, month, day);
    return thisYear.isBefore(today)
        ? DateTime(from.year + 1, month, day)
        : thisYear;
  }
}
