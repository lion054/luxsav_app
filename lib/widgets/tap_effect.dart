import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A button's press: it sinks a little under the finger with a light tap of
/// haptics, and acts the moment the finger lifts.
///
/// It used to wait 280 ms before acting, and sank to 90%: both read as lag on a
/// phone. Now it answers at once and springs back.
class TapEffect extends StatefulWidget {
  const TapEffect({
    super.key,
    this.isClickable = true,
    required this.onClick,
    required this.child,
  });

  final bool isClickable;
  final VoidCallback onClick;
  final Widget child;

  @override
  State<TapEffect> createState() => _TapEffectState();
}

class _TapEffectState extends State<TapEffect> {
  bool _down = false;

  void _press(bool down) {
    if (!widget.isClickable || _down == down) return;
    if (down) HapticFeedback.lightImpact();
    setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTapDown: (_) => _press(true),
    onTapUp: (_) => _press(false),
    onTapCancel: () => _press(false),
    onTap: widget.isClickable ? widget.onClick : null,
    child: AnimatedScale(
      scale: _down ? 0.97 : 1,
      duration: Duration(milliseconds: _down ? 90 : 260),
      curve: _down ? Curves.easeOut : Curves.easeOutBack,
      child: widget.child,
    ),
  );
}

/// A card's press: it sinks slightly while held and springs back, without
/// taking the tap from the card's own InkWell underneath.
class PressableScale extends StatefulWidget {
  const PressableScale({super.key, required this.child, this.scale = 0.975});

  final Widget child;
  final double scale;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _set(true),
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: AnimatedScale(
      scale: _down ? widget.scale : 1,
      duration: Duration(milliseconds: _down ? 110 : 280),
      curve: _down ? Curves.easeOut : Curves.easeOutBack,
      child: widget.child,
    ),
  );
}

/// Content that rises gently into place when it first appears, after [delay],
/// so a page assembles itself rather than appearing all at once.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = 18,
  });

  final Widget child;
  final Duration delay;
  final double offset;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  late final _t = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
  Timer? _wait;

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _c.forward();
    } else {
      // Cancelled if the page goes before it starts.
      _wait = Timer(widget.delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reduced motion: shown in place, no rise.
    if (MediaQuery.of(context).disableAnimations) _c.value = 1;
  }

  @override
  void dispose() {
    _wait?.cancel();
    _t.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _t,
    builder: (_, child) => Opacity(
      opacity: _t.value,
      child: Transform.translate(
        offset: Offset(0, widget.offset * (1 - _t.value)),
        child: child,
      ),
    ),
    child: widget.child,
  );
}
