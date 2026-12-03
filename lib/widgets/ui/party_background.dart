import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Fundo em gradiente com "bolhas" de luz neon flutuando devagar.
class PartyBackground extends StatefulWidget {
  const PartyBackground({super.key, required this.child});

  final Widget child;

  @override
  State<PartyBackground> createState() => _PartyBackgroundState();
}

class _PartyBackgroundState extends State<PartyBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.bgTop, AppColors.bgBottom],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final t = _c.value * 2 * math.pi;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    _Blob(
                      alignment: Alignment(-0.9 + 0.15 * math.sin(t), -0.85),
                      color: AppColors.pink,
                      size: 340,
                    ),
                    _Blob(
                      alignment: Alignment(1.0, -0.1 + 0.2 * math.cos(t)),
                      color: AppColors.violet,
                      size: 380,
                    ),
                    _Blob(
                      alignment: Alignment(-0.6 + 0.2 * math.cos(t), 1.0),
                      color: AppColors.sky,
                      size: 320,
                      opacity: 0.22,
                    ),
                  ],
                );
              },
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({
    required this.alignment,
    required this.color,
    required this.size,
    this.opacity = 0.32,
  });

  final Alignment alignment;
  final Color color;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                color.withValues(alpha: opacity),
                color.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
