import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import '../core/can.dart';
import '../core/live.dart';
import '../core/motion.dart';
import '../core/plant.dart';
import '../core/store.dart';
import '../core/widgets.dart';

/// What the can needs to know about the sill: who is in front, and where.
class Care {
  String? current;
  final _plants = <String, GlobalKey<LivePlantState>>{};
  GlobalKey<LivePlantState> keyOf(String id) =>
      _plants[id] ??= GlobalKey<LivePlantState>();
  LivePlantState? get live => _plants[current]?.currentState;
  Iterable<LivePlantState> get all =>
      _plants.values.map((k) => k.currentState).nonNulls;

  /// The foot of the pot in front, and how large the plant is drawn.
  (Offset, double)? get place {
    final box = live?.context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !box.attached) return null;
    final k = math.min(
      box.size.width / PlantPainter.stage.width,
      box.size.height / PlantPainter.stage.height,
    );
    return (box.localToGlobal(box.size.bottomCenter(Offset.zero)), k);
  }
}

/// The watering can. It rests in the dock, and you lift it out and pour.
class Watering extends StatefulWidget {
  const Watering({
    super.key,
    required this.care,
    required this.rest,
    required this.ready,
    required this.onAway,
  });
  final Care care;

  /// Where it stands in the dock.
  final Offset rest;

  /// False on the other tabs, where touching it calls [onAway].
  final bool ready;
  final VoidCallback onAway;
  @override
  State<Watering> createState() => _WateringState();
}

class _WateringState extends State<Watering>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _rain = Rain(), _frame = ValueNotifier(0);
  late final _x = Spring(widget.rest.dx, 170, 22);
  late final _y = Spring(widget.rest.dy, 170, 22);
  final _tilt = Spring(0, 150, 17), _size = Spring(0, 190, 22);
  Offset? _finger;
  Duration _last = Duration.zero;
  double _time = 0, _rested = 9;

  /// Pours by itself after a tap.
  bool _auto = false, _poured = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_ticker.isActive) _ticker.start();
  }

  @override
  void didUpdateWidget(Watering old) {
    super.didUpdateWidget(old);
    if (old.rest != widget.rest && _finger == null && !_auto) {
      _x.x = widget.rest.dx;
      _y.x = widget.rest.dy;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _rain.dispose();
    _frame.dispose();
    super.dispose();
  }

  Plant? get _plant {
    final id = widget.care.current;
    return id == null ? null : _store.plant(id);
  }

  Store get _store =>
      context.getInheritedWidgetOfExactType<StoreScope>()!.notifier!;

  void _lift(DragStartDetails d) {
    if (!widget.ready) return widget.onAway();
    HapticFeedback.lightImpact();
    _auto = false;
    _finger = d.globalPosition;
  }

  void _put() {
    _finger = null;
    if (_poured) _store.putDown();
    _poured = false;
  }

  void _tap() {
    if (!widget.ready) return widget.onAway();
    final p = _plant;
    if (p == null || _auto) return;
    if (p.level(_store.now) >= .98) {
      widget.care.live?.nudge(1.6);
      return say(context, '${p.name} is full. No more, thanks.');
    }
    HapticFeedback.lightImpact();
    if (calm(context)) {
      _store.pour(p, 1);
      return;
    }
    _auto = true;
  }

  void _tick(Duration now) {
    final dt = ((now - _last).inMicroseconds / 1e6).clamp(0.0, .05);
    _last = now;
    if (dt == 0) return;
    _time += dt;
    final p = _plant, place = widget.care.place;
    final full = p == null || p.level(_store.now) >= 1;
    final up = _finger != null || _auto;
    Offset? soil;
    var tilt = 0.0;
    var near = false;
    var to = widget.rest;
    if (place != null) {
      final (foot, k) = place;
      soil = foot + PlantPainter.soil * k;
      const lean = -.66;
      final spot = soil + const Offset(6, -92) - CanPainter.tip(lean);
      if (_auto) to = spot;
      // Held a little above the finger, so the finger never hides it.
      if (_finger != null) to = _finger! + const Offset(4, -42);
      near =
          up &&
          !full &&
          (_x.x - spot.dx).abs() < 62 &&
          _y.x < soil.dy - 26 &&
          _y.x > soil.dy - 330;
      if (near) tilt = lean;
      // The pot watches the can.
      final face = foot + Offset(0, -50 * k);
      widget.care.live?.gaze = up ? (Offset(_x.x, _y.x) - face) / 170 : null;
    }
    _rested = up ? 0 : _rested + dt;
    // Now and then it shakes, if someone is thirsty.
    if (widget.ready &&
        !up &&
        _rested > 2.4 &&
        p != null &&
        p.thirsty(_store.now)) {
      final t = _time % 3.4;
      if (t < .6 && !calm(context)) tilt = math.sin(t / .6 * math.pi * 5) * .22;
    }
    final n = math.max(1, (dt * 240).round()), h = dt / n;
    for (var i = 0; i < n; i++) {
      if (_finger != null) {
        // Stays on the finger, with only a little give.
        final k = 1 - math.exp(-h * 34);
        _x.v = (to.dx - _x.x) * 34;
        _x.x += (to.dx - _x.x) * k;
        _y.v = (to.dy - _y.x) * 34;
        _y.x += (to.dy - _y.x) * k;
      } else {
        _x.to(to.dx, h);
        _y.to(to.dy, h);
      }
      _tilt.to(tilt + (up ? (_x.v * .00022).clamp(-.3, .3) : 0), h);
      _size.to(up ? 1 : 0, h);
    }
    if (near && _tilt.x < -.4) {
      _rain.pour(Offset(_x.x, _y.x) + CanPainter.tip(_tilt.x), _tilt.x, dt);
    }
    if (soil != null && !_rain.dry) {
      final caught = _rain.step(
        dt,
        soil: soil,
        floor: soil.dy - PlantPainter.soil.dy * place!.$2,
      );
      if (caught > 0 && !full) {
        widget.care.live?.pat();
        _poured = true;
        if (_store.pour(p, caught / 150)) _done(p, soil);
      }
    } else if (soil == null && !_rain.dry) {
      _rain.clear();
    }
    _frame.value++;
  }

  void _done(Plant p, Offset soil) {
    HapticFeedback.heavyImpact();
    widget.care.live?.cheer();
    _auto = false;
    _rain.petals(soil + const Offset(0, -130), petalsOf(p.kind));
  }

  @override
  Widget build(BuildContext context) {
    final name = _plant?.name;
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(child: CustomPaint(painter: RainPainter(_rain))),
        ),
        ValueListenableBuilder(
          valueListenable: _frame,
          child: Semantics(
            button: true,
            container: true,
            label: name == null ? 'Watering can' : 'Water $name',
            onTap: _tap,
            child: GestureDetector(
              key: const ValueKey('can'),
              behavior: HitTestBehavior.opaque,
              onTap: _tap,
              onPanStart: _lift,
              onPanUpdate: (d) =>
                  _finger = _finger == null ? null : d.globalPosition,
              onPanEnd: (_) => _put(),
              onPanCancel: _put,
              child: const Center(
                child: CustomPaint(
                  size: CanPainter.size,
                  painter: CanPainter(),
                ),
              ),
            ),
          ),
          builder: (_, __, child) => Positioned(
            left: _x.x - 60,
            top: _y.x - 50,
            width: 120,
            height: 100,
            child: Transform.rotate(
              angle: _tilt.x,
              child: Transform.scale(scale: .47 + .53 * _size.x, child: child),
            ),
          ),
        ),
      ],
    );
  }
}

/// What flies up when this plant is happy.
List<Color> petalsOf(Kind k) => switch (k) {
  Kind.sunflower => const [
    Color(0xFFFFCB3D),
    Color(0xFFF7A91E),
    Color(0xFF4CBB74),
  ],
  Kind.tulip => const [Color(0xFFFF7D8E), Color(0xFFFFB65C), Color(0xFFFF8FA3)],
  Kind.cactus => const [
    Color(0xFFFF8FAF),
    Color(0xFFF2557F),
    Color(0xFF55C083),
  ],
  _ => const [Color(0xFF58C583), Color(0xFF2B9C60), Color(0xFF8FDCA6)],
};
