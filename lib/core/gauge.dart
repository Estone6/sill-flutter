import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'glyph.dart';
import 'motion.dart';
import 'store.dart';
import 'theme.dart';

/// The water left in a pot, as a bar with a moving surface.
class Gauge extends StatefulWidget {
  const Gauge(this.plant, {super.key});
  final Plant plant;
  @override
  State<Gauge> createState() => _GaugeState();
}

class _GaugeState extends State<Gauge> with SingleTickerProviderStateMixin {
  late final _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    calm(context) ? _wave.stop() : _wave.repeat();
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), p = widget.plant;
    final level = p.level(store.now), due = p.dueIn(store.now);
    return Semantics(
      label: 'Water ${(level * 100).round()} percent',
      child: Container(
        height: 56,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: C.line, width: 1.4),
        ),
        child: AnimatedBuilder(
          animation: _wave,
          builder: (_, child) => CustomPaint(
            painter: _WavePainter(level, _wave.value),
            child: child,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                const Glyph(
                  G.drop,
                  size: 22,
                  color: Color(0xFF1558BD),
                  stroke: 1.9,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    due == 0
                        ? 'Thirsty'
                        : level > .97
                        ? 'All full'
                        : 'Doing fine',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: T.strong,
                  ),
                ),
                Text(
                  due == 0 ? 'Water today' : 'Water in ${days(due)}',
                  style: T.small.copyWith(
                    color: const Color(0xFF445067),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.level, this.t);
  final double level, t;
  @override
  void paint(Canvas canvas, Size size) {
    if (level <= 0) return;
    for (final (shift, color) in const [
      (.35, Color(0xFFD6EAFF)),
      (0.0, C.waterSoft),
    ]) {
      final x = level * (size.width + 14) - 7 + shift * 16;
      final p = Path()..moveTo(-2, -2);
      for (var y = -2.0; y <= size.height + 2; y += 4) {
        p.lineTo(
          x + math.sin((y / size.height + t + shift) * math.pi * 2) * 4,
          y,
        );
      }
      canvas.drawPath(
        p
          ..lineTo(-2, size.height + 2)
          ..close(),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_WavePainter o) => o.level != level || o.t != t;
}
