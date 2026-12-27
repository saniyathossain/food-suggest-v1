import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/source_line.dart';
import 'package:pathya/domain/numbers.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/generated/palette.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// the colour of a low, a medium and a high glycemic index
Color bandColour(Palette palette, GlycemicBand band) => switch (band) {
  GlycemicBand.low => palette.toneLeaf,
  GlycemicBand.medium => palette.toneSun,
  GlycemicBand.high => palette.coral,
  GlycemicBand.unknown => palette.mutedForeground,
};

/// How fast a food raises blood sugar: its index in words, and two hours after eating drawn beside pure glucose. The drawing is made from the index
/// and says so: it is nobody's measured blood sugar.
class GlycemicPane extends ConsumerWidget {
  const GlycemicPane({required this.glycemic, super.key});

  final GlycemicDto glycemic;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    String write(num value) => digits(brief(value), isBangla: look.language.isBangla);
    final quiet = look.small.copyWith(color: palette.mutedForeground);
    final color = bandColour(palette, glycemic.band);
    final load = glycemic.loadPer100g;
    return Pane(
      title: translate('glycemic.title'),
      glyph: Glyphs.rise,
      lead: translate('glycemic.lead'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.md,
        children: [
          MergeSemantics(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${write(glycemic.gi)} ', style: look.largeTitle),
                  TextSpan(text: translate('glycemic.band.${glycemic.band.wire}'), style: look.strong),
                  TextSpan(text: '  ${translate('glycemic.gi')} (${translate('glycemic.giOf')})', style: quiet),
                ],
              ),
            ),
          ),
          Semantics(
            label: '${translate('glycemic.curve')}: ${translate('glycemic.gi')} ${write(glycemic.gi)}',
            child: RepaintBoundary(
              child: TweenAnimationBuilder<double>(
                key: ValueKey(glycemic.gi),
                tween: Tween(begin: 0, end: 1),
                duration: paceOf(context, const Duration(milliseconds: 900)),
                curve: Curves.easeOutCubic,
                builder: (context, drawn, _) => CustomPaint(
                  size: const Size(double.infinity, 132),
                  painter: _CurvePainter(
                    height: min(glycemic.gi, 110) / 100,
                    drawn: drawn,
                    color: color,
                    glucose: palette.mutedForeground,
                    ground: palette.border,
                  ),
                ),
              ),
            ),
          ),
          ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final minute in const [0, 60, 120])
                  Text('${write(minute)}${minute == 120 ? ' ${translate('glycemic.minutes')}' : ''}', style: look.tab.copyWith(color: palette.mutedForeground)),
              ],
            ),
          ),
          Wrap(
            spacing: Space.lg,
            children: [
              _Key(words: translate('glycemic.thisFood'), color: color),
              _Key(words: translate('glycemic.glucose'), color: palette.mutedForeground, isDashed: true),
            ],
          ),
          if (load != null)
            Text(
              [
                '${translate('glycemic.load')} ${write(load)} ${translate('glycemic.per100')}',
                if (glycemic.loadBand case final GlycemicBand band) translate('glycemic.band.${band.wire}'),
              ].join(' · '),
              style: look.small,
            ),
          Text(translate('glycemic.curveNote'), style: quiet),
          SourceLine(glycemic.source),
        ],
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.words, required this.color, this.isDashed = false});

  final String words;
  final Color color;
  final bool isDashed;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [
      for (var dash = 0; dash < (isDashed ? 2 : 1); dash += 1)
        SizedBox(
          width: isDashed ? 6 : 16,
          height: 3,
          child: DecoratedBox(
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(Corner.full)),
          ),
        ),
      Flexible(child: Text(words, style: Look.of(context).small)),
    ],
  );
}

class _CurvePainter extends CustomPainter {
  const _CurvePainter({required this.height, required this.drawn, required this.color, required this.glucose, required this.ground});

  final double height;
  final double drawn;
  final Color color;
  final Color glucose;
  final Color ground;

  static const _minutes = 120;
  static const _peak = 35;

  /// blood sugar after pure glucose: 1 at its peak, 35 minutes after eating
  static double _rise(double minute) => minute / _peak * exp(1 - minute / _peak);

  Path _curve(Size size, double scale) {
    final path = Path();
    for (var minute = 0; minute <= _minutes; minute += 2) {
      final spot = Offset(minute / _minutes * size.width, size.height - _rise(minute.toDouble()) * scale * (size.height - 16));
      minute == 0 ? path.moveTo(spot.dx, spot.dy) : path.lineTo(spot.dx, spot.dy);
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(Offset(0, size.height), Offset(size.width, size.height), Paint()..color = ground);
    final dash = Paint()
      ..color = glucose.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final metric in _curve(size, 1).computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += 9) {
        canvas.drawPath(metric.extractPath(at, at + 4.5), dash);
      }
    }
    final own = _curve(size, height);
    final area = Path.from(own)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(-4, -4, (size.width + 8) * drawn, size.height + 4))
      ..drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.36), color.withValues(alpha: 0.03)],
          ).createShader(Offset.zero & size),
      )
      ..drawPath(
        own,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_CurvePainter old) => old.drawn != drawn || old.height != height || old.color != color || old.ground != ground;
}
