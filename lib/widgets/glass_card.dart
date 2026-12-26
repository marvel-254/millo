import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Frosted glass surface: `ClipRRect` + `BackdropFilter` + 1px border.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.blur = 20,
    this.cornerRadius = 20,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final double blur;
  final double cornerRadius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? const Color(0xFF1C1C19) : Colors.white;
    final fill = base.withValues(alpha: 0.85);
    final borderColor =
        (dark ? const Color(0xFF59413A) : const Color(0xFFE1BFB5)).withValues(alpha: 0.60);

    return ClipRRect(
      borderRadius: BorderRadius.circular(cornerRadius),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          decoration: BoxDecoration(
            color: fill,
            border: Border.all(color: borderColor),
            borderRadius: BorderRadius.circular(cornerRadius),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}