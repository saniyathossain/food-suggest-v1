import 'dart:async';
import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/glass.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';

typedef TabSign = ({String word, String glyph});

/// The way between the main pages: a capsule of clear glass with a lens over the chosen one, and [search] on a drop of its own beside it. The lens
/// can be dragged from page to page. While a page is read downwards the capsule draws in to its chosen sign, and [strip] (a running timer) comes
/// down from above it into the room between. The same on an iPhone and on Android.
class TabBarOfGlass extends StatefulWidget {
  const TabBarOfGlass({
    required this.tabs,
    required this.at,
    required this.onChosen,
    required this.isSmall,
    required this.search,
    required this.strip,
    super.key,
  });

  final List<TabSign> tabs;
  final int at;
  final ValueChanged<int> onChosen;

  /// drawn in, to leave the page its room
  final ValueNotifier<bool> isSmall;
  final Widget search;
  final Widget strip;

  @override
  State<TabBarOfGlass> createState() => _TabBarOfGlassState();
}

class _TabBarOfGlassState extends State<TabBarOfGlass> with SingleTickerProviderStateMixin {
  late final _drawnIn = AnimationController(vsync: this, value: widget.isSmall.value ? 1 : 0);

  @override
  void initState() {
    super.initState();
    widget.isSmall.addListener(_move);
  }

  @override
  void didUpdateWidget(TabBarOfGlass old) {
    super.didUpdateWidget(old);
    if (old.isSmall == widget.isSmall) return;
    old.isSmall.removeListener(_move);
    widget.isSmall.addListener(_move);
  }

  @override
  void dispose() {
    widget.isSmall.removeListener(_move);
    _drawnIn.dispose();
    super.dispose();
  }

  /// from where it is now, also in the middle of the last move
  void _move() => unawaited(_drawnIn.animateTo(widget.isSmall.value ? 1 : 0, duration: paceOf(context, Pace.dock), curve: Curves.easeOutQuint));

  static const double _gap = Space.sm;

  /// the search stays round and this wide with large text, so that five places of a finger's width fit beside it on the smallest phone
  static const double _mostDrop = 60;

  @override
  Widget build(BuildContext context) {
    final tall = Bars.dockOf(context);
    return LayoutBuilder(
      builder: (context, room) => AnimatedBuilder(
        animation: _drawnIn,
        child: widget.strip,
        builder: (context, strip) {
          final small = _drawnIn.value;
          final high = lerpDouble(tall, Bars.dockSmall, small)!;
          final drop = lerpDouble(min(tall, _mostDrop), Bars.dockSmall, small)!;
          final wide = room.maxWidth - min(tall, _mostDrop) - _gap;
          final beside = small * (Bars.dockSmall + _gap);
          return BackdropGroup(
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                SizedBox(
                  height: high,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SizedBox(
                        width: lerpDouble(wide, high, small),
                        child: Glass(
                          radius: BorderRadius.circular(Corner.full),
                          isClear: true,
                          child: _Tabs(
                            tabs: widget.tabs,
                            at: widget.at,
                            small: small,
                            wide: wide,
                            onChosen: widget.onChosen,
                            onWiden: () => widget.isSmall.value = false,
                          ),
                        ),
                      ),
                      SizedBox.square(
                        dimension: drop,
                        child: Glass(
                          radius: BorderRadius.circular(Corner.full),
                          isClear: true,
                          child: Center(child: widget.search),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(padding: EdgeInsets.fromLTRB(beside, 0, beside, (1 - small) * (tall + _gap)), child: strip),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// The signs and the lens over them. [small] is 0 while the capsule is wide and 1 when only the chosen sign is left.
class _Tabs extends StatefulWidget {
  const _Tabs({required this.tabs, required this.at, required this.small, required this.wide, required this.onChosen, required this.onWiden});

  final List<TabSign> tabs;
  final int at;
  final double small;

  /// the capsule at its widest
  final double wide;
  final ValueChanged<int> onChosen;
  final VoidCallback onWiden;

  @override
  State<_Tabs> createState() => _TabsState();
}

class _TabsState extends State<_Tabs> {
  /// where a finger holds the lens, in tabs from the first; null while nobody does
  double? _held;

  static const double _edge = 4;

  double get _slot => (widget.wide - 2 * _edge) / widget.tabs.length;
  int get _under => _held?.round() ?? widget.at;

  void _hold(Offset finger) {
    final was = _under;
    setState(() => _held = ((finger.dx - _edge) / _slot - 0.5).clamp(0, widget.tabs.length - 1).toDouble());
    if (_under != was) unawaited(HapticFeedback.selectionClick());
  }

  void _letGo({required bool isChosen}) {
    final under = _under;
    setState(() => _held = null);
    if (isChosen && under != widget.at) widget.onChosen(under);
  }

  @override
  Widget build(BuildContext context) {
    final isWide = widget.small < 0.5;
    return GestureDetector(
      onHorizontalDragStart: isWide ? (finger) => _hold(finger.localPosition) : null,
      onHorizontalDragUpdate: isWide ? (finger) => _hold(finger.localPosition) : null,
      onHorizontalDragEnd: isWide ? (_) => _letGo(isChosen: true) : null,
      onHorizontalDragCancel: isWide ? () => _letGo(isChosen: false) : null,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: _held ?? widget.at.toDouble()),
        duration: _held != null ? Duration.zero : paceOf(context, Pace.page),
        curve: const Cubic(0.32, 0.72, 0, 1),
        builder: (context, lens, signs) => Stack(
          children: [
            Positioned(
              left: _edge + lens * _slot,
              width: _slot,
              top: _edge,
              bottom: _edge,
              child: Opacity(
                opacity: (1 - widget.small * 2).clamp(0, 1),
                child: AnimatedScale(scale: _held != null ? 1.08 : 1, duration: paceOf(context, Pace.quick), child: const _Lens()),
              ),
            ),
            for (final (index, tab) in widget.tabs.indexed) _place(index, tab),
          ],
        ),
      ),
    );
  }

  Widget _place(int index, TabSign tab) {
    final small = widget.small;
    final isAt = index == widget.at;
    final own = _edge + index * _slot;
    return Positioned(
      // the chosen sign goes to the middle of the drop, the others stay behind and fade
      left: isAt ? lerpDouble(own, (Bars.dockSmall - _slot) / 2, small) : own,
      width: _slot,
      top: 0,
      bottom: 0,
      child: IgnorePointer(
        ignoring: !isAt && small > 0,
        child: ExcludeSemantics(
          excluding: !isAt && small > 0.5,
          child: Opacity(
            opacity: isAt ? 1 : (1 - small * 2.5).clamp(0, 1),
            child: Press(
              onPressed: () => small > 0.5 ? widget.onWiden() : widget.onChosen(index),
              isSelected: isAt,
              label: tab.word,
              child: ExcludeSemantics(
                child: _Tab(tab, isLit: index == _under, words: 1 - small),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The chosen place: a drop that lies on the glass and gathers light along its rim.
class _Lens extends StatelessWidget {
  const _Lens();

  @override
  Widget build(BuildContext context) {
    final palette = Look.of(context).palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Corner.full),
        color: palette.foreground.withValues(alpha: isDark ? 0.13 : 0.08),
        border: Border.all(color: palette.boneHi.withValues(alpha: isDark ? 0.1 : 0.5), width: 0.75),
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab(this.tab, {required this.isLit, required this.words});

  final TabSign tab;
  final bool isLit;

  /// how much of the word is there, 0 to 1
  final double words;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final palette = look.palette;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Glyph(tab.glyph, isSolid: isLit, color: isLit ? palette.primary : palette.foreground),
        if (words > 0)
          ClipRect(
            child: Align(
              heightFactor: words,
              child: Opacity(
                opacity: words * words,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(3, 1, 3, 0),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      tab.word,
                      maxLines: 1,
                      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: Bars.mostTabText),
                      style: look.tab.weighing(isLit ? 680 : 550),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
