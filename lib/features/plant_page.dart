import 'package:flutter/material.dart';
import '../core/gauge.dart';
import '../core/glyph.dart';
import '../core/live.dart';
import '../core/motion.dart';
import '../core/stage.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

/// Everything about one plant.
class PlantPage extends StatelessWidget {
  const PlantPage({super.key, required this.id});
  final String id;

  Future<void> _more(BuildContext context, Store store, Plant p) async {
    final pick = await showMenuSheet(context, const [
      (G.edit, 'Rename', risky: false),
      (G.trash, 'Remove from the sill', risky: true),
    ]);
    if (!context.mounted || pick == null) return;
    if (pick == 0) {
      final name = await showSheet<String>(context, _Rename(p.name));
      if (name != null) store.edit(p, name: name);
      return;
    }
    final home = Navigator.of(context), undo = store.remove(p);
    say(context, '${p.name} is gone', undo: undo);
    home.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), p = store.plant(id);
    if (p == null) return const ColoredBox(color: C.stage);
    final now = store.now;
    return Stage(
      left: IconTap(
        G.back,
        'Back',
        key: const ValueKey('back'),
        onTap: () => Navigator.pop(context),
      ),
      right: IconTap(
        G.dots,
        'More',
        key: const ValueKey('more'),
        onTap: () => _more(context, store, p),
      ),
      short: Text(p.name, maxLines: 1, style: T.heading),
      hero: SizedBox(
        height: 300,
        child: LivePlant(
          kind: p.kind,
          pot: p.pot,
          level: p.level(now),
          grow: p.grown,
        ),
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: T.title,
                  ),
                  const SizedBox(height: 2),
                  Text(p.kind.label, style: T.small),
                ],
              ),
            ),
            Tag('Day ${p.age(now)}', Tint.mint),
          ],
        ),
        const SizedBox(height: 16),
        Gauge(p),
        const SizedBox(height: 14),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Last four weeks', style: T.strong),
                  ),
                  Text(
                    p.drinks.length == 1
                        ? '1 drink'
                        : '${p.drinks.length} drinks',
                    style: T.small,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _Weeks(p, now),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Panel(
          padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
          child: Column(
            children: [
              Every(
                value: p.every,
                onChanged: (v) => store.edit(p, every: v),
              ),
              const Divider(color: C.line, height: 18, endIndent: 6),
              SizedBox(
                height: 44,
                child: Row(
                  children: [
                    const Expanded(child: Text('Light', style: T.strong)),
                    const Glyph(
                      G.sun,
                      size: 20,
                      color: Color(0xFF99640A),
                      stroke: 1.8,
                    ),
                    const SizedBox(width: 8),
                    Text(p.kind.light, style: T.small.copyWith(color: C.ink)),
                    const SizedBox(width: 6),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Repot', style: T.strong),
              const SizedBox(height: 10),
              PotColors(
                pot: p.pot,
                onPick: (c) => store.edit(p, pot: c),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 28 days, oldest first. A drop where it drank.
class _Weeks extends StatelessWidget {
  const _Weeks(this.p, this.now);
  final Plant p;
  final DateTime now;
  @override
  Widget build(BuildContext context) {
    final drank = {
      for (final d in p.drinks) day(now).difference(day(d)).inDays,
    };
    return Column(
      spacing: 6,
      children: [
        for (var w = 3; w >= 0; w--)
          Row(
            spacing: 6,
            children: [
              for (var d = 6; d >= 0; d--)
                Expanded(
                  child: _Day(
                    on: drank.contains(w * 7 + d),
                    i: (3 - w) * 7 + 6 - d,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.on, required this.i});
  final bool on;
  final int i;
  @override
  Widget build(BuildContext context) => Container(
    height: 30,
    decoration: BoxDecoration(
      color: on ? const Color(0xFFDCEBFF) : C.fill,
      borderRadius: BorderRadius.circular(10),
    ),
    child: on
        ? Center(
            child: TweenAnimationBuilder(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: M.of(context, Duration(milliseconds: 420 + i * 18)),
              curve: Interval(
                i * 18 / (420 + i * 18),
                1,
                curve: Curves.easeOutBack,
              ),
              builder: (_, t, child) => Transform.scale(scale: t, child: child),
              child: const Glyph(G.drop, size: 18, color: C.blue, stroke: 2.2),
            ),
          )
        : null,
  );
}

class _Rename extends StatefulWidget {
  const _Rename(this.name);
  final String name;
  @override
  State<_Rename> createState() => _RenameState();
}

class _RenameState extends State<_Rename> {
  late final _c = TextEditingController(text: widget.name);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _save() {
    if (_c.text.trim().isNotEmpty) Navigator.pop(context, _c.text.trim());
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Field(
        'Name',
        _c,
        auto: true,
        max: 16,
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _save(),
      ),
      const SizedBox(height: 18),
      Pill('Save', onTap: _c.text.trim().isEmpty ? null : _save),
    ],
  );
}
