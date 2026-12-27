import 'dart:math';

import 'package:pathya/domain/numbers.dart';

/// Where a graph's figures stand: its lowest and highest value, and the round steps between them.
class Scale {
  const Scale({required this.bottom, required this.top, this.marks = const []});

  /// From zero, with round steps and a little air above the highest.
  factory Scale.fromZero(Iterable<double> values) {
    final top = max(1, values.reduce(max)) * 1.1;
    final step = stepFor(top);
    return Scale(bottom: 0, top: top, marks: [for (var mark = step; mark <= top; mark += step) mark]);
  }

  /// Between the lowest and the highest, for figures that never come near zero.
  factory Scale.around(Iterable<double> values) {
    final (least, most) = (values.reduce(min), values.reduce(max));
    final spare = max((most - least) * 0.12, max(most.abs() * 0.01, 0.01));
    return Scale(bottom: least - spare, top: most + spare);
  }

  final double bottom;
  final double top;
  final List<double> marks;

  /// 0 at the bottom, 1 at the top
  double partOf(double value) => (value - bottom) / (top - bottom);
}
