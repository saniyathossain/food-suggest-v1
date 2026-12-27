import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/food_tile.dart';
import 'package:pathya/app/meals/add_food_page.dart';
import 'package:pathya/app/meals/day_sums.dart';
import 'package:pathya/app/meals/meal_pane.dart';
import 'package:pathya/app/meals/week_rail.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/day_words.dart';
import 'package:pathya/domain/days.dart';
import 'package:pathya/domain/portions.dart';
import 'package:pathya/domain/waiting.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/picks.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/meal_log.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/shelf.dart';
import 'package:pathya/state/waiting.dart';

/// What somebody ate on one day, meal by meal, beside what a day may hold. Food can be added and removed without a connection too.
class MealsPage extends ConsumerStatefulWidget {
  const MealsPage({required this.person, super.key});

  final int person;

  @override
  ConsumerState<MealsPage> createState() => _MealsPageState();
}

class _MealsPageState extends ConsumerState<MealsPage> {
  late int _person = widget.person;

  /// 0 is today, 1 tomorrow
  int _shift = 0;
  bool _wantsAll = false;

  void _go(int shift) => setState(() {
    _shift = shift;
    _wantsAll = false;
  });

  @override
  Widget build(BuildContext context) {
    final translate = ref.watch(translateProvider);
    final day = shifted(ref.watch(todayProvider), _shift);
    final asked = (person: _person, day: day);
    final found = ref.watch(dayLogProvider(asked));
    final hasWeek = ref.watch(sessionProvider.select((session) => session?.has(FeatureKey.chartsPack) ?? false));
    final people = ref.watch(peopleProvider).shown ?? const <PersonDto>[];
    return SubPage(
      screen: AppScreen.log,
      title: translate('planner.title'),
      onRefresh: () => ref
          .read(shelfProvider)
          .afresh(() => Future.wait([ref.refresh(dayLogProvider(asked).future), if (hasWeek) ref.refresh(weeksProvider(_person).future)])),
      slivers: [
        SliverList.list(
          children: [
            if (people.length > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.sm),
                child: Picks(
                  options: {for (final person in people) person.id.toInt(): person.name},
                  chosen: {_person},
                  onPressed: (person) => setState(() => _person = person),
                ),
              ),
            _DayBar(day: day, shift: _shift, onShifted: _go),
            if (hasWeek) WeekRail(person: _person, shift: _shift, onShifted: _go),
          ],
        ),
        switch (found) {
          AsyncValue(shown: null, isLoading: true) => SliverToBoxAdapter(
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height,
              child: Bones(shapes: _shapes, label: translate('common.loading')),
            ),
          ),
          AsyncValue(shown: null, :final error) when error is! ApiError || !error.isOffline => SliverFillRemaining(
            hasScrollBody: false,
            child: Failed(error: error, onRetry: () => ref.invalidate(dayLogProvider(asked))),
          ),
          _ => SliverList.list(children: _panes(asked, found.shown)),
        },
      ],
    );
  }

  List<Widget> _panes(LogDay asked, DayLogDto? log) {
    final translate = ref.watch(translateProvider);
    final foods = ref.watch(loggedFoodsProvider(asked));
    final plan = ref.watch(planOfProvider(_person)).shown?.plan;
    final isFast = plan?.mode?.kind == DietModeKind.religiousFast;
    final shown = mealsShown(foods, isFast: isFast, wantsAll: _wantsAll);
    final unsent = foods.where((food) => food.isWaiting).length;
    final goal = log?.meters.where((meter) => meter.key == MeterKey.kcal).firstOrNull?.target;
    final advised = plan == null || goal == null
        ? const <FoodSearchDto>[]
        : suggestionsFor(ref.watch(foodsProvider((words: '', group: ''))).shown ?? const [], plan.foods, foods, goal - kcalOf(foods)).take(10).toList();
    return [
      if (log == null) _Line(glyph: Glyphs.lost, words: translate('app.meals.unknown')),
      if (unsent > 0) _Line(glyph: Glyphs.clock, words: translate('app.meals.waitingNote', {'n': unsent})),
      if (log != null) DaySums(log: log, foods: foods),
      for (final meal in shown)
        MealPane(
          meal: meal,
          foods: [
            for (final food in foods)
              if (food.meal == meal) food,
          ],
          onAdd: () => _add(asked, meal),
          onRemove: (food) => _remove(asked, food),
        ),
      if (shown.length < 6)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          child: WordKey(
            words: translate(isFast ? 'planner.notFasting' : 'planner.alsoFasting'),
            glyph: Glyphs.meals,
            kind: KeyKind.soft,
            onPressed: () => setState(() => _wantsAll = true),
          ),
        ),
      if (advised.isNotEmpty) ...[
        PartTitle(translate('planner.suggest'), glyph: Glyphs.idea),
        FoodRail(
          foods: [for (final food in advised) briefOf(food)],
          onPressed: (_, brief) => _add(asked, null, advised.firstWhere((food) => food.slug == brief.slug)),
        ),
      ],
      if (log != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.lg, Space.xl, Space.lg, 0),
          child: Text(log.note, style: Look.of(context).small.copyWith(color: Look.of(context).palette.mutedForeground)),
        ),
    ];
  }

  void _add(LogDay asked, MealTime? meal, [FoodSearchDto? food]) {
    final isFast = ref.read(planOfProvider(asked.person)).shown?.plan.mode?.kind == DietModeKind.religiousFast;
    openPage(
      context,
      AddFoodPage(
        asked: asked,
        meal: meal ?? mealAt(ref.read(minuteProvider).hour, isFast: isFast),
        food: food,
      ),
    );
  }

  Future<void> _remove(LogDay asked, LoggedFood food) async {
    if (await asksToRemove(context, ref.read(translateProvider), food.name) && mounted) {
      await ref.read(waitingProvider.notifier).remove(food, person: asked.person, day: asked.day);
    }
  }

  static Iterable<RRect> _shapes(Size size) sync* {
    final width = size.width - Space.lg * 2;
    yield bone(Space.lg, 0, width, 210, Corner.pane);
    for (var top = 222.0; top < size.height; top += 112) {
      yield bone(Space.lg, top, width, 100, Corner.pane);
    }
  }
}

/// The day before, this day, the day after.
class _DayBar extends ConsumerWidget {
  const _DayBar({required this.day, required this.shift, required this.onShifted});

  final String day;
  final int shift;
  final ValueChanged<int> onShifted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final look = Look.of(context);
    Widget turn(String glyph, String label, {required int to, required bool isOpen}) => isOpen
        ? Press(
            label: label,
            onPressed: () => onShifted(to),
            child: Center(widthFactor: 1, heightFactor: 1, child: Glyph(glyph, color: look.palette.foreground)),
          )
        : const SizedBox.square(dimension: touchTarget);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.sm, 0, Space.sm, Space.md),
      child: Row(
        children: [
          turn(Glyphs.back, translate('planner.before'), to: shift - 1, isOpen: shift > -loggedBack),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                shift == 0 ? '${translate('planner.today')} · ${dayAndMonth(translate, day)}' : fullDay(translate, day),
                textAlign: TextAlign.center,
                style: look.strong,
              ),
            ),
          ),
          turn(Glyphs.next, translate('planner.after'), to: shift + 1, isOpen: shift < 1),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.glyph, required this.words});

  final String glyph;
  final String words;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.md),
    child: SignedWords(glyph: glyph, words: words),
  );
}
