import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'theme.dart';

/// True when the phone is set to reduce motion.
bool calm(BuildContext c) => MediaQuery.disableAnimationsOf(c);

double ramp(double t, double a, double b) => ((t - a) / (b - a)).clamp(0, 1);

/// The app's curves and timings. Change them here, not in the screens.
abstract final class M {
  /// Things that arrive or answer a tap.
  static const out = Cubic(.23, 1, .32, 1);

  /// For words that swap: the old ones are gone before the new ones show.
  static const then = Interval(.5, 1, curve: Curves.easeOut);

  /// Bottom sheets.
  static const sheet = Cubic(.32, .72, 0, 1);

  static const quick = Duration(milliseconds: 160); // colour, press, exit
  static const base = Duration(milliseconds: 240); // tabs, markers, content
  static const slow = Duration(milliseconds: 420); // charts drawing themselves

  /// [d], or next to no time when the phone is set to reduce motion.
  /// Not zero, because AnimatedSize can't handle that.
  static Duration of(BuildContext c, Duration d) =>
      calm(c) ? const Duration(milliseconds: 1) : d;

  /// For something let go mid-swipe.
  static final flick = spring(340, .15);

  /// A spring that takes about [ms]. Bounce is only for things you flicked.
  static SpringDescription spring(int ms, [double bounce = 0]) =>
      SpringDescription.withDurationAndBounce(
        duration: Duration(milliseconds: ms),
        bounce: bounce,
      );
}

/// Carries on from where [c] is now, at the speed it is moving now.
void springTo(
  AnimationController c,
  double to,
  SpringDescription s, {
  double? velocity,
}) => c.animateWith(
  SpringSimulation(s, c.value, to, velocity ?? c.velocity, snapToEnd: true),
);

/// Delays for a group that arrives together. The gaps shrink, so it reads as
/// one wave, and the last item never waits long.
int wave(int i) => const [0, 50, 90, 120, 140, 150][math.min(i, 5)];

/// Fades and lifts its child in once, when it first appears.
class Enter extends StatefulWidget {
  const Enter({
    super.key,
    required this.child,
    this.delay = 0,
    this.from = const Offset(0, 18),
    this.scale = .98,
  });
  final Widget child;
  final int delay; // ms
  final Offset from;
  final double scale;
  @override
  State<Enter> createState() => _EnterState();
}

class _EnterState extends State<Enter> with SingleTickerProviderStateMixin {
  static const _run = 420;
  late final _c = AnimationController(vsync: this);
  double _at = 0;
  bool _calm = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _calm = calm(context);
    if (_c.value > 0 || _c.isAnimating) return;
    final wait = _calm ? 0 : widget.delay, run = _calm ? 200 : _run;
    _at = wait / (wait + run);
    _c
      ..duration = Duration(milliseconds: wait + run)
      ..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: widget.child,
    builder: (_, child) {
      final t = ramp(_c.value, _at, 1);
      final m = _calm ? 1.0 : M.out.transform(t);
      return Opacity(
        opacity: Curves.easeOut.transform(ramp(t, 0, _calm ? 1 : .5)),
        child: Transform.translate(
          offset: widget.from * (1 - m),
          child: Transform.scale(
            scale: widget.scale + (1 - widget.scale) * m,
            child: child,
          ),
        ),
      );
    },
  );
}

/// For [AnimatedSwitcher]: one small thing giving way to another.
Widget swap(Widget child, Animation<double> a) => FadeTransition(
  opacity: a,
  child: ScaleTransition(
    scale: Tween(begin: .85, end: 1.0).animate(a),
    child: child,
  ),
);

/// A column whose items open and close their own space, so the rest slide
/// along instead of jumping. Every child needs a key.
class Reflow extends StatefulWidget {
  const Reflow({super.key, required this.children});
  final List<Widget> children;
  @override
  State<Reflow> createState() => _ReflowState();
}

class _ReflowState extends State<Reflow> {
  late List<Widget> _all = widget.children;
  final _leaving = <Key>{}, _added = <Key>{};

  @override
  void didUpdateWidget(Reflow old) {
    super.didUpdateWidget(old);
    final now = {for (final c in widget.children) c.key!};
    final had = {for (final c in _all) c.key!};
    final next = [...widget.children];
    for (final (i, c) in _all.indexed) {
      if (now.contains(c.key)) continue;
      // Goes back in after the neighbour it used to follow.
      final before = i == 0
          ? -1
          : next.indexWhere((x) => x.key == _all[i - 1].key);
      next.insert(before + 1, c);
    }
    _added.addAll(now.difference(had));
    _leaving
      ..clear()
      ..addAll(had.difference(now));
    _all = next;
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final c in _all)
        _Space(
          key: ValueKey(c.key),
          open: !_leaving.contains(c.key),
          grow: _added.contains(c.key),
          onClosed: () => setState(() {
            if (!_leaving.remove(c.key)) return;
            _added.remove(c.key);
            _all = [
              for (final x in _all)
                if (x.key != c.key) x,
            ];
          }),
          child: c,
        ),
    ],
  );
}

class _Space extends StatefulWidget {
  const _Space({
    super.key,
    required this.open,
    required this.grow,
    required this.onClosed,
    required this.child,
  });
  final bool open, grow;
  final VoidCallback onClosed;
  final Widget child;
  @override
  State<_Space> createState() => _SpaceState();
}

class _SpaceState extends State<_Space> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, value: widget.grow ? 0 : 1);
  bool _started = false;

  void _run() => _c
      .animateTo(
        widget.open ? 1 : 0,
        duration: calm(context)
            ? const Duration(milliseconds: 1)
            : widget.open
            ? M.base
            : M.quick,
        curve: M.out,
      )
      .whenComplete(() {
        if (mounted && !widget.open) widget.onClosed();
      });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.grow) _run();
  }

  @override
  void didUpdateWidget(_Space old) {
    super.didUpdateWidget(old);
    if (old.open != widget.open) _run();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: widget.child,
    builder: (_, child) => ClipRect(
      clipBehavior: _c.value < 1 ? Clip.hardEdge : Clip.none,
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: _c.value,
        child: IgnorePointer(
          ignoring: !widget.open,
          child: Opacity(opacity: _c.value, child: child),
        ),
      ),
    ),
  );
}

/// Grows the widget behind [from] into a full page, and back again. The page
/// can be swiped away to the right. If it closes with a result, the widget it
/// came from is taken to be gone, so the page fades out where it is.
Future<R?> openMorph<R>(BuildContext from, Widget page) {
  final box = from.findRenderObject()! as RenderBox;
  return Navigator.of(from).push<R>(
    _MorphRoute<R>(
      start: box.localToGlobal(Offset.zero) & box.size,
      still: calm(from),
      page: page,
    ),
  );
}

class _MorphRoute<R> extends PageRouteBuilder<R> {
  _MorphRoute({required this.start, required this.still, required Widget page})
    : super(
        opaque: false,
        transitionDuration: const Duration(milliseconds: 200),
        reverseTransitionDuration: const Duration(milliseconds: 160),
        pageBuilder: (_, __, ___) => page,
      );
  final Rect start;
  final bool still;
  bool vanish = false;

  /// A spring, so closing half way through opening simply turns round.
  @override
  Simulation? createSimulation({required bool forward}) => still
      ? null
      : SpringSimulation(
          M.spring(forward ? 420 : 340),
          controller!.value,
          forward ? 1 : 0,
          controller!.velocity,
          tolerance: const Tolerance(distance: .002, velocity: .05),
          snapToEnd: true,
        );

  @override
  bool didPop(R? result) {
    vanish = result != null;
    return super.didPop(result);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> a,
    Animation<double> b,
    Widget child,
  ) => _MorphPage(route: this, animation: a, child: child);
}

class _MorphPage extends StatefulWidget {
  const _MorphPage({
    required this.route,
    required this.animation,
    required this.child,
  });
  final _MorphRoute<dynamic> route;
  final Animation<double> animation;
  final Widget child;
  @override
  State<_MorphPage> createState() => _MorphPageState();
}

class _MorphPageState extends State<_MorphPage>
    with SingleTickerProviderStateMixin {
  /// How far the page has been swiped, in pixels.
  late final _x = AnimationController.unbounded(vsync: this);
  double _raw = 0;

  @override
  void dispose() {
    _x.dispose();
    super.dispose();
  }

  void _start(DragStartDetails d) {
    _x.stop();
    _raw = _x.value;
  }

  void _move(DragUpdateDetails d) {
    final w = context.size!.width;
    _raw += d.delta.dx;
    // Follows the finger to the right, resists to the left.
    _x.value = _raw < 0 ? -rubber(-_raw, w) : _raw;
  }

  void _end(DragEndDetails d) {
    final v = d.velocity.pixelsPerSecond.dx;
    // Judged by where the swipe was heading, so a short flick is enough.
    if (_x.value + project(v) > context.size!.width * .45) {
      _x.animateWith(FrictionSimulation(.005, _x.value, v));
      Navigator.pop(context);
    } else {
      springTo(_x, 0, M.flick, velocity: v);
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.animation,
    // A page on its way out must not catch taps meant for the one below.
    builder: (_, child) => IgnorePointer(
      ignoring: widget.animation.status == AnimationStatus.reverse,
      child: child,
    ),
    child: _page(context),
  );

  Widget _page(BuildContext context) => GestureDetector(
    // Also beside the page, so a swipe can catch it while it is still growing.
    behavior: HitTestBehavior.opaque,
    onHorizontalDragStart: _start,
    onHorizontalDragUpdate: _move,
    onHorizontalDragEnd: _end,
    onHorizontalDragCancel: () => springTo(_x, 0, M.spring(340)),
    child: AnimatedBuilder(
      animation: Listenable.merge([widget.animation, _x]),
      child: widget.child,
      builder: (context, child) {
        final size = MediaQuery.sizeOf(context), full = Offset.zero & size;
        final v = widget.animation.value, r = widget.route;
        final pulled = (_x.value.abs() / size.width).clamp(0.0, 1.0);
        // Reduced motion: a plain fade, in place.
        final from = r.still
            ? full
            : r.vanish
            ? full.deflate(size.width * .05)
            : r.start;
        final rect = Rect.lerp(from, full, v)!.translate(_x.value * v, 0);
        return Stack(
          children: [
            IgnorePointer(
              child: ColoredBox(
                color: Colors.black.withValues(alpha: .18 * v * (1 - pulled)),
                child: const SizedBox.expand(),
              ),
            ),
            Positioned.fromRect(
              rect: rect,
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(
                    alpha: ramp(v, .05, r.vanish || r.still ? .9 : .5),
                  ),
                  borderRadius: BorderRadius.circular(
                    24 * (1 - v) + math.min(36, _x.value.abs() / 2) * v,
                  ),
                ),
                child: OverflowBox(
                  alignment: Alignment.topCenter,
                  minWidth: size.width,
                  maxWidth: size.width,
                  minHeight: size.height,
                  maxHeight: size.height,
                  child: Opacity(opacity: ramp(v, .05, .6), child: child),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

/// How far something released at [velocity] would coast.
double project(double velocity, [double rate = .998]) =>
    velocity / 1000 * rate / (1 - rate);

/// Resistance past an edge: the further you pull, the less it follows.
double rubber(double over, double size) =>
    over * size * .55 / (size + .55 * over);

/// Opens [child] through a growing circle with a blue leading edge.
class CircleReveal extends StatelessWidget {
  const CircleReveal({
    super.key,
    required this.animation,
    required this.child,
    this.y = .34,
    this.from,
    this.color = C.blue,
  });

  /// Where the circle starts, if not in the middle.
  final Offset? from;
  final Color color;
  final Animation<double> animation;
  final Widget child;
  final double y; // centre, as a share of the height
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    child: child,
    builder: (_, child) {
      final t = animation.value;
      return Stack(
        fit: StackFit.expand,
        children: [
          ClipPath(
            clipper: _Circle(
              Curves.easeInOutCubic.transform(ramp(t, 0, .8)),
              y,
              from,
            ),
            child: ColoredBox(color: color),
          ),
          ClipPath(
            // Always two layers, so the screen keeps its state when this ends.
            clipBehavior: t < 1 ? Clip.antiAlias : Clip.none,
            clipper: _Circle(
              Curves.easeInOutCubic.transform(ramp(t, .16, 1)),
              y,
              from,
            ),
            child: child,
          ),
        ],
      );
    },
  );
}

class _Circle extends CustomClipper<Path> {
  _Circle(this.t, this.y, this.from);
  final double t, y;
  final Offset? from;
  @override
  Path getClip(Size size) {
    if (t >= 1) return Path()..addRect(Offset.zero & size);
    final c = from ?? Offset(size.width / 2, size.height * y);
    final far = Offset(
      math.max(c.dx, size.width - c.dx),
      math.max(c.dy, size.height - c.dy),
    ).distance;
    return Path()..addOval(Rect.fromCircle(center: c, radius: far * t));
  }

  @override
  bool shouldReclip(_Circle o) => o.t != t;
}

/// The next page opens out of a round button, and closes back into it.
Route<R> bloomRoute<R>(Widget page, Offset from, Color color) =>
    PageRouteBuilder<R>(
      opaque: false,
      transitionDuration: const Duration(milliseconds: 620),
      reverseTransitionDuration: const Duration(milliseconds: 420),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (context, a, __, child) => calm(context)
          ? FadeTransition(opacity: a, child: child)
          : CircleReveal(animation: a, from: from, color: color, child: child),
    );

/// The next page rises over this one, which waits underneath.
Route<R> riseRoute<R>(Widget page) => PageRouteBuilder<R>(
  transitionDuration: const Duration(milliseconds: 480),
  reverseTransitionDuration: const Duration(milliseconds: 300),
  pageBuilder: (_, __, ___) => page,
  transitionsBuilder: (context, a, __, child) => calm(context)
      ? FadeTransition(opacity: a, child: child)
      : SlideTransition(
          position: a.drive(
            Tween(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).chain(CurveTween(curve: M.sheet)),
          ),
          child: child,
        ),
);
