import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/food_row.dart';
import 'package:pathya/app/food_tile.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/portions.dart';
import 'package:pathya/domain/waiting.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/kit/field.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/picks.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/made_up.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/meal_log.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/search.dart';
import 'package:pathya/state/shelf.dart';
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
  final _typed = TextEditingController();
  late FoodSearchDto? _food = widget.food;
  String _words = '';
  Timer? _pause;

  @override
  void dispose() {
    _pause?.cancel();
    _typed.dispose();
    super.dispose();
  }

  void _onTyped(String words) {
    _pause?.cancel();
    void search() => setState(() => _words = words.trim());
    if (words.isEmpty) return search();
    _pause = Timer(const Duration(milliseconds: 280), search);
  }

  @override
  Widget build(BuildContext context) {
    final translate = ref.watch(translateProvider);
    final food = _food;
    return SubPage(
      title: translate('planner.addFood'),
      slivers: food == null
          ? _list(context)
          : [
              SliverToBoxAdapter(
                child: _Portion(asked: widget.asked, meal: widget.meal, food: food, onOther: () => setState(() => _food = null)),
              ),
            ],
    );
  }

  List<Widget> _list(BuildContext context) {
    final translate = ref.watch(translateProvider);
    final asked = foundFoodsProvider(_words);
    final found = ref.watch(asked);
    // one without a figure for its energy cannot be counted
    final foods = found.shown?.where((food) => food.macros != null).toList();
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.sm),
        sliver: SliverToBoxAdapter(
          child: Field(
            controller: _typed,
            hint: translate('planner.search'),
            glyph: Glyphs.search,
            clearLabel: translate('list.clearSearch'),
            onChanged: _onTyped,
          ),
        ),
      ),
      if (foods == null && found.isLoading)
        SliverToBoxAdapter(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height,
            child: Bones(shapes: _rows, label: translate('common.loading')),
          ),
        )
      else if (foods == null)
        SliverFillRemaining(
          hasScrollBody: false,
          child: Failed(error: found.error, onRetry: () => ref.invalidate(asked)),
        )
      else if (foods.isEmpty)
        SliverFillRemaining(
          hasScrollBody: false,
          child: Said(glyph: Glyphs.nothing, words: translate('planner.noFood')),
        )
      else
        SliverList.separated(
          itemCount: foods.length,
          separatorBuilder: (_, _) => const Hairline(indent: Space.lg + FoodFacts.thumb + Space.md),
          itemBuilder: (_, index) => _Found(food: foods[index], onPressed: () => setState(() => _food = foods[index])),
        ),
    ];
  }

  static Iterable<RRect> _rows(Size size) sync* {
    for (var top = 10.0; top < size.height; top += 73) {
      yield bone(Space.lg, top, FoodFacts.thumb, FoodFacts.thumb, Corner.md);
      yield bone(wordsStart, top + 8, size.width * 0.4, 14, Corner.sm);
      yield bone(wordsStart, top + 31, size.width * 0.3, 11, Corner.sm);
    }
  }
}

class _Found extends ConsumerWidget {
  const _Found({required this.food, required this.onPressed});

  final FoodSearchDto food;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    return Press(
      onPressed: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.lg),
        child: FoodFacts(
          food: briefOf(food),
          children: [
            Text(
              '${digits('${food.macros!.kcal.round()}', isBangla: look.language.isBangla)} ${ref.watch(translateProvider)('foods.kcalPer')}',
              style: look.small.copyWith(color: look.palette.mutedForeground),
            ),
          ],
        ),
      ),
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
          WordKey(words: translate('planner.add'), isWide: true, onPressed: _add),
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
