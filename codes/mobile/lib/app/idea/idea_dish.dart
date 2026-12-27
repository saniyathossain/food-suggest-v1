import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/cook/cook_page.dart';
import 'package:pathya/app/eat/eat_key.dart';
import 'package:pathya/app/food_tile.dart';
import 'package:pathya/app/maker/maker_page.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/idea.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/dishes.dart';
import 'package:pathya/state/idea.dart';
import 'package:pathya/state/preferences.dart';

/// The dish that came: its foods on one table, its name, what it takes and why it was chosen, and the ways on: cook it, ask for another, or change it
/// by hand in the recipe maker.
class IdeaDish extends ConsumerWidget {
  const IdeaDish({required this.idea, required this.isWaiting, super.key});

  final IdeaDto idea;

  /// the next one is on its way
  final bool isWaiting;

  void _change(BuildContext context, WidgetRef ref) {
    ref.read(dishesProvider.notifier).add((id) => dishOf(idea, id));
    openPage(context, const MakerPage());
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final recipe = idea.recipe;
    final minutes = digits('${recipe.minutes}', isBangla: look.language.isBangla);
    return AnimatedOpacity(
      opacity: isWaiting ? 0.55 : 1,
      duration: paceOf(context, Pace.quick),
      child: Pane(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Space.md,
          children: [
            _Table(parts: idea.figures.parts),
            Semantics(header: true, liveRegion: true, child: Text(recipe.title, style: look.title)),
            Text(recipe.summary, style: look.body),
            Wrap(
              spacing: Space.lg,
              runSpacing: Space.xs,
              children: [
                SignedWords(glyph: Glyphs.clock, words: '$minutes ${translate('recipes.minutes')}'),
                if (recipe.difficulty != Difficulty.unknown)
                  SignedWords(glyph: Glyphs.recipes, words: translate('recipes.difficulty.${recipe.difficulty.wire}')),
              ],
            ),
            for (final why in idea.why)
              if (why.reason != IdeaReason.unknown) _Line(glyph: Glyphs.tick, words: translate('idea.why.${why.reason.wire}', {'list': why.foods.join(', ')})),
            if (idea.withoutAdvice.isNotEmpty) _Line(glyph: Glyphs.info, words: translate('idea.unjudged', {'list': idea.withoutAdvice.join(', ')})),
            Wrap(
              spacing: Space.sm,
              runSpacing: Space.sm,
              children: [
                WordKey(
                  words: translate('recipes.cookNow'),
                  glyph: Glyphs.pot,
                  onPressed: () => openCook(context, recipe, eaten: eatenOf(idea)),
                ),
                WordKey(
                  words: translate('idea.another'),
                  glyph: Glyphs.retry,
                  kind: KeyKind.soft,
                  isBusy: isWaiting,
                  onPressed: () => ref.read(ideaWishProvider.notifier).roll(last: idea.pattern),
                ),
                WordKey(words: translate('idea.keep'), glyph: Glyphs.edit, kind: KeyKind.soft, onPressed: () => _change(context, ref)),
                EatKey(eatenOf(idea)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.glyph, required this.words});

  final String glyph;
  final String words;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Space.sm,
      children: [
        Glyph(glyph, size: 18, color: look.palette.mutedForeground, growsWithText: true),
        Expanded(child: Text(words, style: look.small)),
      ],
    );
  }
}

/// The foods that make the dish, laid down one after the other; oil and spices are not pictured.
class _Table extends StatelessWidget {
  const _Table({required this.parts});

  final List<DishPartDto> parts;

  static const _most = 5;

  /// how far each lies over the one before it
  static const _over = 0.12;

  @override
  Widget build(BuildContext context) {
    final foods = parts.where((part) => part.category != 'kitchen').take(_most).toList();
    final pace = paceOf(context, Pace.page * 1.6);
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, room) {
          final size = (room.maxWidth / (1 + (_most - 1) * (1 - _over))).clamp(0.0, 88.0);
          return SizedBox(
            height: size,
            child: Stack(
              children: [
                for (final (at, part) in foods.indexed)
                  Positioned(
                    left: at * size * (1 - _over),
                    child: TweenAnimationBuilder(
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: pace,
                      curve: Interval(at * 0.12, 0.52 + at * 0.12, curve: Curves.easeOutCubic),
                      builder: (context, there, food) => Opacity(
                        opacity: there,
                        child: Transform.translate(offset: Offset(0, (there - 1) * 14), child: food),
                      ),
                      child: FoodThumb(
                        food: (slug: part.food, name: part.name, image: part.image, cutout: null, group: part.category),
                        size: size,
                        corner: Corner.full,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
