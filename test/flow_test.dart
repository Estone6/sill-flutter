import 'package:flutter_test/flutter_test.dart';
import 'helpers.dart';

void main() {
  testWidgets('from first launch to a plant on the sill', (t) async {
    final s = await open(t, ready: false);
    for (final b in ['Next', 'Next', 'Get started']) {
      await t.tap(find.text(b));
      await wait(t);
    }
    await tap(t, 'send');
    expect(find.textContaining('Enter an email'), findsOneWidget);
    await type(t, 'email', 'sam@example.com');
    await tap(t, 'send');
    await type(t, 'code', '4821');
    await wait(t);
    await tap(t, 'finish');
    expect(s.signedIn, isFalse, reason: 'a name is needed');
    await type(t, 'name', 'Sam');
    await tap(t, 'finish');
    expect(s.signedIn, isTrue);
    await tap(t, 'first');
    await tap(t, 'place');
    expect(s.plants.single.name, 'Monty');
    expect(find.text('Monty'), findsOneWidget);
    await close(t);
  });

  testWidgets('watering from the week, with undo, keeps the dock free', (
    t,
  ) async {
    final s = await open(t, sample: true), p = s.plants.first;
    await tap(t, 'tab-1');
    expect(find.text('3 to water today'), findsOneWidget);
    await tap(t, 'water-Sunny');
    expect(p.level(s.now), 1);
    expect(find.text('2 to water today'), findsOneWidget);
    await t.tap(find.text('Undo'));
    await wait(t);
    expect(p.thirsty(s.now), isTrue);
    expect(p.drinks.length, 6);
    await tap(t, 'water-Sunny');
    // The message is up, and the tab still answers.
    expect(find.text('Undo'), findsOneWidget);
    await t.tap(key('tab-0'));
    await wait(t);
    expect(find.textContaining('Good evening'), findsOneWidget);
    await close(t);
  });

  testWidgets('the plant page: schedule, repot, remove and undo', (t) async {
    final s = await open(t, sample: true), p = s.plants.first;
    await tap(t, 'plant-${p.id}');
    final level = p.level(s.now);
    await tap(t, 'More days');
    expect(p.every, 4);
    expect(p.level(s.now), closeTo(level, .001));
    await tap(t, 'pot-mint');
    expect(p.pot.name, 'mint');
    await tap(t, 'more');
    await t.tap(find.text('Remove from the sill'));
    await wait(t);
    expect(s.plants.length, 4);
    expect(find.text('Monty'), findsOneWidget);
    await t.tap(find.text('Undo'));
    await wait(t);
    expect(s.plants.first, p);
    await close(t);
  });

  testWidgets('swiping changes the plant in front', (t) async {
    await open(t, sample: true);
    await t.fling(key('plants'), const Offset(-200, 0), 900);
    await wait(t, 60);
    expect(find.text('Monty'), findsOneWidget);
    await close(t);
  });
}
