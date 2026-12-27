import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/food_finder.dart';
import 'package:pathya/app/food_tile.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/portions.dart';
import 'package:pathya/domain/waiting.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/field.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/picks.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/made_up.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/meal_log.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/waiting.dart';

/// Adds a food to a day: first which one, then to which meal and how much of it.
class AddFoodPage extends ConsumerStatefulWidget {
  const AddFoodPage({required this.asked, required this.meal, this.food, super.key});

  final LogDay asked;
  final MealTime meal;

  /// chosen already, from the suggestions
  final FoodSearchDto? food;

  @override
  ConsumerState<AddFoodPage> createState() => _AddFoodPageState();
}

class _AddFoodPageState extends ConsumerState<AddFoodPage> {
  late FoodSearchDto? _food = widget.food;

  @override
  Widget build(BuildContext context) {
    final translate = ref.watch(translateProvider);
    final food = _food;
    return SubPage(
      title: translate('planner.addFood'),
      slivers: food == null
          ? [
              FoodFinder(
                hint: translate('planner.search'),
                // one without a figure for its energy cannot be counted
                isShown: (food) => food.macros != null,
                onChosen: (food) => setState(() => _food = food),
              ),
            ]
          : [
              SliverToBoxAdapter(
                child: _Portion(asked: widget.asked, meal: widget.meal, food: food, onOther: () => setState(() => _food = null)),
              ),
            ],
    );
  }
}

/// Which meal and how many grams, with what that brings.
class _Portion extends ConsumerStatefulWidget {
  const _Portion({required this.asked, required this.meal, required this.food, required this.onOther});

  final LogDay asked;
  final MealTime meal;
  final FoodSearchDto food;
  final VoidCallback onOther;

  @override
  ConsumerState<_Portion> createState() => _PortionState();
}

class _PortionState extends ConsumerState<_Portion> {
  late final _written = TextEditingController(text: digits('$usualPortion', isBangla: ref.read(languageProvider).isBangla));
  late MealTime _meal = widget.meal;
  bool _isWrong = false;

  @override
  void dispose() {
    _written.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final grams = gramsIn(_written.text);
    if (grams == null) return setState(() => _isWrong = true);
    final food = widget.food;
    final pages = Navigator.of(context);
    final macros = food.macros;
    final keeper = ref.read(waitingProvider.notifier);
    pages.pop();
    await keeper.add(
      WaitingMeal(
        key: madeUpName(),
        person: widget.asked.person,
        day: widget.asked.day,
        name: food.name,
        food: food.slug,
        image: food.image,
        meal: _meal,
        grams: grams,
        kcal: macros == null ? null : kcalIn(macros, grams),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final isBangla = look.language.isBangla;
    final translate = ref.watch(translateProvider);
    final grams = gramsIn(_written.text);
    final macros = widget.food.macros;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.lg,
        children: [
          FoodFacts(
            food: briefOf(widget.food),
            children: [
              if (macros != null && grams != null)
                Text('${digits('${kcalIn(macros, grams).round()}', isBangla: isBangla)} ${translate('food.kcal')}', style: look.body),
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: WordKey(words: translate('planner.change'), glyph: Glyphs.swap, kind: KeyKind.soft, onPressed: widget.onOther),
          ),
          _Choice(
            title: translate('app.meals.which'),
            child: Picks(
              options: {
                for (final meal in MealTime.values)
                  if (meal != MealTime.unknown) meal: translate('planner.meals.${meal.wire}'),
              },
              chosen: {_meal},
              onPressed: (meal) => setState(() => _meal = meal),
            ),
          ),
          _Choice(
            title: translate('planner.portion'),
            child: Picks(
              options: {
                for (final portion in portions) portion: translate('app.meals.grams', {'n': portion}),
              },
              chosen: {?grams},
              onPressed: (portion) => setState(() {
                _written.text = digits('$portion', isBangla: isBangla);
                _isWrong = false;
              }),
            ),
          ),
          Field(
            controller: _written,
            hint: translate('planner.portion'),
            error: _isWrong ? translate('app.meals.gramsNeeded') : '',
            keyboard: TextInputType.number,
            action: TextInputAction.done,
            onChanged: (_) => setState(() => _isWrong = false),
            onDone: (_) => _add(),
          ),
          WordKey(words: translate('planner.add'), glyph: Glyphs.add, isWide: true, onPressed: _add),
        ],
      ),
    );
  }
}

/// A question with its answers right under it.
class _Choice extends StatelessWidget {
  const _Choice({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(header: true, child: Text(title, style: Look.of(context).strong)),
      child,
    ],
  );
}
