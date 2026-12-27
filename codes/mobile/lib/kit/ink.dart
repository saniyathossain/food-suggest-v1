import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';

/// How far the ink of an Android press runs: the corner it keeps to, and how far it reaches beside words that stand without a margin of their own.
enum InkRoom {
  /// a row from edge to edge
  row(0, 0),

  /// a row inside a pane
  inset(Corner.md, Space.sm),
  pill(Corner.full, 0),
  card(Corner.pane, 0);

  const InkRoom(this.corner, this.reach);

  final double corner;
  final double reach;
}

/// The answer of an Android phone to a finger: ink that spreads from where it touched, over the child and never in the way of it.
class InkSpread extends StatefulWidget {
  const InkSpread({required this.ink, required this.touched, required this.child, super.key});

  final InkRoom ink;

  /// where the finger is; null once it is gone
  final Offset? touched;
  final Widget child;

  @override
  State<InkSpread> createState() => _InkSpreadState();
}

class _InkSpreadState extends State<InkSpread> with TickerProviderStateMixin {
  late final _spread = AnimationController(vsync: this, duration: Pace.page);
  late final _shown = AnimationController(vsync: this, duration: Pace.base);
  Offset _from = Offset.zero;

  @override
  void didUpdateWidget(InkSpread old) {
    super.didUpdateWidget(old);
    final touched = widget.touched;
    if (touched == old.touched) return;
    if (touched == null) {
      _shown.reverse();
      return;
    }
    _from = touched;
    _shown.value = 1;
    MediaQuery.disableAnimationsOf(context) ? _spread.value = 1 : _spread.forward(from: 0);
  }

  @override
  void dispose() {
    _spread.dispose();
    _shown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _InkPainter(ink: widget.ink, from: () => _from, spread: _spread, shown: _shown, color: Look.of(context).palette.foreground),
    child: widget.child,
  );
}

class _InkPainter extends CustomPainter {
  _InkPainter({required this.ink, required this.from, required this.spread, required this.shown, required this.color})
    : super(repaint: Listenable.merge([spread, shown]));

  final InkRoom ink;
  final Offset Function() from;
  final Animation<double> spread;
  final Animation<double> shown;
  final Color color;

  static const double _strength = 0.1;

  @override
  void paint(Canvas canvas, Size size) {
    if (shown.value == 0) return;
    final room = Rect.fromLTRB(-ink.reach, 0, size.width + ink.reach, size.height);
    final centre = from();
    final farthest = [room.topLeft, room.topRight, room.bottomLeft, room.bottomRight].map((corner) => (corner - centre).distance).reduce(max);
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(room, Radius.circular(ink.corner)))
      ..drawCircle(
        centre,
        farthest * (0.25 + 0.75 * Curves.easeOutCubic.transform(spread.value)),
        Paint()..color = color.withValues(alpha: _strength * shown.value),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_InkPainter old) => old.ink != ink || old.color != color;
}
