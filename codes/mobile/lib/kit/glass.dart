import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/look.dart';

/// Says whether glass is drawn plain below it: on a phone that cannot blur in time (kit/glass_gauge.dart).
class PlainGlass extends InheritedWidget {
  const PlainGlass({required this.isPlain, required super.child, super.key});

  final bool isPlain;

  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<PlainGlass>()?.isPlain ?? false;

  @override
  bool updateShouldNotify(PlainGlass old) => old.isPlain != isPlain;
}

/// The quiet glass of the bars, the only live blur in the app: what is behind it softens and keeps its colour, and light gathers along its rim where
/// it falls, without a shine. High contrast, or a phone too weak for it, gets a plain pane of the same shape.
class Glass extends StatelessWidget {
  const Glass({required this.child, this.radius = BorderRadius.zero, this.strength = 1, this.isClear = false, super.key});

  bool get _floats => radius != BorderRadius.zero;

  final Widget child;
  final BorderRadius radius;

  /// 0 is no glass at all, 1 all of it; between them it gathers, blur and pane together
  final double strength;

  /// thinner, for the tab bar: only words in the full ink stand on it
  final bool isClear;

  /// how much of what is behind the pane covers: thinnest in the middle, yet a quiet word stays readable there over black or white, and on clear
  /// glass a word in the full ink (test/kit)
  static List<double> coversOf({required bool isDark, bool isClear = false}) => switch ((isDark, isClear)) {
    (true, false) => const [0.84, 0.78, 0.84],
    (false, false) => const [0.84, 0.74, 0.82],
    (true, true) => const [0.79, 0.75, 0.78],
    (false, true) => const [0.68, 0.54, 0.64],
  };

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
    final isPlain = PlainGlass.of(context);
    final covers = isPlain ? const [0.97, 0.95, 0.97] : coversOf(isDark: isDark, isClear: isClear);
    final body = CustomPaint(
      foregroundPainter: _floats ? _Rim(radius: radius, light: palette.boneHi, isDark: isDark) : null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [for (final cover in covers) palette.popover.withValues(alpha: cover * strength)],
            stops: const [0, 0.55, 1],
          ),
        ),
        child: child,
      ),
    );
    final pane = isPlain
        ? body
        : ClipRRect(
            borderRadius: radius,
            // panes of one group look at the page behind them once, together
            child: BackdropGroup.of(context) == null ? BackdropFilter(filter: _blur, child: body) : BackdropFilter.grouped(filter: _blur, child: body),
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

/// The edge of the glass: bright where the light comes from, nearly gone along the sides, and a little of it again where it leaves.
class _Rim extends CustomPainter {
  const _Rim({required this.radius, required this.light, required this.isDark});

  final BorderRadius radius;
  final Color light;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final room = Offset.zero & size;
    final shares = isDark ? const [0.3, 0.07, 0.05, 0.16] : const [0.95, 0.4, 0.3, 0.8];
    canvas.drawRRect(
      radius.toRRect(room).deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [for (final share in shares) light.withValues(alpha: share)],
          stops: const [0, 0.35, 0.7, 1],
        ).createShader(room),
    );
  }

  @override
  bool shouldRepaint(_Rim old) => old.radius != radius || old.light != light || old.isDark != isDark;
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
