import 'package:pathya/domain/day_words.dart';
import 'package:pathya/domain/words.dart';
import 'package:pathya/generated/dtos.dart';

/// "Friday 1 January, Lunch: Kacchi biryani", or null while there is no treat day to tell of. [meals] are the names of the meals.
String? treatLine(Translate translate, TreatDayDto? treat, Map<String, String> meals) {
  final next = treat?.next;
  final dish = treat?.plates.firstOrNull?.name ?? treat?.lighter.firstOrNull?.name;
  if (treat == null || next == null || dish == null) return null;
  return translate('treat.line', {
    'day': next.isToday ? translate('treat.today') : fullDay(translate, next.day),
    'meal': meals[treat.meal.wire] ?? '',
    'dish': dish,
  });
}

/// Whether the treat day runs: chosen, and the doctor asked by whoever has a reason to.
bool isTreatOpen(TreatDayDto treat) => !treat.needsBirthYear && treat.on && (treat.asked || treat.askFirst.isEmpty);

/// What the server is told when one thing is changed and the rest stays. [isOff] turns the treat day off.
TreatDayInputDto treatChoice(TreatDayDto treat, {num? weekday, TreatMeal? meal, String? dish, bool? asked, bool isOff = false}) =>
    TreatDayInputDto(weekday: isOff ? null : weekday ?? treat.weekday, meal: meal ?? treat.meal, dish: dish ?? treat.dish, asked: asked ?? treat.asked);

/// "Nobody has checked these for gout yet, so they are not offered: haleem." One reason that holds for all is named; several would only repeat
/// the same foods and conditions.
String uncheckedLine(Translate translate, List<TreatUncheckedDto> unchecked) {
  if (unchecked.isEmpty) return '';
  final foods = unchecked.map((food) => food.name).join(', ');
  final reasons = {for (final food in unchecked) food.conditions.join(', ')};
  return reasons.length == 1 ? translate('treat.uncheckedLead', {'list': reasons.single, 'foods': foods}) : translate('treat.uncheckedMany', {'foods': foods});
}
