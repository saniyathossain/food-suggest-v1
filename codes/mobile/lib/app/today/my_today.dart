import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/doctor_first.dart';
import 'package:pathya/app/fasting/fast_today_pane.dart';
import 'package:pathya/app/fineprint.dart';
import 'package:pathya/app/food_tile.dart';
import 'package:pathya/app/meals/meals_today_pane.dart';
import 'package:pathya/app/medicines/medicines_today_pane.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/plan_states.dart';
import 'package:pathya/app/spotlight/ways_in.dart';
import 'package:pathya/app/today/day_pane.dart';
import 'package:pathya/app/today/market_panes.dart';
import 'package:pathya/app/today/quick_ways.dart';
import 'package:pathya/app/today/readings_pane.dart';
import 'package:pathya/app/today/shape_pane.dart';
import 'package:pathya/app/today/water_pane.dart';
import 'package:pathya/app/today/week_pane.dart';
import 'package:pathya/domain/day_words.dart';
import 'package:pathya/domain/days.dart';
import 'package:pathya/domain/graphs.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/medicines.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/settings.dart';
import 'package:pathya/state/shelf.dart';
import 'package:pathya/state/tab.dart';

/// The day of the person signed in: the next meal, their two weeks, their plan and the market, more drawn than told.
class MyToday extends ConsumerWidget {
  const MyToday({super.key});

  Future<void> _refresh(WidgetRef ref, num? person) => ref
      .read(shelfProvider)
      .afresh(
        () => Future.wait([
          ref.refresh(ownPlanProvider.future),
          ref.refresh(peopleProvider.future),
          ref.refresh(foodsProvider((words: '', group: '')).future),
          if (person != null && ref.read(mayKeepMedicinesProvider)) ref.refresh(myMedicinesProvider(person.toInt()).future),
          if (person != null && _hasWeek(ref.read(sessionProvider))) ref.refresh(weeksProvider(person.toInt()).future),
        ]),
      );

  static bool _hasWeek(Session? session) => session != null && session.has(FeatureKey.mealLog) && session.has(FeatureKey.chartsPack);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final session = ref.watch(sessionProvider);
    final today = ref.watch(todayProvider);
    final found = ref.watch(ownPlanProvider);
    final plan = found.shown;
    return PageFrame(
      title: translate('dash.helloName', {'name': session?.me.name ?? ''}),
      note: fullDay(translate, today),
      onRefresh: () => _refresh(ref, plan?.profileId),
      slivers: [
        if (plan == null)
          NoPlan(error: found.isLoading ? null : found.error, onRetry: () => ref.invalidate(ownPlanProvider))
        else
          SliverList.list(children: _panes(ref, plan, today, session)),
      ],
    );
  }

  List<Widget> _panes(WidgetRef ref, PersonalPlanDto plan, String today, Session? session) {
    final hasGraphs = ref.watch(settingsProvider.select((settings) => settings.hasGraphs));
    final foods = plan.plan.foods;
    // the ones with a cut-out first: they sit on the page like the food of the day
    final pictured = foods.recommended.where((food) => food.cutout != null).toList();
    final good = someFor(pictured.length >= 8 ? pictured : foods.recommended, numberOf(today), 8, 0);
    return [
      const Padding(padding: EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.xs), child: SearchPill()),
      const QuickWays(),
      DayPane(plan: plan),
      const FastTodayPane(),
      if (session?.has(FeatureKey.mealLog) ?? false) MealsTodayPane(person: plan.profileId.toInt()),
      if (session?.has(FeatureKey.medicines) ?? false) MedicinesTodayPane(person: plan.profileId.toInt()),
      const WaterPane(),
      DoctorFirst(plan: plan, onOpen: () => ref.read(tabProvider.notifier).open(AppTab.plan)),
      if (hasGraphs && _hasWeek(session)) WeekPane(person: plan.profileId.toInt()),
      ShapePane(plan: plan),
      if (good.isNotEmpty) ...[
        PartTitle(ref.watch(translateProvider)('home.eatMore'), glyph: Glyphs.good),
        FoodRail(foods: [for (final food in good) (slug: food.slug, name: food.name, image: food.image, cutout: food.cutout, group: food.category)]),
        const SizedBox(height: Space.xl),
      ],
      if (hasGraphs) ...[LadderPane(plan: foods), const SeasonPane(), if (session?.has(FeatureKey.history) ?? false) ReadingsPane(person: plan.profileId)],
      const Fineprint(),
    ];
  }
}
