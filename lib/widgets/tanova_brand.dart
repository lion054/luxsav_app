import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/localfiles.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';

/// Marks a screen (or a whole flow) as Tanova's. Inside the LuxSav app,
/// Tanova now wears LuxSav's green and gold like every other page (the
/// user's choice, 2026-12-11), so the scope keeps the surrounding theme; the
/// Tanova wordmark still says whose planner it is. [AppTheme.tanovaTheme]
/// is kept for Tanova's own black-and-white apps.
class TanovaScope extends StatelessWidget {
  const TanovaScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// The brush-stroke "N". It is drawn in ink (white or black to suit the
/// background) unless [onDark] says which.
class TanovaMark extends StatelessWidget {
  const TanovaMark({super.key, this.size = 28, this.onDark, this.opacity = 1});

  final double size;

  /// True on a dark surface (draws the white mark), false on a light one. Null
  /// follows the current brand's text colour.
  final bool? onDark;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final dark = onDark ?? context.brand.text.computeLuminance() > 0.5;
    return Opacity(
      opacity: opacity,
      child: Image.asset(
        dark ? Localfiles.tanovaMarkWhite : Localfiles.tanovaMarkBlack,
        width: size,
        height: size * 117 / 115,
        semanticLabel: 'Tanova',
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}

/// The "Tanova" wordmark, sized by its height.
class TanovaWordmark extends StatelessWidget {
  const TanovaWordmark({super.key, this.height = 18, this.onDark});

  final double height;
  final bool? onDark;

  @override
  Widget build(BuildContext context) {
    final dark = onDark ?? context.brand.text.computeLuminance() > 0.5;
    return Image.asset(
      dark ? Localfiles.tanovaWordmarkWhite : Localfiles.tanovaWordmarkBlack,
      height: height,
      semanticLabel: 'Tanova',
      filterQuality: FilterQuality.medium,
    );
  }
}

/// "tanova · by LuxSav": the wordmark with the endorsement, at the foot of
/// Tanova screens. The wordmark is the logo used in the app; the brush-stroke
/// mark lives on the tab bar's centre button.
class TanovaEndorsement extends StatelessWidget {
  const TanovaEndorsement({super.key, this.onDark});

  final bool? onDark;

  @override
  Widget build(BuildContext context) {
    final dark = onDark ?? context.brand.text.computeLuminance() > 0.5;
    final muted = context.brand.textSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TanovaWordmark(height: 12, onDark: dark),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            '· by LuxSav',
            style: TextStyles(
              context,
            ).description().copyWith(fontSize: 12, color: muted),
          ),
        ),
      ],
    );
  }
}

/// "Powered by tanova": how Tanova shows up inside LuxSav's own screens, as a
/// white-label feature. Small and quiet: LuxSav's colours stay in charge.
class PoweredByTanova extends StatelessWidget {
  const PoweredByTanova({super.key, this.height = 11});

  final double height;

  @override
  Widget build(BuildContext context) {
    final dark = context.brand.text.computeLuminance() > 0.5;
    return Semantics(
      label: 'Powered by Tanova',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Powered by',
              style: TextStyles(context).description().copyWith(
                fontSize: 10.5,
                color: context.brand.textSecondary,
              ),
            ),
            const SizedBox(width: 5),
            Opacity(
              opacity: 0.85,
              child: TanovaWordmark(height: height, onDark: dark),
            ),
          ],
        ),
      ),
    );
  }
}

/// A round Tanova badge: the mark in a circle. It is the chat avatar and the
/// raised centre button of the tab bar.
class TanovaBadge extends StatelessWidget {
  const TanovaBadge({
    super.key,
    this.size = 36,
    this.background,
    this.onDark,
    this.ringColor,
    this.ringWidth = 0,
  });

  final double size;

  /// Circle colour. Defaults to the brand's ink (black; white in dark mode).
  final Color? background;

  /// Whether the mark should be white. Defaults to the opposite of the circle.
  final bool? onDark;
  final Color? ringColor;
  final double ringWidth;

  @override
  Widget build(BuildContext context) {
    final bg = background ?? context.brand.text;
    final markWhite = onDark ?? bg.computeLuminance() < 0.5;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: ringWidth > 0
            ? Border.all(
                color: ringColor ?? Colors.transparent,
                width: ringWidth,
              )
            : null,
      ),
      child: TanovaMark(size: size * 0.55, onDark: markWhite),
    );
  }
}

/// A loading state in the brand's own hand: the brush stroke draws itself. It
/// stands in for a spinner. With animations switched off it is the still mark.
class TanovaStrokeLoader extends StatefulWidget {
  const TanovaStrokeLoader({
    super.key,
    this.size = 84,
    this.onDark,
    this.label,
  });

  final double size;
  final bool? onDark;

  /// One line under the mark ("Checking the weather in Harare…").
  final String? label;

  @override
  State<TanovaStrokeLoader> createState() => _TanovaStrokeLoaderState();
}

class _TanovaStrokeLoaderState extends State<TanovaStrokeLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void initState() {
    super.initState();
    _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    if (still) _c.stop();
    final mark = TanovaMark(size: widget.size, onDark: widget.onDark);
    return Semantics(
      label: widget.label ?? 'Loading',
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            still
                ? mark
                : AnimatedBuilder(
                    animation: _c,
                    child: mark,
                    builder: (context, child) {
                      // The stroke sweeps in from the left, holds, then fades.
                      final t = _c.value;
                      final reveal = (t / 0.7).clamp(0.0, 1.0);
                      final fade = t < 0.85 ? 1.0 : (1 - (t - 0.85) / 0.15);
                      return Opacity(
                        opacity: fade,
                        child: ShaderMask(
                          blendMode: BlendMode.dstIn,
                          shaderCallback: (rect) => LinearGradient(
                            stops: [(reveal - 0.15).clamp(0.0, 1.0), reveal],
                            colors: const [Colors.white, Colors.transparent],
                          ).createShader(rect),
                          child: child,
                        ),
                      );
                    },
                  ),
            if (widget.label != null) ...[
              const SizedBox(height: 14),
              Text(
                widget.label!,
                textAlign: TextAlign.center,
                style: TextStyles(context).description().copyWith(fontSize: 14),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
