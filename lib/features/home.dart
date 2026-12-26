import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/gauge.dart';
import '../core/glyph.dart';
import '../core/live.dart';
import '../core/motion.dart';
import '../core/plant.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../core/window.dart';
import 'add_plant.dart';
import 'plant_page.dart';
import 'watering.dart';

/// Your windowsill: one plant in front, the others on either side.
class HomeTab extends StatefulWidget {
  const HomeTab({super.key, required this.care, required this.onYou});
  final Care care;
  final VoidCallback onYou;
  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> with SingleTickerProviderStateMixin {
  final _pager = PageController(viewportFraction: .68);
  final _slide = ValueNotifier(0.0);
  late final _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 70),
    value: .22,
  );
  int _page = 0;
  String? _fresh;

  @override
  void initState() {
    super.initState();
    _pager.addListener(_moved);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    calm(context) ? _drift.stop() : _drift.repeat();
  }

  @override
  void dispose() {
    _pager.dispose();
    _slide.dispose();
    _drift.dispose();
    super.dispose();
  }

  /// Leaves trail behind the pots while you swipe.
  void _moved() {
    if (!_pager.position.haveDimensions) return;
    final by = _pager.page! - _slide.value;
    _slide.value = _pager.page!;
    if (by.abs() > .7) return;
    for (final p in widget.care.all) {
      p.nudge(by * 13);
    }
  }

  Future<void> _add() async {
    final id = await Navigator.push(
      context,
      riseRoute<String>(const AddPlant()),
    );
    if (id == null || !mounted) return;
    final at = StoreScope.of(context).plants.length - 1;
    setState(() {
      _fresh = id;
      _page = at;
    });
    // The sill is laid out again once the page above it starts to leave.
    for (var i = 0; i < 2; i++) {
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!mounted) return;
    if (_pager.hasClients) {
      _pager.jumpToPage(at);
      _slide.value = at.toDouble();
    }
    setState(() {
      _page = at;
      _fresh = null;
    });
  }

  int _count = 0;

  /// Adding or removing a plant can move the pager without telling anyone.
  void _follow(int count) {
    if (count == _count) return;
    _count = count;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_pager.hasClients || _fresh != null) return;
      _slide.value = _pager.page ?? 0;
      if (_slide.value.round() != _page) {
        setState(() => _page = _slide.value.round());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), plants = store.plants;
    final now = store.now, hour = now.hour + now.minute / 60;
    final page = plants.isEmpty ? 0 : _page.clamp(0, plants.length - 1);
    final p = plants.isEmpty ? null : plants[page];
    widget.care.current = p?.id;
    _follow(plants.length);
    final safe = MediaQuery.paddingOf(context), dry = store.thirsty.length;
    return LayoutBuilder(
      builder: (context, box) {
        const ledge = 34.0;
        final info = plants.isEmpty ? 172.0 : 166.0;
        final scene = box.maxHeight - info - safe.bottom;
        final head = safe.top + 60;
        return Stack(
          children: [
            Positioned.fill(
              bottom: null,
              child: SizedBox(
                height: scene,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: WindowPainter(
                      hour: hour,
                      drift: _drift,
                      slide: _slide,
                      ledge: ledge,
                      top: head + 26,
                    ),
                    size: Size(box.maxWidth, scene),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: scene,
              bottom: 0,
              child: const ColoredBox(color: C.page),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: head,
              height: scene - head - ledge + 12,
              child: p == null
                  ? const _Empty()
                  : PageView.builder(
                      key: const ValueKey('plants'),
                      controller: _pager,
                      clipBehavior: Clip.none,
                      itemCount: plants.length,
                      onPageChanged: (i) {
                        HapticFeedback.selectionClick();
                        setState(() => _page = i);
                      },
                      itemBuilder: (_, i) => _Place(
                        key: ValueKey(plants[i].id),
                        at: i,
                        slide: _slide,
                        live: widget.care.keyOf(plants[i].id),
                        plant: plants[i],
                        front: i == page,
                        asleep: skyAt(hour).night > .85,
                        bounce: plants[i].id == _fresh,
                        onTap: (context) => i == page
                            ? openMorph(context, PlantPage(id: plants[i].id))
                            : _pager.animateToPage(
                                i,
                                duration: M.of(context, M.slow),
                                curve: M.out,
                              ),
                      ),
                    ),
            ),
            // Header
            Positioned(
              left: 14,
              right: 14,
              top: safe.top,
              height: 60,
              child: Row(
                children: [
                  Press(
                    key: const ValueKey('me'),
                    label: 'You',
                    scale: .9,
                    onTap: widget.onYou,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: PotFace(store.face, size: 44),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${_hello(now.hour)}, ${store.name}',
                              style: T.heading,
                            ),
                          ),
                          AnimatedSwitcher(
                            duration: M.of(context, M.slow),
                            switchInCurve: M.then,
                            switchOutCurve: M.then,
                            layoutBuilder: (a, b) =>
                                Stack(children: [...b, ?a]),
                            child: Text(
                              plants.isEmpty
                                  ? 'The sill is all yours'
                                  : dry == 0
                                  ? 'Nobody is thirsty'
                                  : dry == 1
                                  ? '1 plant is thirsty'
                                  : '$dry plants are thirsty',
                              key: ValueKey(dry),
                              maxLines: 1,
                              style: T.small,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconTap(
                    G.plus,
                    'Add a plant',
                    key: const ValueKey('add'),
                    onTap: _add,
                  ),
                ],
              ),
            ),
            // The plant in front, in words
            Positioned(
              left: 20,
              right: 20,
              top: scene,
              height: info,
              child: p == null
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('This pot is empty', style: T.title),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: Pill(
                            'Add your first plant',
                            key: const ValueKey('first'),
                            onTap: _add,
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        SizedBox(height: 26, child: _Dots(plants, _slide)),
                        SizedBox(
                          height: 66,
                          child: AnimatedSwitcher(
                            duration: M.of(context, M.slow),
                            switchInCurve: M.then,
                            switchOutCurve: M.then,
                            transitionBuilder: (child, a) => FadeTransition(
                              opacity: a,
                              child: SlideTransition(
                                position: a.drive(
                                  Tween(
                                    begin: const Offset(0, .25),
                                    end: Offset.zero,
                                  ),
                                ),
                                child: child,
                              ),
                            ),
                            child: _Name(p, key: ValueKey(p.id)),
                          ),
                        ),
                        Gauge(p),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }
}

String _hello(int hour) => hour < 5 || hour >= 18
    ? 'Good evening'
    : hour < 12
    ? 'Good morning'
    : 'Good afternoon';

class _Place extends StatelessWidget {
  const _Place({
    super.key,
    required this.at,
    required this.slide,
    required this.live,
    required this.plant,
    required this.front,
    required this.asleep,
    required this.bounce,
    required this.onTap,
  });
  final int at;
  final ValueNotifier<double> slide;
  final GlobalKey<LivePlantState> live;
  final Plant plant;
  final bool front, asleep, bounce;
  final void Function(BuildContext) onTap;
  @override
  Widget build(BuildContext context) {
    final now = StoreScope.of(context).now;
    return AnimatedBuilder(
      animation: slide,
      child: Builder(
        builder: (context) => Press(
          key: ValueKey('plant-${plant.id}'),
          label: plant.name,
          scale: .985,
          onTap: () => onTap(context),
          child: OverflowBox(
            // Wider than its page, so leaves have room.
            minWidth: 0,
            maxWidth: 330,
            alignment: Alignment.bottomCenter,
            child: LivePlant(
              key: live,
              kind: plant.kind,
              pot: plant.pot,
              level: plant.level(now),
              grow: plant.grown,
              asleep: asleep,
              bounce: bounce,
            ),
          ),
        ),
      ),
      builder: (_, child) {
        final off = (slide.value - at).abs().clamp(0.0, 1.0);
        return Transform.scale(
          scale: 1 - .3 * off,
          alignment: Alignment.bottomCenter,
          child: child,
        );
      },
    );
  }
}

class _Name extends StatelessWidget {
  const _Name(this.p, {super.key});
  final Plant p;
  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(p.name, style: T.title),
        ),
        const SizedBox(height: 1),
        Text(
          '${p.kind.label}, day ${p.age(StoreScope.of(context).now)}',
          maxLines: 1,
          style: T.small,
        ),
      ],
    ),
  );
}

/// One dot for every pot, in its colour.
class _Dots extends StatelessWidget {
  const _Dots(this.plants, this.slide);
  final List<Plant> plants;
  final ValueNotifier<double> slide;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ValueListenableBuilder(
      valueListenable: slide,
      builder: (_, at, __) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final (i, p) in plants.indexed)
            Container(
              width: 7 + 15 * (1 - (at - i).abs()).clamp(0, 1),
              height: 7,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: p.pot.deep.withValues(
                  alpha: .45 + .55 * (1 - (at - i).abs()).clamp(0, 1),
                ),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    ),
  );
}

class _Empty extends StatelessWidget {
  const _Empty();
  @override
  Widget build(BuildContext context) => const Center(
    child: SizedBox(
      width: 290,
      child: LivePlant(kind: Kind.tulip, pot: Pot.snow, level: .3, grow: 0),
    ),
  );
}
