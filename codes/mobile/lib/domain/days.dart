import 'package:pathya/generated/dtos.dart';

/// Days are written "2026-12-26" and hours "13:30", as the API writes them.

const loggedDays = 14;
const _dhaka = Duration(hours: 6);

/// The wall clock of Bangladesh, where the plan's meals are, whatever the phone is set to.
DateTime dhaka(DateTime at) => at.toUtc().add(_dhaka);

/// The real moment of an hour on that clock.
DateTime instantOf(DateTime inDhaka) => inDhaka.subtract(_dhaka);

String dayOf(DateTime at) => at.toIso8601String().substring(0, 10);

/// noon, so that no change of the clock moves the day
DateTime dateOf(String day) => DateTime.parse('${day}T12:00:00Z');

String shifted(String day, int by) => dayOf(dateOf(day).add(Duration(days: by)));

/// A whole number for a day, for choices that change once a day.
int numberOf(String day) => dateOf(day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;

int minutesOf(String time) {
  final [hour, ...rest] = time.split(':');
  return (int.tryParse(hour) ?? 0) * 60 + (rest.isEmpty ? 0 : int.tryParse(rest.first) ?? 0);
}

/// A meal of today with its hour.
class MealHour {
  const MealHour({required this.slug, required this.name, required this.time});

  final String slug;
  final String name;
  final String time;

  int get minutes => minutesOf(time);
}

/// Today's meals of a plan. A way of eating with meals of its own (suhoor and iftar, a 16:8 window) replaces the everyday ones; those of its meals
/// that have no hour yet are left out, never guessed.
List<MealHour> hoursOf(PlanDto plan) {
  final own = plan.mode?.slots ?? const <ModeSlotDto>[];
  if (own.isEmpty) return [for (final meal in plan.meals) MealHour(slug: meal.slug, name: meal.name, time: meal.time)];
  return [
    for (final slot in own)
      if (slot.time case final String time) MealHour(slug: slot.slug, name: slot.name, time: time),
  ];
}

/// The meal that comes next, and in how many minutes. After the last one it is tomorrow's first.
(MealHour, int)? nextOf(List<MealHour> meals, DateTime now) {
  if (meals.isEmpty) return null;
  final at = now.hour * 60 + now.minute;
  for (final meal in meals) {
    if (meal.minutes >= at) return (meal, meal.minutes - at);
  }
  return (meals.first, meals.first.minutes + 24 * 60 - at);
}

/// The whole minutes until a moment, the running one counted.
int minutesUntil(DateTime at, DateTime now) => (at.difference(now).inSeconds / 60).ceil();
