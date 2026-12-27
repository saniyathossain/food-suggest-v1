import 'package:pathya/domain/eaten.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/shared/reading.dart';

/// A change to the meal log that the server may not know yet. Every change goes through here, also with a good connection: there is one way to
/// save a meal, and it never loses one.
sealed class Waiting {
  const Waiting({required this.key, required this.person, required this.day, required this.name});

  /// what the server knows it by, so that a change sent twice is made once
  final String key;
  final int person;
  final String day;

  /// the food, to say which one it was about
  final String name;

  /// the server has it, but the page has not been read again since
  bool get isSent;

  Map<String, Object?> toJson();

  static Waiting read(Object? json, String at) {
    final map = readObject(json, at);
    final (key, person, day, name) = (
      readText(map['key'], '$at.key'),
      readWhole(map['person'], '$at.person'),
      readText(map['day'], '$at.day'),
      readText(map['name'], '$at.name'),
    );
    if (map['removes'] case final Object entry) {
      return WaitingRemoval(
        key: key,
        person: person,
        day: day,
        name: name,
        entry: readWhole(entry, '$at.removes'),
        isDish: map['is_dish'] == true,
        isSent: readSwitch(map['sent'], '$at.sent'),
      );
    }
    if (map['dish'] case final Object dish) {
      return WaitingDish(
        key: key,
        person: person,
        day: day,
        what: Eaten.read(dish, '$at.dish'),
        meal: MealTime.read(map['meal'], '$at.meal'),
        share: readNumber(map['share'], '$at.share'),
        entry: readMaybe(map['entry'], (json) => readWhole(json, '$at.entry')),
      );
    }
    return WaitingMeal(
      key: key,
      person: person,
      day: day,
      name: name,
      food: readText(map['food'], '$at.food'),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      meal: MealTime.read(map['meal'], '$at.meal'),
      grams: readWhole(map['grams'], '$at.grams'),
      kcal: readMaybe(map['kcal'], (json) => readNumber(json, '$at.kcal')),
      entry: readMaybe(map['entry'], (json) => readWhole(json, '$at.entry')),
    );
  }
}

/// Something that was eaten, to be written down.
sealed class WaitingEntry extends Waiting {
  const WaitingEntry({required super.key, required super.person, required super.day, required super.name, required this.meal, this.entry});

  final MealTime meal;

  /// what the server calls it, once it has it
  final int? entry;

  @override
  bool get isSent => entry != null;

  WaitingEntry sentAs(int entry);
}

class WaitingMeal extends WaitingEntry {
  const WaitingMeal({
    required super.key,
    required super.person,
    required super.day,
    required super.name,
    required this.food,
    required super.meal,
    required this.grams,
    this.image,
    this.kcal,
    super.entry,
  });

  /// the food's slug
  final String food;
  final int grams;
  final String? image;

  /// of this portion
  final num? kcal;

  @override
  WaitingMeal sentAs(int entry) =>
      WaitingMeal(key: key, person: person, day: day, name: name, food: food, meal: meal, grams: grams, image: image, kcal: kcal, entry: entry);

  @override
  Map<String, Object?> toJson() => {
    'key': key,
    'person': person,
    'day': day,
    'name': name,
    'food': food,
    'image': image,
    'meal': meal.wire,
    'grams': grams,
    'kcal': kcal,
    'entry': entry,
  };
}

/// A share of a dish: a recipe of ours or one's own.
class WaitingDish extends WaitingEntry {
  WaitingDish({required super.key, required super.person, required super.day, required super.meal, required this.what, required this.share, super.entry})
    : super(name: what.title);

  final Eaten what;

  /// how many servings
  final num share;

  num? get kcal => what.kcal == null ? null : what.kcal! * share;

  @override
  WaitingDish sentAs(int entry) => WaitingDish(key: key, person: person, day: day, meal: meal, what: what, share: share, entry: entry);

  @override
  Map<String, Object?> toJson() => {
    'key': key,
    'person': person,
    'day': day,
    'name': name,
    'dish': what.toJson(),
    'meal': meal.wire,
    'share': share,
    'entry': entry,
  };
}

class WaitingRemoval extends Waiting {
  const WaitingRemoval({
    required super.key,
    required super.person,
    required super.day,
    required super.name,
    required this.entry,
    this.isDish = false,
    this.isSent = false,
  });

  final int entry;

  /// a dish and a food may have the same number
  final bool isDish;

  @override
  final bool isSent;

  WaitingRemoval sent() => WaitingRemoval(key: key, person: person, day: day, name: name, entry: entry, isDish: isDish, isSent: true);

  @override
  Map<String, Object?> toJson() => {'key': key, 'person': person, 'day': day, 'name': name, 'removes': entry, 'is_dish': isDish, 'sent': isSent};
}

/// One food or dish of a day as the page shows it, wherever it is known from.
class LoggedFood {
  const LoggedFood({
    required this.key,
    required this.food,
    required this.name,
    required this.meal,
    this.grams = 0,
    this.share,
    this.recipe,
    this.image,
    this.kcal,
    this.entry,
  });

  final String key;

  /// the food's slug; empty for a dish
  final String food;
  final String name;
  final MealTime meal;
  final num grams;

  /// how many servings of a dish; null for a food
  final num? share;

  /// the slug of a recipe of ours
  final String? recipe;
  final String? image;
  final num? kcal;

  /// null while only this phone knows it
  final int? entry;

  bool get isDish => share != null;

  bool get isWaiting => entry == null;
}

/// The foods of a day: what the server told, without what was removed here, and with what waits. [log] is null when the day has never been read.
List<LoggedFood> foodsOf(DayLogDto? log, Iterable<Waiting> changes) {
  final removed = {for (final change in changes.whereType<WaitingRemoval>()) (change.isDish, change.entry)};
  final told = [
    for (final entry in log?.entries ?? const <MealEntryDto>[])
      LoggedFood(
        key: 'entry ${entry.id}',
        food: entry.food,
        name: entry.name,
        meal: entry.meal,
        grams: entry.grams,
        image: entry.image,
        kcal: entry.nutrients.kcal,
        entry: entry.id.toInt(),
      ),
    for (final dish in log?.dishes ?? const <DishMealDto>[])
      LoggedFood(
        key: 'dish ${dish.id}',
        food: '',
        name: dish.name,
        meal: dish.meal,
        share: dish.eaten,
        recipe: dish.recipe,
        image: dish.image,
        kcal: dish.nutrients.kcal,
        entry: dish.id.toInt(),
      ),
  ];
  final known = {for (final food in told) (food.isDish, food.entry), ...removed};
  return [
    for (final food in told)
      if (!removed.contains((food.isDish, food.entry))) food,
    for (final change in changes.whereType<WaitingEntry>())
      if (change.entry == null || !known.contains((change is WaitingDish, change.entry))) _logged(change),
  ];
}

LoggedFood _logged(WaitingEntry change) => switch (change) {
  WaitingMeal() => LoggedFood(
    key: change.key,
    food: change.food,
    name: change.name,
    meal: change.meal,
    grams: change.grams,
    image: change.image,
    kcal: change.kcal,
    entry: change.entry,
  ),
  WaitingDish() => LoggedFood(
    key: change.key,
    food: '',
    name: change.name,
    meal: change.meal,
    share: change.share,
    recipe: change.what.recipe,
    image: change.what.image,
    kcal: change.kcal,
    entry: change.entry,
  ),
};

num kcalOf(Iterable<LoggedFood> foods) => foods.fold(0, (sum, food) => sum + (food.kcal ?? 0));
