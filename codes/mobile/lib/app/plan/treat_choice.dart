import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/domain/day_words.dart';
import 'package:pathya/domain/treat.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/choices.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/pick_sheet.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/preferences.dart';

/// Which day, which meal, which favourite, and where this week's one is moved to.
class TreatChoice extends ConsumerWidget {
  const TreatChoice({required this.treat, required this.onChosen, required this.onMoved, super.key});

  final TreatDayDto treat;
  final ValueChanged<TreatDayInputDto> onChosen;
  final ValueChanged<String> onMoved;

  /// the week as Bangladesh counts it, from Saturday
  static const _week = [6, 0, 1, 2, 3, 4, 5];
  static const _meals = [TreatMeal.lunch, TreatMeal.evening, TreatMeal.dinner];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final names = {for (final meal in ref.watch(startProvider).value?.mealSlots ?? const <MealSlotBriefDto>[]) meal.slug: meal.name};
    final weekdays = translate('date.weekdays').split('|');
    final next = treat.next;
    final note = switch ((treat.restsUntil, next)) {
      (final String day, _) => translate('treat.rests', {'day': dayAndMonth(translate, day)}),
      (_, final TreatNextDto next) when next.day != next.regularDay => translate('treat.moved', {'day': dayAndMonth(translate, next.regularDay)}),
      _ => '',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Space.xs,
      children: [
        Choices(
          options: {for (final meal in _meals) meal: names[meal.wire] ?? meal.wire},
          chosen: treat.meal,
          onChosen: (meal) => onChosen(treatChoice(treat, meal: meal)),
        ),
        PickRow<int>(
          name: translate('treat.day'),
          options: {for (final day in _week) day: weekdays[day]},
          chosen: treat.weekday.toInt(),
          onChosen: (day) => onChosen(treatChoice(treat, weekday: day)),
        ),
        if (treat.plates.length > 1)
          PickRow(
            name: translate('treat.dish'),
            options: {for (final plate in treat.plates) plate.slug: plate.name},
            chosen: treat.plates.first.slug,
            onChosen: (dish) => onChosen(treatChoice(treat, dish: dish)),
          ),
        if (next != null && next.days.length > 1)
          PickRow(name: translate('treat.move'), options: {for (final day in next.days) day: fullDay(translate, day)}, chosen: next.day, onChosen: onMoved),
        if (note.isNotEmpty) Text(note, style: look.small.copyWith(color: look.palette.mutedForeground)),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: WordKey(
            words: translate('treat.turnOff'),
            glyph: Glyphs.close,
            kind: KeyKind.soft,
            onPressed: () => onChosen(treatChoice(treat, isOff: true)),
          ),
        ),
      ],
    );
  }
}
