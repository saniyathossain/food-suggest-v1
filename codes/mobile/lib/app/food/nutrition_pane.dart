import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/domain/numbers.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/charts/meter.dart';
import 'package:pathya/kit/charts/plate.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/kit/verdict_chip.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// What 100 g of a food holds. With several ways to cook it, their energy stands side by side, and a press shows that one.
class NutritionPane extends ConsumerWidget {
  const NutritionPane({required this.food, required this.way, required this.onWay, super.key});

  final FoodDetailDto food;
  final FoodVariantDto way;
  final ValueChanged<String> onWay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final isCooking = {for (final variant in food.variants) ?variant.method}.length > 1;
    return Pane(
      title: translate('food.nutrition'),
      glyph: Glyphs.cutlery,
      lead: translate('food.nutritionLead'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.lg,
        children: [
          if (food.variants.length > 1)
            _Ways(
              title: translate(isCooking ? 'food.waysToCook' : 'food.kindsTitle'),
              variants: food.variants,
              best: food.bestWay,
              chosen: way.slug,
              onWay: onWay,
            ),
          _Macros(held: way.per100g),
          _Rest(held: way.per100g),
          for (final said in way.verdicts)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Space.xs,
              children: [
                VerdictChip(verdict: said.verdict, words: '${said.condition.name} · ${translate('verdict.${said.verdict.wire}')}'),
                Text(said.reason, style: look.small),
              ],
            ),
          SignedWords(glyph: Glyphs.source, words: way.source),
        ],
      ),
    );
  }
}

class _Ways extends ConsumerWidget {
  const _Ways({required this.title, required this.variants, required this.best, required this.chosen, required this.onWay});

  final String title;
  final List<FoodVariantDto> variants;
  final String? best;
  final String chosen;
  final ValueChanged<String> onWay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final sorted = [...variants]..sort((one, other) => (one.per100g.kcal ?? 0).compareTo(other.per100g.kcal ?? 0));
    final most = sorted.last.per100g.kcal ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: look.strong),
        for (final variant in sorted)
          Press(
            onPressed: () => onWay(variant.slug),
            isSelected: variant.slug == chosen,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 5,
                children: [
                  Ends(
                    start: Text(
                      variant.slug == best ? '${variant.name} · ${translate('food.lightest')}' : variant.name,
                      style: look.small.copyWith(color: variant.slug == chosen ? palette.foreground : palette.mutedForeground),
                    ),
                    end: Text(
                      variant.per100g.kcal == null
                          ? '–'
                          : '${digits('${variant.per100g.kcal!.round()}', isBangla: look.language.isBangla)} ${translate('food.kcal')}',
                      style: look.small.copyWith(color: variant.slug == chosen ? palette.foreground : palette.mutedForeground),
                    ),
                  ),
                  Meter(
                    share: most == 0 ? 0 : (variant.per100g.kcal ?? 0) / most,
                    color: variant.slug == chosen ? palette.chart1 : palette.faintForeground.withValues(alpha: 0.4),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Protein, carbohydrate and fat as shares of the plate, the energy in its middle.
class _Macros extends ConsumerWidget {
  const _Macros({required this.held});

  final NutrientsDto held;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    String write(num value) => digits(amount(value), isBangla: look.language.isBangla);
    final parts = [
      (translate('food.protein'), held.proteinG, palette.toneTeal),
      (translate('food.carbs'), held.carbG, palette.toneSun),
      (translate('food.fat'), held.fatG, palette.coral),
    ];
    return Wrap(
      alignment: WrapAlignment.spaceEvenly,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: Space.xl,
      runSpacing: Space.lg,
      children: [
        Plate(
          portions: [for (final (_, grams, color) in parts) ((grams ?? 0).toDouble(), color)],
          child: FittedBox(
            child: Padding(
              padding: const EdgeInsets.all(Space.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(held.kcal == null ? '–' : write(held.kcal!.round()), style: look.largeTitle),
                  Text(translate('food.kcal'), style: look.small.copyWith(color: palette.mutedForeground)),
                ],
              ),
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: Space.sm,
          children: [
            for (final (name, grams, color) in parts)
              MergeSemantics(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: Space.sm,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                      child: const SizedBox.square(dimension: 10),
                    ),
                    Flexible(
                      child: Text.rich(
                        TextSpan(
                          text: '$name  ',
                          style: look.small.copyWith(color: palette.mutedForeground),
                          children: [
                            TextSpan(text: grams == null ? translate('food.notReported') : '${write(grams)} ${translate('dash.units.g')}', style: look.strong),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Fibre, sugar and the minerals. What the source did not report says so: a gap is not a zero.
class _Rest extends ConsumerWidget {
  const _Rest({required this.held});

  final NutrientsDto held;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final rows = [
      ('food.fibre', held.fibreG, 'dash.units.g'),
      ('food.sugar', held.sugarG, 'dash.units.g'),
      ('food.satFat', held.satFatG, 'dash.units.g'),
      ('food.sodium', held.sodiumMg, 'dash.units.mg'),
      ('food.potassium', held.potassiumMg, 'dash.units.mg'),
      ('food.iron', held.ironMg, 'dash.units.mg'),
      ('food.calcium', held.calciumMg, 'dash.units.mg'),
    ];
    return Column(
      children: [
        for (final (at, (name, value, unit)) in rows.indexed) ...[
          if (at > 0) const Hairline(),
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Ends(
                start: Text(translate(name), style: look.small.copyWith(color: palette.mutedForeground)),
                end: Text(
                  value == null ? translate('food.notReported') : '${digits(amount(value), isBangla: look.language.isBangla)} ${translate(unit)}',
                  style: look.small.copyWith(color: value == null ? palette.mutedForeground : palette.foreground),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
