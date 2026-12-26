import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'can.dart';
import 'motion.dart';
import 'plant.dart';

/// The picture behind the first three pages. [t] is how far you have swiped,
/// from 0 to 2: a sad sunflower, a drink, and a happy one.
class StoryPainter extends CustomPainter {
  StoryPainter({required this.t, required this.intro, required this.time});
  final double t, intro, time;

  @override
  void paint(Canvas canvas, Size size) {
    final k = math.min(size.width / 372, size.height / 462);
    final foot = Offset(
      size.width / 2 + 18 * k * (1 - ramp(t, 1, 1.6)),
      size.height - 18 * k,
    );
    // Lands on the first page.
    final fall = Curves.bounceOut.transform(ramp(intro, 0, .75));
    final up = ramp(t, 1.02, 1.8), rise = Curves.elasticOut.transform(up);
    double limp(double lag) =>
        1 -
        .38 * ramp(t, .45, 1) -
        .62 * (up == 0 ? 0 : rise + (1 - up) * lag * up);
    final joy = ramp(t, 1.3, 1.7);
    final pour = ramp(t, .35, .8) * (1 - ramp(t, 1.1, 1.4));
    canvas
      ..save()
      ..translate(foot.dx, foot.dy)
      ..scale(k)
      ..translate(-160, -440 - 520 * (1 - fall));
    PlantPainter(
      Kind.sunflower,
      Pot.sky,
      Pose(
        limp: [limp(0), limp(.5), limp(-.4)],
        grow: .78 + .22 * joy,
        bloom: .12 + .88 * ramp(t, 1.1, 1.9),
        mood: .04 + .5 * ramp(t, .5, 1) + .46 * joy,
        wet: .05 + .95 * ramp(t, .5, 1.6),
        gaze: Offset(1.0 * pour, -.8 * pour),
        sway: math.sin(time * 1.6) * .03 + math.sin(t * math.pi) * .05,
        blink: time % 3.4 > 3.24 ? 1 : 0,
        squash: math.sin(ramp(intro, .28, .6) * math.pi) * .06,
        time: time,
      ),
    ).paint(canvas, PlantPainter.stage);
    canvas.restore();
    if (pour > 0) _can(canvas, foot, k, pour);
    if (joy > 0) _petals(canvas, foot, k, joy);
  }

  void _can(Canvas canvas, Offset foot, double k, double pour) {
    const tilt = -.66;
    final e = Curves.easeInOutCubic.transform(pour);
    final soil = foot + PlantPainter.soil * k;
    final spot = soil + Offset(8 * k, -112 * k) - CanPainter.tip(tilt) * k;
    final at = spot + Offset(230, -70) * k * (1 - e);
    final lean = tilt * Curves.easeInOut.transform(ramp(pour, .7, 1));
    if (pour > .9) {
      final tip = at + CanPainter.tip(lean) * k, drop = Paint();
      for (var i = 0; i < 26; i++) {
        final s = (time * 2.1 + i * .618) % 1;
        final p =
            tip +
            Offset((i % 7 - 3) * 4.0 - 14 * s, 8 + 104 * s * s + 6 * s) * k;
        drop.color = Color(
          i.isEven ? 0xFF4E9FF8 : 0xFF9CCDFF,
        ).withValues(alpha: ramp(pour, .9, 1));
        canvas.drawOval(
          Rect.fromCenter(center: p, width: 4.6 * k, height: (6 + 5 * s) * k),
          drop,
        );
      }
    }
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(lean)
      ..scale(k)
      ..translate(-60, -50);
    const CanPainter().paint(canvas, CanPainter.size);
    canvas.restore();
  }

  void _petals(Canvas canvas, Offset foot, double k, double joy) {
    for (var i = 0; i < 14; i++) {
      final s = (time * .13 + i * .618) % 1, x = (i * 97 % 300) - 150.0;
      final p =
          foot + Offset(x + math.sin(time * 1.4 + i) * 16, -430 + 420 * s) * k;
      canvas
        ..save()
        ..translate(p.dx, p.dy)
        ..rotate(time * 1.3 + i)
        ..scale(1, .4 + .6 * math.cos(time * 1.7 + i).abs())
        ..drawOval(
          Rect.fromCenter(center: Offset.zero, width: 8 * k, height: 14 * k),
          Paint()
            ..color = const [
              Color(0xFFFFCB3D),
              Color(0xFFF7A91E),
              Color(0xFF7FD29A),
            ][i % 3].withValues(alpha: joy * math.sin(s * math.pi)),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(StoryPainter o) => true;
}
