import 'package:flutter/material.dart';
import 'motion.dart';
import 'window.dart';
import 'theme.dart';
import 'widgets.dart';

/// A coloured stage with a white sheet that slides up over it. The hero sinks
/// back and fades as you scroll, and its short version appears in the header.
class Stage extends StatefulWidget {
  const Stage({
    super.key,
    this.color = C.stage,
    this.art = C.stageArt,
    this.left,
    this.right,
    this.title,
    this.short,
    required this.hero,
    required this.children,
    this.bottom,
    this.sheet = true,
  });
  final Color color, art;
  final Widget? left, right, bottom;

  /// In the header at the top, and once the hero has scrolled away.
  final Widget? title, short;
  final Widget hero;
  final List<Widget> children;

  /// Without one, the children lie straight on the stage.
  final bool sheet;
  @override
  State<Stage> createState() => _StageState();
}

class _StageState extends State<Stage> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  double get _y => _scroll.hasClients ? _scroll.offset : 0;

  @override
  Widget build(BuildContext context) {
    final still = calm(context);
    final foot = widget.bottom == null
        ? MediaQuery.paddingOf(context).bottom + 20
        : 20.0;
    final body = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: widget.children,
        ),
      ),
    );
    return Scaffold(
      backgroundColor: widget.sheet ? C.page : widget.color,
      body: Stack(
        children: [
          Positioned.fill(
            child: ColoredBox(
              color: widget.color,
              child: AnimatedBuilder(
                animation: _scroll,
                builder: (_, child) => Transform.translate(
                  offset: Offset(0, still ? 0 : -_y.clamp(0, 400) * .25),
                  child: child,
                ),
                child: CustomPaint(
                  painter: Ripples.plain(
                    widget.art,
                    at: const Alignment(0, -.52),
                    r: .46,
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                Bar(
                  left: widget.left,
                  right: widget.right,
                  child: AnimatedBuilder(
                    animation: _scroll,
                    builder: (_, __) {
                      final up = widget.short != null && _y > 170;
                      return AnimatedSwitcher(
                        duration: M.of(context, M.base),
                        transitionBuilder: (child, a) => FadeTransition(
                          opacity: a,
                          child: SlideTransition(
                            position: a.drive(
                              Tween(
                                begin: const Offset(0, .4),
                                end: Offset.zero,
                              ),
                            ),
                            child: child,
                          ),
                        ),
                        child: KeyedSubtree(
                          key: ValueKey(up),
                          child:
                              (up ? widget.short : widget.title) ??
                              const SizedBox(),
                        ),
                      );
                    },
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) => SingleChildScrollView(
                      controller: _scroll,
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AnimatedBuilder(
                            animation: _scroll,
                            builder: (_, child) {
                              final c = ramp(_y, 0, 260);
                              return Opacity(
                                opacity: 1 - c,
                                child: Transform.translate(
                                  offset: Offset(0, still ? 0 : _y * .35),
                                  child: Transform.scale(
                                    scale: still ? 1 : 1 - c * .12,
                                    child: child,
                                  ),
                                ),
                              );
                            },
                            child: widget.hero,
                          ),
                          if (widget.sheet)
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                // What an over-scroll at the end uncovers.
                                const Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: -400,
                                  height: 410,
                                  child: ColoredBox(color: C.page),
                                ),
                                Container(
                                  constraints: BoxConstraints(
                                    minHeight: box.maxHeight * .7,
                                  ),
                                  alignment: Alignment.topCenter,
                                  padding: EdgeInsets.fromLTRB(
                                    20,
                                    26,
                                    20,
                                    foot,
                                  ),
                                  decoration: const BoxDecoration(
                                    color: C.page,
                                    borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(34),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Color(0x121C3A66),
                                        blurRadius: 30,
                                        offset: Offset(0, -8),
                                      ),
                                    ],
                                  ),
                                  child: body,
                                ),
                              ],
                            )
                          else
                            Padding(
                              padding: EdgeInsets.fromLTRB(20, 0, 20, foot),
                              child: body,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: widget.bottom == null
          ? null
          : Foot(
              color: widget.sheet ? C.page : widget.color,
              child: widget.bottom!,
            ),
    );
  }
}
