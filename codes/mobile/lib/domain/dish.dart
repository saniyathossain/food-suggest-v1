import 'package:pathya/shared/reading.dart';

/// The bounds of a dish, the server's own (services/kitchen.rs).
const mostParts = 40;
const mostServings = 30;
const mostGrams = 5000;

const _mostDishes = 50;
const _startGrams = 100;

/// salt, spices and oil go in by the spoon
const _startGramsKitchen = 5;

int startGrams(String group) => group == 'kitchen' ? _startGramsKitchen : _startGrams;

/// One press on plus or minus: fine where little goes in, larger where much does.
int stepFor(int grams) => switch (grams) {
  < 30 => 1,
  < 200 => 10,
  _ => 25,
};

/// An ingredient and how much of it. Its name is kept too, so the list can be read without a connection.
class DishPart {
  const DishPart({required this.food, required this.name, required this.grams, this.form});

  factory DishPart.read(Object? json, String at) {
    final map = readObject(json, at);
    return DishPart(
      food: readText(map['food'], '$at.food'),
      name: readText(map['name'], '$at.name'),
      grams: readWhole(map['grams'], '$at.grams'),
      form: readMaybe(map['form'], (json) => readText(json, '$at.form')),
    );
  }

  final String food;
  final String name;
  final int grams;

  /// in which form it was weighed (raw, boiled…); null for its usual one
  final String? form;

  DishPart weighed(int grams) => DishPart(food: food, name: name, grams: grams, form: form);

  DishPart formed(String form) => DishPart(food: food, name: name, grams: grams, form: form);

  Map<String, Object?> toJson() => {'food': food, 'name': name, 'grams': grams, 'form': form};
}

/// A dish somebody puts together.
class Dish {
  const Dish({required this.id, this.name = '', this.servings = 2, this.method = '', this.kcal, this.parts = const []});

  factory Dish.read(Object? json, String at) {
    final map = readObject(json, at);
    return Dish(
      id: readText(map['id'], '$at.id'),
      name: readText(map['name'], '$at.name'),
      servings: readWhole(map['servings'], '$at.servings'),
      method: readText(map['method'], '$at.method'),
      kcal: readMaybe(map['kcal'], (json) => readWhole(json, '$at.kcal')),
      parts: readList(map['parts'], '$at.parts', DishPart.read),
    );
  }

  final String id;
  final String name;
  final int servings;
  final String method;

  /// of one serving when it was last counted, for the shelf
  final int? kcal;
  final List<DishPart> parts;

  bool get isBlank => parts.isEmpty && name.trim().isEmpty && method.trim().isEmpty;

  bool get isFull => parts.length >= mostParts;

  Dish changed({String? name, int? servings, String? method, int? kcal, List<DishPart>? parts}) => Dish(
    id: id,
    name: name ?? this.name,
    servings: servings ?? this.servings,
    method: method ?? this.method,
    kcal: kcal ?? this.kcal,
    parts: parts ?? this.parts,
  );

  Dish having(DishPart part) => parts.any((held) => held.food == part.food)
      ? changed(parts: [for (final held in parts) held.food == part.food ? part : held])
      : changed(parts: [...parts, part]);

  Dish without(String food) => changed(
    parts: [
      for (final held in parts)
        if (held.food != food) held,
    ],
  );

  /// what the server is asked: nothing of the name or the method
  Map<String, Object?> get ask => {
    'servings': servings,
    'parts': [
      for (final part in parts) {'food': part.food, 'form': part.form, 'grams': part.grams},
    ],
  };

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'servings': servings, 'method': method, 'kcal': kcal, 'parts': parts};
}

/// The dishes on this phone, one of them open. There is always an open one, if only an empty one.
class DishShelf {
  const DishShelf({required this.open, this.others = const []});

  factory DishShelf.read(Object? json, String at) {
    final map = readObject(json, at);
    return DishShelf(open: Dish.read(map['open'], '$at.open'), others: readList(map['others'], '$at.others', Dish.read));
  }

  final Dish open;
  final List<Dish> others;

  /// those worth showing: with something in them
  List<Dish> get filled => [if (!open.isBlank) open, ...others];

  DishShelf changed(Dish dish) => DishShelf(open: dish, others: others);

  /// Opens [dish], a kept or a new one, and puts the last one away unless nothing is in it.
  DishShelf opened(Dish dish) => DishShelf(
    open: dish,
    others: [
      for (final kept in filled)
        if (kept.id != dish.id) kept,
    ].take(_mostDishes - 1).toList(),
  );

  Map<String, Object?> toJson() => {'open': open, 'others': others};
}
