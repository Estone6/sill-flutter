// Every screen on a small phone, with large text, and on a tablet.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'helpers.dart';

void main() {
  for (final (name, size, text) in const [
    ('small phone', Size(320, 568), 1.0),
    ('large text', Size(393, 852), 1.6),
    ('small phone, large text', Size(320, 568), 1.6),
    ('tablet', Size(820, 1180), 1.0),
  ]) {
    testWidgets(name, (t) async {
      final s = await open(t, size: size, text: text, sample: true);
      await tap(t, 'add');
      await t.tap(find.bySemanticsLabel('Close').last);
      await wait(t);
      await tap(t, 'plant-${s.plants.first.id}');
      await tap(t, 'back');
      await tap(t, 'tab-1');
      await tap(t, 'tab-2');
      await close(t);
      await open(t, size: size, text: text, ready: false);
      for (final b in ['Next', 'Next', 'Get started']) {
        await t.tap(find.text(b));
        await wait(t);
      }
      await close(t);
      await open(t, size: size, text: text);
      expect(find.text('This pot is empty'), findsOneWidget);
      await close(t);
    });
  }
}
