import 'package:flutter/material.dart';
import 'theme.dart';

/// Thin line icons, drawn on a 24 by 24 grid.
enum G {
  back,
  close,
  dots,
  plus,
  minus,
  check,
  home,
  week,
  user, //
  sun,
  drop,
  trash,
  edit,
  copy,
  erase,
  exit,
  next,
}

class Glyph extends StatelessWidget {
  const Glyph(
    this.g, {
    super.key,
    this.size = 24,
    this.color = C.ink,
    this.stroke = 1.5,
    this.draw = 1,
  });
  final G g;
  final double size, stroke;
  final Color color;

  /// How much of the line is drawn, from 0 to 1.
  final double draw;
  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _GlyphPainter(g, color, stroke, draw),
  );
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.g, this.color, this.stroke, this.draw);
  final G g;
  final Color color;
  final double stroke, draw;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke * 24 / size.width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (g == G.dots) {
      final dot = Paint()..color = color;
      for (final y in const [6.0, 12.0, 18.0]) {
        canvas.drawCircle(Offset(12, y), 1.5, dot);
      }
      return;
    }
    final p = _path(g);
    if (draw >= 1) return canvas.drawPath(p, line);
    for (final m in p.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * draw), line);
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter o) =>
      o.g != g || o.color != color || o.draw != draw || o.stroke != stroke;
}

Path _lines(List<List<double>> all) {
  final p = Path();
  for (final l in all) {
    p.moveTo(l[0], l[1]);
    for (var i = 2; i < l.length; i += 2) {
      p.lineTo(l[i], l[i + 1]);
    }
  }
  return p;
}

RRect _box(double l, double t, double r, double b, double radius) =>
    RRect.fromLTRBR(l, t, r, b, Radius.circular(radius));
Rect _dot(double x, double y, double r) =>
    Rect.fromCircle(center: Offset(x, y), radius: r);

Path _path(G g) => switch (g) {
  G.back => _lines([
    [20, 12, 4.5, 12],
    [10.5, 6, 4.5, 12, 10.5, 18],
  ]),
  G.close => _lines([
    [6, 6, 18, 18],
    [18, 6, 6, 18],
  ]),
  G.dots => Path(),
  G.plus => _lines([
    [12, 5.5, 12, 18.5],
    [5.5, 12, 18.5, 12],
  ]),
  G.minus => _lines([
    [5.5, 12, 18.5, 12],
  ]),
  G.check => _lines([
    [5, 12.5, 10, 17.5, 19, 7],
  ]),
  G.home =>
    Path()
      ..moveTo(6, 14)
      ..lineTo(18, 14)
      ..lineTo(16.8, 20.5)
      ..lineTo(7.2, 20.5)
      ..close()
      ..moveTo(12, 14)
      ..lineTo(12, 8.5)
      ..moveTo(12, 10.5)
      ..cubicTo(8, 10.8, 5.8, 8.6, 5.6, 5)
      ..cubicTo(9.6, 4.8, 12, 6.8, 12, 10.5)
      ..moveTo(12, 8.5)
      ..cubicTo(12, 5.4, 14.2, 3.4, 18, 3.4)
      ..cubicTo(18, 7, 15.8, 9, 12, 8.5),
  G.week =>
    Path()
      ..addRRect(_box(4, 5.5, 20, 20, 3.5))
      ..addPath(
        _lines([
          [4, 10.5, 20, 10.5],
          [8.5, 3.5, 8.5, 7],
          [15.5, 3.5, 15.5, 7],
          [9, 15.2, 11.2, 17.2, 15.2, 13.4],
        ]),
        Offset.zero,
      ),
  G.user =>
    Path()
      ..addOval(_dot(12, 8, 4))
      ..moveTo(4.5, 20)
      ..cubicTo(4.8, 12.6, 19.2, 12.6, 19.5, 20),
  G.sun =>
    Path()
      ..addOval(_dot(12, 12, 4))
      ..addPath(
        _lines([
          [12, 2.8, 12, 4.8],
          [12, 19.2, 12, 21.2],
          [2.8, 12, 4.8, 12],
          [19.2, 12, 21.2, 12],
          [5.5, 5.5, 6.9, 6.9],
          [17.1, 17.1, 18.5, 18.5],
          [18.5, 5.5, 17.1, 6.9],
          [6.9, 17.1, 5.5, 18.5],
        ]),
        Offset.zero,
      ),
  G.drop =>
    Path()
      ..moveTo(12, 3.5)
      ..cubicTo(15.5, 8, 18.5, 11.2, 18.5, 14.5)
      ..arcToPoint(const Offset(5.5, 14.5), radius: const Radius.circular(6.5))
      ..cubicTo(5.5, 11.2, 8.5, 8, 12, 3.5)
      ..close(),
  G.trash => _lines([
    [4.5, 6.5, 19.5, 6.5],
    [9, 6.5, 9, 4, 15, 4, 15, 6.5],
    [6.5, 6.5, 7.3, 20, 16.7, 20, 17.5, 6.5],
    [10.3, 10.5, 10.3, 16],
    [13.7, 10.5, 13.7, 16],
  ]),
  G.edit => _lines([
    [4.5, 19.5, 5.5, 15, 16, 4.5, 19.5, 8, 9, 18.5, 4.5, 19.5],
    [13.5, 7, 17, 10.5],
  ]),
  G.copy =>
    Path()
      ..addRRect(_box(8.5, 8.5, 20, 20, 2.5))
      ..moveTo(5.5, 15.5)
      ..quadraticBezierTo(4, 15.5, 4, 13.5)
      ..lineTo(4, 6)
      ..quadraticBezierTo(4, 4, 6, 4)
      ..lineTo(13.5, 4)
      ..quadraticBezierTo(15.5, 4, 15.5, 5.5),
  G.erase => _lines([
    [8.5, 5.5, 20.5, 5.5, 20.5, 18.5, 8.5, 18.5, 3, 12, 8.5, 5.5],
    [11.5, 9.5, 16.5, 14.5],
    [16.5, 9.5, 11.5, 14.5],
  ]),
  G.next => _lines([
    [9.5, 6, 15.5, 12, 9.5, 18],
  ]),
  G.exit => _lines([
    [13.5, 4, 5, 4, 5, 20, 13.5, 20],
    [10, 12, 20, 12],
    [16, 8, 20, 12, 16, 16],
  ]),
};
