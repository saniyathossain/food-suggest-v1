import 'package:pathya/domain/forms.dart';
import 'package:pathya/domain/waiting.dart';
import 'package:pathya/generated/dtos.dart';

/// The rules of the meal log, the same as on the web (pages/Planner.tsx).

/// grams people reach for first
const portions = [50, 100, 150, 200, 300];
const usualPortion = 100;

/// how many days back the log can be opened
const loggedBack = 30;

const _everyday = [MealTime.breakfast, MealTime.lunch, MealTime.snack, MealTime.dinner];
const _fasting = [MealTime.sehri, MealTime.iftar, MealTime.dinner];
const _inOrder = [MealTime.sehri, MealTime.breakfast, MealTime.lunch, MealTime.snack, MealTime.iftar, MealTime.dinner];

/// The meals a day shows: those usual for it, and any other in which something was logged or which was asked for.
List<MealTime> mealsShown(Iterable<LoggedFood> foods, {required bool isFast, required bool wantsAll}) {
  final used = {for (final food in foods) food.meal};
  final usual = isFast ? _fasting : _everyday;
  return [
    for (final meal in _inOrder)
      if (wantsAll || usual.contains(meal) || used.contains(meal)) meal,
  ];
}

/// The meal somebody most likely means at this hour.
MealTime mealAt(int hour, {required bool isFast}) => switch (hour) {
  < 5 when isFast => MealTime.sehri,
  < 11 when !isFast => MealTime.breakfast,
  < 16 when !isFast => MealTime.lunch,
  < 19 => isFast ? MealTime.iftar : MealTime.snack,
  _ => MealTime.dinner,
};

/// Null when it is no portion the server would take. Bangla digits are read too.
int? gramsIn(String written) {
  final grams = int.tryParse(latinDigits(written.trim()));
  return grams != null && grams >= 1 && grams <= 3000 ? grams : null;
}

num kcalIn(MacrosDto macros, int grams) => macros.kcal * grams / 100;

const _least = 60;

/// Foods the plan advises that are not eaten yet and still fit in the day.
List<FoodSearchDto> suggestionsFor(List<FoodSearchDto> foods, PlanFoodsDto plan, Iterable<LoggedFood> eaten, num left) {
  final advised = {for (final food in plan.recommended) food.slug};
  final gone = {for (final food in eaten) food.food};
  final room = left > _least ? left : _least;
  return [
    for (final food in foods)
      if (advised.contains(food.slug) && !gone.contains(food.slug) && (food.macros?.kcal ?? double.infinity) <= room) food,
  ];
}
