import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/food_tile.dart';
import 'package:pathya/app/source_line.dart';
import 'package:pathya/app/verdict_foods.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/state/preferences.dart';

/// The food rules of a plan: eat more, go easy or avoid, each food with its reason.
class FoodsPart extends ConsumerWidget {
  const FoodsPart({required this.foods, super.key});

  final PlanFoodsDto foods;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lists = {Verdict.recommended: foods.recommended, Verdict.limit: foods.limit, Verdict.avoid: foods.avoid};
    return VerdictFoods(
      title: ref.watch(translateProvider)('plan.foods'),
      counts: lists.map((verdict, foods) => MapEntry(verdict, foods.length)),
      rowOf: (verdict, at) => _Food(food: lists[verdict]![at]),
    );
  }
}

class _Food extends ConsumerWidget {
  const _Food({required this.food});

  final PlanFoodDto food;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    return FoodLine(
      food: (slug: food.slug, name: food.name, image: food.image, cutout: food.cutout, group: food.category),
      children: [
        if (food.bestWay case final String way) SignedWords(glyph: Glyphs.season, words: '${translate('plan.bestWay')}: $way', color: palette.recommendedInk),
        if (food.conflict) SignedWords(glyph: Glyphs.warning, words: translate('plan.conflict'), color: palette.limitInk),
        for (final reason in food.reasons)
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${reason.condition}: ',
                  style: look.small.copyWith(color: palette.foreground),
                ),
                TextSpan(text: reason.reason),
              ],
            ),
            style: look.small.copyWith(color: palette.mutedForeground),
          ),
        if (food.reasons.isEmpty && food.why.reason.isNotEmpty) Text(food.why.reason, style: look.small.copyWith(color: palette.mutedForeground)),
        SourceLine(food.why.source),
      ],
    );
  }
}
