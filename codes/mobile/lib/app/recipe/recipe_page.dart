import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/cook/cook_page.dart';
import 'package:pathya/app/eat/eat_key.dart';
import 'package:pathya/app/fineprint.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/picture.dart';
import 'package:pathya/app/recipe/fit_pane.dart';
import 'package:pathya/app/recipe/ingredients_pane.dart';
import 'package:pathya/app/recipe/recipe_card.dart';
import 'package:pathya/app/recipe/steps_pane.dart';
import 'package:pathya/app/recipe/time_band.dart';
import 'package:pathya/app/recipe/video_pane.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/serving_pane.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/eaten.dart';
import 'package:pathya/domain/links.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/points.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/cooking.dart';
import 'package:pathya/state/library.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/shelf.dart';

/// One dish: what goes in, how it is made, and how it suits each condition. Its name and picture stand at once.
class RecipePage extends ConsumerStatefulWidget {
  const RecipePage({required this.recipe, super.key});

  final RecipeBrief recipe;

  @override
  ConsumerState<RecipePage> createState() => _RecipePageState();
}

class _RecipePageState extends ConsumerState<RecipePage> {
  /// what stood here last: it stays while the amounts are counted for another number of people
  RecipeDto? _last;

  @override
  void initState() {
    super.initState();
    // never the words of another language
    ref.listenManual(languageProvider, (_, _) => _last = null);
  }

  /// The amounts for so many could not be fetched: back to those that stand there.
  void _onAnswer(AsyncValue<RecipeDto>? _, AsyncValue<RecipeDto> found) {
    final last = _last;
    if (last != null && found.hasError && !found.isLoading) ref.read(peopleAtTableProvider(last.slug).notifier).set(last.amountsFor.toInt());
  }

  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;
    final translate = ref.watch(translateProvider);
    final asked = recipeProvider(recipe.slug);
    ref.listen(asked, _onAnswer);
    final found = ref.watch(asked);
    final known = _last = found.shown ?? _last;
    final image = known?.image ?? recipe.image;
    return SubPage(
      screen: AppScreen.recipe,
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
              if (known.figures case final RecipeFiguresDto figures) ...[
                ServingPane(each: figures.each, foot: figures.uncounted.isEmpty ? '' : translate('eat.uncounted', {'names': figures.uncounted.join(', ')})),
                EatKey(Eaten.recipe(known), padding: underPane),
              ],
              IngredientsPane(recipe: known),
              StepsPane(recipe: known),
              if (known.tips.isNotEmpty) Pane(title: translate('recipes.tips'), glyph: Glyphs.idea, child: Points(known.tips)),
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
    yield bone(Space.lg, 92, width, 190, Corner.pane);
    yield bone(Space.lg, 294, width, 340, Corner.pane);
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
                glyph: Glyphs.people,
                words: '${translate('recipes.serves')} ${digits('${recipe.servings}', isBangla: look.language.isBangla)}',
              ),
              if (recipe.difficulty != Difficulty.unknown) SignedWords(glyph: Glyphs.recipes, words: translate('recipes.difficulty.${recipe.difficulty.wire}')),
            ],
          ),
          Text(recipe.summary, style: look.body),
          TimeBand(prep: recipe.prepMinutes.toInt(), cook: recipe.cookMinutes.toInt()),
          WordKey(words: translate('recipes.cookNow'), glyph: Glyphs.pot, onPressed: () => openCook(context, recipe)),
        ],
      ),
    );
  }
}
