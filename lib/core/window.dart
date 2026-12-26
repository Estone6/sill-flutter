import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'motion.dart';
import 'theme.dart';

/// One big quiet circle behind a page.
class Ripples extends CustomPainter {
  const Ripples.plain(this.color, {required this.at, required this.r});
  final Color color;
  final Alignment at;
  final double r; // of the height
  @override
  void paint(Canvas canvas, Size size) => canvas.drawCircle(
    at.alongSize(size),
    size.height * r,
    Paint()..color = color,
  );
  @override
  bool shouldRepaint(Ripples o) => o.color != color;
}

/// The sky at any hour: top, bottom, hills, and how dark it is.
({Color high, Color low, Color hill, double night}) skyAt(double hour) {
  const keys = [
    (0.0, Color(0xFF1E2B5C), Color(0xFF47589B), Color(0xFF2A4470), 1.0),
    (5.0, Color(0xFF33457F), Color(0xFF8E86BE), Color(0xFF3B5C80), .8),
    (7.0, Color(0xFF8CC4F6), Color(0xFFFFDFC4), Color(0xFF86C9A2), 0.0),
    (10.0, Color(0xFF7CC0FF), Color(0xFFD8EEFF), Color(0xFF8FD6A4), 0.0),
    (16.5, Color(0xFF7CBDFB), Color(0xFFE3F1FF), Color(0xFF8AD09F), 0.0),
    (19.0, Color(0xFF8A9BE4), Color(0xFFFFC4A3), Color(0xFF79B49C), .1),
    (21.0, Color(0xFF2B3A73), Color(0xFF6D6AAE), Color(0xFF35557D), .9),
    (24.0, Color(0xFF1E2B5C), Color(0xFF47589B), Color(0xFF2A4470), 1.0),
  ];
  var i = 0;
  while (keys[i + 1].$1 < hour) {
    i++;
  }
  final a = keys[i], b = keys[i + 1], t = ramp(hour, a.$1, b.$1);
  return (
    high: Color.lerp(a.$2, b.$2, t)!,
    low: Color.lerp(a.$3, b.$3, t)!,
    hill: Color.lerp(a.$4, b.$4, t)!,
    night: a.$5 + (b.$5 - a.$5) * t,
  );
}

/// The wall, an arched window with the real time of day outside, and the
/// sill along the bottom edge that the plants stand on.
class WindowPainter extends CustomPainter {
  WindowPainter({
    required this.hour,
    required this.drift,
    required this.slide,
    required this.ledge,
    this.top = 0,
    this.open = 1,
  }) : super(repaint: Listenable.merge([drift, slide]));
  final double hour;

  /// Clouds, from 0 to 1, over and over.
  final Animation<double> drift;

  /// How far the plants have been swiped, in plants. The view shifts a little.
  final ValueNotifier<double> slide;

  /// Height of the sill.
  final double ledge;
  final double top, open;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, floor = size.height - ledge;
    canvas.drawRect(Offset.zero & size, Paint()..color = C.stage);
    final wide = math.min(w * .8, (floor - top) * .82), mid = w / 2;
    final box = Rect.fromLTRB(mid - wide / 2, top, mid + wide / 2, floor + 4);
    RRect arch(double by) => RRect.fromRectAndCorners(
      box.inflate(by),
      topLeft: Radius.circular(wide / 2 + by),
      topRight: Radius.circular(wide / 2 + by),
    );
    final sky = skyAt(hour), glass = arch(0);
    canvas
      ..drawRRect(
        arch(13).shift(const Offset(0, 8)),
        Paint()
          ..color = const Color(0x24284A78)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
      )
      ..drawRRect(arch(13), Paint()..color = Colors.white)
      ..drawRRect(arch(3), Paint()..color = const Color(0xFFDCE6F2))
      ..save()
      ..clipRRect(glass)
      ..drawRect(
        box,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [sky.high, sky.low],
            stops: const [0, .8],
          ).createShader(box),
      );
    final shift = -slide.value * 9;
    if (sky.night > .3) {
      final star = Paint()
        ..color = Colors.white.withValues(alpha: .8 * sky.night);
      for (var i = 0; i < 26; i++) {
        final x = (i * 73 % 100) / 100, y = (i * 41 % 60) / 100;
        canvas.drawCircle(
          box.topLeft + Offset(x * wide + shift * .3, y * box.height),
          1 + i % 3 * .5,
          star,
        );
      }
    }
    // Sun or moon
    final sun = box.topLeft + Offset(wide * .73 + shift * .5, box.height * .2);
    final glow = Color.lerp(
      const Color(0xFFFFF2C4),
      const Color(0xFFE9EEFF),
      sky.night,
    )!;
    canvas
      ..drawCircle(sun, 52, Paint()..color = glow.withValues(alpha: .28))
      ..drawCircle(sun, 36, Paint()..color = glow.withValues(alpha: .4))
      ..drawCircle(sun, 24, Paint()..color = glow);
    final cloud = Paint()
      ..color = Colors.white.withValues(alpha: .92 - .7 * sky.night);
    for (final (x, y, s, v) in const [
      (.1, .3, 1.0, 1.0),
      (.62, .42, .72, 2.0),
      (.38, .13, .6, 1.0),
    ]) {
      final at = ((x + drift.value * v) % 1) * (wide + 150) - 75;
      _cloud(
        canvas,
        box.topLeft + Offset(at + shift * (1 + s), box.height * y),
        s * wide / 290,
        cloud,
      );
    }
    void hills(double y, double high, double from, Color c, double move) {
      final p = Path()..moveTo(box.left - 40, box.bottom);
      for (var x = -40.0; x <= wide + 40; x += 10) {
        p.lineTo(
          box.left + x,
          box.bottom -
              box.height * y -
              math.sin((x + move) / wide * 5 + from) * high,
        );
      }
      canvas.drawPath(
        p
          ..lineTo(box.right + 40, box.bottom)
          ..close(),
        Paint()..color = c,
      );
    }

    hills(.2, 15, .6, Color.lerp(sky.hill, sky.low, .5)!, -shift);
    hills(.11, 17, 3.2, sky.hill, -shift * 2.2);
    canvas
      ..restore()
      ..drawRRect(
        glass,
        Paint()
          ..color = const Color(0x18294A78)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    // Bars
    final bar = Paint()..color = Colors.white;
    canvas
      ..drawRect(Rect.fromLTRB(mid - 4.5, box.top - 2, mid + 4.5, floor), bar)
      ..drawRect(
        Rect.fromLTRB(
          box.left - 2,
          box.top + wide / 2 - 4,
          box.right + 2,
          box.top + wide / 2 + 5,
        ),
        bar,
      );
    // Sill
    canvas
      ..drawRect(
        Rect.fromLTRB(0, floor + ledge - 6, w, floor + ledge + 9),
        Paint()
          ..color = const Color(0x2E284A78)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      )
      ..drawRect(
        Rect.fromLTRB(0, floor, w, floor + ledge * .62),
        Paint()..color = const Color(0xFFFDFEFF),
      )
      ..drawRect(
        Rect.fromLTRB(0, floor + ledge * .62, w, floor + ledge),
        Paint()..color = const Color(0xFFD6E1EE),
      );
  }

  void _cloud(
    Canvas canvas,
    Offset at,
    double s,
    Paint paint,
  ) => canvas.drawPath(
    Path()
      ..addOval(
        Rect.fromCircle(center: at + Offset(-24 * s, 0), radius: 15 * s),
      )
      ..addOval(
        Rect.fromCircle(center: at + Offset(-2 * s, -9 * s), radius: 22 * s),
      )
      ..addOval(Rect.fromCircle(center: at + Offset(24 * s, 0), radius: 14 * s))
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
            at.dx - 39 * s,
            at.dy - 2 * s,
            at.dx + 38 * s,
            at.dy + 15 * s,
          ),
          Radius.circular(9 * s),
        ),
      ),
    paint,
  );

  @override
  bool shouldRepaint(WindowPainter o) =>
      o.hour != hour || o.ledge != ledge || o.top != top;
}
