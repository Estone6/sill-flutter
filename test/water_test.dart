import 'package:flutter_test/flutter_test.dart';
import 'package:sill/core/plant.dart';
import 'helpers.dart';

void main() {
  /// Where to hold the can so it pours into the pot in front.
  const over = Offset(262, 396);

  testWidgets('carrying the can over a pot fills it', (t) async {
    final s = await open(t, sample: true), p = s.plants.first;
    expect(p.thirsty(s.now), isTrue);
    final g = await t.startGesture(t.getCenter(key('can')));
    for (var i = 1; i <= 10; i++) {
      await g.moveTo(Offset.lerp(t.getCenter(key('can')), over, i / 10)!);
      await wait(t, 1);
    }
    await wait(t, 100);
    expect(p.level(s.now), 1);
    expect(p.drinks.length, 7);
    await g.up();
    await wait(t);
    // And it goes back where it came from.
    expect(t.getCenter(key('can')).dx, closeTo(343, 2));
    await close(t);
  });

  testWidgets('holding it beside the pot waters nobody', (t) async {
    final s = await open(t, sample: true), p = s.plants.first;
    final before = p.wet;
    final g = await t.startGesture(t.getCenter(key('can')));
    await g.moveTo(const Offset(330, 640));
    await wait(t, 60);
    await g.up();
    expect(p.wet, before);
    await close(t);
  });

  testWidgets('a tap pours by itself, and stops when full', (t) async {
    final s = await open(t, sample: true), p = s.plants.first;
    await t.tap(key('can'));
    await wait(t, 130);
    expect(p.level(s.now), 1);
    expect(p.drinks.length, 7);
    await t.tap(key('can'));
    await wait(t, 20);
    expect(find.textContaining('No more'), findsOneWidget);
    expect(p.drinks.length, 7);
    await close(t);
  });

  testWidgets('with reduced motion a tap fills it at once', (t) async {
    final s = await open(t, sample: true, still: true);
    await t.tap(key('can'));
    await wait(t, 5);
    expect(s.plants.first.level(s.now), 1);
    await close(t);
  });

  testWidgets('a new plant is the one in front, and gets the water', (t) async {
    final s = await open(t, sample: true);
    await tap(t, 'add');
    await tap(t, 'kind-cactus');
    await tap(t, 'pot-lilac');
    await type(t, 'plant-name', 'Prickles');
    await tap(t, 'place');
    await wait(t, 60);
    final p = s.plants.last;
    expect(p.kind, Kind.cactus);
    expect(p.pot, Pot.lilac);
    expect(find.text('Prickles'), findsOneWidget);
    await t.tap(key('can'));
    await wait(t, 130);
    expect(p.level(s.now), 1);
    expect(s.plants.first.thirsty(s.now), isTrue);
    await close(t);
  });
}
