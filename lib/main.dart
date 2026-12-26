import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/motion.dart';
import 'core/logo.dart';
import 'core/store.dart';
import 'core/theme.dart';
import 'features/onboarding.dart';
import 'features/shell.dart';
import 'features/sign_in.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(SillApp(store: await Store.load()));
}

class SillApp extends StatelessWidget {
  const SillApp({super.key, required this.store});
  final Store store;
  @override
  Widget build(BuildContext context) => StoreScope(
    store: store,
    child: MaterialApp(
      title: 'Sill',
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      builder: (_, child) => AnnotatedRegion(
        value: SystemUiOverlayStyle.dark,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.6,
          child: child!,
        ),
      ),
      home: const _Start(),
    ),
  );
}

/// The logo, then onboarding, sign-in or the app.
class _Start extends StatefulWidget {
  const _Start();
  @override
  State<_Start> createState() => _StartState();
}

class _StartState extends State<_Start> with SingleTickerProviderStateMixin {
  late final _logo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _launching = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_logo.isAnimating || _logo.isCompleted) return;
    if (calm(context)) _logo.duration = const Duration(milliseconds: 1);
    _logo.forward().whenComplete(() {
      if (mounted) setState(() => _launching = false);
    });
  }

  @override
  void dispose() {
    _logo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final Widget page = _launching
        ? ColoredBox(
            key: const ValueKey('launch'),
            color: C.stage,
            child: Center(
              child: AnimatedBuilder(
                animation: _logo,
                builder: (_, __) => Logo(size: 132, t: _logo.value),
              ),
            ),
          )
        : !store.welcomed
        ? Onboarding(key: const ValueKey('welcome'), onDone: store.welcome)
        : !store.signedIn
        ? const SignIn(key: ValueKey('sign-in'))
        : const Shell(key: ValueKey('shell'));
    return AnimatedSwitcher(
      duration: Duration(milliseconds: calm(context) ? 200 : 700),
      layoutBuilder: (now, before) =>
          Stack(fit: StackFit.expand, children: [...before, ?now]),
      // The old screen waits, fully shown, underneath the new one. Both are
      // wrapped the same way, or the old one would lose its state.
      transitionBuilder: (child, a) {
        final old = child.key != page.key;
        final show = old ? const AlwaysStoppedAnimation(1.0) : a;
        return IgnorePointer(
          ignoring: old,
          child: calm(context)
              ? FadeTransition(opacity: show, child: child)
              : CircleReveal(animation: show, y: .5, child: child),
        );
      },
      child: page,
    );
  }
}
