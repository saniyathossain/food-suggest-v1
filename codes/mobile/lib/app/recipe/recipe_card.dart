import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/picture.dart';
import 'package:pathya/app/recipe/recipe_page.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/kit/verdict_chip.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// The little a list knows of a recipe: enough to open its page with its name and picture already there.
typedef RecipeBrief = ({String slug, String title, String? image});

RecipeBrief recipeBriefOf(RecipeCardDto recipe) => (slug: recipe.slug, title: recipe.title, image: recipe.image);

void openRecipe(BuildContext context, RecipeBrief recipe) => openPage(context, RecipePage(recipe: recipe));

/// the shape of a dish's picture
const double dishShape = 16 / 10;

/// A dish: its picture, its name, how long and for how many, and how it suits the conditions, counted by verdict.
class RecipeCard extends ConsumerWidget {
  const RecipeCard({required this.recipe, super.key});

  final RecipeCardDto recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    String number(num value) => digits('$value', isBangla: look.language.isBangla);
    return Press(
      onPressed: () => openRecipe(context, recipeBriefOf(recipe)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(Corner.pane),
            child: AspectRatio(
              aspectRatio: dishShape,
              child: Picture(path: recipe.image, group: 'kitchen', signSize: 48),
            ),
          ),
          const SizedBox(height: Space.md),
          Text(recipe.title, style: look.title),
          const SizedBox(height: 2),
          Wrap(
            spacing: Space.md,
            runSpacing: 2,
            children: [
              SignedWords(glyph: Glyphs.clock, words: '${number(recipe.minutes)} ${translate('recipes.minutes')}'),
              Semantics(
                label: '${translate('recipes.serves')} ${number(recipe.servings)}',
                excludeSemantics: true,
                child: SignedWords(glyph: Glyphs.people, words: number(recipe.servings)),
              ),
              SignedWords(glyph: Glyphs.recipes, words: translate('recipes.difficulty.${recipe.difficulty.wire}')),
              if (recipe.kcal case final num kcal) SignedWords(glyph: Glyphs.energy, words: '${number(kcal.round())} ${translate('food.kcal')}'),
              if (recipe.hasVideo) SignedWords(glyph: Glyphs.video, words: translate('video.label')),
            ],
          ),
          const SizedBox(height: Space.sm),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final verdict in const [Verdict.recommended, Verdict.ok, Verdict.limit, Verdict.avoid])
                if (recipe.fit.where((fit) => fit.verdict == verdict).length case final int count when count > 0)
                  VerdictChip(verdict: verdict, words: '${translate('verdict.${verdict.wire}')} ${number(count)}'),
            ],
          ),
        ],
      ),
    );
  }
}
