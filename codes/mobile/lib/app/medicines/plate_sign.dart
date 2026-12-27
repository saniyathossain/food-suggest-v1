import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/palette.dart';
import 'package:pathya/kit/look.dart';

/// How a medicine stands to a meal, drawn: a pill before the plate, on it, after it, or beside a plate that is empty. The words always stand
/// next to it.
class PlateSign extends StatelessWidget {
  const PlateSign(this.timing, {this.width = 52, super.key});

  final FoodTiming timing;
  final double width;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(width, width * _PlatePainter.tall / _PlatePainter.wide),
    painter: _PlatePainter(timing: timing, palette: Look.of(context).palette),
  );
}

class _PlatePainter extends CustomPainter {
  const _PlatePainter({required this.timing, required this.palette});

  final FoodTiming timing;
  final Palette palette;

  static const double wide = 64;
  static const double tall = 28;

  /// where the pill stands; null for a medicine that does not mind
  double? get _pillAt => switch (timing) {
    FoodTiming.emptyStomach || FoodTiming.beforeFood => 7,
    FoodTiming.withFood => 32,
    FoodTiming.afterFood => 57,
    FoodTiming.any || FoodTiming.unknown => null,
  };

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / wide);
    const middle = Offset(wide / 2, tall / 2);
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = palette.faintForeground;
    if (timing == FoodTiming.emptyStomach) {
      _dashed(canvas, middle, rim);
    } else {
      canvas
        ..drawCircle(middle, 12, rim)
        ..drawCircle(middle, 7, Paint()..color = palette.fruitLime);
    }
    final at = _pillAt;
    if (at == null) {
      final line = rim..strokeCap = StrokeCap.round;
      canvas
        ..drawLine(const Offset(4, tall / 2), const Offset(14, tall / 2), line)
        ..drawLine(const Offset(50, tall / 2), const Offset(60, tall / 2), line);
      return;
    }
    final pill = RRect.fromLTRBR(at - 4, 6, at + 4, 22, const Radius.circular(4));
    canvas
      ..drawRRect(pill.inflate(1), Paint()..color = palette.pane)
      ..drawRRect(pill.deflate(1), Paint()..color = palette.primary);
  }

  /// an empty plate: only the edge of one
  void _dashed(Canvas canvas, Offset middle, Paint rim) {
    const dashes = 12;
    const turn = 2 * math.pi / dashes;
    final edge = Rect.fromCircle(center: middle, radius: 12);
    for (var dash = 0; dash < dashes; dash++) {
      canvas.drawArc(edge, dash * turn, turn / 2, false, rim);
    }
  }

  @override
  bool shouldRepaint(_PlatePainter old) => old.timing != timing || old.palette != palette;
}
