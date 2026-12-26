// Measures with the app's own fonts, not the square test font.
import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> testExecutable(FutureOr<void> Function() run) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (family, files) in [
    ('Inter', ['Inter_400Regular', 'Inter_600SemiBold']),
    (
      'Funnel Display',
      ['FunnelDisplay_500Medium', 'FunnelDisplay_600SemiBold'],
    ),
  ]) {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(
        Future.value(
          ByteData.sublistView(File('fonts/$f.ttf').readAsBytesSync()),
        ),
      );
    }
    await l.load();
  }
  await run();
}
