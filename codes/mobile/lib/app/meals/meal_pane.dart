import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/food_tile.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/domain/eaten.dart';
import 'package:pathya/domain/waiting.dart';
import 'package:pathya/domain/words.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/ask_sheet.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

Future<bool> asksToRemove(BuildContext context, Translate translate, String name) => askFirst(
  context,
  title: translate('app.meals.removeTitle', {'name': name}),
  body: translate('app.meals.removeBody'),
  yes: translate('planner.remove'),
  no: translate('ask.cancel'),
);

/// One meal of the day: its foods with their portions, and the way to add one.
class MealPane extends ConsumerWidget {
  const MealPane({required this.meal, required this.foods, required this.onAdd, required this.onRemove, super.key});

  final MealTime meal;
  final List<LoggedFood> foods;
  final VoidCallback onAdd;
  final ValueChanged<LoggedFood> onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final name = translate('planner.meals.${meal.wire}');
    final kcal = kcalOf(foods).round();
    return Pane(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: Space.md,
            children: [
              Glyph(mealGlyphs[meal.wire] ?? mealGlyphs['']!, size: 22, color: palette.foreground, growsWithText: true),
              Expanded(
                child: Ends(
                  start: Semantics(header: true, child: Text(name, style: look.strong)),
                  end: foods.isEmpty ? const SizedBox.shrink() : Text(_kcal(translate, look, kcal), style: look.small.copyWith(color: palette.mutedForeground)),
                ),
              ),
              Press(
                label: '$name: ${translate('planner.addFood')}',
                onPressed: onAdd,
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: palette.secondary, shape: BoxShape.circle),
                    child: SizedBox.square(
                      dimension: 36,
                      child: Center(child: Glyph(Glyphs.add, size: 20, color: palette.foreground)),
                    ),
                  ),
                ),
              ),
            ],
          ),
          for (final food in foods) _FoodOfMeal(key: ValueKey(food.key), food: food, onRemove: () => onRemove(food)),
        ],
      ),
    );
  }
}

String _kcal(Translate translate, Look look, num kcal) => '${digits('${kcal.round()}', isBangla: look.language.isBangla)} ${translate('food.kcal')}';

class _FoodOfMeal extends ConsumerWidget {
  const _FoodOfMeal({required this.food, required this.onRemove, super.key});

  final LoggedFood food;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final quiet = look.small.copyWith(color: look.palette.mutedForeground);
    return Row(
      children: [
        Expanded(
          child: MergeSemantics(
            child: FoodFacts(
              food: (slug: food.food, name: food.name, image: food.image, cutout: null, group: food.isDish ? 'kitchen' : ''),
              children: [
                Text(
                  [
                    if (food.share case final num share) translate(shareWord(share), {'n': share}) else translate('app.meals.grams', {'n': food.grams}),
                    if (food.kcal case final num kcal) _kcal(translate, look, kcal),
                  ].join(' · '),
                  style: quiet,
                ),
                if (food.isWaiting) SignedWords(glyph: Glyphs.clock, words: translate('app.meals.waiting')),
              ],
            ),
          ),
        ),
        Press(
          label: '${food.name}: ${translate('planner.remove')}',
          onPressed: onRemove,
          child: Center(widthFactor: 1, heightFactor: 1, child: Glyph(Glyphs.remove, size: 20, color: look.palette.mutedForeground)),
        ),
      ],
    );
  }
}
