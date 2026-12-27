import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/condition_rows.dart';
import 'package:pathya/app/food_row.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/recipe/recipe_card.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/search.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/kit/field.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/search.dart';
import 'package:pathya/state/shelf.dart';
import 'package:pathya/state/tab.dart';

/// The way to the search, in the shape of the field that waits there.
class SearchPill extends ConsumerWidget {
  const SearchPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    return Press(
      onPressed: () => openPage(context, const SearchPage()),
      child: DecoratedBox(
        decoration: BoxDecoration(color: look.palette.secondary, borderRadius: BorderRadius.circular(Corner.full)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 13),
          child: Row(
            spacing: 10,
            children: [
              Glyph(Glyphs.search, size: 20, color: look.palette.mutedForeground, growsWithText: true),
              Expanded(
                child: Text(ref.watch(translateProvider)('app.find.hint'), style: look.body.copyWith(color: look.palette.mutedForeground)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One field for conditions, foods and recipes. What is typed is not kept: it may say something about a person's health.
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final _typed = TextEditingController();
  String _words = '';
  Timer? _pause;

  static const _mostFoods = 12;
  static const _mostRecipes = 8;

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

  void _openFoods() {
    ref.read(foodFilterProvider.notifier)
      ..only()
      ..search(_words);
    ref.read(tabProvider.notifier).open(AppTab.foods);
    Navigator.of(context).popUntil((page) => page.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final translate = ref.watch(translateProvider);
    return SubPage(
      title: translate('spotlight.button'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          sliver: SliverToBoxAdapter(
            child: Field(
              controller: _typed,
              hint: translate('app.find.hint'),
              glyph: Glyphs.search,
              isFirst: true,
              clearLabel: translate('list.clearSearch'),
              onChanged: _onTyped,
            ),
          ),
        ),
        if (_words.length < leastLetters)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Said(glyph: Glyphs.search, words: translate('app.find.lead')),
          )
        else
          ..._found(context),
      ],
    );
  }

  List<Widget> _found(BuildContext context) {
    final translate = ref.watch(translateProvider);
    final conditions = ref.watch(foundConditionsProvider(_words));
    final recipes = ref.watch(foundRecipesProvider(_words));
    final asked = foundFoodsProvider(_words);
    final answer = ref.watch(asked);
    final foods = answer.shown;
    final hasNone = conditions.isEmpty && recipes.isEmpty;
    return [
      if (conditions.isNotEmpty) ...[SliverToBoxAdapter(child: PartTitle(translate('nav.conditions'))), ConditionRows(conditions: conditions)],
      if (foods == null && answer.isLoading)
        SliverToBoxAdapter(
          child: SizedBox(
            height: 400,
            child: Bones(shapes: _rows, label: translate('common.loading')),
          ),
        )
      else if (foods == null)
        SliverToBoxAdapter(
          child: Failed(error: answer.error, onRetry: () => ref.invalidate(asked)),
        )
      else if (foods.isEmpty && hasNone)
        SliverFillRemaining(
          hasScrollBody: false,
          child: Said(glyph: Glyphs.nothing, words: translate('spotlight.none')),
        )
      else if (foods.isNotEmpty) ...[
        SliverToBoxAdapter(child: PartTitle(translate('nav.foods'))),
        SliverList.separated(
          itemCount: foods.length < _mostFoods ? foods.length : _mostFoods,
          separatorBuilder: (_, _) => const Hairline(indent: wordsStart),
          itemBuilder: (_, index) => FoodRow(food: foods[index]),
        ),
        if (foods.length > _mostFoods)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, 0),
            sliver: SliverToBoxAdapter(
              child: WordKey(words: translate('app.find.all'), kind: KeyKind.soft, onPressed: _openFoods),
            ),
          ),
      ],
      if (recipes.isNotEmpty) ...[
        SliverToBoxAdapter(child: PartTitle(translate('nav.recipes'))),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          sliver: SliverList.separated(
            itemCount: recipes.length < _mostRecipes ? recipes.length : _mostRecipes,
            separatorBuilder: (_, _) => const SizedBox(height: Space.xl),
            itemBuilder: (_, index) => RecipeCard(recipe: recipes[index]),
          ),
        ),
      ],
    ];
  }

  static Iterable<RRect> _rows(Size size) sync* {
    for (var top = 40.0; top < size.height; top += 112) {
      yield bone(Space.lg, top, thumbSize, thumbSize, Corner.lg);
      yield bone(wordsStart, top + 4, size.width * 0.4, 15, Corner.sm);
      yield bone(wordsStart, top + 28, size.width * 0.5, 11, Corner.sm);
    }
  }
}
