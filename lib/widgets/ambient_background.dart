import 'package:flutter/material.dart';

/// Warm ambient washes behind the app content.
///
/// Two soft radial gradients, anchored opposite corners, so glass surfaces have
/// something luminous to refract. Purely decorative: ignores pointer input.
class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final warm = dark ? const Color(0xFF5D1800) : const Color(0xFFFFDBD0);
    final sand = dark ? const Color(0xFF3A241C) : const Color(0xFFFDE8D7);

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          top: -160,
          right: -140,
          child: IgnorePointer(child: _Orb(color: warm, size: 440, alpha: dark ? 0.28 : 0.45)),
        ),
        Positioned(
          bottom: -140,
          left: -120,
          child: IgnorePointer(child: _Orb(color: sand, size: 400, alpha: dark ? 0.22 : 0.40)),
        ),
        child,
      ],
    );
  }
}

class _Orb extends StatelessWidget {
  const _Orb({required this.color, required this.size, required this.alpha});

  final Color color;
  final double size;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: 0.62,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}