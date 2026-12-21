import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/sl_palette.dart';

/// Ilustrasi locker biru (tertutup / terbuka) sesuai Figma.
class LockerArt extends StatelessWidget {
  final bool open;
  final double height;
  const LockerArt({super.key, this.open = false, this.height = 220});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: open ? 'Locker terbuka' : 'Locker tertutup',
      child: SizedBox(
        height: height,
        width: height * 0.82,
        child: CustomPaint(painter: _LockerPainter(open, context.sl.isDark)),
      ),
    );
  }
}

class _LockerPainter extends CustomPainter {
  final bool open;
  final bool dark;
  _LockerPainter(this.open, this.dark);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;

    // Bayangan lantai
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w / 2, h * 0.97), width: w * 0.92, height: h * 0.05),
      Paint()..color = (dark ? const Color(0xFF3B7BFF) : const Color(0xFF6FA8E8)).withAlpha(dark ? 60 : 70),
    );

    // Rangka
    final frame = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * .08, 0, w * .84, h * .94),
      Radius.circular(w * .09),
    );
    canvas.drawRRect(frame,
        Paint()..color = dark ? const Color(0xFF2A3FA8) : const Color(0xFF1B2A8C));
    if (dark) {
      canvas.drawRRect(
        frame,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Colors.white.withAlpha(60),
      );
    }

    final inner = Rect.fromLTWH(w * .15, h * .045, w * .70, h * .85);
    final innerR = RRect.fromRectAndRadius(inner, Radius.circular(w * .06));

    if (!open) {
      canvas.drawRRect(
        innerR,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF4A9BFF), Color(0xFF1259DB)],
          ).createShader(inner),
      );
      final vent = Paint()
        ..color = Colors.white.withAlpha(235)
        ..strokeWidth = math.max(2.0, h * .012)
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 3; i++) {
        final y = inner.top + h * .07 + i * h * .035;
        canvas.drawLine(Offset(inner.left + w * .12, y),
            Offset(inner.right - w * .12, y), vent);
      }
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(inner.right - w * .09, h * .45),
              width: w * .03,
              height: h * .15),
          Radius.circular(w * .02),
        ),
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(Offset(w * .5, inner.bottom - h * .06), w * .022,
          Paint()..color = const Color(0xFFBFE0FF));
    } else {
      // Ruang dalam
      canvas.drawRRect(
          innerR, Paint()..color = dark ? const Color(0xFF0A1250) : const Color(0xFF141F6E));
      final shelfY = inner.top + inner.height * .40;
      canvas.drawLine(
        Offset(inner.left + 6, shelfY),
        Offset(inner.right - 6, shelfY),
        Paint()
          ..color = Colors.white.withAlpha(50)
          ..strokeWidth = 2,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(inner.right - w * .26, shelfY - h * .09, w * .17,
              h * .09),
          Radius.circular(w * .02),
        ),
        Paint()..color = const Color(0xFF9DD0F5),
      );
      // Daun pintu terbuka (engsel di kiri)
      final leaf = Path()
        ..moveTo(inner.left, inner.top)
        ..lineTo(inner.left + inner.width * .26, inner.top + inner.height * .04)
        ..lineTo(
            inner.left + inner.width * .26, inner.bottom - inner.height * .04)
        ..lineTo(inner.left, inner.bottom)
        ..close();
      canvas.drawPath(
        leaf,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFF3F8EFF), Color(0xFF1B5FE0)],
          ).createShader(inner),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LockerPainter old) =>
      old.open != open || old.dark != dark;
}

/// Lingkaran besar status "terbuka" (tanpa hitung mundur: pintu mengunci
/// sendiri saat ditutup, dibaca dari sensor pintu).
class SLDial extends StatelessWidget {
  final IconData icon;
  final double size;
  const SLDial({super.key, this.icon = Icons.lock_open_rounded, this.size = 150});

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(size: Size(size, size), painter: _RingPainter(p.gradA)),
          Container(
            width: size * 0.66,
            height: size * 0.66,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [p.gradA, p.gradB],
              ),
              boxShadow: [
                BoxShadow(
                    color: p.gradA.withAlpha(90),
                    blurRadius: 24,
                    offset: const Offset(0, 10)),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: size * 0.3),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final Color color;
  _RingPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(6, 6, size.width - 12, size.height - 12);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..color = color.withAlpha(36),
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 1.55,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 9
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.color != color;
}
