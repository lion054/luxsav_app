import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/logic/controllers/plan_controller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/plan/plan_texts.dart';
import 'package:luxsav_companion/models/itinerary.dart';
import 'package:luxsav_companion/services/near_you_service.dart';
import 'package:luxsav_companion/services/plan_fit.dart';
import 'package:luxsav_companion/services/pricing_service.dart';

/// What Tanova answered, and whether it changed the plan.
class TanovaReply {
  const TanovaReply(this.text, {this.changed = false});
  final String text;
  final bool changed;
}

/// A stand-in for Tanova's language understanding, so the chat can act on a
/// plan in the template: "add the zipline to day 3", "remove the helicopter",
/// "trim to my budget", "how much is it?". It matches a few phrasings with
/// plain patterns; the live Tanova replaces it. Replies are English only.
class TanovaIntents {
  TanovaIntents._();

  /// What it says when it did not understand: the chat then asks the
  /// concierge instead.
  static const help = _help;

  static const _help =
      'I can add or remove things ("add the sundowner cruise to day 2 evening", '
      '"remove the helicopter"), add or remove a day, trim to your budget, '
      're-plan the rest, and tell you the cost. For a day out, try “something indoors”, '
      '“I only have 3 hours” or “make it cheaper”. What would you like?';

  static const _stop = {
    'the',
    'a',
    'an',
    'to',
    'on',
    'my',
    'plan',
    'trip',
    'please',
    'in',
    'for',
    'day',
    'morning',
    'afternoon',
    'evening',
    'add',
    'remove',
    'delete',
    'put',
    'include',
    'drop',
    'cancel',
    'and',
    'of',
    'it',
    'me',
    'us',
    'some',
  };

  static TanovaReply handle(PlanController c, String input) {
    final text = input.trim().toLowerCase();
    if (text.isEmpty) return const TanovaReply(_help);

    if (!c.editable &&
        RegExp(r'\b(add|remove|delete|trim|re-?plan)\b').hasMatch(text)) {
      return const TanovaReply(
        'That trip has finished, so I can’t change it. I can still answer questions about it.',
      );
    }

    // Days
    if (RegExp(r'\b(add|another|extra)\b.*\bday\b').hasMatch(text) &&
        !RegExp(r'day\s*\d').hasMatch(text) &&
        !_hasServiceWords(text, c.plan.destination)) {
      c.addDay();
      return TanovaReply(
        'Added a day. The trip is now ${c.plan.dayCount} days, and I extended your stay to match.',
        changed: true,
      );
    }
    final removeDay = RegExp(
      r'\b(remove|delete|drop)\b.*\bday\s*(\d+)',
    ).firstMatch(text);
    if (removeDay != null) {
      final n = int.parse(removeDay.group(2)!);
      if (n < 1 || n > c.plan.dayCount) {
        return TanovaReply('You only have ${c.plan.dayCount} days.');
      }
      if (c.plan.dayCount == 1) {
        return const TanovaReply('A trip needs at least one day.');
      }
      c.removeDay(n - 1);
      return TanovaReply(
        'Removed Day $n. Its activities are in your unscheduled ideas.',
        changed: true,
      );
    }

    // A day out: "something indoors", "I only have 3 hours", "make it cheaper".
    if (_isDayOut(c.plan)) {
      final reply = _dayOut(c, text);
      if (reply != null) return reply;
    }

    // Budget and re-planning
    if (RegExp(
      r'\b(trim|cheaper|cheap|budget|expensive|afford|cut costs?)\b',
    ).hasMatch(text)) {
      final budget = c.plan.budget;
      if (budget == null) {
        return const TanovaReply(
          'You haven’t set a budget yet. Tap the pencil on the budget card and I’ll keep to it.',
        );
      }
      if (c.quote.total <= budget) {
        return TanovaReply(
          'You’re within budget: ${ServiceLabels.money(c.quote.total)} of ${ServiceLabels.money(budget)}.',
        );
      }
      c.trimToBudget();
      final over = c.quote.total > budget;
      return TanovaReply(
        over
            ? 'I removed what I could, but it’s still ${ServiceLabels.money(c.quote.total - budget)} over. Locked activities stay.'
            : 'Done. I dropped the dearest activities and it’s now ${ServiceLabels.money(c.quote.total)}, within your ${ServiceLabels.money(budget)}.',
        changed: true,
      );
    }
    if (RegExp(
      r're-?plan|shuffle|surprise|start again|something different',
    ).hasMatch(text)) {
      c.replan();
      return TanovaReply(
        c.hasLocked
            ? 'Re-planned everything except what you locked.'
            : 'Re-planned. Lock anything you love and I’ll keep it next time.',
        changed: true,
      );
    }

    // Questions
    if (RegExp(r'how much|total|cost|price|per person').hasMatch(text) &&
        !RegExp(r'\b(add|remove)\b').hasMatch(text)) {
      final q = c.quote;
      return TanovaReply(
        '${ServiceLabels.money(q.total)} in total, ${ServiceLabels.money(q.perPerson)} per person. '
        'Activities ${ServiceLabels.money(q.byKind(QuoteKind.activity))}, '
        'stay ${ServiceLabels.money(q.byKind(QuoteKind.stay))}'
        '${q.byKind(QuoteKind.transport) > 0 ? ', transport ${ServiceLabels.money(q.byKind(QuoteKind.transport))}' : ''}.',
      );
    }
    final who = RegExp(
      r"who('s| is| are)?\s+(going|doing|on|coming)\s+(.*)",
    ).firstMatch(text);
    if (who != null) {
      final item = _findItem(c.plan, who.group(3)!);
      if (item == null) {
        return const TanovaReply('I couldn’t find that in your plan.');
      }
      return TanovaReply(
        '${item.service.name}: ${PlanTexts.going(c.plan, item)}.',
      );
    }

    // Remove something
    final remove = RegExp(
      r'\b(remove|delete|drop|cancel|take out|get rid of)\b(.*)',
    ).firstMatch(text);
    if (remove != null) {
      final item = _findItem(c.plan, remove.group(2)!);
      if (item == null) {
        return const TanovaReply('I couldn’t find that in your plan.');
      }
      c.removeItem(item.id);
      return TanovaReply(
        'Removed ${item.service.name}. The plan is now ${ServiceLabels.money(c.quote.total)}. Undo is in the editor if you change your mind.',
        changed: true,
      );
    }

    // Add something
    final add = RegExp(
      r'\b(add|include|put|book|squeeze in)\b(.*)',
    ).firstMatch(text);
    if (add != null) return _add(c, add.group(2)!);

    return const TanovaReply(_help);
  }

  /// One day, no stay: a day out rather than a trip.
  static bool _isDayOut(TripPlan p) => p.dayCount == 1 && p.stays.isEmpty;

  static TanovaReply? _dayOut(PlanController c, String text) {
    final plan = c.plan;
    final items = plan.days.first.sorted;

    // Indoors: swap every outdoor stop that isn't locked.
    if (RegExp(
      r'\b(indoors?|inside|under cover|raining|rainy|rain|wet)\b',
    ).hasMatch(text)) {
      final swaps = <String>[];
      for (final i in items) {
        if (i.locked || NearYouService.isIndoor(i.service)) continue;
        final taken = {for (final x in c.plan.allItems) x.service.id};
        final alt =
            Catalogue.services(
                category: ServiceCategory.activity,
                destinationId: plan.destination.id,
              ).where((s) {
                return !taken.contains(s.id) &&
                    NearYouService.isIndoor(s) &&
                    TanovaPlanner.fits(s, plan.party) &&
                    s.hours > 0;
              }).toList()
              ..sort((a, b) => a.name.compareTo(b.name));
        if (alt.isEmpty) continue;
        c.swapItem(i.id, alt.first, keepTime: true);
        swaps.add('${i.service.name} for ${alt.first.name}');
      }
      if (swaps.isEmpty) {
        final anyOutdoor = items.any(
          (i) => !i.locked && !NearYouService.isIndoor(i.service),
        );
        return TanovaReply(
          anyOutdoor
              ? 'I couldn’t find an indoor option that fits.'
              : 'There’s nothing outdoors left to swap. Everything is already indoors or locked.',
        );
      }
      return TanovaReply(
        'Swapped ${swaps.join(', ')}. Undo is in the editor if you prefer the original.',
        changed: true,
      );
    }

    // "I have 3 hours": keep only what fits, dropping the last things first.
    final hours = RegExp(
      r'\b(?:have|only|got|just|within|under|in)\s+(?:about\s+|around\s+)?(\d+(?:\.\d+)?)\s*(?:hours?|hrs?|h)\b',
    ).firstMatch(text);
    if (hours != null && !RegExp(r'\b(add|remove)\b').hasMatch(text)) {
      final limit = (double.parse(hours.group(1)!) * 60).round();
      var used = 0;
      final keep = <String>{};
      final dropped = <String>[];
      for (final i in items) {
        final len = i.service.hours * 60;
        if (i.locked || used + len <= limit) {
          keep.add(i.id);
          used += len;
        } else {
          dropped.add(i.service.name);
        }
      }
      if (dropped.isEmpty) {
        return TanovaReply('Your day already fits in ${hours.group(1)} hours.');
      }
      for (final i in items) {
        if (!keep.contains(i.id)) c.removeItem(i.id);
      }
      return TanovaReply(
        'Kept what fits in ${hours.group(1)} hours and dropped ${dropped.join(', ')}.',
        changed: true,
      );
    }

    // "Cheaper" with no budget set: let the dearest stop go.
    if (RegExp(r'\b(cheaper|cheap|expensive|save money)\b').hasMatch(text) &&
        plan.budget == null) {
      final open = [
        for (final i in items)
          if (!i.locked) i,
      ];
      if (open.length < 2) {
        return const TanovaReply(
          'There’s only one thing left to cut. Tell me a budget and I’ll keep to it.',
        );
      }
      final dearest = open.reduce(
        (a, b) => c.quote.forItem(a.id) >= c.quote.forItem(b.id) ? a : b,
      );
      final saved = c.quote.forItem(dearest.id);
      c.removeItem(dearest.id);
      return TanovaReply(
        'Dropped ${dearest.service.name}, saving ${ServiceLabels.money(saved)}.',
        changed: true,
      );
    }
    return null;
  }

  static bool _hasServiceWords(String text, Destination d) =>
      _findService(d, text) != null;

  static List<String> _words(String q) => [
    for (final w in q.split(RegExp(r'[^a-z0-9]+')))
      if (w.length > 2 && !_stop.contains(w)) w,
  ];

  static ServiceItem? _findService(Destination d, String q) {
    final words = _words(q);
    if (words.isEmpty) return null;
    final pool = Catalogue.services(destinationId: d.id).where(
      (s) =>
          s.category == ServiceCategory.activity ||
          (s.category == ServiceCategory.transport &&
              s.subtype != 'route_transfers'),
    );
    ServiceItem? best;
    var bestScore = 0;
    for (final s in pool) {
      final name = '${s.name} ${s.type}'.toLowerCase();
      final score = words.where(name.contains).length;
      if (score == words.length &&
          (score > bestScore ||
              (score == bestScore &&
                  s.name.length < (best?.name.length ?? 999)))) {
        best = s;
        bestScore = score;
      }
    }
    return best;
  }

  static PlanItem? _findItem(TripPlan plan, String q) {
    final words = _words(q);
    if (words.isEmpty) return null;
    for (final i in plan.allItems) {
      final name = i.service.name.toLowerCase();
      if (words.every(name.contains)) return i;
    }
    return null;
  }

  static TanovaReply _add(PlanController c, String q) {
    final plan = c.plan;
    final service = _findService(plan.destination, q);
    if (service == null) {
      return TanovaReply(
        'I couldn’t find that in ${plan.destination.name}. Try part of the name, like “zipline” or “sundowner”.',
      );
    }

    final dayMatch = RegExp(r'day\s*(\d+)').firstMatch(q);
    final day = dayMatch == null ? null : int.parse(dayMatch.group(1)!) - 1;
    if (day != null && (day < 0 || day >= plan.dayCount)) {
      return TanovaReply('You only have ${plan.dayCount} days.');
    }
    final slot = q.contains('morning')
        ? DaySlot.morning
        : q.contains('afternoon')
        ? DaySlot.afternoon
        : q.contains('evening')
        ? DaySlot.evening
        : service.slot;

    // No day given: the first day it fits without a clash.
    var firstFit = 0;
    if (day == null) {
      for (var d = 0; d < plan.dayCount; d++) {
        final clash = PlanFit.tags(
          plan,
          service,
          day: d,
          slot: slot,
        ).any((t) => t.isProblem);
        if (!clash) {
          firstFit = d;
          break;
        }
      }
    }
    final target = day ?? firstFit;

    final tags = PlanFit.tags(plan, service, day: target, slot: slot);
    final problems = tags.where(
      (t) => t.isProblem || t.kind == FitKind.overBudget,
    );
    c.addItems(target, slot, [service]);
    final left = PlanFit.defaultWho(plan, service);
    final where =
        '${PlanTexts.day(target)} ${PlanTexts.slot(slot).toLowerCase()}';
    final note = problems.isEmpty
        ? ''
        : ' Heads up: ${problems.map(PlanTexts.fit).join('; ')}.';
    final withoutSome = left == null
        ? ''
        : ' I left out anyone who’s too young for it.';
    return TanovaReply(
      'Added ${service.name} to $where.$withoutSome$note',
      changed: true,
    );
  }
}
