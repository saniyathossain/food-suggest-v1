import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';

/// A share of the whole width as a soft bar on its track. It grows once, when it is first seen, and glides when the share changes.
class Meter extends StatelessWidget {
  const Meter({required this.share, required this.color, this.height = 8, super.key});

  final double share;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: share.clamp(0, 1)),
    duration: paceOf(context, const Duration(milliseconds: 700)),
    curve: Curves.easeOutCubic,
    builder: (context, shown, _) => CustomPaint(
      size: Size(double.infinity, height),
      painter: _MeterPainter(share: shown, color: color, track: Look.of(context).palette.track),
    ),
  );
}

class _MeterPainter extends CustomPainter {
  const _MeterPainter({required this.share, required this.color, required this.track});

  final double share;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const round = Radius.circular(Corner.full);
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, round), Paint()..color = track);
    if (share <= 0) return;
    // never narrower than it is high, or its round ends would be cut
    final width = size.height + (size.width - size.height) * share;
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & Size(width, size.height), round), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_MeterPainter old) => old.share != share || old.color != color || old.track != track;
}
