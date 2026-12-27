import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/domain/numbers.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/palette.dart';
import 'package:pathya/kit/charts/plate.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/round_counter.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// The colour of an ingredient on the rim of the plate and beside its name: by its place in the list, six at most; the rest share a grey.
Color partColor(Palette palette, int place) {
  final colors = [palette.chart1, palette.chart2, palette.chart3, palette.chart4, palette.chart5, palette.chart6];
  return place < colors.length ? colors[place] : palette.mutedForeground;
}

/// What the dish comes to: a plate whose rim is divided by ingredient, the calories of one serving rolling in its middle, protein, carbohydrate and
/// fat beside it, and the whole pot in one line.
class DishSum extends ConsumerWidget {
  const DishSum({required this.figures, super.key});

  /// null until the first answer
  final DishFiguresDto? figures;

  /// text from this size on takes the room beside the plate, so it goes under it
  static const _large = 1.3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final isBangla = look.language.isBangla;
    final counted = figures;
    final plate = Plate(
      size: 136,
      portions: [for (final (at, part) in (counted?.parts ?? const <DishPartDto>[]).indexed) ((part.kcal ?? 0).toDouble(), partColor(palette, at))],
      child: Padding(
        // a square that stands inside the round, corners too
        padding: const EdgeInsets.all(30),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RollingFigure(digits('${counted?.each.kcal?.round() ?? 0}', isBangla: isBangla), style: look.largeTitle),
              Text(translate('food.kcal'), style: look.small.copyWith(color: palette.mutedForeground)),
            ],
          ),
        ),
      ),
    );
    final macros = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Space.xs,
      children: [
        Text(translate('maker.each'), style: look.strong),
        for (final (words, grams) in [('food.protein', counted?.each.proteinG), ('food.carbs', counted?.each.carbG), ('food.fat', counted?.each.fatG)])
          Ends(
            start: Text(translate(words), style: look.small.copyWith(color: palette.mutedForeground)),
            end: Text(
              '${digits(amount(grams ?? 0), isBangla: isBangla)} ${translate('maker.gram')}',
              style: look.small.copyWith(color: palette.foreground),
            ),
          ),
      ],
    );
    return Pane(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.md,
        children: [
          MergeSemantics(
            child: MediaQuery.textScalerOf(context).scale(1) >= _large
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: Space.md,
                    children: [
                      Center(child: plate),
                      macros,
                    ],
                  )
                : Row(
                    spacing: Space.xl,
                    children: [
                      plate,
                      Expanded(child: macros),
                    ],
                  ),
          ),
          if (counted != null)
            Text(
              translate('maker.whole', {'kcal': counted.total.kcal?.round() ?? 0, 'grams': counted.grams}),
              style: look.small.copyWith(color: palette.mutedForeground),
            ),
        ],
      ),
    );
  }
}
