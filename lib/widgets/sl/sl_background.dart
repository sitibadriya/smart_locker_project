import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/sl_palette.dart';

/// Latar gradasi lembut + cahaya biru (sesuai Figma).
class SLBackground extends StatelessWidget {
  final Widget child;
  const SLBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    final overlay = p.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay.copyWith(statusBarColor: Colors.transparent),
      child: Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [p.bgTop, p.bgBottom],
            ),
          ),
        ),
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(p.isDark ? -0.9 : 0.9, -0.95),
                radius: 0.9,
                colors: [p.glowA.withAlpha(p.isDark ? 150 : 140), p.glowA.withAlpha(0)],
              ),
            ),
          ),
        ),
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-0.9, 0.95),
                radius: 0.85,
                colors: [p.glowB.withAlpha(110), p.glowB.withAlpha(0)],
              ),
            ),
          ),
        ),
        child,
      ],
      ),
    );
  }
}

/// Halaman penuh: latar + Material transparan.
class SLPage extends StatelessWidget {
  final Widget child;
  const SLPage({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return SLBackground(
      child: Material(type: MaterialType.transparency, child: child),
    );
  }
}
