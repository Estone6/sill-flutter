import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/glyph.dart';
import '../core/motion.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'home.dart';
import 'watering.dart';
import 'week.dart';
import 'you.dart';

const _tabs = [(G.home, 'Sill'), (G.week, 'Week'), (G.user, 'You')];
const _h = 68.0, _side = 16.0;

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;
  final _seen = {0}, _care = Care();

  void _open(int i) {
    if (i == _tab) return;
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() {
      _tab = i;
      _seen.add(i);
    });
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context), size = media.size;
    final low = media.padding.bottom > 12 ? media.padding.bottom - 4 : 12.0;
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (did, _) {
        if (!did) _open(0);
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: Stack(
          fit: StackFit.expand,
          children: [
            MediaQuery(
              // Pages end above the dock.
              data: media.copyWith(
                padding: media.padding.copyWith(bottom: low + _h + 10),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  for (var i = 0; i < _tabs.length; i++)
                    if (_seen.contains(i))
                      _Tab(
                        on: i == _tab,
                        child: switch (i) {
                          0 => HomeTab(care: _care, onYou: () => _open(2)),
                          1 => const WeekTab(),
                          _ => const YouTab(),
                        },
                      ),
                ],
              ),
            ),
            // The page fades away under the dock.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: low + _h + 16,
              child: const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00F7F9FC), C.page],
                      stops: [0, .6],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: _side,
              right: _side,
              bottom: low,
              height: _h,
              child: Row(
                children: [
                  Expanded(
                    child: _Dock(tab: _tab, onTab: _open),
                  ),
                  const SizedBox(width: 10),
                  const _Stand(),
                ],
              ),
            ),
            Watering(
              care: _care,
              rest: Offset(
                size.width - _side - _h / 2,
                size.height - low - _h / 2,
              ),
              ready: _tab == 0,
              onAway: () => _open(0),
            ),
          ],
        ),
      ),
    );
  }
}

const _bar = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(_h / 2)),
  boxShadow: [
    BoxShadow(color: Color(0x241C3A66), blurRadius: 26, offset: Offset(0, 10)),
  ],
);

/// Where the can lives.
class _Stand extends StatelessWidget {
  const _Stand();
  @override
  Widget build(BuildContext context) => Container(
    width: _h,
    height: _h,
    padding: const EdgeInsets.all(5),
    decoration: _bar,
    child: const DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFFDCEBFF),
      ),
    ),
  );
}

class _Dock extends StatefulWidget {
  const _Dock({required this.tab, required this.onTab});
  final int tab;
  final ValueChanged<int> onTab;
  @override
  State<_Dock> createState() => _DockState();
}

class _DockState extends State<_Dock> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1,
  );
  // The two ends of the marker, in tabs. They move apart, so it stretches.
  late double _l0 = widget.tab + 0.0, _r0 = _l0, _to = _l0;
  double get _left => _end(_l0, _to < _l0);
  double get _right => _end(_r0, _to > _r0);
  double _end(double from, bool leads) =>
      from +
      (_to - from) *
          (leads ? Curves.easeOutCubic : Curves.easeInOutCubic).transform(
            leads ? ramp(_c.value, 0, .62) : ramp(_c.value, .1, 1),
          );

  @override
  void didUpdateWidget(_Dock old) {
    super.didUpdateWidget(old);
    if (old.tab == widget.tab) return;
    // From wherever it is now, so quick taps never make it jump.
    final l = _left, r = _right;
    _l0 = l;
    _r0 = r;
    _to = widget.tab + 0.0;
    _c.duration = M.of(context, const Duration(milliseconds: 420));
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: _bar,
    child: Padding(
      padding: const EdgeInsets.all(5),
      child: LayoutBuilder(
        builder: (context, box) {
          final slot = box.maxWidth / _tabs.length;
          return Stack(
            children: [
              AnimatedBuilder(
                animation: _c,
                builder: (_, __) => Positioned(
                  left: slot * _left,
                  top: 0,
                  bottom: 0,
                  width: slot * (_right - _left + 1),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xFFE4EFFE),
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final (i, (g, name)) in _tabs.indexed)
                    Expanded(
                      child: Press(
                        key: ValueKey('tab-$i'),
                        label: name,
                        selected: i == widget.tab,
                        scale: .9,
                        onTap: () => widget.onTab(i),
                        child: _TabIcon(g, name, on: i == widget.tab),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    ),
  );
}

/// Redraws its line when it is chosen.
class _TabIcon extends StatelessWidget {
  const _TabIcon(this.g, this.name, {required this.on});
  final G g;
  final String name;
  final bool on;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      TweenAnimationBuilder(
        key: ValueKey(on),
        tween: Tween(begin: on ? 0.0 : 1.0, end: 1.0),
        duration: M.of(context, const Duration(milliseconds: 520)),
        curve: Curves.easeOutCubic,
        builder: (_, t, __) => Glyph(
          g,
          color: on ? C.blue : const Color(0xFF6B7688),
          stroke: on ? 2 : 1.7,
          draw: on ? t : 1,
        ),
      ),
      const SizedBox(height: 3),
      Text(
        name,
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontSize: 11.5,
          height: 1.2,
          fontWeight: FontWeight.w600,
          color: on ? const Color(0xFF1558BD) : C.grey,
        ),
      ),
    ],
  );
}

/// Keeps its place while hidden, and lifts in when shown.
class _Tab extends StatelessWidget {
  const _Tab({required this.on, required this.child});
  final bool on;
  final Widget child;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !on,
    child: ExcludeSemantics(
      excluding: !on,
      child: TweenAnimationBuilder(
        tween: Tween(end: on ? 1.0 : 0.0),
        duration: M.of(context, on ? M.base : const Duration(milliseconds: 90)),
        curve: Curves.easeOut,
        child: child,
        builder: (_, t, child) => Offstage(
          offstage: t == 0,
          child: TickerMode(
            enabled: t > 0,
            child: Opacity(
              opacity: t,
              child: Transform.translate(
                offset: Offset(0, on && !calm(context) ? 14 * (1 - t) : 0),
                child: child,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
