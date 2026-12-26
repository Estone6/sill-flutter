import 'package:flutter/material.dart';
import '../core/glyph.dart';
import '../core/live.dart';
import '../core/motion.dart';
import '../core/plant.dart';
import '../core/stage.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

class YouTab extends StatelessWidget {
  const YouTab({super.key});
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    void edit() => showSheet<void>(context, const _EditMe());
    Widget row(
      G g,
      Tint tint,
      String text,
      VoidCallback onTap, {
      bool risky = false,
    }) => Press(
      key: ValueKey(text),
      onTap: onTap,
      label: text,
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        child: Row(
          children: [
            GlyphTile(g, tint),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                text,
                style: T.strong.copyWith(color: risky ? C.red : C.ink),
              ),
            ),
            const Glyph(G.next, size: 20, color: Color(0xFF98A3B3)),
          ],
        ),
      ),
    );
    return Stage(
      title: Semantics(
        header: true,
        child: const Text('You', style: T.heading),
      ),
      short: Text(
        store.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: T.heading,
      ),
      hero: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 26),
        child: Column(
          children: [
            Press(
              label: 'Edit your name and pot',
              onTap: edit,
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: softShadow,
                ),
                child: AnimatedSwitcher(
                  duration: M.of(context, M.base),
                  transitionBuilder: swap,
                  child: PotFace(
                    store.face,
                    key: ValueKey(store.face),
                    size: 128,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(store.name, textAlign: TextAlign.center, style: T.title),
            const SizedBox(height: 4),
            Text(
              store.email ?? '',
              textAlign: TextAlign.center,
              style: T.small,
            ),
            const SizedBox(height: 20),
            Container(
              constraints: const BoxConstraints(maxWidth: 440),
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .86),
                borderRadius: BorderRadius.circular(26),
              ),
              child: Row(
                children: [
                  for (final (i, (n, label)) in [
                    (store.plants.length, 'Plants'),
                    (
                      store.plants.fold(0, (a, p) => a + p.drinks.length),
                      'Drinks',
                    ),
                    (
                      store.plants.where((p) => p.grown >= 1).length,
                      'Fully grown',
                    ),
                  ].indexed) ...[
                    if (i > 0)
                      Container(width: 1, height: 34, color: C.stageArt),
                    Expanded(
                      child: Column(
                        children: [
                          Text('$n', style: T.title.copyWith(fontSize: 28)),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(label, style: T.small),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      children: [
        Panel(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              row(G.edit, Tint.sky, 'Edit your name and pot', edit),
              if (store.plants.isEmpty)
                row(
                  G.home,
                  Tint.mint,
                  'Fill the sill with samples',
                  store.addSample,
                ),
              row(G.exit, Tint.butter, 'Sign out', store.signOut),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Panel(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: row(G.trash, Tint.rose, 'Erase everything', () async {
            final ok = await confirm(
              context,
              title: 'Erase everything?',
              text:
                  'Your plants and their history will be deleted from this phone. This cannot be undone.',
              yes: 'Erase everything',
              no: 'Keep my plants',
            );
            if (ok) store.startOver();
          }, risky: true),
        ),
      ],
    );
  }
}

class _EditMe extends StatefulWidget {
  const _EditMe();
  @override
  State<_EditMe> createState() => _EditMeState();
}

class _EditMeState extends State<_EditMe> {
  TextEditingController? _name;
  late Pot _face;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_name != null) return;
    final s = StoreScope.of(context);
    _name = TextEditingController(text: s.name);
    _face = s.face;
  }

  @override
  void dispose() {
    _name?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = _name!.text.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: PotFace(_face, size: 104)),
        const SizedBox(height: 18),
        PotColors(pot: _face, onPick: (p) => setState(() => _face = p)),
        const SizedBox(height: 18),
        Field('Your name', _name!, max: 24, onChanged: (_) => setState(() {})),
        const SizedBox(height: 18),
        Pill(
          'Save',
          onTap: text.isEmpty
              ? null
              : () {
                  StoreScope.of(context).editMe(text, _face);
                  Navigator.pop(context);
                },
        ),
      ],
    );
  }
}
