import 'dart:math';
import 'dart:ui';

/// A soft line through points that never overshoots them (monotone cubic), as on the web (lib/curve.ts): a quiet day never dips below zero.
List<double> _tangentsOf(List<Offset> spots) {
  final slopes = [for (var at = 1; at < spots.length; at += 1) (spots[at].dy - spots[at - 1].dy) / (spots[at].dx - spots[at - 1].dx)];
  return [
    for (var at = 0; at < spots.length; at += 1)
      if (at == 0) slopes.first else if (at == slopes.length) slopes.last else _between(slopes[at - 1], slopes[at]),
  ];
}

/// Flat at a turn, and never more than three times as steep as the flatter side: beyond that the line would leave the room between its points.
double _between(double before, double after) =>
    before * after <= 0 ? 0 : before.sign * [(before + after).abs() / 2, before.abs() * 3, after.abs() * 3].reduce(min);

/// The way from each point to the next, a piece each: a chart draws the way across days without a figure fainter than the rest.
List<Path> bendsOf(List<Offset> spots) {
  if (spots.length < 2) return const [];
  final tangents = _tangentsOf(spots);
  return [for (var at = 1; at < spots.length; at += 1) _bend(spots[at - 1], spots[at], tangents[at - 1], tangents[at])];
}

Path _bend(Offset from, Offset to, double leaving, double coming) {
  final third = (to.dx - from.dx) / 3;
  return Path()
    ..moveTo(from.dx, from.dy)
    ..cubicTo(from.dx + third, from.dy + leaving * third, to.dx - third, to.dy - coming * third, to.dx, to.dy);
}
