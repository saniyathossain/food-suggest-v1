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
        isSent: readSwitch(map['sent'], '$at.sent'),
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

class WaitingMeal extends Waiting {
  const WaitingMeal({
    required super.key,
    required super.person,
    required super.day,
    required super.name,
    required this.food,
    required this.meal,
    required this.grams,
    this.image,
    this.kcal,
    this.entry,
  });

  /// the food's slug
  final String food;
  final MealTime meal;
  final int grams;
  final String? image;

  /// of this portion
  final num? kcal;

  /// what the server calls it, once it has it
  final int? entry;

  @override
  bool get isSent => entry != null;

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

class WaitingRemoval extends Waiting {
  const WaitingRemoval({required super.key, required super.person, required super.day, required super.name, required this.entry, this.isSent = false});

  final int entry;

  @override
  final bool isSent;

  WaitingRemoval sent() => WaitingRemoval(key: key, person: person, day: day, name: name, entry: entry, isSent: true);

  @override
  Map<String, Object?> toJson() => {'key': key, 'person': person, 'day': day, 'name': name, 'removes': entry, 'sent': isSent};
}

/// One food of a day as the page shows it, wherever it is known from.
class LoggedFood {
  const LoggedFood({required this.key, required this.food, required this.name, required this.meal, required this.grams, this.image, this.kcal, this.entry});

  final String key;
  final String food;
  final String name;
  final MealTime meal;
  final num grams;
  final String? image;
  final num? kcal;

  /// null while only this phone knows it
  final int? entry;

  bool get isWaiting => entry == null;
}

/// The foods of a day: what the server told, without what was removed here, and with what waits. [log] is null when the day has never been read.
List<LoggedFood> foodsOf(DayLogDto? log, Iterable<Waiting> changes) {
  final removed = {for (final change in changes.whereType<WaitingRemoval>()) change.entry};
  final told = {for (final entry in log?.entries ?? const <MealEntryDto>[]) entry.id.toInt()};
  return [
    for (final entry in log?.entries ?? const <MealEntryDto>[])
      if (!removed.contains(entry.id.toInt()))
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
    for (final change in changes.whereType<WaitingMeal>())
      if (change.entry == null || !told.contains(change.entry) && !removed.contains(change.entry))
        LoggedFood(
          key: change.key,
          food: change.food,
          name: change.name,
          meal: change.meal,
          grams: change.grams,
          image: change.image,
          kcal: change.kcal,
          entry: change.entry,
        ),
  ];
}

num kcalOf(Iterable<LoggedFood> foods) => foods.fold(0, (sum, food) => sum + (food.kcal ?? 0));
