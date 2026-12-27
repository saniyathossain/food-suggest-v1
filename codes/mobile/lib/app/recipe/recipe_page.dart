import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/fineprint.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/picture.dart';
import 'package:pathya/app/recipe/fit_pane.dart';
import 'package:pathya/app/recipe/ingredients_pane.dart';
import 'package:pathya/app/recipe/recipe_card.dart';
import 'package:pathya/app/recipe/video_pane.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/links.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/points.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/library.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/shelf.dart';

/// One dish: what goes in, how it is made, and how it suits each condition. Its name and picture stand at once.
class RecipePage extends ConsumerWidget {
  const RecipePage({required this.recipe, super.key});

  final RecipeBrief recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final asked = recipeProvider(recipe.slug);
    final found = ref.watch(asked);
    final known = found.shown;
    final image = known?.image ?? recipe.image;
    return SubPage(
      title: known?.title ?? recipe.title,
      onRefresh: () => ref.read(shelfProvider).afresh(() => ref.refresh(asked.future)),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Corner.pane),
              child: AspectRatio(
                aspectRatio: dishShape,
                child: Picture(key: ValueKey(image), path: image, group: 'kitchen', signSize: 56),
              ),
            ),
          ),
        ),
        if (known != null)
          SliverList.list(
            children: [
              _Facts(recipe: known),
              if (videoAddress(known.videoUrl) case final Uri video) VideoPane(address: video, channel: known.videoChannel ?? ''),
              IngredientsPane(ingredients: known.ingredients),
              _Steps(steps: known.steps),
              if (known.tips.isNotEmpty) Pane(title: translate('recipes.tips'), child: Points(known.tips)),
              if (known.fit.isNotEmpty) FitPane(fits: known.fit),
              const Fineprint(),
            ],
          )
        else if (found.hasError && !found.isLoading)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Failed(error: found.error, onRetry: () => ref.invalidate(asked)),
          )
        else
          SliverToBoxAdapter(
            child: SizedBox(
              height: 640,
              child: Bones(shapes: _shapes, label: translate('common.loading')),
            ),
          ),
      ],
    );
  }

  static Iterable<RRect> _shapes(Size size) sync* {
    final width = size.width - Space.lg * 2;
    yield bone(Space.lg, 0, width * 0.7, 14, Corner.sm);
    yield bone(Space.lg, 30, width, 14, Corner.sm);
    yield bone(Space.lg, 54, width * 0.8, 14, Corner.sm);
    yield bone(Space.lg, 92, width, 300, Corner.pane);
    yield bone(Space.lg, 404, width, 230, Corner.pane);
  }
}

class _Facts extends ConsumerWidget {
  const _Facts({required this.recipe});

  final RecipeDto recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Space.md,
        children: [
          Wrap(
            spacing: Space.lg,
            runSpacing: Space.xs,
            children: [
              SignedWords(
                glyph: Glyphs.clock,
                // a drink or a salad is only prepared: "0 minutes of cooking" tells nobody anything
                words: recipe.cookMinutes == 0
                    ? '${translate('recipes.prep')} ${digits('${recipe.prepMinutes}', isBangla: look.language.isBangla)} ${translate('recipes.minutes')}'
                    : translate('recipes.prepCook', [recipe.prepMinutes, recipe.cookMinutes]),
              ),
              SignedWords(
                glyph: Glyphs.people,
                words: '${translate('recipes.serves')} ${digits('${recipe.servings}', isBangla: look.language.isBangla)}',
              ),
              if (recipe.difficulty != Difficulty.unknown) SignedWords(glyph: Glyphs.recipes, words: translate('recipes.difficulty.${recipe.difficulty.wire}')),
            ],
          ),
          Text(recipe.summary, style: look.body),
        ],
      ),
    );
  }
}

class _Steps extends ConsumerWidget {
  const _Steps({required this.steps});

  final List<String> steps;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    return Pane(
      title: translate('recipes.steps'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.lg,
        children: [
          for (final (at, step) in steps.indexed)
            MergeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Space.md,
                children: [
                  Semantics(
                    label: translate('recipes.stepOf', {'n': at + 1, 'm': steps.length}),
                    excludeSemantics: true,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minWidth: MediaQuery.textScalerOf(context).scale(20)),
                      child: Text(
                        digits('${at + 1}', isBangla: look.language.isBangla),
                        style: look.strong.copyWith(color: look.palette.primary, height: look.body.height),
                      ),
                    ),
                  ),
                  Expanded(child: Text(step, style: look.body)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
