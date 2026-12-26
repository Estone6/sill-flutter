// Draws the app icon: tool/icon.sh
import 'dart:io';
import 'dart:ui' as ui;
import 'package:sill/core/logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() => testWidgets('icon', (t) async {
  t.view.physicalSize = const Size(1024, 1024);
  t.view.devicePixelRatio = 1;
  final k = GlobalKey();
  await t.pumpWidget(
    RepaintBoundary(
      key: k,
      child: const ColoredBox(
        color: Color(0xFFDCEBFF),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Align(alignment: Alignment(0, .25), child: Logo(size: 700)),
        ),
      ),
    ),
  );
  await t.runAsync(() async {
    final b = k.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final d = await (await b.toImage()).toByteData(
      format: ui.ImageByteFormat.png,
    );
    File(
      Platform.environment['OUT']!,
    ).writeAsBytesSync(d!.buffer.asUint8List());
  });
});
