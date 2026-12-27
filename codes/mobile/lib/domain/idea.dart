import 'package:pathya/domain/dish.dart';
import 'package:pathya/domain/eaten.dart';
import 'package:pathya/generated/dtos.dart';

/// Of any list in the question, and the most people: the server's own bounds (services/ideas).
const mostNamed = 40;
const mostAtTable = 12;

/// So many dishes back are not offered again at once.
const _remembered = 6;

const ideaTimes = [15, 30, 45, 60];

/// What a dish is asked for. Kept in memory only, for it can tell an illness: it goes to the server in the body of the question and is not kept
/// there either.
class IdeaWish {
  const IdeaWish({
    this.mood,
    this.kind,
    this.minutes,
    this.servings = 2,
    this.conditions = const {},
    this.allergens = const {},
    this.without = const {},
    this.have = const {},
    this.isCheap = false,
    this.seed,
    this.seen = const [],
  });

  /// null is any
  final String? mood;
  final RecipeKind? kind;
  final int? minutes;
  final int servings;
  final Set<String> conditions;
  final Set<Allergen> allergens;

  /// foods by slug, with their names
  final Set<FoodName> without;
  final Set<FoodName> have;
  final bool isCheap;

  /// null until the first dish is asked for; the same seed and the same wish are the same dish
  final int? seed;
  final List<String> seen;

  bool get isAsked => seed != null;

  /// how many choices narrow the dishes, for the key that opens them
  int get choices =>
      [kind != null, minutes != null, isCheap].where((isSet) => isSet).length + conditions.length + allergens.length + without.length + have.length;

  IdeaWish changed({
    String? Function()? mood,
    RecipeKind? Function()? kind,
    int? Function()? minutes,
    int? servings,
    Set<String>? conditions,
    Set<Allergen>? allergens,
    Set<FoodName>? without,
    Set<FoodName>? have,
    bool? isCheap,
    int? seed,
    List<String>? seen,
  }) => IdeaWish(
    mood: mood == null ? this.mood : mood(),
    kind: kind == null ? this.kind : kind(),
    minutes: minutes == null ? this.minutes : minutes(),
    servings: servings ?? this.servings,
    conditions: conditions ?? this.conditions,
    allergens: allergens ?? this.allergens,
    without: without ?? this.without,
    have: have ?? this.have,
    isCheap: isCheap ?? this.isCheap,
    seed: seed ?? this.seed,
    seen: seen ?? this.seen,
  );

  /// Another dish: [last] is the one that stands there.
  IdeaWish rolled(int seed, {String? last}) {
    final before = [
      for (final pattern in seen)
        if (pattern != last) pattern,
      ?last,
    ];
    return changed(seed: seed, seen: before.sublist(before.length > _remembered ? before.length - _remembered : 0));
  }

  /// The mood, the seed and the people stay; every other choice goes.
  IdeaWish get bare => IdeaWish(mood: mood, servings: servings, seed: seed, seen: seen);

  IdeaAskDto get ask => IdeaAskDto(
    mood: mood,
    kind: kind,
    minutes: minutes,
    servings: servings,
    conditions: conditions.toList(),
    allergens: allergens.toList(),
    without: [for (final food in without) food.slug],
    have: [for (final food in have) food.slug],
    budget: isCheap ? Budget.low : null,
    seed: seed,
    seen: seen,
  );
}

typedef FoodName = ({String slug, String name});

/// The dish as the recipe maker keeps one.
Dish dishOf(IdeaDto idea, String id) {
  final names = {for (final part in idea.figures.parts) part.food: part.name};
  return Dish(
    id: id,
    name: idea.recipe.title,
    servings: idea.ask.servings.toInt(),
    method: idea.recipe.steps.join('\n'),
    parts: [for (final part in idea.ask.parts) DishPart(food: part.food, name: names[part.food] ?? part.food, grams: part.grams.toInt(), form: part.form)],
  );
}

/// The dish for the meal log: it is no recipe of ours, so it is told by what went into it.
Eaten eatenOf(IdeaDto idea) => Eaten(title: idea.recipe.title, dish: idea.ask.toJson(), kcal: idea.figures.each.kcal);
