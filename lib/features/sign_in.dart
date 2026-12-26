import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/glyph.dart';
import '../core/motion.dart';
import '../core/logo.dart';
import '../core/live.dart';
import '../core/plant.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../core/window.dart';

/// Email, then a code, then who you are.
class SignIn extends StatefulWidget {
  const SignIn({super.key});
  @override
  State<SignIn> createState() => _SignInState();
}

class _SignInState extends State<SignIn> {
  final _mail = TextEditingController(), _code = TextEditingController();
  final _name = TextEditingController(), _codeFocus = FocusNode();
  int _step = 0;
  Pot _face = Pot.coral;
  bool _back = false, _busy = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Someone who signed out is not asked who they are again.
    final store = StoreScope.of(context);
    if (_name.text.isEmpty && store.name.isNotEmpty) {
      _name.text = store.name;
      _face = store.face;
    }
  }

  @override
  void dispose() {
    for (final c in [_mail, _code, _name]) {
      c.dispose();
    }
    _codeFocus.dispose();
    super.dispose();
  }

  void _go(int step) {
    setState(() {
      _back = step < _step;
      _step = step;
      _error = null;
      _busy = false;
      if (step < 2) _code.clear();
    });
    step == 1
        ? _codeFocus.requestFocus()
        : FocusManager.instance.primaryFocus?.unfocus();
  }

  /// A demo. Connect your own service here and in [_verify].
  Future<void> _send() async {
    final ok = RegExp(
      r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$',
    ).hasMatch(_mail.text.trim());
    if (!ok) {
      HapticFeedback.heavyImpact();
      return setState(() => _error = 'Enter an email like name@example.com');
    }
    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (mounted) _go(1);
  }

  Future<void> _verify() async {
    if (_code.text.length < 4 || _busy) return;
    setState(() => _busy = true);
    _codeFocus.unfocus();
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (mounted) _go(2);
  }

  void _finish() {
    if (_name.text.trim().isEmpty) {
      HapticFeedback.heavyImpact();
      return setState(() => _error = 'Your plants would like to know');
    }
    HapticFeedback.mediumImpact();
    FocusManager.instance.primaryFocus?.unfocus();
    StoreScope.of(context).signIn(_mail.text.trim(), _name.text.trim(), _face);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [_email, _digits, _profile];
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (did, _) {
        if (!did) _go(_step - 1);
      },
      child: Frame(
        title: 'Step ${_step + 1} of 3',
        left: _step == 0
            ? null
            : IconTap(G.back, 'Back', onTap: () => _go(_step - 1)),
        bottom: switch (_step) {
          0 => Pill(
            _busy ? 'Sending' : 'Send code',
            key: const ValueKey('send'),
            onTap: _busy ? null : _send,
          ),
          1 => Pill(
            _busy ? 'Checking' : 'Confirm',
            key: const ValueKey('verify'),
            onTap: _busy || _code.text.length < 4 ? null : _verify,
          ),
          _ => Pill("Let's go", key: const ValueKey('finish'), onTap: _finish),
        },
        color: C.stage,
        behind: const Ripples.plain(C.stageArt, at: Alignment(0, -.66), r: .34),
        child: Column(
          children: [
            // Folds away when there is something to type.
            AnimatedContainer(
              duration: M.of(context, M.slow),
              curve: M.out,
              height: _step > 0
                  ? 10
                  : MediaQuery.viewInsetsOf(context).bottom > 0
                  ? 10
                  : (MediaQuery.sizeOf(context).height * .25).clamp(90, 230),
              child: _step > 0
                  ? null
                  : const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 14),
                        child: Logo(size: 128),
                      ),
                    ),
            ),
            Expanded(
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: const BoxDecoration(
                  color: C.page,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
                ),
                child: Steps(step: _step, back: _back, child: pages[_step]()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _head(String title, String text) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: T.title),
      const SizedBox(height: 8),
      Text(text, style: T.body.copyWith(color: C.grey)),
      const SizedBox(height: 28),
    ],
  );

  Widget _email() => Scroll(
    children: [
      const SizedBox(height: 16),
      _head(
        'Welcome to Sill',
        "Sign in or join with your email. We'll send a code, so there's no password.",
      ),
      Field(
        'Email',
        _mail,
        key: const ValueKey('email'),
        hint: 'name@example.com',
        type: TextInputType.emailAddress,
        action: TextInputAction.done,
        autofill: const [AutofillHints.email],
        max: 80,
        error: _error,
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _send(),
      ),
    ],
  );

  Widget _digits() => Scroll(
    children: [
      const SizedBox(height: 16),
      _head(
        'Enter your code',
        'This is a demo, so no email was sent to ${_mail.text.trim()}. Any 4 digits work.',
      ),
      _CodeBoxes(
        controller: _code,
        focus: _codeFocus,
        busy: _busy,
        onChanged: () {
          setState(() {});
          if (_code.text.length == 4) _verify();
        },
      ),
    ],
  );

  Widget _profile() => Scroll(
    children: [
      const SizedBox(height: 12),
      _head('Who waters here?', 'Your plants will know you by your pot.'),
      Center(
        child: AnimatedSwitcher(
          duration: M.of(context, M.base),
          transitionBuilder: swap,
          child: PotFace(
            _face,
            key: ValueKey(_face),
            size: 132,
            // Reads along while you type.
            gaze: Offset(
              -.9 + _name.text.length * .3,
              _name.text.isEmpty ? 0 : 1,
            ),
            mood: _name.text.isEmpty ? .6 : .8,
          ),
        ),
      ),
      const SizedBox(height: 22),
      PotColors(pot: _face, onPick: (p) => setState(() => _face = p)),
      const SizedBox(height: 22),
      Field(
        'Your name',
        _name,
        key: const ValueKey('name'),
        action: TextInputAction.done,
        autofill: const [AutofillHints.givenName],
        max: 24,
        error: _error,
        onChanged: (_) => setState(() => _error = null),
        onSubmitted: (_) => _finish(),
      ),
    ],
  );
}

/// Slides one step out and the next one in, in the direction you are going.
class Steps extends StatelessWidget {
  const Steps({
    super.key,
    required this.step,
    required this.back,
    required this.child,
  });
  final int step;
  final bool back;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final still = calm(context), key = ValueKey('step-$step');
    return AnimatedSwitcher(
      duration: Duration(milliseconds: still ? 160 : 380),
      layoutBuilder: (now, before) =>
          Stack(fit: StackFit.expand, children: [...before, ?now]),
      transitionBuilder: (child, a) {
        final side = (child.key == key) != back ? 1.0 : -1.0;
        return IgnorePointer(
          ignoring: child.key != key,
          child: FadeTransition(
            opacity: CurvedAnimation(
              parent: a,
              curve: const Interval(.3, 1, curve: Curves.easeOut),
            ),
            child: still
                ? child
                : SlideTransition(
                    position: a.drive(
                      Tween(
                        begin: Offset(.28 * side, 0),
                        end: Offset.zero,
                      ).chain(CurveTween(curve: Curves.easeOutCubic)),
                    ),
                    child: child,
                  ),
          ),
        );
      },
      child: KeyedSubtree(key: key, child: child),
    );
  }
}

class _CodeBoxes extends StatelessWidget {
  const _CodeBoxes({
    required this.controller,
    required this.focus,
    required this.busy,
    required this.onChanged,
  });
  final TextEditingController controller;
  final FocusNode focus;
  final bool busy;
  final VoidCallback onChanged;
  @override
  Widget build(BuildContext context) {
    final text = controller.text;
    return SizedBox(
      height: 82,
      child: Stack(
        children: [
          Row(
            spacing: 12,
            children: [
              for (var i = 0; i < 4; i++)
                Expanded(
                  child: ListenableBuilder(
                    listenable: focus,
                    builder: (_, __) => AnimatedContainer(
                      duration: M.quick,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: busy ? Tint.sky.soft : Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          width: 1.8,
                          color: busy
                              ? C.blue
                              : focus.hasFocus && i == text.length
                              ? C.blue
                              : C.line,
                        ),
                      ),
                      child: AnimatedSwitcher(
                        duration: M.quick,
                        transitionBuilder: swap,
                        child: Text(
                          i < text.length ? text[i] : '',
                          key: ValueKey(i < text.length ? text[i] : ''),
                          style: T.title,
                          textScaler: TextScaler.noScaling,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          // The real field, invisible, on top of the boxes.
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              alwaysIncludeSemantics: true,
              child: TextField(
                key: const ValueKey('code'),
                controller: controller,
                focusNode: focus,
                autofocus: true,
                enabled: !busy,
                showCursor: false,
                enableInteractiveSelection: false,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                decoration: const InputDecoration(labelText: '4 digit code'),
                onChanged: (_) => onChanged(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
