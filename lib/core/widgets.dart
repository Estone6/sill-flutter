import 'dart:math' as math;
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'glyph.dart';
import 'motion.dart';
import 'plant.dart';
import 'theme.dart';

/// Shrinks a touch while pressed. Used for everything tappable.
class Press extends StatefulWidget {
  const Press({
    super.key,
    required this.onTap,
    required this.child,
    this.label,
    this.selected,
    this.scale = .97,
  });
  final VoidCallback? onTap;
  final Widget child;
  final String? label;
  final bool? selected;

  /// Small round buttons need more, or it can't be seen.
  final double scale;
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  /// The touch already answered by a button inside this one.
  static int? _claimed;
  int? _touch;
  Offset _at = Offset.zero;

  // Answers the finger landing, not the finished tap, which comes too late to
  // see when you tap quickly.
  void _down(PointerDownEvent e) {
    if (widget.onTap == null || _claimed == e.pointer) return;
    _claimed = e.pointer;
    _at = e.position;
    setState(() => _touch = e.pointer);
  }

  void _up(PointerEvent e) {
    if (e.pointer == _touch) setState(() => _touch = null);
  }

  void _move(PointerMoveEvent e) {
    // It turned into a scroll or a swipe.
    if ((e.position - _at).distance > kTouchSlop) _up(e);
  }

  @override
  Widget build(BuildContext context) {
    final down = _touch != null, still = calm(context);
    return Semantics(
      container: true,
      button: true,
      enabled: widget.onTap != null,
      label: widget.label,
      selected: widget.selected,
      excludeSemantics: widget.label != null,
      onTap: widget.onTap,
      child: Listener(
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerUp: _up,
        onPointerCancel: _up,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedOpacity(
            opacity: down && still ? .6 : 1,
            duration: M.quick,
            child: AnimatedScale(
              scale: down && !still ? widget.scale : 1,
              duration: Duration(milliseconds: down ? 100 : 160),
              curve: M.out,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// The blue pill, or a white one with an outline.
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.onTap, this.outline = false});
  final String text;
  final VoidCallback? onTap;
  final bool outline;
  @override
  Widget build(BuildContext context) {
    final on = onTap != null, solid = on && !outline;
    return Press(
      onTap: onTap,
      label: text,
      child: AnimatedContainer(
        duration: M.base,
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: outline
              ? Colors.white
              : on
              ? C.blue
              : const Color(0xFFE4EAF2),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: outline ? const Color(0xFFD3DCE8) : Colors.transparent,
            width: 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: C.blue.withValues(alpha: solid ? .28 : 0),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: AnimatedSwitcher(
          duration: M.quick,
          child: Text(
            text,
            key: ValueKey(text),
            textAlign: TextAlign.center,
            style: T.button.copyWith(
              color: solid
                  ? Colors.white
                  : outline
                  ? C.ink
                  : C.grey,
            ),
          ),
        ),
      ),
    );
  }
}

/// A quiet action in words.
class LinkButton extends StatelessWidget {
  const LinkButton(this.text, {super.key, required this.onTap, this.color});
  final String text;
  final VoidCallback? onTap;
  final Color? color;
  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    label: text,
    child: Container(
      constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      // Only as wide as its words.
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: T.small.copyWith(
            color: color ?? C.blue,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );
}

class IconTap extends StatelessWidget {
  const IconTap(
    this.g,
    this.label, {
    super.key,
    this.onTap,
    this.color = C.ink,
  });
  final G g;
  final String label;
  final VoidCallback? onTap;
  final Color color;
  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    label: label,
    scale: .88,
    child: SizedBox.square(
      dimension: 52,
      child: Center(
        child: Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color(0x141C3A66),
                blurRadius: 14,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Glyph(
              g,
              color: color,
              size: g == G.back ? 22 : 24,
              stroke: 1.8,
            ),
          ),
        ),
      ),
    ),
  );
}

/// A small ring: a plus that turns into a tick.
class Ring extends StatelessWidget {
  const Ring({
    super.key,
    this.on = false,
    this.color = C.blue,
    this.size = 26,
    this.off = G.plus,
  });
  final bool on;
  final Color color;
  final double size;

  /// What shows until it is ticked. Null leaves the ring empty.
  final G? off;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween(end: on ? 1.0 : 0.0),
    duration: M.of(context, M.base),
    curve: M.out,
    builder: (_, t, __) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: t),
        border: Border.all(
          color: off == null
              ? Color.lerp(const Color(0xFF8A929B), color, t)!
              : color,
          width: 1.3,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (off != null && t < 1)
            Opacity(
              opacity: 1 - t,
              child: Glyph(off!, size: size * .62, color: color),
            ),
          if (t > 0)
            Glyph(
              G.check,
              size: size * .62,
              color: Colors.white,
              stroke: 2,
              draw: t,
            ),
        ],
      ),
    ),
  );
}

/// A white card.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      boxShadow: softShadow,
    ),
    child: child,
  );
}

/// A few words on a soft pill in their own colour.
class Tag extends StatelessWidget {
  const Tag(this.text, this.tint, {super.key});
  final String text;

  /// Null is plain grey.
  final Tint? tint;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: tint?.soft ?? C.fill,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      maxLines: 1,
      style: TextStyle(
        fontSize: 13,
        height: 1.35,
        fontWeight: FontWeight.w600,
        color: tint?.strong ?? C.grey,
      ),
    ),
  );
}

class Field extends StatelessWidget {
  const Field(
    this.label,
    this.controller, {
    super.key,
    this.hint,
    this.error,
    this.type,
    this.action,
    this.onChanged,
    this.onSubmitted,
    this.autofill,
    this.focus,
    this.auto = false,
    this.max = 40,
  });
  final String label;
  final TextEditingController controller;
  final String? hint, error;
  final TextInputType? type;
  final TextInputAction? action;
  final ValueChanged<String>? onChanged, onSubmitted;
  final Iterable<String>? autofill;
  final FocusNode? focus;
  final bool auto;
  final int max;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(20),
      borderSide: BorderSide(color: c, width: w),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: T.small.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 7),
        Semantics(
          label: label,
          child: TextField(
            controller: controller,
            focusNode: focus,
            autofocus: auto,
            keyboardType: type,
            textInputAction: action,
            autofillHints: autofill,
            inputFormatters: [LengthLimitingTextInputFormatter(max)],
            textCapitalization: type == TextInputType.emailAddress
                ? TextCapitalization.none
                : TextCapitalization.sentences,
            autocorrect: false,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            style: T.body.copyWith(fontSize: 17),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: T.body.copyWith(fontSize: 17, color: C.grey),
              errorText: error,
              errorMaxLines: 3,
              errorStyle: T.small.copyWith(color: C.red),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.all(19),
              enabledBorder: border(const Color(0xFFD9E2ED), 1.2),
              focusedBorder: border(C.blue, 1.8),
              errorBorder: border(C.red),
              focusedErrorBorder: border(C.red, 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

/// The row at the top of every page.
class Bar extends StatelessWidget {
  const Bar({super.key, this.left, this.right, required this.child});
  final Widget? left, right;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    height: 60,
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child: NavigationToolbar(
      leading: left,
      middle: child,
      trailing: right,
      middleSpacing: 4,
    ),
  );
}

/// Buttons docked at the bottom, above the keyboard.
class Foot extends StatelessWidget {
  const Foot({super.key, required this.child, this.color = C.page});
  final Widget child;
  final Color color;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: ColoredBox(
      color: color,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 14),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [child],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// A plain page: a header that stays, a body, and buttons docked below it.
class Frame extends StatefulWidget {
  const Frame({
    super.key,
    this.title = '',
    this.left,
    this.right,
    required this.child,
    this.bottom,
    this.large = false,
    this.color = C.page,
    this.footColor = C.page,
    this.behind,
  });
  final String title;
  final Widget? left, right, bottom;
  final Widget child;

  /// A large title on the left, for the main tabs.
  final bool large;
  final Color color, footColor;

  /// Art behind everything.
  final CustomPainter? behind;
  @override
  State<Frame> createState() => _FrameState();
}

class _FrameState extends State<Frame> {
  bool _under = false;

  bool _scrolled(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    final under = n.metrics.pixels > 4;
    if (under != _under) setState(() => _under = under);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final title = Semantics(
      header: true,
      child: AnimatedSwitcher(
        duration: M.base,
        layoutBuilder: (now, before) => Stack(
          alignment: widget.large ? Alignment.centerLeft : Alignment.center,
          children: [...before, ?now],
        ),
        child: Text(
          widget.title,
          key: ValueKey(widget.title),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: widget.large ? T.title : T.heading.copyWith(fontSize: 18),
        ),
      ),
    );
    return Scaffold(
      backgroundColor: widget.color,
      body: CustomPaint(
        painter: widget.behind,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              AnimatedContainer(
                duration: M.quick,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: C.line.withValues(
                        alpha: _under && widget.behind == null ? 1 : 0,
                      ),
                    ),
                  ),
                ),
                child: widget.large
                    ? Container(
                        constraints: const BoxConstraints(minHeight: 68),
                        padding: const EdgeInsets.fromLTRB(20, 4, 14, 4),
                        child: Row(
                          children: [
                            Expanded(child: title),
                            ?widget.right,
                          ],
                        ),
                      )
                    : Bar(left: widget.left, right: widget.right, child: title),
              ),
              Expanded(
                child: NotificationListener(
                  onNotification: _scrolled,
                  child: widget.child,
                ),
              ),
            ],
          ),
        ),
      ),
      // Docked, so messages sit above the buttons and never cover them.
      bottomNavigationBar: widget.bottom == null
          ? null
          : Foot(color: widget.footColor, child: widget.bottom!),
    );
  }
}

/// A scrolling column that isn't stretched on wide screens.
class Scroll extends StatelessWidget {
  const Scroll({
    super.key,
    required this.children,
    this.controller,
    this.top = 8,
  });
  final double top;
  final List<Widget> children;
  final ScrollController? controller;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    controller: controller,
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    physics: const AlwaysScrollableScrollPhysics(),
    padding: EdgeInsets.fromLTRB(
      20,
      top,
      20,
      // The dock floats over the page.
      28 + MediaQuery.paddingOf(context).bottom,
    ),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}

void say(BuildContext context, String text, {VoidCallback? undo}) {
  final m = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
  m.showSnackBar(
    SnackBar(
      content: Text(text),
      duration: Duration(seconds: undo == null ? 3 : 5),
      persist: false,
      // Above the dock, which must stay in reach.
      margin: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        math.max(12, MediaQuery.paddingOf(context).bottom - 22),
      ),
      action: undo == null
          ? null
          : SnackBarAction(label: 'Undo', onPressed: undo),
    ),
  );
}

/// The list behind the three dots. Returns the number of the row chosen.
Future<int?> showMenuSheet(
  BuildContext context,
  List<(G, String, {bool risky})> rows,
) => showSheet<int>(
  context,
  Builder(
    builder: (context) => Column(
      children: [
        for (final (i, (g, text, risky: risky)) in rows.indexed)
          Press(
            onTap: () => Navigator.pop(context, i),
            label: text,
            child: Container(
              constraints: const BoxConstraints(minHeight: 64),
              child: Row(
                children: [
                  GlyphTile(g, risky ? Tint.rose : Tint.sky),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      text,
                      style: T.strong.copyWith(color: risky ? C.red : C.ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  ),
);

/// Asks before something that can't be taken back.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String text,
  required String yes,
  required String no,
}) async =>
    await showSheet<bool>(
      context,
      Builder(
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: T.title),
            const SizedBox(height: 8),
            Text(text, style: T.body.copyWith(color: C.grey)),
            const SizedBox(height: 24),
            Pill(no, onTap: () => Navigator.pop(context, false)),
            const SizedBox(height: 4),
            LinkButton(
              yes,
              color: C.red,
              onTap: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    ) ??
    false;

/// Rounded bottom sheet that moves with the keyboard.
Future<R?> showSheet<R>(BuildContext context, Widget child) =>
    showModalBottomSheet<R>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      showDragHandle: true,
      // Fast at the start both ways, and quicker to leave than to arrive.
      sheetAnimationStyle: calm(context)
          ? AnimationStyle.noAnimation
          : AnimationStyle(
              duration: const Duration(milliseconds: 420),
              reverseDuration: const Duration(milliseconds: 240),
              curve: M.sheet,
              reverseCurve: M.sheet.flipped,
            ),
      constraints: const BoxConstraints(maxWidth: 520),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
            child: child,
          ),
        ),
      ),
    );

/// An icon on a soft square.
class GlyphTile extends StatelessWidget {
  const GlyphTile(this.g, this.tint, {super.key});
  final G g;
  final Tint tint;
  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: tint.soft,
      borderRadius: BorderRadius.circular(15),
    ),
    child: Center(child: Glyph(g, size: 22, color: tint.strong, stroke: 1.8)),
  );
}

/// An emoji centred on its box, drawn at any size without clipping.
class Emoji extends StatelessWidget {
  const Emoji(this.char, this.size, {super.key});
  final String char;
  final double size;
  @override
  Widget build(BuildContext context) => OverflowBox(
    minWidth: 0,
    minHeight: 0,
    maxWidth: double.infinity,
    maxHeight: double.infinity,
    child: Transform.translate(
      offset: Offset(0, size * .05), // optical centring
      child: Text(
        char,
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontSize: size,
          height: 1.15,
          color: Colors.black,
          fontFamilyFallback: const ['Apple Color Emoji', 'Noto Color Emoji'],
        ),
      ),
    ),
  );
}

/// How often it drinks: minus, the number of days, plus.
class Every extends StatelessWidget {
  const Every({super.key, required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  Widget _step(G g, String label, int to) => Press(
    key: ValueKey(label),
    label: label,
    scale: .88,
    onTap: to < 1 || to > 60
        ? null
        : () {
            HapticFeedback.selectionClick();
            onChanged(to);
          },
    child: SizedBox.square(
      dimension: 48,
      child: Center(
        child: Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: C.fill,
            shape: BoxShape.circle,
          ),
          child: Center(child: Glyph(g, size: 20, stroke: 2)),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(child: Text('Drinks every', style: T.strong)),
      _step(G.minus, 'Fewer days', value - 1),
      SizedBox(
        width: 74,
        child: AnimatedSwitcher(
          duration: M.quick,
          transitionBuilder: swap,
          child: Text(
            value == 1 ? '1 day' : '$value days',
            key: ValueKey(value),
            textAlign: TextAlign.center,
            style: T.strong,
          ),
        ),
      ),
      _step(G.plus, 'More days', value + 1),
    ],
  );
}

/// Round paint pots, one of them chosen.
class PotColors extends StatelessWidget {
  const PotColors({super.key, required this.pot, required this.onPick});
  final Pot pot;
  final ValueChanged<Pot> onPick;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      for (final p in Pot.values)
        Flexible(
          child: Press(
            key: ValueKey('pot-${p.name}'),
            label: '${p.name} pot',
            selected: p == pot,
            scale: .88,
            onTap: () {
              HapticFeedback.selectionClick();
              onPick(p);
            },
            child: AnimatedContainer(
              duration: M.quick,
              width: 48,
              height: 48,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  width: 2.5,
                  color: p == pot ? C.blue : C.blue.withValues(alpha: 0),
                ),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: p.deep.withValues(alpha: .5)),
                  gradient: LinearGradient(
                    colors: [p.light, p.light, p.deep, p.deep],
                    stops: const [0, .62, .62, 1],
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
