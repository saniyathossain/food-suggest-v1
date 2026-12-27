import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/meals/day_sums.dart';
import 'package:pathya/app/meals/meals_page.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/meal_log.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/shelf.dart';
import 'package:pathya/state/waiting.dart';

/// Today's energy in one line, and the way to write down a meal.
class MealsTodayPane extends ConsumerWidget {
  const MealsTodayPane({required this.person, super.key});

  final int person;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final asked = (person: person, day: ref.watch(todayProvider));
    final log = ref.watch(dayLogProvider(asked)).shown;
    final foods = ref.watch(loggedFoodsProvider(asked));
    return Pane(
      title: translate('planner.title'),
      glyph: Glyphs.list,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.lg,
        children: [
          if (log != null && foods.isNotEmpty)
            EnergyOfDay(log: log, foods: foods)
          else if (log != null)
            Text(translate('app.meals.none'), style: look.small.copyWith(color: look.palette.mutedForeground)),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: WordKey(
              words: translate('app.meals.open'),
              glyph: Glyphs.meals,
              kind: KeyKind.soft,
              onPressed: () => openPage(context, MealsPage(person: person)),
            ),
          ),
        ],
      ),
    );
  }
}
