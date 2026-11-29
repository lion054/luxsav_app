import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/modules/auth/auth_sheet.dart';
import 'package:luxsav_companion/modules/onboarding/personalise_screen.dart';
import 'package:luxsav_companion/modules/startup/catalogue_gate.dart';
import 'package:luxsav_companion/constants/localfiles.dart';
import 'package:video_player/video_player.dart';

/// First run: three film-backed screens that say what LuxSav arranges, then the
/// three ways in (plan a first trip, sign in, or look around).
///
/// The same deck as PeachPy Eye's onboarding — the brand and Skip at the top,
/// a headline, one line and three things it does, dots and one button — in
/// LuxSav's charcoal, gold and green, over a muted film of each: arriving by helicopter,
/// a day on safari, and where you wake up. Each film loops, plays only while
/// its page is on screen, and shows its still until it is ready, so the deck
/// never opens on a black frame.
class LuxSavIntroScreen extends StatefulWidget {
  const LuxSavIntroScreen({super.key});

  @override
  State<LuxSavIntroScreen> createState() => _LuxSavIntroScreenState();
}

class _LuxSavIntroScreenState extends State<LuxSavIntroScreen> {
  final _pager = PageController();
  int _page = 0;

  static List<_Slide> get _slides => [
    _Slide(
      film: 'assets/videos/luxsav_onboarding_transport.mp4',
      still: 'assets/images/luxsav_onboarding_transport.jpg',
      icon: Icons.flight_takeoff_rounded,
      eyebrow: Loc.alized.onb_transport_eyebrow,
      title: Loc.alized.onb_transport_title,
      body: Loc.alized.onb_transport_body,
      features: [
        (Icons.airplanemode_active_rounded, Loc.alized.onb_transport_f1),
        (Icons.directions_car_filled_rounded, Loc.alized.onb_transport_f2),
        (Icons.sync_alt_rounded, Loc.alized.onb_transport_f3),
      ],
    ),
    _Slide(
      film: 'assets/videos/luxsav_onboarding_safari.mp4',
      still: 'assets/images/luxsav_onboarding_safari.jpg',
      icon: Icons.landscape_rounded,
      eyebrow: Loc.alized.onb_safari_eyebrow,
      title: Loc.alized.onb_safari_title,
      body: Loc.alized.onb_safari_body,
      features: [
        (Icons.wb_twilight_rounded, Loc.alized.onb_safari_f1),
        (Icons.explore_rounded, Loc.alized.onb_safari_f2),
        (Icons.sailing_rounded, Loc.alized.onb_safari_f3),
      ],
    ),
    _Slide(
      film: 'assets/videos/luxsav_onboarding_stays.mp4',
      still: 'assets/images/luxsav_onboarding_stays.jpg',
      icon: Icons.king_bed_rounded,
      eyebrow: Loc.alized.onb_stays_eyebrow,
      title: Loc.alized.onb_stays_title,
      body: Loc.alized.onb_stays_body,
      features: [
        (Icons.villa_rounded, Loc.alized.onb_stays_f1),
        (Icons.room_service_rounded, Loc.alized.onb_stays_f2),
        (Icons.receipt_long_rounded, Loc.alized.onb_stays_f3),
      ],
    ),
  ];

  bool get _onLast => _page == _slides.length - 1;

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  void _next() {
    HapticFeedback.lightImpact();
    _pager.nextPage(
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
    );
  }

  void _skip() {
    HapticFeedback.lightImpact();
    _pager.animateToPage(
      _slides.length - 1,
      duration: const Duration(milliseconds: 620),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _browse() async {
    await Get.find<AccountController>().finishOnboarding();
    Get.offAll(() => const CatalogueGate(), transition: Transition.fadeIn);
  }

  Future<void> _signIn() async {
    final ok = await AuthSheet.show(context);
    if (ok) {
      Get.offAll(() => const CatalogueGate(), transition: Transition.fadeIn);
    }
  }

  @override
  Widget build(BuildContext context) {
    final slides = _slides;
    final small = MediaQuery.of(context).size.height < 700;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: LuxColors.charcoal,
        body: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _pager,
              itemCount: slides.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (_, i) => _SlideView(
                slide: slides[i],
                active: i == _page,
                small: small,
                last: i == slides.length - 1,
              ),
            ),
            // The brand and Skip stay put, at the top, while the pages slide beneath.
            Align(
              alignment: Alignment.topCenter,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 10, 12, 0),
                  child: Row(
                    children: [
                      Image.asset(
                        Localfiles.logoWhite,
                        height: 30,
                        semanticLabel: 'LuxSav',
                      ),
                      const Spacer(),
                      AnimatedOpacity(
                        opacity: _onLast ? 0 : 1,
                        duration: const Duration(milliseconds: 250),
                        child: IgnorePointer(
                          ignoring: _onLast,
                          child: TextButton(
                            onPressed: _skip,
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                              minimumSize: const Size(48, 44),
                            ),
                            child: Text(
                              Loc.alized.onb_skip,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                color: Colors.white70,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(24, 0, 24, small ? 12 : 20),
                  child: _controls(slides.length),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _controls(int count) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Semantics(
        label: Loc.alized.onb_page(_page + 1, count),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(count, (i) {
            final on = i == _page;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              height: 4,
              width: on ? 26 : 6,
              decoration: BoxDecoration(
                color: on ? LuxColors.gold : Colors.white38,
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
      ),
      const SizedBox(height: 18),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        child: _onLast
            ? Column(
                key: const ValueKey('ways-in'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  _SolidButton(
                    label: Loc.alized.plan_first_trip,
                    onTap: () => Get.to(() => const PersonaliseScreen()),
                  ),
                  const SizedBox(height: 10),
                  _GhostButton(label: Loc.alized.sign_in, onTap: _signIn),
                  TextButton(
                    onPressed: _browse,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 44),
                    ),
                    child: Text(
                      Loc.alized.browse_first,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        decoration: TextDecoration.underline,
                        decorationColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              )
            : Padding(
                key: const ValueKey('continue'),
                padding: const EdgeInsets.only(bottom: 44),
                child: _SolidButton(
                  label: Loc.alized.continue_btn,
                  onTap: _next,
                ),
              ),
      ),
    ],
  );
}

class _Slide {
  const _Slide({
    required this.film,
    required this.still,
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.features,
  });

  final String film;
  final String still;
  final IconData icon;
  final String eyebrow;
  final String title;
  final String body;
  final List<(IconData, String)> features;
}

/// One page: the film full-bleed, darkened at the foot, and the words over it.
class _SlideView extends StatefulWidget {
  const _SlideView({
    required this.slide,
    required this.active,
    required this.small,
    this.last = false,
  });

  final _Slide slide;
  final bool active;
  final bool small;

  /// The last page carries three buttons, not one: its words sit higher.
  final bool last;

  @override
  State<_SlideView> createState() => _SlideViewState();
}

class _SlideViewState extends State<_SlideView> {
  VideoPlayerController? _film;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    final c = VideoPlayerController.asset(
      widget.slide.film,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _film = c;
    c
        .initialize()
        .then((_) async {
          if (!mounted) return;
          await c.setVolume(0);
          await c.setLooping(true);
          if (widget.active) await c.play();
          setState(() => _ready = true);
        })
        .catchError((_) {
          // No film (an emulator without a decoder, a test): the still stays.
        });
  }

  @override
  void didUpdateWidget(covariant _SlideView old) {
    super.didUpdateWidget(old);
    final c = _film;
    if (c == null || !_ready || old.active == widget.active) return;
    if (widget.active) {
      c.seekTo(Duration.zero);
      c.play();
    } else {
      c.pause();
    }
  }

  @override
  void dispose() {
    _film?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.slide;
    final film = _film;
    final small = widget.small;
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(s.still, fit: BoxFit.cover),
        if (film != null)
          AnimatedOpacity(
            opacity: _ready ? 1 : 0,
            duration: const Duration(milliseconds: 600),
            child: _ready
                ? FittedBox(
                    fit: BoxFit.cover,
                    clipBehavior: Clip.hardEdge,
                    child: SizedBox(
                      width: film.value.size.width,
                      height: film.value.size.height,
                      child: VideoPlayer(film),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        // Black at the top for the brand, clear through the middle, deep black
        // at the foot where the words and buttons sit.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, 0.16, 0.34, 0.58, 1],
              colors: [
                Color(0x8C1C1C1C),
                Color(0x001C1C1C),
                Color(0x591C1C1C),
                Color(0xD91C1C1C),
                Color(0xF21C1C1C),
              ],
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              0,
              24,
              widget.last ? (small ? 230 : 268) : (small ? 150 : 190),
            ),
            child: AnimatedSlide(
              offset: widget.active ? Offset.zero : const Offset(0, 0.04),
              duration: const Duration(milliseconds: 520),
              curve: Curves.easeOutCubic,
              child: AnimatedOpacity(
                opacity: widget.active ? 1 : 0,
                duration: const Duration(milliseconds: 420),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: LuxColors.green,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: LuxColors.gold.withValues(alpha: 0.6),
                            ),
                          ),
                          child: Icon(s.icon, color: LuxColors.gold, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          s.eyebrow.toUpperCase(),
                          style: TextStyles(context).description().copyWith(
                            color: LuxColors.gold,
                            fontSize: 11.5,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: small ? 12 : 16),
                    Text(
                      s.title,
                      style: TextStyles(context)
                          .heading(fontSize: small ? 34 : 42)
                          .copyWith(color: Colors.white, height: 1.04),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      s.body,
                      style: TextStyles(context).regular().copyWith(
                        color: Colors.white.withValues(alpha: 0.84),
                        fontSize: small ? 14 : 15.5,
                        height: 1.5,
                      ),
                    ),
                    SizedBox(height: small ? 14 : 20),
                    for (final (i, (icon, label)) in s.features.indexed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _FeatureRow(
                          icon: icon,
                          label: label,
                          delay: Duration(milliseconds: 140 + i * 110),
                          shown: widget.active,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One thing LuxSav arranges, on frosted glass over the film.
class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.label,
    required this.delay,
    required this.shown,
  });

  final IconData icon;
  final String label;
  final Duration delay;
  final bool shown;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    key: ValueKey(shown),
    // Rises in, one after another, each time its page comes into view.
    tween: Tween(begin: shown ? 0.0 : 1.0, end: 1.0),
    duration: const Duration(milliseconds: 460) + delay,
    curve: Interval(
      delay.inMilliseconds / (460 + delay.inMilliseconds),
      1,
      curve: Curves.easeOutCubic,
    ),
    builder: (_, t, child) => Opacity(
      opacity: t,
      child: Transform.translate(offset: Offset(0, 10 * (1 - t)), child: child),
    ),
    child: Semantics(
      label: label,
      child: _Glass(
        radius: 14,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 11, 14, 11),
          child: Row(
            children: [
              Icon(icon, size: 18, color: LuxColors.gold),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyles(context).regular().copyWith(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Frosted glass: the film blurred behind a faint white veil and a hairline.
class _Glass extends StatelessWidget {
  const _Glass({required this.child, this.radius = 14});

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        ),
        child: child,
      ),
    ),
  );
}

/// LuxSav's main button: gold, with charcoal words (as on the welcome screen).
class _SolidButton extends StatelessWidget {
  const _SolidButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 54,
    width: double.infinity,
    child: FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: LuxColors.gold,
        foregroundColor: LuxColors.charcoal,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LuxRadius.control),
        ),
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          letterSpacing: 2.2,
        ),
      ),
      child: Text(label.toUpperCase()),
    ),
  );
}

/// An outlined button that reads on the film.
class _GhostButton extends StatelessWidget {
  const _GhostButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 52,
    width: double.infinity,
    child: OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: const BorderSide(color: LuxColors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LuxRadius.control),
        ),
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          letterSpacing: 2.2,
        ),
      ),
      child: Text(label.toUpperCase()),
    ),
  );
}
