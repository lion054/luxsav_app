import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/themes.dart';

/// LuxSav's logo: the arches-and-dots mark with the name beside it, or the
/// mark alone where there is no room for the name (the favicon's shape).
/// Green on light backgrounds, gold on dark ones and on the brand's green; pass
/// [onDark] to force the gold when the surface is green whatever the theme.
class LuxLogo extends StatelessWidget {
  const LuxLogo.full({super.key, this.height = 28, this.onDark})
    : _markOnly = false;

  const LuxLogo.mark({super.key, this.height = 28, this.onDark})
    : _markOnly = true;

  final double height;
  final bool? onDark;
  final bool _markOnly;

  @override
  Widget build(BuildContext context) {
    final gold = onDark ?? !AppTheme.isLightMode;
    final asset =
        'assets/images/brand/luxsav_${_markOnly ? 'mark' : 'logo'}_${gold ? 'gold' : 'green'}.png';
    return Image.asset(
      asset,
      height: height,
      fit: BoxFit.contain,
      semanticLabel: 'LuxSav',
    );
  }
}
