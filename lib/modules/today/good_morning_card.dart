import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/logic/controllers/near_you_controller.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

/// The first personal line of the day: where you are and one thing worth
/// knowing about it, shown only in the morning. It reads entirely off what
/// Near You already loads — the destination's own teaser and the morning
/// weather — so it costs nothing new to fetch.
///
/// Silent whenever there isn't a good line to say: no destination yet, no
/// weather yet, or a destination whose teaser is just its own name (several
/// still are, in the template snapshot).
class GoodMorningCard extends StatefulWidget {
  const GoodMorningCard({super.key});

  @override
  State<GoodMorningCard> createState() => _GoodMorningCardState();
}

class _GoodMorningCardState extends State<GoodMorningCard> {
  late final NearYouController _c;

  @override
  void initState() {
    super.initState();
    _c = Get.isRegistered<NearYouController>()
        ? Get.find<NearYouController>()
        : Get.put(NearYouController(), permanent: true);
    _c.ensureLoaded();
  }

  /// Before mid-morning, by the place's own clock once it's known.
  bool _isMorning(NearYouController c) {
    final now = c.status == NearYouStatus.ready ? c.placeNow : DateTime.now();
    final minutes = now.hour * 60 + now.minute;
    return minutes < 11 * 60 + 30;
  }

  @override
  Widget build(BuildContext context) => GetBuilder<NearYouController>(
    init: _c,
    builder: (c) {
      final destination = c.destination;
      final weather = c.weather;
      final teaser = destination?.teaser.trim() ?? '';
      final hasFact = teaser.length > 20 && teaser != destination?.name;
      if (!_isMorning(c) || destination == null || !hasFact) {
        return const SizedBox.shrink();
      }
      final b = context.brand;
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(PhosphorIconsLight.sun, size: 18, color: b.accentText),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                weather == null
                    ? teaser
                    : '$teaser  ·  ${weather.tempC.round()}° in ${destination.name}',
                style: TextStyles(
                  context,
                ).description().copyWith(fontSize: 14, height: 1.4),
              ),
            ),
          ],
        ),
      );
    },
  );
}
