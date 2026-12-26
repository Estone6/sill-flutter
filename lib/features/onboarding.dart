import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/motion.dart';
import '../core/logo.dart';
import '../core/story.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../core/window.dart';

const _pages = [
  ('Plants have feelings', 'When the leaves hang, somebody is thirsty.'),
  ('Pick up the can', 'Tip it over the pot and let it pour.'),
  ('Watch them grow', 'Every drink makes a plant a little bigger.'),
];

/// Three pages over one picture. The picture follows your finger.
class Onboarding extends StatefulWidget {
  const Onboarding({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> with TickerProviderStateMixin {
  final _pager = PageController();
  late final _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  late final _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  );
  int _page = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_intro.value > 0 || _intro.isAnimating) return;
    if (calm(context)) {
      _intro.value = 1;
    } else {
      _intro.forward();
      _clock.repeat();
    }
  }

  @override
  void dispose() {
    _pager.dispose();
    _intro.dispose();
    _clock.dispose();
    super.dispose();
  }

  double get _t =>
      _pager.hasClients && _pager.position.haveDimensions ? _pager.page! : 0;

  void _next() {
    HapticFeedback.selectionClick();
    if (_page == 2) return widget.onDone();
    if (calm(context)) return _pager.jumpToPage(_page + 1);
    _pager.animateToPage(
      _page + 1,
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return Frame(
      color: C.stage,
      footColor: Colors.white,
      behind: const Ripples.plain(C.stageArt, at: Alignment(0, -.2), r: .27),
      left: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Logo(size: 34),
            const SizedBox(width: 8),
            Text('Sill', style: T.heading.copyWith(fontSize: 23)),
          ],
        ),
      ),
      right: AnimatedOpacity(
        opacity: _page == 2 ? 0 : 1,
        duration: M.quick,
        child: IgnorePointer(
          ignoring: _page == 2,
          child: LinkButton('Skip', color: C.ink, onTap: widget.onDone),
        ),
      ),
      bottom: Pill(_page == 2 ? 'Get started' : 'Next', onTap: _next),
      child: Stack(
        children: [
          Positioned.fill(
            child: Column(
              children: [
                Expanded(
                  child: ExcludeSemantics(
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_pager, _intro, _clock]),
                      builder: (_, __) => CustomPaint(
                        size: Size.infinite,
                        painter: StoryPainter(
                          t: _t,
                          intro: _intro.value,
                          time: _clock.value * 60,
                        ),
                      ),
                    ),
                  ),
                ),
                // Room for the words, which are drawn on the pager below.
                Container(
                  height: 104 + 70 * scale,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(34),
                    ),
                  ),
                ),
              ],
            ),
          ),
          PageView.builder(
            controller: _pager,
            itemCount: 3,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (context, i) => Align(
              alignment: Alignment.bottomCenter,
              child: AnimatedBuilder(
                animation: _pager,
                builder: (_, child) => Opacity(
                  opacity: (1 - (_t - i).abs() * 1.8).clamp(0, 1),
                  child: child,
                ),
                child: Container(
                  height: 104 + 70 * scale,
                  padding: const EdgeInsets.fromLTRB(28, 0, 28, 40),
                  alignment: Alignment.center,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: math.min(
                          400,
                          MediaQuery.sizeOf(context).width - 56,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            _pages[i].$1,
                            textAlign: TextAlign.center,
                            style: T.title.copyWith(fontSize: 32),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _pages[i].$2,
                            textAlign: TextAlign.center,
                            style: T.body.copyWith(color: C.grey),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: SizedBox(
                width: 96,
                child: AnimatedBuilder(
                  animation: _pager,
                  builder: (_, __) => Row(
                    children: [
                      for (var i = 0; i < 3; i++)
                        Expanded(
                          child: Container(
                            height: 4,
                            margin: const EdgeInsets.symmetric(horizontal: 2.5),
                            decoration: BoxDecoration(
                              color: Color.lerp(
                                C.line,
                                C.blue,
                                (1 - (_t - i).abs()).clamp(0, 1),
                              ),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
