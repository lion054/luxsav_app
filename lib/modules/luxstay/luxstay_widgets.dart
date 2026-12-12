import 'package:flutter/material.dart';
import 'package:luxsav_companion/logic/controllers/currency_controller.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart';
import 'package:luxsav_companion/modules/today/restaurant_sheet.dart';
import 'package:luxsav_companion/widgets/adaptive_image.dart';
import 'package:luxsav_companion/widgets/common_button.dart';

/// The deep green of LuxStays' dark surfaces (the brand green, a step down).
const luxDeep = Color(0xFF14352A);

/// A card sitting on [luxDeep]: a step back up, so it reads as raised.
const luxDeepRaised = Color(0xFF1C4636);

/// A price in the traveller's currency (LuxStays are priced in US dollars).
String usd(num v) => CurrencyController.whole(v);

/// "Fri 12 Feb – Mon 15 Feb 2027".
String stayDates(DateTime from, DateTime to) =>
    '${DateFormat('EEE d MMM').format(from)} – '
    '${DateFormat('EEE d MMM yyyy').format(to)}';

String nightsLabel(int n) => '$n night${n == 1 ? '' : 's'}';

/// "2 adults, 1 child".
String guestsLabel(StayParty p) => [
  '${p.adults} adult${p.adults == 1 ? '' : 's'}',
  if (p.childAges.isNotEmpty)
    '${p.childAges.length} child${p.childAges.length == 1 ? '' : 'ren'}',
].join(', ');

/// "per person a night" or "per suite a night".
String basisLabel(RateBasis b) =>
    b == RateBasis.perPerson ? 'per person a night' : 'per suite a night';

extension StayOccasionText on StayOccasion {
  String get label => switch (this) {
    StayOccasion.none => 'Simply time away',
    StayOccasion.honeymoon => 'Honeymoon',
    StayOccasion.anniversary => 'Anniversary',
    StayOccasion.birthday => 'Birthday',
    StayOccasion.proposal => 'Proposal',
    StayOccasion.family => 'Family celebration',
  };

  String get line => switch (this) {
    StayOccasion.none => 'No occasion needed',
    StayOccasion.honeymoon => 'Married in the last six months',
    StayOccasion.anniversary => 'Another year together',
    StayOccasion.birthday => 'A day worth marking',
    StayOccasion.proposal => 'The lodge keeps the secret',
    StayOccasion.family => 'A reunion or a milestone',
  };

  IconData get icon => switch (this) {
    StayOccasion.none => Icons.spa_outlined,
    StayOccasion.honeymoon => Icons.favorite_outline,
    StayOccasion.anniversary => Icons.all_inclusive,
    StayOccasion.birthday => Icons.cake_outlined,
    StayOccasion.proposal => Icons.diamond_outlined,
    StayOccasion.family => Icons.diversity_1_outlined,
  };
}

/// A LuxStays photograph: bundled now, from the portal later.
class StayPhoto extends StatelessWidget {
  const StayPhoto(this.path, {super.key});

  final String path;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return AdaptiveImage(
      path,
      errorBuilder: (_) => ColoredBox(
        color: b.fill,
        child: Icon(Icons.photo_outlined, color: b.accentText),
      ),
    );
  }
}

/// The dot that marks a night's season on the calendar: gold for peak, the
/// brand green for high, a pale green for the quiet months with offers.
Color seasonColor(StaySeason s) => s.id == 'peak'
    ? LuxColors.gold
    : s.green
    ? const Color(0xFF9CC5B0)
    : LuxColors.greenHover;

/// Photographs to swipe through at the head of a lodge or a suite. A tap
/// opens them full screen. [tags] sit at the foot, on the left.
class StayGallery extends StatefulWidget {
  const StayGallery({super.key, required this.photos, this.tags = const []});

  final List<String> photos;
  final List<Widget> tags;

  @override
  State<StayGallery> createState() => _StayGalleryState();
}

class _StayGalleryState extends State<StayGallery> {
  int _at = 0;

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          itemCount: photos.length,
          onPageChanged: (i) => setState(() => _at = i),
          itemBuilder: (_, i) => Semantics(
            image: true,
            label: 'Photo ${i + 1} of ${photos.length}',
            child: GestureDetector(
              onTap: () => PhotoViewer.open(context, photos, start: i),
              child: StayPhoto(photos[i]),
            ),
          ),
        ),
        // Dark at the top only, for the buttons and the status bar.
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x66000000), Colors.transparent],
                stops: [0, 0.3],
              ),
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 14,
          child: IgnorePointer(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Onto a second line when the phone's text is large.
                Expanded(
                  child: Wrap(spacing: 8, runSpacing: 6, children: widget.tags),
                ),
                const SizedBox(width: 8),
                if (photos.length > 1)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${_at + 1} / ${photos.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// "SAFARI LODGE", "PREVIEW"… small gold capitals in a hairline frame, on a
/// solid ground so it reads on any photograph.
class GoldTag extends StatelessWidget {
  const GoldTag(this.text, {super.key, this.filled = false});

  final String text;
  final bool filled;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: filled ? LuxColors.gold : luxDeep.withValues(alpha: 0.82),
      border: Border.all(color: LuxColors.gold, width: 0.8),
      borderRadius: BorderRadius.circular(3),
    ),
    child: Text(
      text.toUpperCase(),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: filled ? luxDeep : LuxColors.gold,
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.6,
      ),
    ),
  );
}

/// A gold rule with a small diamond: the LuxStays section divider.
class GoldRule extends StatelessWidget {
  const GoldRule({super.key, this.width = 64});
  final double width;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: width / 2, height: 0.8, color: LuxColors.gold),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Transform.rotate(
          angle: 0.785,
          child: Container(width: 5, height: 5, color: LuxColors.gold),
        ),
      ),
      Container(width: width / 2, height: 0.8, color: LuxColors.gold),
    ],
  );
}

/// Eyebrow, serif title, optional line: how every LuxStays section opens.
class LuxStayHeading extends StatelessWidget {
  const LuxStayHeading({
    super.key,
    required this.eyebrow,
    required this.title,
    this.subtitle,
    this.onDark = false,
    this.size = 28,
    this.trailing,
  });

  final String eyebrow;
  final String title;
  final String? subtitle;
  final bool onDark;
  final double size;

  /// Sits on the eyebrow's line, at the right: a "View all", say.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                eyebrow.toUpperCase(),
                style: TextStyle(
                  color: onDark ? LuxColors.gold : b.accentText,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.6,
                ),
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ],
        ),
        SizedBox(height: trailing == null ? 6 : 10),
        Semantics(
          header: true,
          child: Text(
            title,
            style: TextStyles(context)
                .heading(fontSize: size)
                .copyWith(color: onDark ? Colors.white : b.text, height: 1.12),
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            style: TextStyles(context).description().copyWith(
              fontSize: 14,
              height: 1.45,
              color: onDark ? Colors.white70 : b.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

/// The LuxSav badge for something a rate includes: a glyph in a quiet disc,
/// inside a gold hairline ring.
class InclusionBadge extends StatelessWidget {
  const InclusionBadge(
    this.icon, {
    super.key,
    this.size = 56,
    this.onDark = false,
  });

  final IconData icon;
  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.075),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: LuxColors.gold, width: 1),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: onDark ? Colors.white.withValues(alpha: 0.08) : b.fill,
        ),
        child: Icon(
          icon,
          size: size * 0.4,
          color: onDark ? LuxColors.gold : b.accentText,
        ),
      ),
    );
  }
}

/// Everything a lodge's rate includes, as badges in a grid of four, each
/// with its name underneath.
class InclusionGrid extends StatelessWidget {
  const InclusionGrid(this.items, {super.key});

  final List<Inclusion> items;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const gap = 10.0;
      final columns = box.maxWidth < 300 ? 3 : 4;
      final w = (box.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: 18,
        children: [
          for (final i in items)
            SizedBox(
              width: w,
              child: Semantics(
                label: '${i.title}. ${i.detail}',
                child: ExcludeSemantics(
                  child: Column(
                    children: [
                      InclusionBadge(i.icon),
                      const SizedBox(height: 8),
                      Text(
                        i.title,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyles(context).regular().copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

/// Each inclusion with what it covers, opened from the badges.
Future<void> showInclusionsSheet(BuildContext context, LuxStay stay) {
  final b = context.brand;
  final notIncluded = stay.goodToKnow
      .where((g) => g.$1 == 'Not included')
      .firstOrNull;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: b.scaffold,
    builder: (ctx) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(ctx).height * 0.86,
      ),
      child: ListView(
        shrinkWrap: true,
        padding: EdgeInsets.fromLTRB(
          24,
          0,
          24,
          24 + MediaQuery.paddingOf(ctx).bottom,
        ),
        children: [
          LuxStayHeading(
            eyebrow: 'Included in your rate',
            title: 'What full board covers',
            subtitle: 'At ${stay.name}, all of this is part of the price.',
          ),
          const SizedBox(height: 18),
          for (final i in stay.included)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                children: [
                  InclusionBadge(i.icon, size: 46),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          i.title,
                          style: TextStyles(ctx).regular().copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          i.detail,
                          style: TextStyles(ctx).description().copyWith(
                            fontSize: 13.5,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          if (notIncluded != null) ...[
            Divider(height: 24, color: b.divider),
            Text(
              'Not included',
              style: TextStyles(
                ctx,
              ).regular().copyWith(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              notIncluded.$2,
              style: TextStyles(
                ctx,
              ).description().copyWith(fontSize: 13.5, height: 1.45),
            ),
          ],
        ],
      ),
    ),
  );
}

/// A lodge as a card: its photograph on top, and everything said about it
/// underneath on a solid ground, so every word reads whatever the photo.
///
/// With a [width] it is a carousel card of fixed height; without, it fills
/// the list it is in and is as tall as it needs.
class LuxStayCard extends StatelessWidget {
  const LuxStayCard({
    super.key,
    required this.stay,
    required this.onTap,
    this.onDark = false,
    this.width,
    this.photoHeight = 190,
  });

  final LuxStay stay;
  final VoidCallback onTap;

  /// On the deep-green LuxStays band instead of a white page.
  final bool onDark;
  final double? width;
  final double photoHeight;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final ink = onDark ? Colors.white : b.text;
    final soft = onDark ? Colors.white70 : b.textSecondary;
    final accent = onDark ? LuxColors.gold : b.accentText;
    final line = onDark ? Colors.white.withValues(alpha: 0.14) : b.hairline;
    final fixed = width != null;
    final shown = stay.included.take(4).toList();
    final more = stay.included.length - 2;

    final body = Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${stay.place}, ${stay.country}'.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: accent,
              fontSize: 11,
              letterSpacing: 1.6,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            stay.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyles(
              context,
            ).cardName(fontSize: 25).copyWith(color: ink, height: 1.1),
          ),
          const SizedBox(height: 6),
          Text(
            stay.tagline,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: soft, fontSize: 13.5, height: 1.4),
          ),
          if (fixed) const Spacer() else const SizedBox(height: 14),
          Row(
            children: [
              for (final i in shown)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: InclusionBadge(i.icon, size: 32, onDark: onDark),
                ),
              const SizedBox(width: 4),
              if (stay.included.length >= 2)
                Expanded(
                  child: Text(
                    more > 0 ? '+ $more more included' : 'Included',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: soft, fontSize: 12.5),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(height: 1, color: line),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'From ${usd(stay.fromPrice)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles(
                        context,
                      ).price(fontSize: 22).copyWith(color: ink, height: 1.15),
                    ),
                    Text(
                      'per person a night',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: soft, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward, size: 18, color: accent),
            ],
          ),
        ],
      ),
    );

    return Semantics(
      button: true,
      label:
          '${stay.name}, ${stay.place}, ${stay.country}. '
          'From ${usd(stay.fromPrice)} per person a night.',
      child: ExcludeSemantics(
        child: Material(
          color: onDark ? luxDeepRaised : b.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(LuxRadius.card),
            side: BorderSide(color: line),
          ),
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: SizedBox(
              width: width,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: fixed ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  SizedBox(
                    height: photoHeight,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        StayPhoto(stay.photos.first),
                        Positioned(
                          top: 12,
                          left: 12,
                          right: 12,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(child: GoldTag(stay.style)),
                              if (stay.sample) ...[
                                const SizedBox(width: 8),
                                const GoldTag('Preview', filled: true),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (fixed) Expanded(child: body) else body,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The bar pinned to the foot of every LuxStays page: a price on the left,
/// what it is for underneath, and one button. The same bar as a listing's.
class StayBottomBar extends StatelessWidget {
  const StayBottomBar({
    super.key,
    required this.title,
    required this.sub,
    required this.label,
    required this.onTap,
    this.enabled = true,
    this.buttonWidth = 150,
  });

  final String title;
  final String sub;
  final String label;
  final VoidCallback onTap;
  final bool enabled;
  final double buttonWidth;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Container(
      padding: EdgeInsets.fromLTRB(
        24,
        12,
        24,
        12 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: b.surface,
        border: Border(top: BorderSide(color: b.hairline)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    title,
                    style: TextStyles(context).price(fontSize: 25),
                  ),
                ),
                Text(
                  sub,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles(
                    context,
                  ).description().copyWith(fontSize: 12.5, height: 1.3),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: buttonWidth,
            child: Opacity(
              opacity: enabled ? 1 : 0.45,
              child: CommonButton(
                buttonText: label,
                isClickable: enabled,
                onTap: () {
                  HapticFeedback.mediumImpact();
                  onTap();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Where the traveller is on the booking path: four short bars and
/// "Step 2 of 4 · Occasion".
class StaySteps extends StatelessWidget {
  const StaySteps(this.step, {super.key});

  /// 1 to 4.
  final int step;

  static const names = ['Your stay', 'Occasion', 'Your days', 'Review'];

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Semantics(
      label: 'Step $step of ${names.length}: ${names[step - 1]}',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                for (var i = 0; i < names.length; i++)
                  Expanded(
                    child: Container(
                      height: 3,
                      margin: EdgeInsets.only(
                        right: i == names.length - 1 ? 0 : 6,
                      ),
                      decoration: BoxDecoration(
                        color: i < step ? b.primary : b.hairline,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'STEP $step OF ${names.length}',
              style: TextStyle(
                color: b.accentText,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small uppercase label over a group of controls.
class StayLabel extends StatelessWidget {
  const StayLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 11.5,
        letterSpacing: 1.6,
        fontWeight: FontWeight.w600,
        color: context.brand.accentText,
      ),
    ),
  );
}

/// A bordered panel for a group of controls; tappable when [onTap] is set.
class StayPanel extends StatelessWidget {
  const StayPanel({
    super.key,
    required this.child,
    this.onTap,
    this.selected = false,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool selected;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final radius = BorderRadius.circular(LuxRadius.card);
    return Material(
      color: selected ? b.primary.withValues(alpha: 0.05) : b.surface,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: selected ? b.primary : b.hairline,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// − and + either side of a number.
class StayStepper extends StatelessWidget {
  const StayStepper({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.label,
  });

  final int value, min, max;
  final ValueChanged<int> onChanged;

  /// What is being counted, for screen readers: "adults".
  final String label;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    Widget step(IconData icon, int to, String say) {
      final on = to >= min && to <= max;
      return Semantics(
        button: true,
        enabled: on,
        label: say,
        child: ExcludeSemantics(
          child: InkResponse(
            radius: 24,
            onTap: on
                ? () {
                    HapticFeedback.selectionClick();
                    onChanged(to);
                  }
                : null,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: on ? b.primary : b.hairline),
              ),
              child: Icon(icon, size: 19, color: on ? b.primary : b.hairline),
            ),
          ),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        step(Icons.remove_rounded, value - 1, 'One fewer $label'),
        SizedBox(
          width: 42,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: TextStyles(context).heading(fontSize: 22),
          ),
        ),
        step(Icons.add_rounded, value + 1, 'One more $label'),
      ],
    );
  }
}

/// What the stay costs and why: nights by season, what comes off, what goes
/// on, and the total.
class StayPriceCard extends StatelessWidget {
  const StayPriceCard({
    super.key,
    required this.draft,
    this.withExtras = false,
  });

  final StayDraft draft;

  /// Also list the paid extras (the last step, once they are chosen).
  final bool withExtras;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final quote = draft.quote;
    final stay = draft.stay;
    final bySeason = <StaySeason, (int, double)>{};
    for (final n in quote.nights) {
      final (c, a) = bySeason[n.season] ?? (0, 0.0);
      bySeason[n.season] = (c + 1, a + n.amount);
    }
    final extras = withExtras ? draft.extras : 0.0;
    final styles = TextStyles(context);

    Widget line(String l, String r, {bool saving = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              l,
              style: styles.regular().copyWith(
                fontSize: 14,
                color: saving ? b.primary : b.text,
                fontWeight: saving ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            r,
            style: styles.regular().copyWith(
              fontSize: 14,
              color: saving ? b.primary : b.text,
              fontWeight: saving ? FontWeight.w600 : FontWeight.w400,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
    Widget note(String t) => Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(t, style: styles.description().copyWith(fontSize: 12.5)),
    );

    final covered = stay.included.take(3).map((i) => i.title.toLowerCase());
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: b.fill,
        borderRadius: BorderRadius.circular(LuxRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'YOUR PRICE',
            style: TextStyle(
              color: b.accentText,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: 8),
          for (final MapEntry(key: season, value: (c, a)) in bySeason.entries)
            line('${nightsLabel(c)} · ${season.name} season', usd(a)),
          if (quote.singleSupplement)
            note('Includes the 50% single supplement'),
          if (draft.party.childAges.any((a) => a < 6))
            note('Children under 6 stay free'),
          if (quote.offer != null)
            line(
              quote.offer!.title,
              '− ${usd(quote.offerSaving)}',
              saving: true,
            ),
          if (quote.honeymoonSaving > 0)
            line(
              'Honeymoon offer',
              '− ${usd(quote.honeymoonSaving)}',
              saving: true,
            ),
          if (quote.levy > 0)
            line('Conservation contribution', usd(quote.levy)),
          if (extras > 0) line('Extras', usd(extras)),
          Divider(height: 22, color: b.divider),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  'Total',
                  style: styles.regular().copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                usd(quote.total + extras),
                style: styles.price(fontSize: 26),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Full board: ${covered.join(', ')} and more.',
            style: styles.description().copyWith(fontSize: 12.5, height: 1.4),
          ),
        ],
      ),
    );
  }
}

/// "This lodge is a sample": said wherever a request could be mistaken for
/// a real one.
class StayPreviewNote extends StatelessWidget {
  const StayPreviewNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(LuxRadius.card - 4),
        border: Border.all(color: LuxColors.gold),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const GoldTag('Preview', filled: true),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyles(context).description().copyWith(
                fontSize: 13,
                height: 1.4,
                color: b.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lets [child] reach [amount] past the parent's padding on both sides, as
/// tall as it needs: for full-width bands inside padded columns.
class Bleed extends SingleChildRenderObjectWidget {
  const Bleed({super.key, required this.amount, super.child});

  final double amount;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBleed(amount);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderBleed).amount = amount;
}

class _RenderBleed extends RenderProxyBox {
  _RenderBleed(this._amount);

  double _amount;
  set amount(double v) {
    if (v == _amount) return;
    _amount = v;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final c = child;
    if (c == null) {
      size = constraints.smallest;
      return;
    }
    final w = constraints.maxWidth + _amount * 2;
    c.layout(
      BoxConstraints(
        minWidth: w,
        maxWidth: w,
        maxHeight: constraints.maxHeight,
      ),
      parentUsesSize: true,
    );
    size = constraints.constrain(Size(constraints.maxWidth, c.size.height));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final c = child;
    if (c != null) context.paintChild(c, offset.translate(-_amount, 0));
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final c = child;
    if (c == null) return false;
    return result.addWithPaintOffset(
      offset: Offset(-_amount, 0),
      position: position,
      hitTest: (r, p) => c.hitTest(r, position: p),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.translateByDouble(-_amount, 0, 0, 1);
}

/// "View all", in the brand's gold on deep green: a hairline pill with the
/// count and an arrow, for the top right of a LuxStays band.
class LuxViewAll extends StatelessWidget {
  const LuxViewAll({super.key, required this.onTap, this.count});

  final VoidCallback onTap;

  /// How many there are to see; left out when there are only a few.
  final int? count;

  @override
  Widget build(BuildContext context) {
    final label = count != null && count! > 3 ? 'View all $count' : 'View all';
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashColor: LuxColors.gold.withValues(alpha: 0.18),
          highlightColor: LuxColors.gold.withValues(alpha: 0.08),
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.fromLTRB(16, 7, 8, 7),
            decoration: ShapeDecoration(
              shape: StadiumBorder(
                side: BorderSide(
                  color: LuxColors.gold.withValues(alpha: 0.75),
                  width: 0.9,
                ),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: LuxColors.gold,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    color: LuxColors.gold,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    size: 14,
                    color: luxDeep,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
