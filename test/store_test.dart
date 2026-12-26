import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sill/core/plant.dart';
import 'package:sill/core/store.dart';

void main() {
  var now = DateTime(2026, 3, 27, 9);
  Future<Store> load() => Store.load(clock: () => now);
  setUp(() {
    now = DateTime(2026, 3, 27, 9);
    SharedPreferences.setMockInitialValues({});
  });

  test('a pot dries out over its days', () async {
    final p = (await load()).add(Kind.monstera, 'Monty', Pot.sky, 7);
    expect(p.thirsty(now), isTrue);
    final s = await load();
    s.pour(s.plants.single, 1);
    final q = s.plants.single;
    expect(q.dueIn(now), 7);
    now = now.add(const Duration(days: 3));
    expect(q.dueIn(now), 4);
    now = now.add(const Duration(days: 9));
    expect(q.level(now), 0);
    expect(q.dueIn(now), 0);
  });

  test('a drink counts once, only when the pot fills up', () async {
    final s = await load(), p = s.add(Kind.tulip, 'Tilly', Pot.sky, 4);
    final small = p.grown;
    expect(s.pour(p, .5), isFalse);
    expect(p.drinks, isEmpty);
    expect(s.pour(p, .6), isTrue);
    expect(s.pour(p, .6), isTrue);
    expect(p.drinks.length, 1);
    expect(p.grown, greaterThan(small));
  });

  test('the week repeats each plant on its own days', () async {
    final s = await load(), p = s.add(Kind.sunflower, 'Sunny', Pot.sky, 3);
    s.fill(p);
    expect(
      [for (var i = 0; i < 7; i++) s.dueOn(i).length],
      [0, 0, 0, 1, 0, 0, 1],
    );
  });

  test(
    'everything survives a restart, and damaged data does not crash',
    () async {
      final s = await load();
      s
        ..signIn('sam@example.com', 'Sam', Pot.mint)
        ..addSample();
      final again = await load();
      expect(again.plants.map((p) => p.name), s.plants.map((p) => p.name));
      expect(again.face, Pot.mint);
      SharedPreferences.setMockInitialValues({'sill': '{oops'});
      expect((await load()).plants, isEmpty);
    },
  );
}
