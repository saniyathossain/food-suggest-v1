import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/server.dart';
import 'package:pathya/state/shelf.dart';

/// What the list of foods is narrowed to.
class FoodFilter {
  const FoodFilter({this.words = '', this.group = '', this.condition = ''});

  final String words;
  final String group;
  final String condition;

  bool get isOn => words.isNotEmpty || group.isNotEmpty || condition.isNotEmpty;
}

class FoodFilterKeeper extends Notifier<FoodFilter> {
  @override
  FoodFilter build() => const FoodFilter();

  void search(String words) => state = FoodFilter(words: words.trim(), group: state.group, condition: state.condition);

  void pickGroup(String group) => state = FoodFilter(words: state.words, group: group, condition: state.condition);

  /// from Today: one condition or one group, and nothing else
  void only({String condition = '', String group = ''}) => state = FoodFilter(condition: condition, group: group);

  void dropCondition() => state = FoodFilter(words: state.words, group: state.group);
}

final foodFilterProvider = NotifierProvider<FoodFilterKeeper, FoodFilter>(FoodFilterKeeper.new);

/// The foods the server finds for the words and the group, in its own order. The list of a group stays once it came, and is kept on the phone;
/// the answer to typed words goes when nobody looks at it.
final foodsProvider = FutureProvider.autoDispose.family<List<FoodSearchDto>, ({String words, String group})>((ref, asked) {
  final group = {if (asked.group.isNotEmpty) 'category': asked.group};
  if (asked.words.isEmpty) {
    ref.keepAlive();
    return kept(ref, '/foods', query: group, read: _readFoods);
  }
  final language = ref.watch(languageProvider);
  // the next letter is typed before the answer came: the server need not finish it
  final over = Completer<void>();
  ref.onDispose(over.complete);
  return ref.watch(apiProvider).get('/foods', language: language.name, query: {'q': asked.words, ...group}, read: _readFoods, until: over.future);
}, retry: (count, error) => null);

List<FoodSearchDto> _readFoods(Object? json, String at) => readList(json, at, FoodSearchDto.read);

/// everything about one food
final foodProvider = FutureProvider.autoDispose.family<FoodDetailDto, String>(
  (ref, slug) => kept(ref, '/foods/${Uri.encodeComponent(slug)}', read: FoodDetailDto.read),
  retry: (count, error) => null,
);

/// What every page starts from: the names of groups and conditions, and today's food.
final startProvider = FutureProvider<BootstrapDto>((ref) => kept(ref, '/bootstrap', read: BootstrapDto.read), retry: (count, error) => null);

final conditionNamesProvider = Provider<Map<String, String>>(
  (ref) => {for (final condition in ref.watch(startProvider).value?.conditions ?? const <ConditionSummaryDto>[]) condition.slug: condition.name},
);

final groupNamesProvider = Provider<Map<String, String>>(
  (ref) => {for (final group in ref.watch(startProvider).value?.categories ?? const <CategoryDto>[]) group.slug: group.name},
);

final seasonProvider = FutureProvider<List<FoodSearchDto>>(
  (ref) => kept(ref, '/foods', query: const {'season': 'now'}, read: _readFoods),
  retry: (count, error) => null,
);

final recipesProvider = FutureProvider<List<RecipeCardDto>>((ref) => kept(ref, '/recipes', read: _readRecipes), retry: (count, error) => null);

List<RecipeCardDto> _readRecipes(Object? json, String at) => readList(json, at, RecipeCardDto.read);
