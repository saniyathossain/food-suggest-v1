import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/plate_chips.dart';
import 'package:pathya/domain/day_words.dart';
import 'package:pathya/domain/days.dart';
import 'package:pathya/domain/treat.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/charts/day_arc.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/settings.dart';

/// Today's meals on the sun's way, the next one with what is on its plate, and the treat day when there is one.
class DayPane extends ConsumerWidget {
  const DayPane({required this.plan, super.key});

  final PersonalPlanDto plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final now = ref.watch(minuteProvider);
    final meals = hoursOf(plan.plan);
    final next = nextOf(meals, now);
    final minutes = [for (final meal in meals) meal.minutes];
    final names = {for (final slot in ref.watch(startProvider).value?.mealSlots ?? const <MealSlotBriefDto>[]) slot.slug: slot.name};
    final hasTreat = ref.watch(settingsProvider.select((settings) => settings.hasTreatDay));
    final treat = hasTreat ? treatLine(translate, plan.treat, names) : null;
    final plate = plan.plan.meals.where((meal) => meal.slug == next?.$1.slug).firstOrNull;
    return Pane(
      title: translate('dash.schedule'),
      glyph: Glyphs.clock,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (meals.isEmpty) Text(translate('fastTimes.pickLead'), style: Look.of(context).small),
          if (DayArc.canDraw(minutes)) ...[
            ExcludeSemantics(
              child: DayArc(meals: minutes, now: now.hour * 60 + now.minute),
            ),
            const SizedBox(height: Space.sm),
          ],
          for (final meal in meals)
            _MealRow(meal: meal, isPassed: meal.minutes < now.hour * 60 + now.minute && meal != next?.$1, wait: meal == next?.$1 ? next!.$2 : null),
          if (plate != null && plate.items.isNotEmpty) ...[const SizedBox(height: Space.sm), PlateChips(items: plate.items)],
          if (treat != null) ...[const SizedBox(height: Space.lg), SignedWords(glyph: Glyphs.treat, words: treat)],
        ],
      ),
    );
  }
}

class _MealRow extends ConsumerWidget {
  const _MealRow({required this.meal, required this.isPassed, required this.wait});

  final MealHour meal;
  final bool isPassed;

  /// in how many minutes, for the next one
  final int? wait;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final isNext = wait != null;
    final ink = isPassed ? palette.mutedForeground : palette.foreground;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          spacing: 10,
          children: [
            Glyph(mealGlyphs[meal.slug] ?? mealGlyphs['']!, size: 19, color: isNext ? palette.primary : ink, growsWithText: true),
            Expanded(
              child: Ends(
                start: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(meal.name, style: (isNext ? look.strong : look.body).copyWith(color: ink)),
                    if (isNext)
                      Text(
                        '${translate('dash.next')} · ${waitWords(translate, wait!, isBangla: look.language.isBangla)}',
                        style: look.small.copyWith(color: palette.primary),
                      ),
                  ],
                ),
                end: Text(
                  clock(meal.time, isBangla: look.language.isBangla),
                  style: look.small.copyWith(color: ink),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
