import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'motion.dart';
import 'plant.dart';

/// A number on a spring. It carries its speed, so it can be pushed at any time.
class Spring {
  Spring(this.x, this.stiff, this.damp);
  double x, v = 0;
  final double stiff, damp;
  void to(double target, double dt) {
    v += ((target - x) * stiff - v * damp) * dt;
    x += v * dt;
  }
}

/// How far a plant hangs when its pot is this full.
double limpAt(double level) {
  final t = ramp(level, .04, .5);
  return 1 - t * t * (3 - 2 * t);
}

/// A plant that moves by itself: it droops, springs up, sways, blinks and
/// watches the watering can.
class LivePlant extends StatefulWidget {
  const LivePlant({
    super.key,
    required this.kind,
    required this.pot,
    required this.level,
    this.grow = 1,
    this.asleep = false,
    this.sprout = false,
    this.bounce = false,
  });
  final Kind kind;
  final Pot pot;
  final double level, grow;
  final bool asleep;

  /// Grows out of the soil when it first appears.
  final bool sprout;

  /// Drops onto the sill when it first appears.
  final bool bounce;
  @override
  State<LivePlant> createState() => LivePlantState();
}

class LivePlantState extends State<LivePlant>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _frame = ValueNotifier(0);
  Duration _last = Duration.zero;
  double _time = 0, _cheer = 0, _bloom = 0, _mood = .5, _height = 0, _fall = 0;

  // Each stem has its own spring, so they never move as one.
  late final _limp = [
    for (final k in const [62.0, 44.0, 78.0])
      Spring(limpAt(widget.level), k, 7.5),
  ];
  late final _grow = Spring(widget.sprout ? 0 : widget.grow, 46, 9);
  final _sway = Spring(0, 70, 5.5), _squash = Spring(0, 420, 15);
  final _lookX = Spring(0, 160, 24), _lookY = Spring(0, 160, 24);

  /// Where the face looks, from -1 to 1. Null looks ahead.
  Offset? gaze;

  @override
  void initState() {
    super.initState();
    final up = 1 - limpAt(widget.level);
    _bloom = widget.sprout ? 0 : up;
    _mood = _calmMood;
    if (widget.bounce) _height = 520;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (calm(context)) {
      _ticker.stop();
      _settle();
    } else if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(LivePlant old) {
    super.didUpdateWidget(old);
    if (old.kind != widget.kind) {
      _grow
        ..x = 0
        ..v = 0;
      _bloom = 0;
    }
    if (old.pot != widget.pot) _squash.v += 2.2;
    if (calm(context)) _settle();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  /// Pushes the leaves sideways.
  void nudge(double v) => _sway.v += v;

  /// A drop landed.
  void pat() => _squash.v += .22;

  /// Full: a hop and a grin.
  void cheer() {
    _cheer = 2.6;
    _squash.v += 2.6;
    _sway.v += 1.1;
  }

  double get _calmMood => .08 + .72 * ramp(widget.level, .05, .5);

  void _settle() {
    for (final l in _limp) {
      l.x = limpAt(widget.level);
    }
    _grow.x = widget.grow;
    _bloom = 1 - limpAt(widget.level);
    _mood = _calmMood;
    _height = 0;
    _frame.value++;
  }

  void _tick(Duration now) {
    final dt = ((now - _last).inMicroseconds / 1e6).clamp(0.0, .05);
    _last = now;
    // Small fixed steps, so it moves the same on every phone.
    final n = math.max(1, (dt * 240).round());
    for (var i = 0; i < n; i++) {
      _step(dt / n);
    }
    _frame.value++;
  }

  void _step(double dt) {
    _time += dt;
    _cheer = math.max(0, _cheer - dt);
    final limp = limpAt(widget.level);
    for (final l in _limp) {
      l.to(limp, dt);
    }
    _grow.to(widget.grow, dt);
    _sway.to(0, dt);
    _squash.to(0, dt);
    // Flowers wait for the stem to stand up.
    final open = (1 - _limp[0].x).clamp(0.0, 1.0) * ramp(_grow.x, .3, .5);
    _bloom += (open - _bloom) * (1 - math.exp(-dt * 3.2));
    final mood = _cheer > 0 ? 1.0 : _calmMood;
    _mood += (mood - _mood) * (1 - math.exp(-dt * 9));
    final g = gaze ?? Offset(math.sin(_time * .7) * .25, 0);
    _lookX.to(g.dx, dt);
    _lookY.to(g.dy, dt);
    if (_height > 0 || _fall < 0) {
      _fall -= 3400 * dt;
      _height += _fall * dt;
      if (_height <= 0) {
        _height = 0;
        // Lands: flattens, then lets the leaves catch up.
        _squash.v += -_fall * .0021;
        for (final (i, l) in _limp.indexed) {
          l.v += -_fall * (.0026 + i * .0004);
        }
        _fall = _fall < -500 ? -_fall * .2 : 0;
      }
    }
  }

  double get _blink {
    if (widget.asleep && _cheer == 0) return 1;
    final t = _time % 3.7;
    return t > 3.5 ? math.sin((t - 3.5) / .2 * math.pi) : 0;
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: ValueListenableBuilder(
      valueListenable: _frame,
      builder: (_, __, ___) => Transform.translate(
        offset: Offset(0, -_height),
        child: CustomPaint(
          size: Size.infinite,
          painter: PlantPainter(
            widget.kind,
            widget.pot,
            Pose(
              grow: _grow.x.clamp(0, 1.06),
              limp: [for (final l in _limp) l.x],
              sway: _sway.x,
              bloom: _bloom,
              mood: _mood,
              wet: widget.level,
              gaze: Offset(_lookX.x, _lookY.x),
              blink: _blink,
              squash: _squash.x.clamp(-.2, .28),
              time: _time,
            ),
            shadow: _height < 60,
          ),
        ),
      ),
    ),
  );
}

/// A small plant that doesn't move, for lists.
class PlantStill extends StatelessWidget {
  const PlantStill(
    this.kind,
    this.pot, {
    super.key,
    this.grow = 1,
    this.level = .8,
  });
  final Kind kind;
  final Pot pot;
  final double grow, level;
  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.infinite,
    painter: PlantPainter(
      kind,
      pot,
      Pose(
        grow: grow,
        limp: List.filled(3, limpAt(level)),
        bloom: 1 - limpAt(level),
        mood: .08 + .72 * ramp(level, .05, .5),
        wet: level,
      ),
    ),
  );
}

/// Your own face: a pot with a sprout.
class PotFace extends StatelessWidget {
  const PotFace(
    this.pot, {
    super.key,
    this.size = 44,
    this.mood = .85,
    this.gaze = Offset.zero,
  });
  final Pot pot;
  final double size, mood;
  final Offset gaze;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Color.lerp(pot.light, Colors.white, .72),
    ),
    child: CustomPaint(painter: _PotFacePainter(pot, mood, gaze)),
  );
}

class _PotFacePainter extends CustomPainter {
  _PotFacePainter(this.pot, this.mood, this.gaze);
  final Pot pot;
  final double mood;
  final Offset gaze;
  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 230;
    canvas
      ..translate(size.width / 2, size.height * .86)
      ..scale(k);
    for (final s in const [-1.0, 1.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(0, -112)
          ..cubicTo(s * 4, -150, s * 26, -164, s * 52, -160)
          ..cubicTo(s * 50, -132, s * 26, -118, 0, -112)
          ..close(),
        Paint()
          ..color = s < 0 ? const Color(0xFF4CBB74) : const Color(0xFF1F8F57),
      );
    }
    paintPot(canvas, pot, Pose(mood: mood, wet: .5, gaze: gaze));
  }

  @override
  bool shouldRepaint(_PotFacePainter o) =>
      o.pot != pot || o.mood != mood || o.gaze != gaze;
}
