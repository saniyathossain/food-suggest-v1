import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';

/// What is still on its way: the page's own shapes in grey, and one band of light that crosses all of them together. Drawn by one painter, so a
/// page of bones costs the same as one. [shapes] gives the rounded boxes for the room there is.
class Bones extends StatefulWidget {
  const Bones({required this.shapes, required this.label, super.key});

  final Iterable<RRect> Function(Size size) shapes;
  final String label;

  @override
  State<Bones> createState() => _BonesState();
}

class _BonesState extends State<Bones> with SingleTickerProviderStateMixin {
  late final AnimationController _light = AnimationController(vsync: this, duration: Pace.light);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _light.stop();
    } else if (!_light.isAnimating) {
      _light.repeat();
    }
  }

  @override
  void dispose() {
    _light.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Look.of(context).palette;
    return Semantics(
      label: widget.label,
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _BonesPainter(shapes: widget.shapes, light: _light, bone: palette.bone, high: palette.boneHi),
        ),
      ),
    );
  }
}

class _BonesPainter extends CustomPainter {
  _BonesPainter({required this.shapes, required this.light, required this.bone, required this.high}) : super(repaint: light);

  final Iterable<RRect> Function(Size size) shapes;
  final Animation<double> light;
  final Color bone;
  final Color high;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    for (final shape in shapes(size)) {
      path.addRRect(shape);
    }
    canvas.drawPath(path, Paint()..color = bone);
    // the light rests for a moment between two passes
    final passed = Curves.easeInOut.transform((light.value / 0.82).clamp(0, 1));
    if (passed == 0 || passed == 1) return;
    final width = size.width * 0.6;
    final band = Rect.fromLTWH(-width + (size.width + width) * passed, 0, width, size.height);
    final colours = [high.withValues(alpha: 0), high.withValues(alpha: high.a * 0.3), high, high.withValues(alpha: high.a * 0.3), high.withValues(alpha: 0)];
    canvas
      ..save()
      ..clipPath(path)
      ..drawRect(band, Paint()..shader = LinearGradient(colors: colours, stops: const [0, 0.25, 0.5, 0.75, 1]).createShader(band))
      ..restore();
  }

  @override
  bool shouldRepaint(_BonesPainter old) => old.bone != bone || old.high != high;
}
