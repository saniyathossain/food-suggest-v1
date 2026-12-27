import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/domain/waiting.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/palette.dart';
import 'package:pathya/kit/charts/plate.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/round_counter.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// the colour of a meal on the rim of the day; none of them is a verdict's
Color mealColour(Palette palette, MealTime meal) => switch (meal) {
  MealTime.breakfast || MealTime.iftar => palette.toneSun,
  MealTime.lunch => palette.coral,
  MealTime.snack => palette.toneTeal,
  _ => palette.toneIris,
};

/// The energy of a day on a plate: each meal takes its share of the rim, what is left stays bare. It counts what waits on this phone too.
class DayPlate extends ConsumerWidget {
  const DayPlate({required this.log, required this.foods, super.key});

  final DayLogDto log;
  final List<LoggedFood> foods;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final isBangla = look.language.isBangla;
    final translate = ref.watch(translateProvider);
    final quiet = look.small.copyWith(color: palette.mutedForeground);
    final target = log.meters.where((meter) => meter.key == MeterKey.kcal).firstOrNull?.target ?? 0;
    final eaten = kcalOf(foods).round();
    final left = target.round() - eaten;
    final meals = [for (final meal in MealTime.values) (meal, kcalOf(foods.where((food) => food.meal == meal)))].where((meal) => meal.$2 > 0).toList();
    final plate = Plate(
      size: 124,
      portions: [
        for (final (meal, kcal) in meals) (kcal.toDouble(), mealColour(palette, meal)),
        if (left > 0 && meals.isNotEmpty) (left.toDouble(), palette.track),
      ],
      child: Padding(
        padding: const EdgeInsets.all(26),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RollingFigure(digits('$eaten', isBangla: isBangla), style: look.largeTitle),
              Text(translate('food.kcal'), style: quiet),
            ],
          ),
        ),
      ),
    );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Space.xs,
      children: [
        Text(translate(left < 0 ? 'planner.over' : 'planner.left', {'n': left.abs()}), style: look.title.copyWith(color: left < 0 ? palette.avoidInk : null)),
        Text(translate('app.meals.ofDay', {'n': eaten, 'goal': target.round()}), style: quiet),
        for (final (meal, kcal) in meals)
          Ends(
            start: _Dotted(words: translate('planner.meals.${meal.wire}'), color: mealColour(palette, meal)),
            end: Text(digits('${kcal.round()}', isBangla: isBangla), style: look.small),
          ),
      ],
    );
    return MergeSemantics(
      child: MediaQuery.textScalerOf(context).scale(1) >= 1.3
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Space.md,
              children: [
                Center(child: plate),
                words,
              ],
            )
          : Row(
              spacing: Space.xl,
              children: [
                plate,
                Expanded(child: words),
              ],
            ),
    );
  }
}

class _Dotted extends StatelessWidget {
  const _Dotted({required this.words, required this.color});

  final String words;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: const SizedBox.square(dimension: 9),
      ),
      Flexible(child: Text(words, style: Look.of(context).small)),
    ],
  );
}
