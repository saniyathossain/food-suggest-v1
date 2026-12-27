import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/condition/condition_page.dart';
import 'package:pathya/app/condition/conditions_page.dart';
import 'package:pathya/app/condition_rows.dart';
import 'package:pathya/app/fasting/fast_times_page.dart';
import 'package:pathya/app/food_tile.dart';
import 'package:pathya/app/idea/idea_page.dart';
import 'package:pathya/app/maker/maker_page.dart';
import 'package:pathya/app/medicines/medicines_page.dart';
import 'package:pathya/app/picture.dart';
import 'package:pathya/app/read/posts_page.dart';
import 'package:pathya/app/recipe/recipe_card.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/search.dart';
import 'package:pathya/domain/words.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/search.dart';
import 'package:pathya/state/tab.dart';

const double hitSign = 40;

/// What the panel can find, in the order of its groups.
enum HitKind {
  page('app.find.go'),
  condition('nav.conditions'),
  food('nav.foods'),
  recipe('nav.recipes');

  const HitKind(this.word);

  /// the name of the group
  final String word;
}

/// One thing found: how it looks in a row and what a press on it does. [open] gets the context of the page under the panel.
class Hit {
  const Hit({required this.kind, required this.name, required this.sign, required this.open, this.note = ''});

  final HitKind kind;
  final String name;
  final String note;
  final Widget sign;
  final void Function(BuildContext context) open;
}

/// At most this many of each kind: the panel answers, the pages list.
const _most = {HitKind.page: 4, HitKind.condition: 4, HitKind.food: 8, HitKind.recipe: 5};

/// Everything for the typed words by kind, the closest first. Nothing typed gives the pages one may want to go to.
Map<HitKind, List<Hit>> hitsOf(WidgetRef ref, String words, {required List<FoodSearchDto> foods}) {
  final translate = ref.watch(translateProvider);
  final pages = _pagesOf(ref, translate);
  if (words.isEmpty) return {HitKind.page: pages};
  final groups = ref.watch(groupNamesProvider);
  final found = {
    HitKind.page: closest(pages, words, nameOf: (page) => page.name),
    HitKind.condition: [for (final condition in ref.watch(foundConditionsProvider(words)).take(_most[HitKind.condition]!)) _condition(condition)],
    HitKind.food: [
      for (final food in foods.take(_most[HitKind.food]!)) _food(food, groups[food.category] ?? '', translate, isBangla: ref.watch(languageProvider).isBangla),
    ],
    HitKind.recipe: [
      for (final recipe in ref.watch(foundRecipesProvider(words)).take(_most[HitKind.recipe]!))
        _recipe(recipe, translate, isBangla: ref.watch(languageProvider).isBangla),
    ],
  };
  return {
    for (final MapEntry(key: kind, value: hits) in found.entries)
      if (hits.isNotEmpty) kind: hits.take(_most[kind]!).toList(),
  };
}

/// The one a press on "search" opens: the closest of all, the earlier group where two are as close.
Hit? bestOf(Map<HitKind, List<Hit>> hits, String words) {
  if (words.isEmpty) return null;
  Hit? best;
  for (final group in hits.values) {
    if (best == null || rankOf(group.first.name, words) < rankOf(best.name, words)) best = group.first;
  }
  return best;
}

List<Hit> _pagesOf(WidgetRef ref, Translate translate) {
  Hit page(String name, String glyph, void Function(BuildContext context) open) => Hit(
    kind: HitKind.page,
    name: translate(name),
    sign: _PageSign(glyph: glyph),
    open: open,
  );
  void Function(BuildContext) tab(AppTab tab) => (context) {
    ref.read(tabProvider.notifier).open(tab);
    Navigator.of(context).popUntil((page) => page.isFirst);
  };
  return [
    page('nav.plan', Glyphs.plan, tab(AppTab.plan)),
    page('nav.foods', Glyphs.foods, tab(AppTab.foods)),
    page('nav.recipes', Glyphs.recipes, tab(AppTab.recipes)),
    page('idea.title', Glyphs.idea, (context) => openPage(context, const IdeaPage())),
    page('maker.title', Glyphs.pot, (context) => openPage(context, const MakerPage())),
    page('library.title', Glyphs.pill, (context) => openPage(context, const MedicinesPage())),
    page('nav.conditions', Glyphs.health, (context) => openPage(context, const ConditionsPage())),
    page('fastTimes.title', Glyphs.moon, (context) => openPage(context, const FastTimesPage())),
    page('blog.title', Glyphs.source, (context) => openPage(context, const PostsPage())),
  ];
}

Hit _condition(ConditionSummaryDto condition) => Hit(
  kind: HitKind.condition,
  name: condition.name,
  sign: ConditionSign(icon: condition.icon, color: condition.color),
  open: (context) => openPage(context, ConditionPage(condition: condition)),
);

Hit _food(FoodSearchDto food, String group, Translate translate, {required bool isBangla}) => Hit(
  kind: HitKind.food,
  name: food.name,
  note: switch (food.macros?.kcal) {
    null => group,
    final kcal => '$group · ${digits('${kcal.round()}', isBangla: isBangla)} ${translate('food.kcal')}',
  },
  sign: FoodThumb(food: briefOf(food), size: hitSign, corner: Corner.md),
  open: (context) => openFood(context, briefOf(food)),
);

Hit _recipe(RecipeCardDto recipe, Translate translate, {required bool isBangla}) => Hit(
  kind: HitKind.recipe,
  name: recipe.title,
  note: '${translate('recipes.kinds.${recipe.kind.wire}')} · ${digits('${recipe.minutes}', isBangla: isBangla)} ${translate('recipes.minutes')}',
  sign: ClipRRect(
    borderRadius: BorderRadius.circular(Corner.md),
    child: SizedBox.square(
      dimension: hitSign,
      child: Picture(path: recipe.image, group: 'kitchen', signSize: 20),
    ),
  ),
  open: (context) => openRecipe(context, recipeBriefOf(recipe)),
);

class _PageSign extends StatelessWidget {
  const _PageSign({required this.glyph});

  final String glyph;

  @override
  Widget build(BuildContext context) {
    final palette = Look.of(context).palette;
    return DecoratedBox(
      decoration: BoxDecoration(color: palette.primarySoft, borderRadius: BorderRadius.circular(Corner.md)),
      child: SizedBox.square(
        dimension: hitSign,
        child: Center(child: Glyph(glyph, size: 21, color: palette.primary)),
      ),
    );
  }
}
