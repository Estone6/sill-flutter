import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/glyph.dart';
import '../core/live.dart';
import '../core/motion.dart';
import '../core/plant.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../core/window.dart';

/// A name to start with, if you can't think of one.
String nameFor(Kind k) => switch (k) {
  Kind.sunflower => 'Sunny',
  Kind.monstera => 'Monty',
  Kind.tulip => 'Tilly',
  Kind.snake => 'Slash',
  Kind.cactus => 'Spike',
  Kind.pothos => 'Vera',
};

/// Pick a plant and a pot. It grows while you choose.
class AddPlant extends StatefulWidget {
  const AddPlant({super.key});
  @override
  State<AddPlant> createState() => _AddPlantState();
}

class _AddPlantState extends State<AddPlant> {
  final _name = TextEditingController(), _live = GlobalKey<LivePlantState>();
  Kind _kind = Kind.monstera;
  Pot _pot = Pot.coral;
  late int _every = _kind.days;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _pick(Kind k) {
    if (k == _kind) return;
    HapticFeedback.selectionClick();
    setState(() {
      _kind = k;
      _every = k.days;
    });
  }

  void _place() {
    HapticFeedback.mediumImpact();
    final typed = _name.text.trim();
    final p = StoreScope.of(
      context,
    ).add(_kind, typed.isEmpty ? nameFor(_kind) : typed, _pot, _every);
    Navigator.pop(context, p.id);
  }

  @override
  Widget build(BuildContext context) {
    final high = MediaQuery.sizeOf(context).height;
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Frame(
      title: 'New plant',
      color: C.stage,
      behind: const Ripples.plain(C.stageArt, at: Alignment(0, -.5), r: .25),
      left: IconTap(G.close, 'Close', onTap: () => Navigator.pop(context)),
      bottom: Pill(
        'Put it on the sill',
        key: const ValueKey('place'),
        onTap: _place,
      ),
      child: Column(
        children: [
          AnimatedContainer(
            duration: M.of(context, M.slow),
            curve: M.out,
            height: typing ? high * .2 : high * .345,
            padding: const EdgeInsets.only(top: 6),
            child: LivePlant(
              key: _live,
              kind: _kind,
              pot: _pot,
              level: .8,
              sprout: true,
            ),
          ),
          Expanded(
            child: Container(
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: const BoxDecoration(
                color: C.page,
                borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
              ),
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.only(top: 20, bottom: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 116,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: Kind.values.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (_, i) => _Choice(
                          Kind.values[i],
                          pot: _pot,
                          on: Kind.values[i] == _kind,
                          onTap: () => _pick(Kind.values[i]),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          PotColors(
                            pot: _pot,
                            onPick: (p) => setState(() => _pot = p),
                          ),
                          const SizedBox(height: 18),
                          Field(
                            'Name',
                            _name,
                            key: const ValueKey('plant-name'),
                            hint: nameFor(_kind),
                            action: TextInputAction.done,
                            max: 16,
                          ),
                          const SizedBox(height: 16),
                          Panel(
                            padding: const EdgeInsets.fromLTRB(18, 8, 10, 8),
                            child: Every(
                              value: _every,
                              onChanged: (v) => setState(() => _every = v),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice(
    this.kind, {
    required this.pot,
    required this.on,
    required this.onTap,
  });
  final Kind kind;
  final Pot pot;
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Press(
    key: ValueKey('kind-${kind.name}'),
    label: kind.label,
    selected: on,
    onTap: onTap,
    child: AnimatedContainer(
      duration: M.base,
      width: 98,
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      decoration: BoxDecoration(
        color: on ? const Color(0xFFDCEBFF) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: on ? C.blue : C.line, width: on ? 2 : 1.4),
      ),
      child: Column(
        children: [
          Expanded(child: PlantStill(kind, pot)),
          const SizedBox(height: 7),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              kind.label,
              style: T.small.copyWith(
                color: C.ink,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
