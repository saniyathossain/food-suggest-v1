import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/look.dart';

/// The quiet glass of the two bars, the only live blur in the app: what is behind it softens and keeps its colour, one light edge on top, no shine.
/// A phone set to high contrast gets a plain pane.
class Glass extends StatelessWidget {
  const Glass({required this.child, this.radius = BorderRadius.zero, this.strength = 1, super.key});

  bool get _floats => radius != BorderRadius.zero;

  final Widget child;
  final BorderRadius radius;

  /// 0 is no glass at all, 1 all of it; between them it gathers, blur and pane together
  final double strength;

  ImageFilter get _blur => ImageFilter.compose(
    outer: ColorFilter.saturation(1 + 0.6 * strength),
    inner: ImageFilter.blur(sigmaX: 14 * strength, sigmaY: 14 * strength),
  );

  @override
  Widget build(BuildContext context) {
    if (strength == 0) return child;
    final palette = Look.of(context).palette;
    if (MediaQuery.highContrastOf(context)) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: palette.popover,
          borderRadius: radius,
          border: Border.all(color: palette.edgeNear),
        ),
        child: child,
      );
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pane = ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: _blur,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: !_floats ? null : Border.all(color: palette.boneHi.withValues(alpha: isDark ? 0.1 : 0.7), width: 0.75),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                for (final cover in const [0.82, 0.64, 0.8]) palette.popover.withValues(alpha: cover * strength),
              ],
              stops: const [0, 0.55, 1],
            ),
          ),
          child: child,
        ),
      ),
    );
    if (!_floats) return pane;
    // drawn outside the pane only: a shadow under clear glass would darken it
    return CustomPaint(
      painter: _Lift(
        radius: radius,
        shade: palette.mainKey.withValues(alpha: isDark ? 0 : 0.16),
      ),
      child: pane,
    );
  }
}

class _Lift extends CustomPainter {
  const _Lift({required this.radius, required this.shade});

  final BorderRadius radius;
  final Color shade;

  @override
  void paint(Canvas canvas, Size size) {
    final pane = radius.toRRect(Offset.zero & size);
    canvas
      ..save()
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(pane.outerRect.inflate(48))
          ..addRRect(pane),
      )
      ..drawRRect(
        pane.shift(const Offset(0, 8)).deflate(6),
        Paint()
          ..color = shade
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      )
      ..drawRRect(
        pane,
        Paint()
          ..color = shade
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_Lift old) => old.shade != shade || old.radius != radius;
}
