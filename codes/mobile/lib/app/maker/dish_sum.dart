import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/serving_pane.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/palette.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/state/preferences.dart';

/// The colour of an ingredient on the rim of the plate and beside its name: by its place in the list, six at most; the rest share a grey.
Color partColor(Palette palette, int place) {
  final colors = [palette.chart1, palette.chart2, palette.chart3, palette.chart4, palette.chart5, palette.chart6];
  return place < colors.length ? colors[place] : palette.mutedForeground;
}

/// What the dish comes to: one serving on a plate whose rim is divided by ingredient, and the whole pot in one line.
class DishSum extends ConsumerWidget {
  const DishSum({required this.figures, super.key});

  /// null until the first answer
  final DishFiguresDto? figures;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Look.of(context).palette;
    final counted = figures;
    return ServingPane(
      each: counted?.each,
      portions: [for (final (at, part) in (counted?.parts ?? const <DishPartDto>[]).indexed) ((part.kcal ?? 0).toDouble(), partColor(palette, at))],
      foot: counted == null ? '' : ref.watch(translateProvider)('maker.whole', {'kcal': counted.total.kcal?.round() ?? 0, 'grams': counted.grams}),
    );
  }
}
