import 'package:pathya/generated/dtos.dart';
import 'package:pathya/shared/made_up.dart';
import 'package:pathya/shared/reading.dart';

/// The bounds of a dish, the server's own (services/kitchen.rs).
const mostParts = 40;
const mostServings = 30;
const mostGrams = 5000;

const mostDishes = 50;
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

/// A dish somebody puts together. One of an [account] is only here until the server has it as it stands, or while it is open.
class Dish {
  const Dish({required this.id, this.name = '', this.servings = 2, this.method = '', this.kcal, this.parts = const [], this.account, this.isSent = false});

  /// as the account has it
  factory Dish.kept(KeptDishDto kept, int account) => Dish(
    id: kept.key,
    name: kept.name,
    servings: kept.servings.toInt(),
    method: kept.method,
    kcal: kept.kcal?.toInt(),
    parts: [for (final part in kept.parts) DishPart(food: part.food, name: part.name, grams: part.grams.toInt(), form: part.form)],
    account: account,
    isSent: true,
  );

  factory Dish.read(Object? json, String at) {
    final map = readObject(json, at);
    return Dish(
      id: readText(map['id'], '$at.id'),
      name: readText(map['name'], '$at.name'),
      servings: readWhole(map['servings'], '$at.servings'),
      method: readText(map['method'], '$at.method'),
      kcal: readMaybe(map['kcal'], (json) => readWhole(json, '$at.kcal')),
      parts: readList(map['parts'], '$at.parts', DishPart.read),
      account: readMaybe(map['account'], (json) => readWhole(json, '$at.account')),
      isSent: map['sent'] == true,
    );
  }

  final String id;
  final String name;
  final int servings;
  final String method;

  /// of one serving when it was last counted, for the shelf
  final int? kcal;
  final List<DishPart> parts;

  /// whose it is; null for one that stays on this phone
  final int? account;

  /// the server has it exactly like this
  final bool isSent;

  bool get isUnsent => account != null && !isSent && !isBlank;

  bool get isBlank => parts.isEmpty && name.trim().isEmpty && method.trim().isEmpty;

  bool get isFull => parts.length >= mostParts;

  Dish changed({String? name, int? servings, String? method, int? kcal, List<DishPart>? parts}) => Dish(
    id: id,
    name: name ?? this.name,
    servings: servings ?? this.servings,
    method: method ?? this.method,
    kcal: kcal ?? this.kcal,
    parts: parts ?? this.parts,
    account: account,
    // its calories the server counts by itself
    isSent: isSent && name == null && servings == null && method == null && parts == null,
  );

  Dish owned(int? account, {bool isSent = false}) =>
      Dish(id: id, name: name, servings: servings, method: method, kcal: kcal, parts: parts, account: account, isSent: isSent);

  /// whether somebody reading it would find the same
  bool reads(Dish other) =>
      name == other.name &&
      servings == other.servings &&
      method == other.method &&
      '${[for (final part in parts) part.toJson()]}' == '${[for (final part in other.parts) part.toJson()]}';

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

  /// what the account is given
  Map<String, Object?> get whole => {...ask, 'name': name, 'method': method};

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'servings': servings,
    'method': method,
    'kcal': kcal,
    'parts': parts,
    'account': account,
    'sent': isSent,
  };
}

/// The dishes on this phone, one of them open. There is always an open one, if only an empty one.
class DishShelf {
  const DishShelf({required this.open, this.others = const [], this.gone = const {}});

  factory DishShelf.read(Object? json, String at) {
    final map = readObject(json, at);
    return DishShelf(
      open: readMaybe(map['open'], (json) => Dish.read(json, '$at.open')) ?? Dish(id: madeUpName()),
      others: readList(map['others'], '$at.others', Dish.read),
      gone: {...?readMaybe(map['gone'], (json) => readList(json, '$at.gone', readText))},
    );
  }

  final Dish open;
  final List<Dish> others;

  /// deleted here, and still to be deleted from the account
  final Set<String> gone;

  /// those worth showing: with something in them
  List<Dish> get filled => [if (!open.isBlank) open, ...others];

  /// how many changes the account does not have
  int get unsent => filled.where((dish) => dish.isUnsent).length + gone.length;

  DishShelf having({Dish? open, List<Dish>? others, Set<String>? gone}) =>
      DishShelf(open: open ?? this.open, others: others ?? this.others, gone: gone ?? this.gone);

  /// Puts [change] in the place of the dish [id], wherever it lies.
  DishShelf changing(String id, Dish Function(Dish dish) change) =>
      having(open: open.id == id ? change(open) : open, others: [for (final dish in others) dish.id == id ? change(dish) : dish]);

  /// Opens [dish], a kept or a new one, and puts the last one away unless nothing is in it or the account has it.
  DishShelf opened(Dish dish) => having(
    open: dish,
    others: [
      for (final kept in filled)
        if (kept.id != dish.id && !kept.isSent) kept,
    ].take(mostDishes - 1).toList(),
  );

  /// The account has [sent] now. What was changed on the way stays to be sent; only the open one is still needed here.
  DishShelf arrived(Dish sent) {
    final marked = changing(sent.id, (dish) => dish.reads(sent) ? dish.owned(dish.account, isSent: true) : dish);
    return marked.having(
      others: [
        for (final dish in marked.others)
          if (!dish.isSent) dish,
      ],
    );
  }

  /// Those of an account, or those of nobody. An open one that is not among them is left out.
  Map<String, Object?> partOf(int? account) => {
    'open': open.account == account && !open.isBlank ? open : null,
    'others': [
      for (final dish in others)
        if (dish.account == account) dish,
    ],
    if (account != null) 'gone': [...gone],
  };

  Map<String, Object?> toJson() => {
    'open': open,
    'others': others,
    'gone': [...gone],
  };
}
