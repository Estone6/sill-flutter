import 'dart:math' as math;
import 'package:flutter/material.dart';

/// The plants you can keep. Every one is drawn in code, nothing is a picture.
enum Kind {
  sunflower('Sunflower', 3, 'Full sun', true),
  monstera('Monstera', 7, 'Bright, no direct sun', false),
  cactus('Cactus', 21, 'Full sun', true),
  tulip('Tulips', 4, 'Morning sun', true),
  snake('Snake plant', 14, 'Anywhere', false),
  pothos('Pothos', 7, 'Shade is fine', false);

  const Kind(this.label, this.days, this.light, this.flowers);
  final String label, light;

  /// How long one drink lasts.
  final int days;
  final bool flowers;
}

enum Pot {
  coral(Color(0xFFFF8A73), Color(0xFFE9654E)),
  sky(Color(0xFF6FB1FF), Color(0xFF4288E8)),
  butter(Color(0xFFFFCB57), Color(0xFFEBA92B)),
  lilac(Color(0xFFB79CF7), Color(0xFF9273E0)),
  mint(Color(0xFF6FD3AE), Color(0xFF3FB189)),
  snow(Color(0xFFFBFCFE), Color(0xFFC3D0E0));

  const Pot(this.light, this.deep);
  final Color light, deep;
}

/// One moment of a plant. The painter only ever draws one of these.
class Pose {
  const Pose({
    this.grow = 1,
    this.limp = const [0, 0, 0],
    this.sway = 0,
    this.bloom = 1,
    this.mood = 1,
    this.wet = 1,
    this.gaze = Offset.zero,
    this.blink = 0,
    this.squash = 0,
    this.time = 0,
  });

  /// 0 is bare soil, 1 is fully grown.
  final double grow;

  /// How far it hangs, from 0 to 1. Three values, so stems don't move as one.
  final List<double> limp;
  final double sway, bloom;

  /// The face on the pot: 0 is miserable, 1 is delighted.
  final double mood;

  /// Water in the pot.
  final double wet;
  final Offset gaze;
  final double blink, squash, time;
}

const _dry = Color(0xFFB9A25A);
Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t.clamp(0, 1))!;
double _in(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);
double _pop(double t) => t <= 0 ? 0 : Curves.easeOutBack.transform(t);

/// Draws a plant on a 320 by 440 stage, standing on its bottom edge.
class PlantPainter extends CustomPainter {
  PlantPainter(this.kind, this.pot, this.pose, {this.shadow = true});
  final Kind kind;
  final Pot pot;
  final Pose pose;
  final bool shadow;

  static const stage = Size(320, 440);

  /// Where water has to land, from the middle of the bottom edge.
  static const soil = Offset(0, -112);
  static const _top = -112.0;

  late Canvas _c;

  @override
  void paint(Canvas canvas, Size size) {
    _c = canvas;
    final k = math.min(size.width / stage.width, size.height / stage.height);
    canvas
      ..save()
      ..translate(size.width / 2, size.height)
      ..scale(k);
    if (shadow) {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(6, 1), width: 156, height: 15),
        Paint()
          ..color = const Color(0x3823405E)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
    }
    canvas.scale(1 + pose.squash * .5, 1 - pose.squash);
    switch (kind) {
      case Kind.sunflower:
        _sunflower();
      case Kind.monstera:
        _monstera();
      case Kind.tulip:
        _tulips();
      case Kind.snake:
        _snake();
      case Kind.cactus:
        _cactus();
      case Kind.pothos:
        _pothos(front: false);
    }
    paintPot(canvas, pot, pose);
    if (kind == Kind.pothos) _pothos(front: true);
    canvas.restore();
  }

  // ---- Stems ----

  /// Walks up a stem. It hangs more the higher you go, like a real one.
  _Stem _stem(
    Offset base,
    double lean,
    double length,
    int i, {
    double curl = 0,
    double hang = 2.1,
    double? side,
  }) {
    const n = 16;
    final limp = pose.limp[i % 3], out = side ?? (lean < 0 ? -1.0 : 1.0);
    final breeze = math.sin(pose.time * 1.3 + i * 1.7) * .018;
    final pts = [base], turns = <double>[lean];
    var p = base, a = lean;
    for (var j = 1; j <= n; j++) {
      final s = j / n;
      a =
          lean +
          curl * s +
          out * limp * hang * s * s +
          (pose.sway + breeze) * s * 1.5;
      p += Offset(math.sin(a), -math.cos(a)) * (length / n);
      pts.add(p);
      turns.add(a);
    }
    return _Stem(pts, turns);
  }

  Color _healthy(Color c, int i) => _mix(c, _dry, pose.limp[i % 3] * .62);

  void _line(_Stem s, Color c, double width) => _c.drawPath(
    s.path,
    Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round,
  );

  /// A leaf of [size], growing out of [at] in the direction [turn].
  void _leaf(
    _Leaf leaf,
    Offset at,
    double turn,
    double size,
    int i, {
    Color light = const Color(0xFF4CBB74),
    Color dark = const Color(0xFF1F8F57),
    double wide = 1,
  }) {
    if (size <= 0) return;
    final limp = pose.limp[i % 3];
    _c
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(turn)
      // A thirsty leaf curls in on itself.
      ..scale(size / 100 * wide * (1 - limp * .28), size / 100);
    _c
      ..drawPath(leaf.all, Paint()..color = _healthy(light, i))
      ..drawPath(leaf.half, Paint()..color = _healthy(dark, i))
      ..drawPath(
        leaf.veins,
        Paint()
          ..color = Colors.white.withValues(alpha: .34)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 2.2,
      )
      ..restore();
  }

  // ---- Plants ----

  void _sunflower() {
    final g = pose.grow;
    void flower(double x, double lean, double tall, double r, int i, double g) {
      if (g <= 0) return;
      final s = _stem(
        Offset(x, _top + 8),
        lean,
        tall * (.35 + .65 * g),
        i,
        hang: 2.7,
      );
      _line(s, _healthy(const Color(0xFF3AA15F), i), 8);
      for (final (j, at) in [.34, .52, .68].indexed) {
        final (p, a) = s.at(at);
        final side = j.isEven ? 1.0 : -1.0;
        _leaf(
          _Leaf.heart,
          p,
          a + side * (1.05 + pose.limp[(i + j) % 3] * 1.1),
          (74 - j * 12) * _pop(_in(g, .1 + j * .12, .5 + j * .14)) * r / 56,
          i + j,
        );
      }
      final (p, a) = s.at(1);
      _head(p, a, r * (.45 + .55 * g), i);
    }

    flower(30, .4, 132, 30, 1, _in(g, .55, 1));
    flower(-10, -.09, 236, 55, 0, _in(g, 0, .85));
  }

  void _head(Offset p, double turn, double r, int i) {
    final open = pose.bloom, limp = pose.limp[i % 3];
    _c
      ..save()
      ..translate(p.dx, p.dy)
      ..rotate(turn);
    const n = 15;
    for (final (ring, color) in const [
      (0, Color(0xFFF7A91E)),
      (1, Color(0xFFFFCB3D)),
    ]) {
      final paint = Paint()
        ..color = _mix(color, const Color(0xFFC79A45), limp * .55);
      for (var j = 0; j < n; j++) {
        // Opens one petal after another.
        final o = _pop(_in(open, j / n * .45, .55 + j / n * .45));
        final long = r * (.42 + .72 * o) * (ring == 0 ? 1.08 : .96);
        _c
          ..save()
          ..rotate((j + ring / 2) * math.pi * 2 / n)
          ..translate(0, -r * .42)
          ..drawPath(_petal(long, r * (.16 + .16 * o)), paint)
          ..restore();
      }
    }
    _c
      ..drawCircle(
        Offset.zero,
        r * .56,
        Paint()..color = const Color(0xFF7A4A25),
      )
      ..drawCircle(
        Offset.zero,
        r * .4,
        Paint()..color = const Color(0xFF5E3619),
      );
    final seed = Paint()..color = const Color(0xFFB97D3F);
    // Seeds sit on the golden angle, as they do in a real one.
    for (var j = 1; j < 46; j++) {
      final d = math.sqrt(j / 46) * r * .5, a = j * 2.39996;
      _c.drawCircle(Offset(math.cos(a) * d, math.sin(a) * d), r * .026, seed);
    }
    _c.restore();
  }

  void _monstera() {
    const all = [
      // lean, length, size, curl
      (-.56, 146.0, 86.0, -.38),
      (.6, 138.0, 82.0, .42),
      (-.26, 202.0, 102.0, -.26),
      (.32, 188.0, 98.0, .3),
      (.02, 212.0, 108.0, .1),
      (-.86, 94.0, 66.0, -.4),
      (.88, 90.0, 64.0, .4),
    ];
    for (final (i, (lean, len, size, curl)) in all.indexed) {
      final g = _in(pose.grow, i * .11, .34 + i * .11);
      if (g <= 0) continue;
      final s = _stem(
        Offset(lean * 26, _top + 8),
        lean * .7,
        len * (.4 + .6 * g),
        i,
        curl: curl,
        hang: 1.5,
      );
      _line(s, _healthy(const Color(0xFF3B9A62), i), 5);
      final (p, a) = s.at(1);
      _leaf(
        _Leaf.monstera,
        p,
        a + (lean < 0 ? -1 : 1) * (.35 + pose.limp[i % 3] * .75),
        size * _pop(g),
        i,
        light: i.isEven ? const Color(0xFF3FB371) : const Color(0xFF58C583),
        dark: i.isEven ? const Color(0xFF17804C) : const Color(0xFF2B9C60),
      );
    }
  }

  void _tulips() {
    const all = [
      (-.24, 168.0, Color(0xFFFF8FA3), Color(0xFFEE5F7C)),
      (.26, 182.0, Color(0xFFFFB65C), Color(0xFFF38B32)),
      (.0, 226.0, Color(0xFFFF7D8E), Color(0xFFE34A68)),
    ];
    for (final (i, lean) in const [-.62, .58, -.3, .36].indexed) {
      final g = _pop(_in(pose.grow, i * .08, .4 + i * .1));
      final s = _stem(
        Offset(lean * 34, _top + 8),
        lean * .5,
        (150 - i * 8) * g,
        i,
        curl: lean * .7,
      );
      _blade(s, 27, i, const Color(0xFF63C98B), const Color(0xFF2F9F66));
    }
    for (final (i, (lean, len, light, dark)) in all.indexed) {
      final g = _in(pose.grow, .1 + i * .16, .6 + i * .18);
      if (g <= 0) continue;
      final s = _stem(
        Offset(lean * 60, _top + 8),
        lean * .55,
        len * (.35 + .65 * g),
        i,
        hang: 2.9,
        curl: lean * .4,
      );
      _line(s, _healthy(const Color(0xFF45A96C), i), 6);
      final (p, a) = s.at(1);
      final r = 40 * (.5 + .5 * g), o = pose.bloom;
      Paint tone(Color c) =>
          Paint()
            ..color = _mix(c, const Color(0xFFC2A07A), pose.limp[i % 3] * .5);
      _c
        ..save()
        ..translate(p.dx, p.dy)
        ..rotate(a);
      for (final (turn, c) in [
        (-.62, dark),
        (.62, dark),
        (-.3, light),
        (.3, light),
        (0.0, light),
      ]) {
        _c
          ..save()
          ..rotate(turn * (.35 + o * .75))
          ..drawPath(
            _petal(r * 1.75, r * .56, top: true),
            tone(turn == 0 ? _mix(light, dark, .35) : c),
          )
          ..restore();
      }
      _c.restore();
    }
  }

  void _snake() {
    const all = [
      (-.3, 150.0), (.32, 142.0), (-.17, 214.0), (.18, 196.0), //
      (.02, 250.0), (-.46, 104.0), (.48, 98.0),
    ];
    for (final (i, (lean, len)) in all.indexed) {
      final g = _pop(_in(pose.grow, i * .1, .36 + i * .1));
      if (g <= 0) continue;
      final s = _stem(
        Offset(lean * 74, _top + 10),
        lean * .62,
        len * g,
        i,
        curl: lean * .35,
        hang: 1.25,
      );
      _blade(s, 30, i, const Color(0xFFF0DC7B), const Color(0xFFE3C957));
      _blade(
        s,
        21,
        i,
        const Color(0xFF3FA46F),
        const Color(0xFF23804F),
        bands: true,
      );
    }
  }

  /// A long leaf that follows its own stem.
  void _blade(
    _Stem s,
    double wide,
    int i,
    Color light,
    Color dark, {
    bool bands = false,
  }) {
    final l = <Offset>[], r = <Offset>[];
    final n = s.pts.length;
    double w(double t) =>
        wide / 2 * math.pow(math.sin(math.pi * (.2 + .8 * t)), .75);
    for (var j = 0; j < n; j++) {
      final t = j / (n - 1), a = s.turns[j];
      final out = Offset(math.cos(a), math.sin(a)) * (j == n - 1 ? 0 : w(t));
      l.add(s.pts[j] - out);
      r.add(s.pts[j] + out);
    }
    Path side(List<Offset> edge) =>
        Path()..addPolygon([...s.pts, ...edge.reversed], true);
    _c
      ..drawPath(side(l), Paint()..color = _healthy(light, i))
      ..drawPath(side(r), Paint()..color = _healthy(dark, i))
      // Covers the hairline between the halves.
      ..drawPath(
        s.path,
        Paint()
          ..color = _healthy(dark, i)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .8,
      );
    if (!bands) return;
    final pen = Paint()
      ..color = const Color(0xFF9FD9AE).withValues(alpha: .55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    for (var j = 2; j < n - 2; j += 2) {
      final a = Offset.lerp(l[j], s.pts[j], .3)!,
          b = Offset.lerp(r[j], s.pts[j], .3)!;
      _c.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..quadraticBezierTo(s.pts[j].dx, s.pts[j].dy - 6, b.dx, b.dy),
        pen,
      );
    }
  }

  void _cactus() {
    final g = pose.grow, limp = pose.limp[0];
    const light = Color(0xFF55C083), dark = Color(0xFF2E9A63);
    void part(_Stem s, double wide, int i) {
      Paint pen(Color c, double w) => Paint()
        ..color = _healthy(c, i)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      _c
        ..drawPath(s.path, pen(dark, wide))
        ..drawPath(
          s.path.shift(Offset(-wide * .09, 0)),
          pen(light, wide * .78),
        );
      for (final o in const [-.3, -.08, .14]) {
        _c.drawPath(
          s.path.shift(Offset(wide * o, 0)),
          pen(_mix(light, dark, .55), 2.4),
        );
      }
      final spine = Paint()
        ..color = Colors.white.withValues(alpha: .9)
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round;
      for (var j = 2; j < s.pts.length; j += 3) {
        for (final o in const [-.3, .02, .3]) {
          final p = s.pts[j] + Offset(wide * o, o * 8);
          _c
            ..drawLine(p, p + const Offset(-4, -4), spine)
            ..drawLine(p, p + const Offset(4, -4), spine);
        }
      }
    }

    final body = _stem(
      const Offset(0, _top + 20),
      .02,
      176 * (.35 + .65 * g),
      0,
      hang: .75,
    );
    final wide = 74 * (.6 + .4 * g) * (1 - limp * .16);
    for (final (i, (at, side, len)) in [
      (.42, -1.0, 62.0),
      (.56, 1.0, 50.0),
    ].indexed) {
      final a = _pop(_in(g, .45 + i * .2, .8 + i * .2));
      if (a <= 0) continue;
      final (p, turn) = body.at(at);
      final s = _stem(
        p + Offset(side * wide * .3, 0),
        turn + side * 1.5,
        len * 1.55 * a,
        i + 1,
        curl: -side * 1.75,
        hang: 1.5,
        side: side,
      );
      part(s, wide * .42, i + 1);
    }
    part(body, wide, 0);
    final (p, a) = body.at(1);
    _bud(
      p + Offset(math.sin(a), -math.cos(a)) * wide * .46,
      a,
      25 * _in(g, .3, .8),
    );
  }

  /// The flower on top of a cactus.
  void _bud(Offset p, double turn, double r) {
    if (r <= 0) return;
    _c
      ..save()
      ..translate(p.dx, p.dy)
      ..rotate(turn);
    for (final (n, long, c) in const [
      (9, 1.25, Color(0xFFF2557F)),
      (7, .95, Color(0xFFFF8FAF)),
    ]) {
      for (var j = 0; j < n; j++) {
        final side = j / (n - 1) * 2 - 1;
        _c
          ..save()
          ..rotate(side * (.3 + 1.15 * pose.bloom))
          ..drawPath(
            _petal(r * long * (.55 + .45 * pose.bloom), r * .27),
            Paint()..color = c,
          )
          ..restore();
      }
    }
    _c
      ..drawCircle(
        Offset(0, -r * .1),
        r * .24,
        Paint()..color = const Color(0xFFFFD35C),
      )
      ..restore();
  }

  void _pothos({required bool front}) {
    // lean, length, how far it falls over the edge, in front of the pot
    const all = [
      (-.42, 108.0, -.5, false),
      (.4, 116.0, .5, false),
      (.03, 138.0, .25, false),
      (-.2, 92.0, -1.1, false),
      (.7, 158.0, 2.5, true),
      (-.75, 186.0, -2.4, true),
      (.24, 84.0, 1.2, false),
    ];
    for (final (i, (lean, len, curl, over)) in all.indexed) {
      if (over != front) continue;
      final g = _in(pose.grow, i * .1, .4 + i * .1);
      if (g <= 0) continue;
      final s = _stem(
        Offset(lean * 46, _top + (over ? -1 : 8)),
        lean,
        len * (.3 + .7 * g),
        i,
        curl: curl,
        hang: over ? .25 : 1.7,
      );
      _line(s, _healthy(const Color(0xFF52A86F), i), 4);
      final n = over ? 6 : 4;
      for (var j = 1; j <= n; j++) {
        final (p, a) = s.at(j / n);
        final side = j.isEven ? 1.0 : -1.0;
        final turn = j == n ? a : a + side * 1.05;
        _leaf(
          _Leaf.heart,
          p,
          // Thirsty leaves point at the floor.
          turn +
              (math.pi * (turn < 0 ? -1 : 1) - turn) *
                  pose.limp[(i + j) % 3] *
                  .6,
          (j == n ? 50 : 58 - j * 2) *
              _pop(_in(g, j / n * .5, .5 + j / n * .5)),
          i + j,
          light: (i + j).isEven
              ? const Color(0xFF6FCB6B)
              : const Color(0xFF4DB868),
          dark: (i + j).isEven
              ? const Color(0xFF3FA04E)
              : const Color(0xFF2B9255),
        );
      }
    }
  }

  @override
  bool shouldRepaint(PlantPainter o) => true;
}

Path _petal(double long, double wide, {bool top = false}) => Path()
  ..moveTo(0, 0)
  ..cubicTo(
    -wide * (top ? 1.5 : 1),
    -long * .25,
    -wide * (top ? 1.1 : 1),
    -long * .75,
    0,
    -long,
  )
  ..cubicTo(
    wide * (top ? 1.1 : 1),
    -long * .75,
    wide * (top ? 1.5 : 1),
    -long * .25,
    0,
    0,
  )
  ..close();

class _Stem {
  _Stem(this.pts, this.turns);
  final List<Offset> pts;
  final List<double> turns;
  late final Path path = Path()..addPolygon(pts, false);
  (Offset, double) at(double t) {
    final x = t * (pts.length - 1), i = math.min(x.floor(), pts.length - 2);
    return (
      Offset.lerp(pts[i], pts[i + 1], x - i)!,
      turns[i] + (turns[i + 1] - turns[i]) * (x - i),
    );
  }
}

/// A leaf 100 tall that points up from its stalk. Built once, reused.
class _Leaf {
  _Leaf(this.all, this.veins)
    : half = Path.combine(
        PathOperation.intersect,
        all,
        Path()..addRect(const Rect.fromLTRB(0, -140, 140, 60)),
      );
  final Path all, half, veins;

  static final heart = _Leaf(
    Path()
      ..moveTo(0, 0)
      ..cubicTo(-14, 16, -46, 8, -46, -26)
      ..cubicTo(-46, -62, -16, -78, 0, -100)
      ..cubicTo(16, -78, 46, -62, 46, -26)
      ..cubicTo(46, 8, 14, 16, 0, 0)
      ..close(),
    Path()
      ..moveTo(0, 0)
      ..lineTo(0, -84)
      ..moveTo(0, -18)
      ..quadraticBezierTo(-16, -24, -27, -38)
      ..moveTo(0, -18)
      ..quadraticBezierTo(16, -24, 27, -38)
      ..moveTo(0, -42)
      ..quadraticBezierTo(-10, -48, -17, -58)
      ..moveTo(0, -42)
      ..quadraticBezierTo(10, -48, 17, -58),
  );

  static final monstera = () {
    final whole = Path()
      ..moveTo(0, 0)
      ..cubicTo(-12, 26, -58, 22, -60, -22)
      ..cubicTo(-61, -62, -26, -88, 0, -106)
      ..cubicTo(26, -88, 61, -62, 60, -22)
      ..cubicTo(58, 22, 12, 26, 0, 0)
      ..close();
    final cuts = Path(),
        veins = Path()
          ..moveTo(0, 0)
          ..lineTo(0, -92);
    for (final s in const [-1.0, 1.0]) {
      for (final (y, x, rise) in const [
        (-6.0, 22.0, 2.0),
        (-30.0, 20.0, 14.0),
        (-54.0, 16.0, 20.0),
      ]) {
        cuts.addPath(
          Path()
            ..moveTo(s * x, y - rise * .3)
            ..quadraticBezierTo(
              s * (x + 14),
              y - rise * .55 - 7,
              s * 80,
              y - rise - 14,
            )
            ..lineTo(s * 80, y - rise + 3)
            ..quadraticBezierTo(
              s * (x + 14),
              y - rise * .55 + 5,
              s * x,
              y - rise * .3,
            )
            ..close(),
          Offset.zero,
        );
      }
      for (final y in const [8.0, -18.0, -42.0, -64.0]) {
        veins
          ..moveTo(0, y + 4 > 0 ? 0 : y + 4)
          ..quadraticBezierTo(s * 18, y - 1, s * (y < -60 ? 20 : 38), y - 13);
      }
      cuts.addOval(
        Rect.fromCenter(center: Offset(s * 12, -29), width: 7, height: 12),
      );
    }
    return _Leaf(Path.combine(PathOperation.difference, whole, cuts), veins);
  }();
}

/// The pot, its face and the water inside, standing on (0, 0).
void paintPot(Canvas canvas, Pot pot, Pose pose) {
  final body = Path()
    ..moveTo(-62, -96)
    ..lineTo(62, -96)
    ..lineTo(50, -16)
    ..quadraticBezierTo(47.5, 0, 32, 0)
    ..lineTo(-32, 0)
    ..quadraticBezierTo(-47.5, 0, -50, -16)
    ..close();
  final rim = RRect.fromRectAndRadius(
    const Rect.fromLTRB(-71, -118, 71, -90),
    const Radius.circular(11),
  );
  canvas
    ..drawPath(body, Paint()..color = pot.light)
    ..save()
    ..clipPath(body);
  // The water shows through as a deeper colour, and keeps moving.
  if (pose.wet > 0) {
    final y = -2 - 86 * pose.wet.clamp(0.0, 1.0);
    final water = Path()..moveTo(-70, 0);
    for (var x = -70.0; x <= 70; x += 7) {
      water.lineTo(
        x,
        y + math.sin(x * .07 + pose.time * 2.6) * 2.4 + pose.sway * x * .25,
      );
    }
    water
      ..lineTo(70, 0)
      ..close();
    canvas.drawPath(water, Paint()..color = _mix(pot.light, pot.deep, .55));
  }
  canvas
    ..drawRect(
      const Rect.fromLTRB(-70, -92, 70, -80),
      Paint()..color = const Color(0x1F1B2A4A),
    )
    ..drawPath(
      Path()
        ..moveTo(70, -96)
        ..lineTo(40, -96)
        ..lineTo(29, 0)
        ..lineTo(70, 0)
        ..close(),
      Paint()..color = pot.deep.withValues(alpha: .3),
    )
    ..restore()
    ..drawRRect(rim, Paint()..color = _mix(pot.light, Colors.white, .18))
    ..save()
    ..clipRRect(rim)
    ..drawRect(
      const Rect.fromLTRB(42, -118, 72, -90),
      Paint()..color = pot.deep.withValues(alpha: .3),
    )
    ..restore();
  paintFace(canvas, const Offset(0, -49), pose);
}

/// Two eyes, two cheeks and a mouth that goes from a frown to a grin.
void paintFace(Canvas canvas, Offset at, Pose pose) {
  const ink = Color(0xFF26303F);
  final m = pose.mood.clamp(0.0, 1.0), joy = _in(m, .86, 1);
  final look = Offset(
    pose.gaze.dx.clamp(-1, 1) * 4.5,
    pose.gaze.dy.clamp(-1, 1) * 3.5,
  );
  final pen = Paint()
    ..color = ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.6
    ..strokeCap = StrokeCap.round;
  canvas
    ..save()
    ..translate(at.dx, at.dy);
  final blush = Paint()
    ..color = const Color(0xFFFF5D73).withValues(alpha: .12 + .3 * m);
  for (final s in const [-1.0, 1.0]) {
    canvas.drawOval(
      Rect.fromCenter(center: Offset(s * 33, 9), width: 14, height: 8.5),
      blush,
    );
    final eye = Offset(s * 20, 0) + look;
    final shut = math.max(pose.blink, 0.0);
    if (joy > .5) {
      // Happy eyes: two little arches.
      canvas.drawArc(
        Rect.fromCenter(
          center: eye + const Offset(0, 3),
          width: 14,
          height: 13,
        ),
        math.pi,
        math.pi,
        false,
        pen,
      );
      continue;
    }
    final tall = 14.0 * (1 - shut) + 2;
    canvas.drawOval(
      Rect.fromCenter(center: eye, width: 11, height: tall),
      Paint()..color = ink,
    );
    if (shut < .4) {
      canvas.drawCircle(
        eye + const Offset(1.8, -3),
        2.2,
        Paint()..color = Colors.white,
      );
    }
    if (m < .5) {
      // Worried brows.
      final up = (1 - m * 2);
      canvas.drawLine(
        eye + Offset(s * 8, -11 + 1 * up),
        eye + Offset(-s * 5, -11 - 5 * up),
        pen..strokeWidth = 3 * up + .01,
      );
      pen.strokeWidth = 3.6;
    }
  }
  final bend = (m - .42) * 15;
  if (joy > .5) {
    canvas
      ..drawPath(
        Path()
          ..moveTo(-9, 8)
          ..quadraticBezierTo(0, 10, 9, 8)
          ..cubicTo(9, 21, -9, 21, -9, 8)
          ..close(),
        Paint()..color = ink,
      )
      ..drawOval(
        Rect.fromCenter(center: const Offset(0, 16), width: 8, height: 5),
        Paint()..color = const Color(0xFFFF7D8E),
      );
  } else {
    final y = 11.0 + (m < .42 ? 3 : 0);
    canvas.drawPath(
      Path()
        ..moveTo(-7 + look.dx * .4, y)
        ..quadraticBezierTo(look.dx * .4, y + bend, 7 + look.dx * .4, y),
      pen,
    );
  }
  canvas.restore();
}
