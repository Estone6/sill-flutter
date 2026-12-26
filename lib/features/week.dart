import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/glyph.dart';
import '../core/live.dart';
import '../core/motion.dart';
import '../core/plant.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

/// Who drinks when, on shelves you can water from.
class WeekTab extends StatefulWidget {
  const WeekTab({super.key});
  @override
  State<WeekTab> createState() => _WeekTabState();
}

class _WeekTabState extends State<WeekTab> {
  int _day = 0;

  /// Watered here today. They stay on the shelf, so you see them perk up.
  final _done = <String>{};

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), now = store.now;
    final due = _day == 0
        ? [
            for (final p in store.plants)
              if (p.thirsty(now) || _done.contains(p.id)) p,
          ]
        : store.dueOn(_day);
    final wide = due.length < 3 ? 2 : 3;
    final left = due.where((p) => p.thirsty(now)).length;
    final next = [
      for (var i = 1; i < 7; i++)
        if (store.dueOn(i).isNotEmpty) i,
    ];
    final date = now.add(Duration(days: _day));
    return Frame(
      title: 'This week',
      large: true,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: _Date(
                      day: now.add(Duration(days: i)),
                      due: store.dueOn(i),
                      on: i == _day,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _day = i);
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: M.of(context, M.base),
              layoutBuilder: (a, b) =>
                  Stack(fit: StackFit.expand, children: [...b, ?a]),
              child: Scroll(
                key: ValueKey(_day),
                children: [
                  Text(
                    _day == 0
                        ? due.isEmpty
                              ? 'Nobody is thirsty today'
                              : left == 0
                              ? 'All watered'
                              : left == 1
                              ? '1 to water today'
                              : '$left to water today'
                        : due.isEmpty
                        ? 'A day off'
                        : '${weekdays[date.weekday - 1]}, ${due.length} to water',
                    style: T.heading,
                  ),
                  const SizedBox(height: 14),
                  if (due.isEmpty)
                    const _Off()
                  else
                    for (var r = 0; r < due.length; r += wide)
                      _Shelf([
                        for (final p in due.skip(r).take(wide))
                          _Pot(
                            p,
                            key: ValueKey(p.id),
                            today: _day == 0,
                            onWater: () {
                              setState(() => _done.add(p.id));
                              final undo = store.fill(p);
                              say(
                                context,
                                '${p.name} says thanks',
                                undo: () {
                                  undo();
                                  if (mounted)
                                    setState(() => _done.remove(p.id));
                                },
                              );
                            },
                          ),
                      ], wide),
                  if (_day == 0 && next.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    const Text('Coming up', style: T.heading),
                    const SizedBox(height: 10),
                    Panel(
                      padding: const EdgeInsets.fromLTRB(18, 6, 10, 6),
                      child: Column(
                        children: [
                          for (final i in next)
                            _Next(
                              now.add(Duration(days: i)),
                              store.dueOn(i),
                              onTap: () => setState(() => _day = i),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One row for each day that needs you after today.
class _Next extends StatelessWidget {
  const _Next(this.day, this.due, {required this.onTap});
  final DateTime day;
  final List<Plant> due;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Press(
    label: '${weekdays[day.weekday - 1]}, ${due.length} to water',
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(weekdays[day.weekday - 1], style: T.small),
          ),
          Expanded(
            child: Text(
              due.map((p) => p.name).join(', '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: T.strong,
            ),
          ),
          for (final p in due.take(3))
            SizedBox(
              width: 40,
              height: 50,
              child: PlantStill(p.kind, p.pot, grow: p.grown),
            ),
        ],
      ),
    ),
  );
}

class _Date extends StatelessWidget {
  const _Date({
    required this.day,
    required this.due,
    required this.on,
    required this.onTap,
  });
  final DateTime day;
  final List<Plant> due;
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Press(
    key: ValueKey('day-${day.day}'),
    label: '${weekdays[day.weekday - 1]} ${day.day}, ${due.length} to water',
    selected: on,
    scale: .92,
    onTap: onTap,
    child: AnimatedContainer(
      duration: M.base,
      curve: M.out,
      height: 88,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        color: on ? C.blue : Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: softShadow,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            weekdays[day.weekday - 1],
            textScaler: TextScaler.noScaling,
            style: T.small.copyWith(
              fontSize: 12,
              color: on ? Colors.white : C.grey,
            ),
          ),
          Text(
            '${day.day}',
            textScaler: TextScaler.noScaling,
            style: T.heading.copyWith(color: on ? Colors.white : C.ink),
          ),
          const SizedBox(height: 5),
          SizedBox(
            height: 8,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final p in due.take(3))
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(
                      color: p.pot.light,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: on ? Colors.white : p.pot.deep,
                        width: 1,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _Shelf extends StatelessWidget {
  const _Shelf(this.pots, this.wide);
  final List<Widget> pots;
  final int wide;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 172,
          child: Container(
            height: 16,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white,
                  Colors.white,
                  Color(0xFFD6E1EE),
                  Color(0xFFD6E1EE),
                ],
                stops: [0, .55, .55, 1],
              ),
              borderRadius: BorderRadius.circular(5),
              boxShadow: softShadow,
            ),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final p in pots) Expanded(child: p),
            for (var i = pots.length; i < wide; i++) const Spacer(),
          ],
        ),
      ],
    ),
  );
}

/// A plant on the shelf, with its name and a drop to tap under it.
class _Pot extends StatefulWidget {
  const _Pot(this.p, {super.key, required this.today, required this.onWater});
  final Plant p;
  final bool today;
  final VoidCallback onWater;
  @override
  State<_Pot> createState() => _PotState();
}

class _PotState extends State<_Pot> with SingleTickerProviderStateMixin {
  final _live = GlobalKey<LivePlantState>();
  late final _fall = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void dispose() {
    _fall.dispose();
    super.dispose();
  }

  Future<void> _water() async {
    if (_fall.isAnimating) return;
    HapticFeedback.lightImpact();
    if (!calm(context)) await _fall.forward(from: 0);
    if (!mounted) return;
    _fall.value = 0;
    HapticFeedback.mediumImpact();
    _live.currentState?.cheer();
    widget.onWater();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p, now = StoreScope.of(context).now;
    final open = widget.today && p.thirsty(now);
    return Column(
      children: [
        SizedBox(
          height: 178,
          child: Stack(
            children: [
              Positioned.fill(
                child: LivePlant(
                  key: _live,
                  kind: p.kind,
                  pot: p.pot,
                  level: p.level(now),
                  grow: p.grown,
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _fall,
                    builder: (_, __) => _fall.value == 0
                        ? const SizedBox()
                        : Align(
                            alignment: Alignment(
                              0,
                              -1.5 +
                                  1.95 *
                                      Curves.easeInQuad.transform(_fall.value),
                            ),
                            child: const Glyph(
                              G.drop,
                              size: 30,
                              color: C.water,
                              stroke: 9,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          p.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: T.strong,
        ),
        const SizedBox(height: 8),
        Press(
          key: ValueKey('water-${p.name}'),
          label: open ? 'Water ${p.name}' : p.name,
          onTap: open ? _water : null,
          child: AnimatedContainer(
            duration: M.base,
            height: 44,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            constraints: const BoxConstraints(maxWidth: 132),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: open ? C.blue : const Color(0xFFDCEBFF),
              borderRadius: BorderRadius.circular(22),
            ),
            child: AnimatedSwitcher(
              duration: M.quick,
              child: Text(
                open
                    ? 'Water'
                    : widget.today
                    ? 'Happy'
                    : 'Every ${days(p.every)}',
                key: ValueKey(open),
                style: T.small.copyWith(
                  fontWeight: FontWeight.w600,
                  color: open ? Colors.white : const Color(0xFF1558BD),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Off extends StatelessWidget {
  const _Off();
  @override
  Widget build(BuildContext context) => const Column(
    children: [
      SizedBox(
        height: 230,
        child: LivePlant(
          kind: Kind.cactus,
          pot: Pot.mint,
          level: 1,
          asleep: true,
        ),
      ),
      SizedBox(height: 14),
      Text('Put the can down and relax.', style: T.body),
    ],
  );
}
