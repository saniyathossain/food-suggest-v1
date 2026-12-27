import 'package:pathya/generated/dtos.dart';
import 'package:pathya/shared/reading.dart';

/// Servings on one plate; more is added a second time.
const shares = [0.5, 1, 1.5, 2];

/// The word for so many servings, or for their number when they have none of their own.
String shareWord(num share) => switch (share) {
  0.5 => 'eat.shares.half',
  1 => 'eat.shares.one',
  1.5 => 'eat.shares.oneAndHalf',
  _ => 'eat.servings',
};

/// A dish that can go into the meal log: a [recipe] of ours by its slug, or somebody's own by what went into it.
class Eaten {
  const Eaten({required this.title, this.recipe, this.dish, this.image, this.kcal});

  factory Eaten.recipe(RecipeDto recipe) => Eaten(title: recipe.title, recipe: recipe.slug, image: recipe.image, kcal: recipe.figures?.each.kcal);

  static Eaten read(Object? json, String at) {
    final map = readObject(json, at);
    return Eaten(
      title: readText(map['title'], '$at.title'),
      recipe: readMaybe(map['recipe'], (json) => readText(json, '$at.recipe')),
      dish: readMaybe(map['dish'], (json) => readObject(json, '$at.dish')),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      kcal: readMaybe(map['kcal'], (json) => readNumber(json, '$at.kcal')),
    );
  }

  final String title;
  final String? recipe;

  /// the question the server counts it by
  final Map<String, Object?>? dish;
  final String? image;

  /// of one serving, as far as this phone knows
  final num? kcal;

  /// what the server is told of it
  Map<String, Object?> get named => recipe == null ? {'name': title, 'dish': dish} : {'recipe': recipe};

  Map<String, Object?> toJson() => {'title': title, 'recipe': recipe, 'dish': dish, 'image': image, 'kcal': kcal};
}
