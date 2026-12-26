import 'dart:math' as math;
import 'package:flutter/material.dart';

/// The watering can, 120 by 100, with its spout on the left.
class CanPainter extends CustomPainter {
  const CanPainter();
  static const size = Size(120, 100);

  /// The middle of the rose, where water leaves, from the can's centre.
  static const _rose = Offset(-47, -20);
  static Offset tip(double tilt) => Offset(
    _rose.dx * math.cos(tilt) - _rose.dy * math.sin(tilt),
    _rose.dx * math.sin(tilt) + _rose.dy * math.cos(tilt),
  );

  static const _light = Color(0xFF6DB2FF), _mid = Color(0xFF3F8EF2);
  static const _deep = Color(0xFF2B72D6);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 120);
    Paint pen(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    // Handle
    canvas.drawPath(
      Path()
        ..moveTo(62, 40)
        ..cubicTo(62, 4, 112, 2, 114, 40)
        ..cubicTo(115, 58, 108, 68, 99, 74),
      pen(_deep, 8),
    );
    // Spout
    canvas
      ..drawPath(
        Path()
          ..moveTo(56, 62)
          ..lineTo(56, 84)
          ..cubicTo(38, 82, 28, 62, 20, 34)
          ..lineTo(11, 38)
          ..lineTo(9, 32)
          ..lineTo(26, 25)
          ..cubicTo(33, 46, 40, 58, 56, 62)
          ..close(),
        Paint()..color = _mid,
      )
      // Rose
      ..save()
      ..translate(13, 30)
      ..rotate(-.42)
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(-14, -5, 14, 5),
          const Radius.circular(5),
        ),
        Paint()..color = _deep,
      )
      ..restore();
    // Body
    final body = Path()
      ..moveTo(50, 40)
      ..lineTo(100, 40)
      ..lineTo(105, 86)
      ..quadraticBezierTo(105.5, 94, 97, 94)
      ..lineTo(53, 94)
      ..quadraticBezierTo(44.5, 94, 45, 86)
      ..close();
    canvas
      ..drawPath(body, Paint()..color = _light)
      ..save()
      ..clipPath(body)
      ..drawRect(const Rect.fromLTRB(86, 30, 120, 100), Paint()..color = _mid)
      ..drawRect(
        const Rect.fromLTRB(40, 58, 120, 64),
        Paint()..color = _deep.withValues(alpha: .35),
      )
      ..restore()
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(46, 34, 104, 44),
          const Radius.circular(5),
        ),
        Paint()..color = _deep,
      )
      ..drawLine(
        const Offset(56, 71),
        const Offset(55, 82),
        pen(Colors.white.withValues(alpha: .7), 4),
      );
  }

  @override
  bool shouldRepaint(CanPainter o) => false;
}

class _Drop {
  _Drop(this.p, this.v, this.r, this.kind, this.color, [this.life = 9]);
  Offset p, v;
  final double r;
  final int kind; // 0 water, 1 splash, 2 petal
  final Color color;
  double life, turn = 0;
}

/// Falling water, splashes and petals.
class Rain extends ChangeNotifier {
  final _all = <_Drop>[];
  final _rnd = math.Random(4);
  double _owed = 0;
  bool get dry => _all.isEmpty;

  static const _water = Color(0xFF4E9FF8), _pale = Color(0xFF9CCDFF);

  /// Water from a rose at [tip].
  void pour(Offset tip, double tilt, double dt) {
    _owed += dt * 95;
    while (_owed > 1) {
      _owed--;
      final o = (_rnd.nextDouble() - .5) * 24;
      _all.add(
        _Drop(
          tip + Offset(o, o * .5),
          Offset(
            -52 + o * 1.4 + _rnd.nextDouble() * 16,
            60 + _rnd.nextDouble() * 50,
          ),
          2.1 + _rnd.nextDouble() * 1.7,
          0,
          _rnd.nextBool() ? _water : _pale,
        ),
      );
    }
  }

  /// Petals and leaves thrown up around [at].
  void petals(Offset at, List<Color> colors) {
    for (var i = 0; i < 34; i++) {
      final a = -math.pi / 2 + (_rnd.nextDouble() - .5) * 2.6;
      final s = 190 + _rnd.nextDouble() * 330;
      _all.add(
        _Drop(
          at +
              Offset(
                (_rnd.nextDouble() - .5) * 90,
                (_rnd.nextDouble() - .5) * 60,
              ),
          Offset(math.cos(a), math.sin(a)) * s,
          5 + _rnd.nextDouble() * 4,
          2,
          colors[i % colors.length],
          1.5 + _rnd.nextDouble() * .7,
        )..turn = _rnd.nextDouble() * 6,
      );
    }
  }

  /// [soil] catches water; anything that misses lands on [floor].
  /// Returns how many drops the soil caught.
  int step(double dt, {required Offset soil, required double floor}) {
    if (_all.isEmpty) return 0;
    var caught = 0;
    final splash = <_Drop>[];
    _all.removeWhere((d) {
      d.life -= dt;
      if (d.life < 0) return true;
      if (d.kind == 2) {
        // Petals are light: air slows them and they rock on the way down.
        d
          ..v = Offset(
            d.v.dx * (1 - 2.2 * dt),
            d.v.dy * (1 - 1.9 * dt) + 330 * dt,
          )
          ..turn += dt * 4
          ..p += Offset(d.v.dx + math.sin(d.turn) * 34, d.v.dy) * dt;
        return false;
      }
      d
        ..v += Offset(0, 1500 * dt)
        ..p += d.v * dt;
      if (d.kind == 1) return false;
      final inside = (d.p.dx - soil.dx).abs() < 58;
      if (d.p.dy < (inside ? soil.dy : floor)) return false;
      if (inside) caught++;
      if (_rnd.nextDouble() < (inside ? .35 : .9)) {
        splash.add(
          _Drop(
            d.p,
            Offset(
              (_rnd.nextDouble() - .5) * 170,
              -90 - _rnd.nextDouble() * 110,
            ),
            d.r * .6,
            1,
            _pale,
            .24,
          ),
        );
      }
      return true;
    });
    _all.addAll(splash);
    notifyListeners();
    return caught;
  }

  void clear() {
    _all.clear();
    notifyListeners();
  }
}

class RainPainter extends CustomPainter {
  RainPainter(this.rain) : super(repaint: rain);
  final Rain rain;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final d in rain._all) {
      paint.color = d.color.withValues(alpha: (d.life * 3).clamp(0, 1));
      canvas
        ..save()
        ..translate(d.p.dx, d.p.dy);
      if (d.kind == 2) {
        canvas
          ..rotate(d.turn)
          ..scale(1, .35 + .65 * math.cos(d.turn * 1.4).abs())
          ..drawPath(
            Path()
              ..moveTo(0, -d.r * 1.3)
              ..quadraticBezierTo(d.r * 1.2, 0, 0, d.r * 1.3)
              ..quadraticBezierTo(-d.r * 1.2, 0, 0, -d.r * 1.3),
            paint,
          );
      } else {
        // Longer the faster it falls.
        canvas
          ..rotate(math.atan2(d.v.dy, d.v.dx) - math.pi / 2)
          ..drawOval(
            Rect.fromCenter(
              center: Offset.zero,
              width: d.r * 2,
              height: d.r * (2 + d.v.distance / 230),
            ),
            paint,
          );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(RainPainter o) => o.rain != rain;
}
