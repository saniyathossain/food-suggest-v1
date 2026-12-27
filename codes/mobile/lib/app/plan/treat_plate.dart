import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/food_tile.dart';
import 'package:pathya/app/plan/meals_part.dart';
import 'package:pathya/app/recipe/recipe_card.dart';
import 'package:pathya/domain/day_words.dart';
import 'package:pathya/domain/treat.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/kit/verdict_chip.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/preferences.dart';

FoodBrief _food({required String slug, required String name}) => (slug: slug, name: name, image: null, cutout: null, group: '');

void _openDish(BuildContext context, DishBriefDto dish) => switch (dish.kind) {
  DishKind.recipe => openRecipe(context, (slug: dish.slug, title: dish.name, image: null)),
  DishKind.food => openFood(context, _food(slug: dish.slug, name: dish.name)),
  DishKind.unknown => null,
};

/// The plate itself: when it comes, and the favourite on it, or a lighter dish when no favourite can be offered.
class TreatPlate extends ConsumerWidget {
  const TreatPlate({required this.treat, super.key});

  final TreatDayDto treat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final meals = ref.watch(startProvider).value?.mealSlots ?? const <MealSlotBriefDto>[];
    final next = treat.next;
    final when = [
      if (next != null) next.isToday ? translate('treat.today') : fullDay(translate, next.day),
      ?meals.where((meal) => meal.slug == treat.meal.wire).firstOrNull?.name,
    ].join(', ');
    final plate = treat.plates.firstOrNull;
    final lighter = treat.lighter.firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (when.isNotEmpty) SignedWords(glyph: Glyphs.treat, words: when, color: look.palette.foreground),
        if (plate != null) ...[
          FoodLine(
            food: (slug: plate.slug, name: plate.name, image: plate.image, cutout: plate.cutout, group: plate.category),
            children: [if (plate.verdict == Verdict.limit) VerdictChip(verdict: plate.verdict, words: translate('verdict.limit'))],
          ),
          if (plate.beside case final DishBriefDto dish) _Way(lead: translate('treat.beside'), name: dish.name, onPressed: () => _openDish(context, dish)),
          if (plate.lighter case final TreatRecipeDto recipe)
            _Way(
              lead: translate('treat.or'),
              name: recipe.name,
              onPressed: () => openRecipe(context, (slug: recipe.slug, title: recipe.name, image: recipe.image)),
            ),
        ] else if (lighter != null) ...[
          const SizedBox(height: Space.sm),
          Text(translate('treat.noDish'), style: look.body),
          _Lighter(recipe: lighter),
        ] else ...[
          const SizedBox(height: Space.sm),
          Text(translate('treat.nothing'), style: look.body),
        ],
      ],
    );
  }
}

/// a quiet line and the dish it speaks of, which opens its page
class _Way extends StatelessWidget {
  const _Way({required this.lead, required this.name, required this.onPressed});

  final String lead;
  final String name;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Press(
      onPressed: onPressed,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(lead, style: look.small.copyWith(color: look.palette.mutedForeground)),
          Text(name, style: look.body.copyWith(color: look.palette.primary)),
        ],
      ),
    );
  }
}

class _Lighter extends ConsumerWidget {
  const _Lighter({required this.recipe});

  final TreatRecipeDto recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    return Press(
      onPressed: () => openRecipe(context, (slug: recipe.slug, title: recipe.name, image: recipe.image)),
      child: FoodFacts(
        food: (slug: recipe.slug, name: recipe.name, image: recipe.image, cutout: null, group: 'kitchen'),
        children: [
          SignedWords(
            glyph: Glyphs.clock,
            words: '${digits('${recipe.minutes}', isBangla: look.language.isBangla)} ${ref.watch(translateProvider)('common.min')}',
          ),
        ],
      ),
    );
  }
}

/// What else there is from the own kitchen, and what is not offered and why.
class TreatRest extends ConsumerWidget {
  const TreatRest({required this.treat, super.key});

  final TreatDayDto treat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final quiet = look.small.copyWith(color: look.palette.mutedForeground);
    final translate = ref.watch(translateProvider);
    // the dish on the plate is not told twice
    final lighter = treat.plates.isEmpty ? treat.lighter.skip(1).toList() : treat.lighter;
    final unchecked = uncheckedLine(translate, treat.unchecked);
    if (lighter.isEmpty && treat.leftOut.isEmpty && unchecked.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (lighter.isNotEmpty) Text(translate('treat.lighter'), style: look.strong),
        for (final recipe in lighter) _Lighter(recipe: recipe),
        if (treat.leftOut.isNotEmpty) Text('${translate('fastMenu.leftOut')}: ${leftOutWords(translate, treat.leftOut)}', style: quiet),
        if (treat.leftOut.isNotEmpty && unchecked.isNotEmpty) const SizedBox(height: Space.sm),
        if (unchecked.isNotEmpty) Text(unchecked, style: quiet),
      ],
    );
  }
}
