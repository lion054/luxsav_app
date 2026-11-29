import 'package:luxsav_companion/widgets/morph_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/widgets/tanova_brand.dart';
import 'package:luxsav_companion/logic/controllers/plan_controller.dart';
import 'package:luxsav_companion/modules/tanova/concierge_chat.dart';
import 'package:luxsav_companion/modules/tanova/tanova_intents.dart';

/// Tanova as a conversation: LuxSav's concierge, answered by LuxSav's own AI
/// through luxsav.com (see [ConciergeChat]). Opened from a trip, it first
/// tries to act on the plan itself: add or remove things, add a day, trim to
/// budget, re-plan, say what it costs. Anything else goes to the concierge,
/// with the trip in words.
class TanovaChatScreen extends StatelessWidget {
  const TanovaChatScreen({super.key, this.plan});

  /// When opened from a trip, Tanova can act on it.
  final PlanController? plan;

  static const _suggestions = [
    'Trim to my budget',
    'How much is it?',
    'Add a day',
    'Re-plan the rest',
  ];

  @override
  Widget build(BuildContext context) => TanovaScope(
    child: Builder(
      builder: (context) => Scaffold(
        backgroundColor: context.brand.scaffold,
        appBar: LuxAppBar(
          title: 'Tanova',
          // The wordmark already carries the brush mark: one logo, not two.
          titleWidget: Align(
            alignment: Alignment.centerLeft,
            child: TanovaWordmark(
              height: 20,
              onDark: context.brand.text.computeLuminance() > 0.5,
            ),
          ),
        ),
        body: ConciergeChat(
          greeting: plan == null
              ? 'Hello! I\'m Tanova, your LuxSav concierge. Ask me about activities, costs, packing — or anything about your trip.'
              : 'Hi! I\'m looking at ${plan!.plan.title}. Ask me to add or remove things, trim it to your budget, or tell you what it costs.',
          hint: 'Ask Tanova…',
          destinationId: plan?.plan.destination.id,
          suggestions: plan == null ? const [] : _suggestions,
          trip: plan == null ? null : () => _inWords(plan!),
          local: plan == null
              ? null
              : (text) {
                  final r = TanovaIntents.handle(plan!, text);
                  // Not a plan edit it understood: ask the concierge.
                  return r.text == TanovaIntents.help ? null : r.text;
                },
        ),
      ),
    ),
  );

  /// The plan, briefly, for the concierge.
  static String _inWords(PlanController c) {
    final p = c.plan;
    final days = [
      for (var d = 0; d < p.days.length; d++)
        'Day ${d + 1}: ${p.days[d].sorted.map((i) => i.service.name).join(', ')}',
    ];
    return '${p.title} in ${p.destination.name}, ${p.dayCount} days from '
        '${p.startDate.toIso8601String().substring(0, 10)}, ${p.party.size} travellers. '
        '${days.join('. ')}. Stays: ${p.stays.map((s) => s.service.name).join(', ')}.';
  }
}
