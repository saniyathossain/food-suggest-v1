import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/food_finder.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/idea.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/picks.dart';
import 'package:pathya/kit/toggle.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/idea.dart';
import 'package:pathya/state/preferences.dart';

/// What a dish has to keep to: meal, time, conditions, allergens, cost, and the foods that are at home or stay out. Each change is taken at once.
class IdeaChoicesPage extends ConsumerWidget {
  const IdeaChoicesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final wish = ref.watch(ideaWishProvider);
    final change = ref.read(ideaWishProvider.notifier).change;
    final kinds = ref.watch(moodsProvider).value?.kinds ?? const <RecipeKind>[];
    return SubPage(
      title: translate('idea.choices'),
      note: translate('idea.kept'),
      slivers: [
        SliverList.list(
          children: [
            Pane(
              title: translate('idea.kind'),
              glyph: Glyphs.cutlery,
              child: Picks(
                options: {
                  for (final kind in kinds)
                    if (kind != RecipeKind.unknown) kind: translate('recipes.kinds.${kind.wire}'),
                },
                chosen: {?wish.kind},
                onPressed: (kind) => change(wish.changed(kind: () => kind == wish.kind ? null : kind)),
              ),
            ),
            Pane(
              title: translate('idea.time'),
              glyph: Glyphs.clock,
              child: Picks(
                options: {
                  for (final minutes in ideaTimes) minutes: translate('list.under', {'n': minutes}),
                },
                chosen: {?wish.minutes},
                onPressed: (minutes) => change(wish.changed(minutes: () => minutes == wish.minutes ? null : minutes)),
              ),
            ),
            Pane(
              title: translate('idea.conditions'),
              glyph: Glyphs.health,
              child: Picks(
                options: ref.watch(conditionNamesProvider),
                chosen: wish.conditions,
                onPressed: (slug) => change(wish.changed(conditions: _turned(wish.conditions, slug))),
              ),
            ),
            Pane(
              title: translate('idea.allergens'),
              glyph: Glyphs.allergy,
              child: Picks(
                options: {
                  for (final allergen in Allergen.values)
                    if (allergen != Allergen.unknown) allergen: translate('account.allergen.${allergen.wire}'),
                },
                chosen: wish.allergens,
                onPressed: (allergen) => change(wish.changed(allergens: _turned(wish.allergens, allergen))),
              ),
            ),
            Pane(
              child: Toggle(
                name: translate('idea.cheap'),
                isOn: wish.isCheap,
                onChanged: (isOn) => change(wish.changed(isCheap: isOn)),
              ),
            ),
            _Foods(
              title: translate('idea.pantry'),
              lead: translate('idea.pantryLead'),
              add: translate('idea.pantryAdd'),
              hint: translate('idea.pantryHint'),
              foods: wish.have,
              onAdded: (food, now) => now.changed(have: {...now.have, food}),
              onRemoved: (food) => change(wish.changed(have: _turned(wish.have, food))),
            ),
            _Foods(
              title: translate('idea.not'),
              add: translate('idea.notAdd'),
              hint: translate('idea.notHint'),
              foods: wish.without,
              onAdded: (food, now) => now.changed(without: {...now.without, food}),
              onRemoved: (food) => change(wish.changed(without: _turned(wish.without, food))),
            ),
            if (wish.choices > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, 0),
                child: WordKey(words: translate('idea.reset'), glyph: Glyphs.close, kind: KeyKind.soft, isWide: true, onPressed: () => change(wish.bare)),
              ),
          ],
        ),
      ],
    );
  }

  static Set<Value> _turned<Value>(Set<Value> chosen, Value value) => chosen.contains(value) ? chosen.difference({value}) : {...chosen, value};
}

/// Foods by name, each taken away with a press, and the key for the next.
class _Foods extends ConsumerWidget {
  const _Foods({
    required this.title,
    required this.add,
    required this.hint,
    required this.foods,
    required this.onAdded,
    required this.onRemoved,
    this.lead = '',
  });

  final String title;
  final String lead;
  final String add;
  final String hint;
  final Set<FoodName> foods;
  final IdeaWish Function(FoodName food, IdeaWish now) onAdded;
  final ValueChanged<FoodName> onRemoved;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Pane(
    title: title,
    lead: lead,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Space.sm,
      children: [
        if (foods.isNotEmpty) Picks(options: {for (final food in foods) food: food.name}, chosen: foods, onPressed: onRemoved),
        if (foods.length < mostNamed)
          WordKey(
            words: add,
            glyph: Glyphs.add,
            kind: KeyKind.soft,
            onPressed: () => openPage(context, _AddFoodPage(title: add, hint: hint, onAdded: onAdded)),
          ),
      ],
    ),
  );
}

class _AddFoodPage extends ConsumerWidget {
  const _AddFoodPage({required this.title, required this.hint, required this.onAdded});

  final String title;
  final String hint;
  final IdeaWish Function(FoodName food, IdeaWish now) onAdded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wish = ref.watch(ideaWishProvider);
    final taken = {for (final food in wish.have.followedBy(wish.without)) food.slug};
    return SubPage(
      title: title,
      slivers: [
        FoodFinder(
          hint: hint,
          isShown: (food) => !taken.contains(food.slug),
          onChosen: (food) {
            Navigator.pop(context);
            ref.read(ideaWishProvider.notifier).change(onAdded((slug: food.slug, name: food.name), wish));
          },
        ),
      ],
    );
  }
}
