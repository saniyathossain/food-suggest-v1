import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/debug/parts.dart';
import 'package:pathya/debug/speed.dart';
import 'package:pathya/debug/store.dart';
import 'package:pathya/generated/dtos.dart' hide Measure;
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/verdict_chip.dart';
import 'package:pathya/shared/tokens.dart';

/// 90 and up is good, 50 and up is so-so: PageSpeed's own steps, in the colours the app has for them.
Verdict _stepOf(int score) => switch (score) {
  >= 90 => Verdict.recommended,
  >= 50 => Verdict.limit,
  _ => Verdict.avoid,
};

const _caution = kDebugMode
    ? 'This is a debug build, slower than the app people get. Compare one run with another; a true figure needs a profile build on a real phone.'
    : 'Measured on this phone.';

/// The check: one figure for the whole, then what it is made of and what to do about it.
class SpeedPage extends StatelessWidget {
  const SpeedPage({required this.speed, required this.calls, required this.onRun, super.key});

  final SpeedWatch speed;
  final CallStore calls;
  final VoidCallback onRun;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final measures = speed.measure(calls.calls);
    final total = totalOf(measures);
    final pages = {
      for (final page in speed.pages.entries)
        page.key: '${page.value.slowShare.toStringAsFixed(1)}% slow of ${page.value.all}, longest ${page.value.worst.inMilliseconds} ms',
    };
    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.xxl),
      children: [
        Row(
          spacing: Space.lg,
          children: [
            _Dial(score: total),
            Expanded(
              child: Text(_caution, style: look.small.copyWith(color: look.palette.mutedForeground)),
            ),
          ],
        ),
        const SizedBox(height: Space.lg),
        WideKey(glyph: Glyphs.play, label: speed.pages.isEmpty ? 'Open and scroll every page' : 'Run it again', onPressed: onRun),
        const SizedBox(height: Space.sm),
        for (final (index, one) in measures.indexed) ...[if (index > 0) const Hairline(indent: 34), _MeasureRow(one)],
        const SizedBox(height: Space.md),
        Code(title: 'Pages of the last run', text: linesOf(pages)),
        const SizedBox(height: Space.md),
        CopyKey(
          label: 'Copy the report',
          text: () => linesOf({'score': total, for (final one in measures) one.name: '${one.shown} (${one.score})', ...pages, 'note': _caution}),
        ),
      ],
    );
  }
}

class _MeasureRow extends StatelessWidget {
  const _MeasureRow(this.one);

  final Measure one;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final step = _stepOf(one.score);
    final ink = verdictColours(look.palette, step).$2;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Space.md,
          children: [
            Glyph(verdictGlyphs[step.wire]!, size: 22, color: ink),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(one.name, style: look.strong),
                  if (one.score < 90) Text(one.advice, style: look.small.copyWith(color: look.palette.mutedForeground)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(one.shown, style: look.strong),
                Text('${one.score}', style: look.small.copyWith(color: ink)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Dial extends StatelessWidget {
  const _Dial({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final (fill, ink) = verdictColours(look.palette, _stepOf(score));
    return Semantics(
      label: 'Score $score of 100',
      excludeSemantics: true,
      child: CustomPaint(
        painter: _Arc(share: score / 100, fill: fill),
        child: SizedBox.square(
          dimension: 92,
          child: Center(
            child: Text('$score', style: look.largeTitle.copyWith(color: ink)),
          ),
        ),
      ),
    );
  }
}

class _Arc extends CustomPainter {
  const _Arc({required this.share, required this.fill});

  final double share;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    final box = (Offset.zero & size).deflate(3.5);
    canvas
      ..drawArc(box, 0, 2 * pi, false, pen..color = fill.withValues(alpha: 0.16))
      ..drawArc(box, -pi / 2, 2 * pi * share, false, pen..color = fill);
  }

  @override
  bool shouldRepaint(_Arc old) => old.share != share || old.fill != fill;
}
