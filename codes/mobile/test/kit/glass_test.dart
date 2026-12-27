import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/generated/palette.dart';
import 'package:pathya/kit/glass.dart';
import 'package:pathya/shared/tokens.dart';

double _contrast(Color one, Color other) {
  final lights = [one.computeLuminance(), other.computeLuminance()]..sort();
  return (lights.last + 0.05) / (lights.first + 0.05);
}

void main() {
  for (final (name, palette, worst) in [('light', lightPalette, toneFrom('#000000')!), ('dark', darkPalette, toneFrom('#ffffff')!)]) {
    test('$name: a quiet word on the glass can be read over the worst picture', () {
      for (final cover in Glass.coversOf(isDark: name == 'dark')) {
        final pane = Color.alphaBlend(palette.popover.withValues(alpha: cover), worst);
        expect(_contrast(palette.mutedForeground, pane), greaterThanOrEqualTo(4.5), reason: 'cover $cover');
      }
    });
    test('$name: a word in the full ink can be read on clear glass, also under the lens', () {
      for (final cover in Glass.coversOf(isDark: name == 'dark', isClear: true)) {
        final pane = Color.alphaBlend(palette.popover.withValues(alpha: cover), worst);
        final lens = Color.alphaBlend(palette.foreground.withValues(alpha: name == 'dark' ? 0.13 : 0.08), pane);
        expect(_contrast(palette.foreground, pane), greaterThanOrEqualTo(4.5), reason: 'cover $cover');
        expect(_contrast(palette.foreground, lens), greaterThanOrEqualTo(4.5), reason: 'lens on cover $cover');
      }
    });
  }
}
