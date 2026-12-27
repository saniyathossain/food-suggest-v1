import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/domain/search.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/state/catalog.dart';

/// The foods for typed words: the server knows their other names. Without a connection the names on this phone are looked through.
final foundFoodsProvider = FutureProvider.autoDispose.family<List<FoodSearchDto>, String>((ref, words) async {
  try {
    return await ref.watch(foodsProvider((words: words, group: '')).future);
  } on ApiError catch (error) {
    if (!error.isOffline || words.isEmpty) rethrow;
    final all = await ref.watch(foodsProvider((words: '', group: '')).future);
    return [
      for (final food in all)
        if (isAbout(food.name, words)) food,
    ];
  }
}, retry: (count, error) => null);

final foundConditionsProvider = Provider.autoDispose.family<List<ConditionSummaryDto>, String>(
  (ref, words) => [
    for (final condition in ref.watch(startProvider).value?.conditions ?? const <ConditionSummaryDto>[])
      if (isAbout('${condition.name} ${condition.slug}', words)) condition,
  ],
);

final foundRecipesProvider = Provider.autoDispose.family<List<RecipeCardDto>, String>(
  (ref, words) => [
    for (final recipe in ref.watch(recipesProvider).value ?? const <RecipeCardDto>[])
      if (isAbout('${recipe.title} ${recipe.slug}', words)) recipe,
  ],
);
