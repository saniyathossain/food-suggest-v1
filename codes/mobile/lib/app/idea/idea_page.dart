import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/fineprint.dart';
import 'package:pathya/app/idea/idea_choices_page.dart';
import 'package:pathya/app/idea/idea_dish.dart';
import 'package:pathya/app/maker/dish_facts.dart';
import 'package:pathya/app/maker/dish_sum.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/recipe/ingredients_pane.dart';
import 'package:pathya/app/recipe/steps_pane.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/idea.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/pick_sheet.dart';
import 'package:pathya/kit/picks.dart';
import 'package:pathya/kit/points.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/cooking.dart';
import 'package:pathya/state/idea.dart';
import 'package:pathya/state/preferences.dart';

/// "What shall I cook?": say how you feel, and a dish comes that suits it, with its amounts, steps and calories. The server puts it together and
/// keeps nothing of the question.
class IdeaPage extends ConsumerWidget {
  const IdeaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final wish = ref.watch(ideaWishProvider);
    final found = ref.watch(ideaProvider);
    final keeper = ref.read(ideaWishProvider.notifier);
    final idea = wish.isAsked ? found.value?.idea : null;
    return SubPage(
      title: translate('idea.title'),
      note: translate('idea.lead'),
      screen: AppScreen.idea,
      slivers: [
        SliverList.list(
          children: [
            const _Question(),
            if (found.hasError && !found.isLoading) Failed(error: found.error, isInPane: true, onRetry: () => ref.invalidate(ideaProvider)),
            if (idea != null)
              ..._dish(idea, translate('recipes.tips'), translate('idea.note'), isWaiting: found.isLoading)
            else if (found.isLoading)
              SizedBox(
                height: 420,
                child: Bones(shapes: _shapes, label: translate('common.loading')),
              )
            else if (wish.isAsked && !found.hasError)
              Said(
                glyph: Glyphs.pot,
                words: '${translate('idea.nothing')}. ${translate('idea.nothingLead')}',
                action: translate('idea.reset'),
                onAction: () => keeper.change(wish.bare),
              ),
            const Fineprint(),
          ],
        ),
      ],
    );
  }

  static List<Widget> _dish(IdeaDto idea, String tips, String note, {required bool isWaiting}) => [
    IdeaDish(key: ValueKey(idea.seed), idea: idea, isWaiting: isWaiting),
    DishSum(figures: idea.figures),
    _People(recipe: idea.recipe),
    StepsPane(recipe: idea.recipe),
    Pane(title: tips, glyph: Glyphs.idea, child: Points([...idea.recipe.tips, note])),
    DishFacts(figures: idea.figures),
  ];

  static Iterable<RRect> _shapes(Size size) sync* {
    final width = size.width - Space.lg * 2;
    yield bone(Space.lg, 0, width, 260, Corner.pane);
    yield bone(Space.lg, 272, width, 148, Corner.pane);
  }
}

/// How somebody feels, and the way to every other choice.
class _Question extends ConsumerWidget {
  const _Question();

  /// stands for "any": no mood of the server has an empty name
  static const _any = '';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final wish = ref.watch(ideaWishProvider);
    final asked = ref.watch(moodsProvider);
    final moods = asked.value?.moods ?? const <MoodDto>[];
    if (moods.isEmpty && asked.hasError && !asked.isLoading) {
      return Failed(error: asked.error, isInPane: true, onRetry: () => ref.invalidate(moodsProvider));
    }
    final chosen = wish.isAsked ? wish.mood ?? _any : null;
    final lead = switch (chosen) {
      null => translate('idea.empty'),
      _any => translate('idea.anyLead'),
      final slug => moods.where((mood) => mood.slug == slug).firstOrNull?.lead ?? '',
    };
    return Pane(
      title: translate('idea.mood'),
      glyph: Glyphs.idea,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.sm,
        children: [
          Picks(
            options: {for (final mood in moods) mood.slug: mood.name, _any: translate('idea.any')},
            glyphs: {for (final mood in moods) mood.slug: conditionGlyphs[mood.icon] ?? Glyphs.idea, _any: Glyphs.shuffle},
            chosen: {?chosen},
            onPressed: (slug) => ref
                .read(ideaWishProvider.notifier)
                .roll(mood: () => slug == _any ? null : slug, last: wish.isAsked ? ref.read(ideaProvider).value?.idea?.pattern : null),
          ),
          Text(lead, style: look.small.copyWith(color: look.palette.mutedForeground)),
          const Hairline(),
          ChosenRow(
            name: translate('idea.choices'),
            words: wish.choices == 0 ? '' : digits('${wish.choices}', isBangla: look.language.isBangla),
            onPressed: () => openPage(context, const IdeaChoicesPage()),
          ),
        ],
      ),
    );
  }
}

/// What goes in. Another number of people asks for the same dish again, counted for them.
class _People extends ConsumerWidget {
  const _People({required this.recipe});

  final RecipeDto recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(peopleAtTableProvider(recipe.slug), (_, people) {
      if (people != null) ref.read(ideaWishProvider.notifier).change(ref.read(ideaWishProvider).changed(servings: people));
    });
    return IngredientsPane(recipe: recipe, most: mostAtTable);
  }
}
