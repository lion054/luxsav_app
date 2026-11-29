import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';

/// The round − / + button used by every counter in the app.
class StepButton extends StatelessWidget {
  const StepButton({
    super.key,
    required this.icon,
    required this.enabled,
    required this.onTap,
    this.semanticLabel,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: ExcludeSemantics(
        child: Opacity(
          opacity: enabled ? 1 : 0.4,
          child: Material(
            color: b.fill,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: enabled ? onTap : null,
              child: SizedBox(
                width: 34,
                height: 34,
                child: Icon(icon, size: 18, color: b.primary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
