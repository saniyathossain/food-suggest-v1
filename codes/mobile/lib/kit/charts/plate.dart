import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/look.dart';

/// A plate divided by share: a ring with a little room between its parts. It says nothing by itself; the counts stand in words beside it.
class Plate extends StatelessWidget {
  const Plate({required this.portions, this.child, this.size = 148, super.key});

  final List<(double, Color)> portions;
  final Widget? child;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: paceOf(context, const Duration(milliseconds: 800)),
      curve: Curves.easeOutCubic,
      builder: (context, drawn, child) => CustomPaint(
        painter: _PlatePainter(portions: portions, drawn: drawn, track: Look.of(context).palette.track),
        child: child,
      ),
      child: Center(child: child),
    ),
  );
}

class _PlatePainter extends CustomPainter {
  const _PlatePainter({required this.portions, required this.drawn, required this.track});

  final List<(double, Color)> portions;
  final double drawn;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final wide = size.width * 0.105;
    final ring = Rect.fromCircle(center: size.center(Offset.zero), radius: (size.width - wide) / 2);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = wide
      ..strokeCap = StrokeCap.round;
    final shown = portions.where((portion) => portion.$1 > 0).toList();
    final sum = shown.fold<double>(0, (sum, portion) => sum + portion.$1);
    if (sum == 0) {
      canvas.drawArc(ring, 0, 2 * pi, false, stroke..color = track);
      return;
    }
    // round ends stand out by half the ring's width on both sides
    final cap = wide / ring.width;
    final gap = shown.length > 1 ? cap * 2 + 0.05 : 0.0;
    // a part too small to be seen still gets a dot of its own
    final room = 2 * pi - gap * shown.length;
    var from = -pi / 2 + gap / 2;
    for (final (share, color) in shown) {
      final way = room * share / sum;
      canvas.drawArc(ring, from, max(way * drawn, 0.001), false, stroke..color = color);
      from += way + gap;
    }
  }

  @override
  bool shouldRepaint(_PlatePainter old) => old.drawn != drawn || old.track != track || old.portions != portions;
}
