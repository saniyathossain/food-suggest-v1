import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/look.dart';

/// Today's meals on the sun's way, by minutes since midnight: a dot for each, the passed ones filled, the sun where it is now. It tells the time
/// of meals, never whether they were eaten. The list beside it says the same in words.
class DayArc extends StatelessWidget {
  const DayArc({required this.meals, required this.now, super.key});

  final List<int> meals;
  final int now;

  static bool canDraw(List<int> meals) => meals.length > 1 && meals.last > meals.first;

  @override
  Widget build(BuildContext context) {
    final palette = Look.of(context).palette;
    final first = meals.first;
    final length = meals.last - first;
    double shareOf(int minutes) => ((minutes - first) / length).clamp(0, 1).toDouble();
    return AspectRatio(
      aspectRatio: 320 / 116,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: shareOf(now)),
        duration: paceOf(context, const Duration(milliseconds: 900)),
        curve: Curves.easeOutCubic,
        builder: (context, gone, _) => CustomPaint(
          painter: _ArcPainter(
            shares: [for (final meal in meals) shareOf(meal)],
            gone: gone,
            isDay: now > first && now < meals.last,
            sun: palette.toneSun,
            way: palette.track,
            ground: palette.border,
            pane: palette.card,
          ),
        ),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  const _ArcPainter({
    required this.shares,
    required this.gone,
    required this.isDay,
    required this.sun,
    required this.way,
    required this.ground,
    required this.pane,
  });

  final List<double> shares;
  final double gone;
  final bool isDay;
  final Color sun;
  final Color way;
  final Color ground;
  final Color pane;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 320;
    final low = 104 * unit;
    final reach = Size(146 * unit, 88 * unit);
    final oval = Rect.fromCenter(center: Offset(size.width / 2, low), width: reach.width * 2, height: reach.height * 2);
    Offset place(double share) => Offset(size.width / 2 - reach.width * cos(pi * share), low - reach.height * sin(pi * share));
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4 * unit;
    canvas
      ..drawLine(Offset(2 * unit, low), Offset(size.width - 2 * unit, low), Paint()..color = ground)
      ..drawArc(oval, pi, pi, false, stroke..color = way);
    if (gone > 0) canvas.drawArc(oval, pi, pi * gone, false, stroke..color = sun);
    for (final share in shares) {
      canvas
        ..drawCircle(place(share), 6 * unit, Paint()..color = share < gone ? sun : way)
        ..drawCircle(place(share), 3 * unit, Paint()..color = share < gone ? sun : pane);
    }
    if (!isDay) return;
    canvas
      ..drawCircle(place(gone), 16 * unit, Paint()..color = sun.withValues(alpha: 0.25))
      ..drawCircle(place(gone), 10 * unit, Paint()..color = sun);
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.gone != gone || old.sun != sun || old.way != way || old.isDay != isDay || old.shares.length != shares.length;
}
