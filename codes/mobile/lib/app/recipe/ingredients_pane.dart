import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/food_tile.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/counter.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/cooking.dart';
import 'package:pathya/state/preferences.dart';

/// What goes in, to be ticked off while cooking, with the way to the page of each food. The ticks are the same here and in cook mode. For how many
/// it is counted is chosen on the recipe's page and only said on the sheet of cook mode.
class IngredientsPane extends ConsumerWidget {
  const IngredientsPane({required this.recipe, this.isOnSheet = false, this.most = 20, super.key});

  final RecipeDto recipe;
  final bool isOnSheet;

  /// the most people it is counted for
  final int most;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final cooking = cookingProvider(recipe.slug);
    final ready = ref.watch(cooking.select((place) => place.ready));
    final all = recipe.ingredients;
    return Pane(
      title: translate('recipes.ingredients'),
      glyph: Glyphs.list,
      lead: switch (ready.length) {
        0 when isOnSheet => translate('cook.forPeople', {'n': recipe.amountsFor}),
        0 => translate('recipes.ingredientsLead'),
        final count => translate('recipes.ticked', {'n': count, 'm': all.length}),
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!isOnSheet) _People(recipe: recipe, most: most),
          for (final (at, ingredient) in all.indexed) ...[
            if (at > 0) const Hairline(indent: _Tick.size + Space.md),
            _Part(ingredient: ingredient, isReady: ready.contains(at), onTicked: () => ref.read(cooking.notifier).tick(at)),
          ],
        ],
      ),
    );
  }
}

/// For how many: the server counts the amounts anew.
class _People extends ConsumerWidget {
  const _People({required this.recipe, required this.most});

  final RecipeDto recipe;
  final int most;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final people = ref.watch(peopleAtTableProvider(recipe.slug)) ?? recipe.amountsFor.toInt();
    final isOwn = people != recipe.servings;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Space.sm,
        children: [
          Wrap(
            spacing: Space.md,
            runSpacing: Space.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Counter(
                value: people,
                most: most,
                label: translate('recipes.serves'),
                less: translate('cook.fewer'),
                more: translate('cook.more'),
                onChanged: ref.read(peopleAtTableProvider(recipe.slug).notifier).set,
              ),
              Text(translate('cook.forPeople', {'n': people}), style: look.body),
            ],
          ),
          if (isOwn) Text(translate('cook.timesStay'), style: look.small.copyWith(color: look.palette.mutedForeground)),
        ],
      ),
    );
  }
}

class _Part extends ConsumerWidget {
  const _Part({required this.ingredient, required this.isReady, required this.onTicked});

  final IngredientDto ingredient;
  final bool isReady;
  final VoidCallback onTicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final quiet = look.small.copyWith(color: look.palette.mutedForeground);
    return Row(
      children: [
        Expanded(
          child: Press(
            isSelected: isReady,
            onPressed: onTicked,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                spacing: Space.md,
                children: [
                  _Tick(isOn: isReady),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ingredient.item, style: look.body),
                        if (ingredient.amount.isNotEmpty) Text(ingredient.amount, style: quiet),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (ingredient.food case final String slug)
          Press(
            label: '${ingredient.foodName ?? ingredient.item}, ${ref.watch(translateProvider)('spotlight.open')}',
            onPressed: () => openFood(context, (slug: slug, name: ingredient.foodName ?? ingredient.item, image: null, cutout: null, group: '')),
            child: Center(widthFactor: 1, heightFactor: 1, child: Glyph(Glyphs.next, size: 18, color: look.palette.mutedForeground)),
          ),
      ],
    );
  }
}

class _Tick extends StatelessWidget {
  const _Tick({required this.isOn});

  final bool isOn;

  static const double size = 24;

  @override
  Widget build(BuildContext context) {
    final palette = Look.of(context).palette;
    return AnimatedContainer(
      duration: paceOf(context, Pace.quick),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isOn ? palette.mainKey : palette.pane,
        shape: BoxShape.circle,
        border: Border.all(color: isOn ? palette.mainKey : palette.faintForeground, width: 1.5),
      ),
      child: isOn ? Center(child: Glyph(Glyphs.tick, size: 15, color: palette.mainKeyInk)) : null,
    );
  }
}
