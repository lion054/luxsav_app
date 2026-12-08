import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart';

/// The deep green of LuxStays' dark surfaces (the brand green, a step down).
const luxDeep = Color(0xFF14352A);

String usd(num v) => 'US\$${NumberFormat('#,##0').format(v.round())}';

/// "INCLUDED", "PREVIEW"… small gold capitals in a hairline frame.
class GoldTag extends StatelessWidget {
  const GoldTag(this.text, {super.key, this.filled = false});

  final String text;
  final bool filled;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: filled ? LuxColors.gold : Colors.black.withValues(alpha: 0.25),
      border: Border.all(color: LuxColors.gold, width: 0.8),
      borderRadius: BorderRadius.circular(3),
    ),
    child: Text(
      text.toUpperCase(),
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
    this.center = false,
  });

  final String eyebrow;
  final String title;
  final String? subtitle;
  final bool onDark;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final align = center ? CrossAxisAlignment.center : CrossAxisAlignment.start;
    final ta = center ? TextAlign.center : TextAlign.start;
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          eyebrow.toUpperCase(),
          textAlign: ta,
          style: TextStyle(
            color: onDark ? LuxColors.gold : AppTheme.accentTextColor,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 2.4,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          textAlign: ta,
          style: TextStyles(context)
              .heading(fontSize: 30)
              .copyWith(color: onDark ? Colors.white : null, height: 1.1),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Text(
            subtitle!,
            textAlign: ta,
            style: TextStyles(context).description().copyWith(
              fontSize: 14.5,
              height: 1.5,
              color: onDark ? Colors.white70 : null,
            ),
          ),
        ],
      ],
    );
  }
}

/// A suite, opened from its card: photos, what it has, what it adds.
Future<void> showSuiteSheet(
  BuildContext context,
  LuxStay stay,
  Suite suite, {
  VoidCallback? onChoose,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Colors.white,
  clipBehavior: Clip.antiAlias,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
  ),
  builder: (ctx) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.86,
    maxChildSize: 0.95,
    builder: (ctx, scroll) => ListView(
      controller: scroll,
      padding: EdgeInsets.zero,
      children: [
        AspectRatio(
          aspectRatio: 4 / 3,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(suite.photo, fit: BoxFit.cover),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black26, Colors.transparent, luxDeep],
                    stops: [0, 0.5, 1],
                  ),
                ),
              ),
              Positioned(
                left: 24,
                right: 24,
                bottom: 20,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GoldTag(
                      suite.basis == RateBasis.perPerson
                          ? 'From ${usd(suite.rates.values.reduce((a, b) => a < b ? a : b))} per person'
                          : 'From ${usd(suite.rates.values.reduce((a, b) => a < b ? a : b))} per suite',
                    ),
                    const SizedBox(height: 10),
                    Text(
                      suite.name,
                      style: TextStyles(ctx)
                          .heading(fontSize: 32)
                          .copyWith(color: Colors.white, height: 1.05),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 18,
                runSpacing: 8,
                children: [
                  _Fact(Icons.people_outline, 'Sleeps ${suite.sleeps}'),
                  if (suite.size != null)
                    _Fact(Icons.square_foot_outlined, suite.size!),
                  if (suite.bed != null) _Fact(Icons.bed_outlined, suite.bed!),
                  if (suite.units != null)
                    _Fact(
                      Icons.villa_outlined,
                      suite.units == 1 ? 'Only one' : '${suite.units} suites',
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                suite.summary,
                style: TextStyles(
                  ctx,
                ).regular().copyWith(fontSize: 15.5, height: 1.55),
              ),
              const SizedBox(height: 18),
              for (final f in suite.features) _Tick(f),
              if (suite.privileges.isNotEmpty) ...[
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: luxDeep,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const GoldTag('Also yours in this suite'),
                      const SizedBox(height: 10),
                      for (final p in suite.privileges) _Tick(p, onDark: true),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              _RateTable(stay: stay, suite: suite),
              if (onChoose != null) ...[
                const SizedBox(height: 22),
                LuxGoldButton(
                  label: 'Choose this suite',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    onChoose();
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  ),
);

class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 18, color: LuxColors.green),
      const SizedBox(width: 6),
      Text(text, style: TextStyles(context).regular().copyWith(fontSize: 14)),
    ],
  );
}

class _Tick extends StatelessWidget {
  const _Tick(this.text, {this.onDark = false});
  final String text;
  final bool onDark;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(Icons.check, size: 17, color: LuxColors.gold),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyles(context).regular().copyWith(
              fontSize: 14.5,
              color: onDark ? Colors.white : null,
            ),
          ),
        ),
      ],
    ),
  );
}

/// The suite's rate in each season, as the lodge's sheet lists it.
class _RateTable extends StatelessWidget {
  const _RateTable({required this.stay, required this.suite});
  final LuxStay stay;
  final Suite suite;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      border: Border.all(color: LuxColors.border),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Rates by season',
                  style: TextStyles(
                    context,
                  ).regular().copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                suite.basis == RateBasis.perPerson
                    ? 'per person sharing, a night'
                    : 'per suite, a night',
                style: TextStyles(
                  context,
                ).description().copyWith(fontSize: 12.5),
              ),
            ],
          ),
        ),
        for (final s in stay.seasons)
          if (suite.rates[s.id] != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Text(
                    s.name,
                    style: TextStyles(context).regular().copyWith(fontSize: 14),
                  ),
                  if (s.green) ...[
                    const SizedBox(width: 8),
                    const GoldTag('Offers', filled: true),
                  ],
                  const Spacer(),
                  Text(
                    usd(suite.rates[s.id]!),
                    style: TextStyles(
                      context,
                    ).heading(fontSize: 20).copyWith(color: LuxColors.green),
                  ),
                ],
              ),
            ),
        const SizedBox(height: 8),
      ],
    ),
  );
}

/// The LuxStays call to action: gold on deep green, or deep green on white.
class LuxGoldButton extends StatelessWidget {
  const LuxGoldButton({
    super.key,
    required this.label,
    required this.onTap,
    this.enabled = true,
  });

  final String label;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: enabled ? 1 : 0.45,
    child: Material(
      color: LuxColors.gold,
      borderRadius: BorderRadius.circular(40),
      child: InkWell(
        borderRadius: BorderRadius.circular(40),
        onTap: enabled ? onTap : null,
        child: SizedBox(
          height: 52,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label.toUpperCase(),
                  style: const TextStyle(
                    color: luxDeep,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.6,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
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
