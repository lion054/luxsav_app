import 'package:luxsav_companion/modules/tanova/concierge_chat.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/widgets/tanova_brand.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/logic/controllers/plans_controller.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';

/// A concierge conversation for one destination. It opens by asking whether
/// the traveller is already there or planning a trip, then answers from what
/// LuxSav sells there (see [ConciergeChat]).
class DestinationChatScreen extends StatefulWidget {
  const DestinationChatScreen({super.key, required this.destination});

  final Destination destination;

  @override
  State<DestinationChatScreen> createState() => _DestinationChatScreenState();
}

class _DestinationChatScreenState extends State<DestinationChatScreen> {
  /// Whether the traveller has a trip in this destination right now.
  bool get _isHereNow {
    final now = DateTime.now();
    return Get.find<PlansController>().plans.any(
      (t) =>
          t.destination.id == widget.destination.id &&
          !t.startDate.isAfter(now) &&
          !t.endDate.add(const Duration(days: 1)).isBefore(now),
    );
  }

  String _greeting() => _isHereNow
      ? Loc.alized.destination_chat_greeting_active(widget.destination.name)
      : Loc.alized.destination_chat_greeting_planning(widget.destination.name);

  @override
  Widget build(BuildContext context) => TanovaScope(
    child: Builder(
      builder: (context) => Scaffold(
        backgroundColor: context.brand.scaffold,
        appBar: LuxAppBar(
          title: widget.destination.name,
          titleWidget: Row(
            children: [
              const TanovaBadge(size: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.destination.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles(context).heading(fontSize: 22),
                ),
              ),
            ],
          ),
        ),
        body: ConciergeChat(
          greeting: _greeting(),
          hint: Loc.alized.destination_chat_hint,
          destinationId: widget.destination.id,
        ),
      ),
    ),
  );
}
