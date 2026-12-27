import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/food_tile.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/plan/meals_part.dart';
import 'package:pathya/app/recipe/recipe_card.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/kit/verdict_chip.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// What to eat in the next meals of a fast. The server chose every dish for this person; the menus come round again, so the eleventh fast has the
/// first one.
class FastPart extends ConsumerWidget {
  const FastPart({required this.menu, required this.mode, super.key});

  final FastMenuDto menu;
  final DietModeDto mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final meals = [
      for (final step in menu.next)
        if (menu.sets.isNotEmpty)
          if (menu.sets[(step.number.toInt() - 1) % menu.sets.length].where((meal) => meal.slot == step.slot).firstOrNull case final MenuMealDto meal)
            (step, meal),
    ];
    if (meals.isEmpty) return const SizedBox.shrink();
    return Pane(
      title: translate('fastMenu.title'),
      glyph: Glyphs.cutlery,
      lead: translate('fastMenu.lead'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (at, (step, meal)) in meals.indexed) ...[
            if (at > 0)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: Space.md),
                child: Hairline(),
              ),
            _FastMeal(step: step, meal: meal, slot: mode.slots.where((slot) => slot.slug == step.slot).firstOrNull),
          ],
          if (menu.treats.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: Space.md),
              child: Hairline(),
            ),
            Text(translate('fastMenu.treats'), style: look.strong),
            Text(translate('fastMenu.treatsLead'), style: look.small.copyWith(color: look.palette.mutedForeground)),
            for (final treat in menu.treats)
              FoodLine(
                food: (slug: treat.slug, name: treat.name, image: treat.image, cutout: treat.cutout, group: treat.category),
                children: [
                  Text(treat.note, style: look.small),
                  Text('${translate('fastMenu.instead')}: ${treat.swap.name}', style: look.small.copyWith(color: look.palette.mutedForeground)),
                ],
              ),
          ],
        ],
      ),
    );
  }
}

class _FastMeal extends ConsumerWidget {
  const _FastMeal({required this.step, required this.meal, required this.slot});

  final MenuStepDto step;
  final MenuMealDto meal;
  final ModeSlotDto? slot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final quiet = look.small.copyWith(color: look.palette.mutedForeground);
    final translate = ref.watch(translateProvider);
    final time = slot?.time;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MealHead(
          slug: step.slot,
          name: slot?.name ?? '',
          aside: time == null ? '' : clock(time, isBangla: look.language.isBangla),
        ),
        Text(translate('fastTimes.fast', {'n': step.number}), style: quiet),
        if (meal.dishes.isEmpty) Text(translate('fastMenu.nothing'), style: look.small),
        for (final dish in meal.dishes) _Dish(dish: dish),
        PairLines(pairs: meal.pairNotes),
        if (meal.leftOut.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: Space.sm),
            child: Text('${translate('fastMenu.leftOut')}: ${leftOutWords(translate, meal.leftOut)}', style: quiet),
          ),
      ],
    );
  }
}

class _Dish extends ConsumerWidget {
  const _Dish({required this.dish});

  final DishDto dish;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final food = (slug: dish.slug, name: dish.name, image: dish.image, cutout: dish.cutout, group: dish.category ?? '');
    final told = [
      if (dish.minutes case final num minutes when minutes > 0)
        Text(
          '${digits('$minutes', isBangla: look.language.isBangla)} ${translate('common.min')}',
          style: look.small.copyWith(color: palette.mutedForeground),
        ),
      if (dish.verdict == Verdict.limit) VerdictChip(verdict: dish.verdict, words: translate('verdict.limit')),
      if (dish.ease.isNotEmpty) Text(translate('fastMenu.less', {'list': dish.ease.join(', ')}), style: look.small.copyWith(color: palette.limitInk)),
      if (dish.swaps.isNotEmpty)
        Text('${translate('fastMenu.or')}: ${dish.swaps.map((swap) => swap.name).join(', ')}', style: look.small.copyWith(color: palette.mutedForeground)),
    ];
    return switch (dish.kind) {
      DishKind.food => FoodLine(food: food, children: told),
      DishKind.recipe => Press(
        onPressed: () => openRecipe(context, (slug: dish.slug, title: dish.name, image: dish.image)),
        child: FoodFacts(food: food, children: told),
      ),
      DishKind.unknown => FoodFacts(food: food, children: told),
    };
  }
}
