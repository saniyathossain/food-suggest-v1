/// "7", "7.5": a figure as short as it can be said, with [most] places after the point.
String brief(num value, {int most = 1}) {
  final written = value.toStringAsFixed(most);
  return written.contains('.') ? written.replaceFirst(RegExp(r'\.?0+$'), '') : written;
}

/// Large figures whole, small ones with one place, as a food's nutrition is read.
String amount(num value) => brief(value, most: value >= 100 ? 0 : 1);

const _steps = [1.0, 2.0, 2.5, 5.0, 10.0];

/// A round step that fits about three times below [most].
double stepFor(double most) {
  final rough = most / 3;
  var power = 1.0;
  while (power * 10 <= rough) {
    power *= 10;
  }
  while (power > rough && rough > 0) {
    power /= 10;
  }
  return _steps.firstWhere((step) => step * power >= rough, orElse: () => 10) * power;
}
