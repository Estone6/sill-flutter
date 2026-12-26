import 'package:flutter/material.dart';
import 'motion.dart';
import 'plant.dart';

/// The logo: a pot that smiles, with two leaves. [t] grows it, from 0 to 1.
class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 48, this.t = 1});
  final double size, t;
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _LogoPainter(t));
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..translate(size.width / 2, size.height * .97)
      ..scale(size.width / 206);
    final land = Curves.easeOutBack.transform(ramp(t, 0, .4));
    canvas.scale(land);
    for (final s in const [-1.0, 1.0]) {
      final g = Curves.easeOutBack.transform(
        ramp(t, s < 0 ? .35 : .45, s < 0 ? .85 : 1),
      );
      if (g <= 0) continue;
      canvas
        ..save()
        ..translate(0, -110)
        ..scale(g)
        ..drawPath(
          Path()
            ..moveTo(0, 0)
            ..cubicTo(s * 2, -46, s * 30, -78, s * 72, -78)
            ..cubicTo(s * 72, -34, s * 40, -4, 0, 0)
            ..close(),
          Paint()
            ..color = s < 0 ? const Color(0xFF4CBB74) : const Color(0xFF1F8F57),
        )
        ..restore();
    }
    paintPot(
      canvas,
      Pot.sky,
      Pose(mood: t > .75 ? .8 : .5, blink: t < .3 ? 1 : 0, wet: .5),
    );
  }

  @override
  bool shouldRepaint(_LogoPainter o) => o.t != t;
}
