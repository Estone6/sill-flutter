import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sill/core/plant.dart';
import 'package:sill/core/store.dart';
import 'package:sill/main.dart';

Finder key(String k) => find.byKey(ValueKey(k));

/// Whatever was last copied.
String? copied;

Future<void> wait(WidgetTester t, [int frames = 40]) async {
  for (var i = 0; i < frames; i++) {
    await t.pump(const Duration(milliseconds: 30));
  }
}

Future<void> tap(WidgetTester t, String k) async {
  // A page on top can show the same plant as the page below it.
  await t.ensureVisible(key(k).last);
  await t.pump();
  await t.tap(key(k).last);
  await wait(t);
}

Future<void> type(WidgetTester t, String k, String text) async {
  await t.enterText(
    find.descendant(of: key(k), matching: find.byType(EditableText)),
    text,
  );
  await wait(t, 10);
}

Future<Store> open(
  WidgetTester t, {
  Size size = const Size(393, 852),
  double text = 1,
  bool still = false,
  bool ready = true,
  bool sample = false,
  void Function(Store)? prepare,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.view.padding = FakeViewPadding(
    top: size.height > 700 ? 59 : 20,
    bottom: size.height > 700 ? 34 : 0,
  );
  t.platformDispatcher.textScaleFactorTestValue = text;
  t.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: still);
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'];
      }
      return null;
    },
  );
  SharedPreferences.setMockInitialValues({});
  final s = await Store.load(clock: () => DateTime(2026, 3, 27, 19, 30));
  if (ready) {
    s
      ..welcome()
      ..signIn('sam@example.com', 'Sam', Pot.coral);
  }
  if (sample) s.addSample();
  prepare?.call(s);
  await t.pumpWidget(SillApp(store: s));
  await wait(t, 70);
  return s;
}

/// Types an amount on the app's own keypad.
Future<void> amount(WidgetTester t, String digits) async {
  for (final k in digits.split('')) {
    await t.tap(key('key-$k'));
    await wait(t, 3);
  }
}

/// Stops anything still running, so the test can end.
Future<void> close(WidgetTester t) => t.pumpWidget(const SizedBox());
