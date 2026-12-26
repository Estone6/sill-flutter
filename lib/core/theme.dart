import 'package:flutter/material.dart';

/// Change these and the whole app follows.
abstract final class C {
  static const ink = Color(0xFF1B2333);
  static const grey = Color(0xFF5D687A);
  static const line = Color(0xFFE2E8F0);
  static const fill = Color(0xFFEEF3F9);
  static const page = Color(0xFFF7F9FC);
  static const red = Color(0xFFBF3A32);

  /// Water, and everything you can press. The plants bring the other colours.
  static const blue = Color(0xFF1F6BE5);
  static const water = Color(0xFF5AA9FF);
  static const waterSoft = Color(0xFFB9DBFF);

  /// The wall behind the window.
  static const stage = Color(0xFFE3EDF9);
  static const stageArt = Color(0xFFD3E3F6);
}

/// The pastel squares, each with a strong colour that is readable on it.
enum Tint {
  mint(Color(0xFFDDF6E6), Color(0xFFB4E9C8), Color(0xFF17733F)),
  sky(Color(0xFFDCEEFD), Color(0xFFB2D9FA), Color(0xFF1562A0)),
  rose(Color(0xFFFFE3E0), Color(0xFFFBC1BB), Color(0xFFAF332B)),
  butter(Color(0xFFFEF1CC), Color(0xFFFADC88), Color(0xFF805300)),
  lilac(Color(0xFFEBE4FD), Color(0xFFD1C2F8), Color(0xFF6440B0)),
  peach(Color(0xFFFEE7D5), Color(0xFFFBCBA2), Color(0xFF99420E));

  const Tint(this.soft, this.mid, this.strong);
  final Color soft, mid, strong;
  static Tint at(int i) => values[i % values.length];
}

const softShadow = [
  BoxShadow(color: Color(0x0F1C3A66), blurRadius: 28, offset: Offset(0, 12)),
  BoxShadow(color: Color(0x0A1C3A66), blurRadius: 4, offset: Offset(0, 1)),
];

/// Titles and amounts. Everything else is Inter.
const showy = 'Funnel Display';

abstract final class T {
  /// The one big amount on a screen.
  static const display = TextStyle(
    fontFamily: showy,
    fontFamilyFallback: emojiFonts,
    fontSize: 44,
    height: 1.1,
    letterSpacing: -1,
    fontWeight: FontWeight.w600,
    color: C.ink,
  );
  static const title = TextStyle(
    fontFamily: showy,
    fontFamilyFallback: emojiFonts,
    fontSize: 30,
    height: 1.15,
    letterSpacing: -.6,
    fontWeight: FontWeight.w600,
    color: C.ink,
  );
  static const heading = TextStyle(
    fontFamily: showy,
    fontFamilyFallback: emojiFonts,
    fontSize: 20,
    height: 1.25,
    letterSpacing: -.2,
    fontWeight: FontWeight.w600,
    color: C.ink,
  );
  static const body = TextStyle(fontSize: 16, height: 1.35, color: C.ink);
  static const strong = TextStyle(
    fontSize: 16,
    height: 1.35,
    fontWeight: FontWeight.w600,
    color: C.ink,
  );
  static const small = TextStyle(fontSize: 14, height: 1.4, color: C.grey);
  static const amount = TextStyle(
    fontFamily: showy,
    fontSize: 19,
    height: 1.25,
    letterSpacing: -.2,
    fontWeight: FontWeight.w600,
    color: C.blue,
  );
  static const button = TextStyle(
    fontFamily: showy,
    fontSize: 18,
    height: 1.2,
    fontWeight: FontWeight.w600,
  );
}

const emojiFonts = ['Apple Color Emoji', 'Noto Color Emoji'];

ThemeData appTheme() => ThemeData(
  fontFamily: 'Inter',
  fontFamilyFallback: emojiFonts,
  scaffoldBackgroundColor: C.page,
  splashFactory: NoSplash.splashFactory,
  colorScheme: ColorScheme.fromSeed(
    seedColor: C.blue,
    primary: C.blue,
    surface: Colors.white,
  ),
  textSelectionTheme: const TextSelectionThemeData(
    cursorColor: C.blue,
    selectionHandleColor: C.blue,
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    dragHandleColor: Color(0xFFD3D8DD),
    dragHandleSize: Size(36, 4),
  ),
  snackBarTheme: const SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: C.ink,
    actionTextColor: Color(0xFF9CCBFF),
    contentTextStyle: TextStyle(
      fontFamily: 'Inter',
      fontSize: 15,
      letterSpacing: .2,
      color: Colors.white,
    ),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(18)),
    ),
  ),
);
