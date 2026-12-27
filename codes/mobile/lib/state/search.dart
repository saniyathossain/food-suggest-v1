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
    return _byName(await ref.watch(_allFoods.future), words);
  }
}, retry: (count, error) => null);

final _allFoods = foodsProvider((words: '', group: ''));

List<FoodSearchDto> _byName(List<FoodSearchDto> foods, String words) => closest(foods, words, nameOf: (food) => food.name, alsoOf: (food) => food.slug);

/// The foods whose name is on this phone, there at the letter; null while the list itself is still on its way.
final knownFoodsProvider = Provider.autoDispose.family<List<FoodSearchDto>?, String>((ref, words) {
  final all = ref.watch(_allFoods).value;
  return all == null ? null : _byName(all, words);
});

/// Every food by its slug, as far as the list has arrived.
final foodsBySlugProvider = Provider.autoDispose<Map<String, FoodSearchDto>>(
  (ref) => {for (final food in ref.watch(_allFoods).value ?? const <FoodSearchDto>[]) food.slug: food},
);

final foundConditionsProvider = Provider.autoDispose.family<List<ConditionSummaryDto>, String>(
  (ref, words) => closest(
    ref.watch(startProvider).value?.conditions ?? const <ConditionSummaryDto>[],
    words,
    nameOf: (condition) => condition.name,
    alsoOf: (condition) => condition.slug,
  ),
);

final foundRecipesProvider = Provider.autoDispose.family<List<RecipeCardDto>, String>(
  (ref, words) =>
      closest(ref.watch(recipesProvider).value ?? const <RecipeCardDto>[], words, nameOf: (recipe) => recipe.title, alsoOf: (recipe) => recipe.slug),
);
