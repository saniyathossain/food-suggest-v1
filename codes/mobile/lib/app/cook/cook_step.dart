import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/cook/own_timer.dart';
import 'package:pathya/app/cook/start_keys.dart';
import 'package:pathya/app/cook/timer_dial.dart';
import 'package:pathya/app/eat/eat_key.dart';
import 'package:pathya/app/recipe/ingredients_pane.dart';
import 'package:pathya/domain/eaten.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/points.dart';
import 'package:pathya/kit/sheet.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/timers.dart';

/// One step: its words, the times it names, what is cooking, and the ingredients within reach.
class CookStep extends ConsumerWidget {
  const CookStep({required this.recipe, required this.step, super.key});

  final RecipeDto recipe;
  final int step;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final away = translate('kit.dialog.close');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(translate('recipes.stepOf', {'n': step + 1, 'm': recipe.steps.length}), style: look.small.copyWith(color: look.palette.mutedForeground)),
        const SizedBox(height: Space.sm),
        Text(recipe.steps[step], style: look.title.copyWith(fontSize: 25, height: look.title.height! + 0.17)),
        const SizedBox(height: Space.lg),
        StartKeys(recipe: recipe, step: step, isLarge: true),
        if (ref.watch(timersProvider.select((timers) => timers.isNotEmpty)))
          const Padding(
            padding: EdgeInsets.only(top: Space.lg),
            child: _Timers(),
          ),
        const SizedBox(height: Space.xl),
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [
            WordKey(
              words: translate('recipes.ingredients'),
              glyph: Glyphs.list,
              kind: KeyKind.soft,
              onPressed: () => unawaited(
                openSheet<void>(
                  context,
                  away: away,
                  builder: (_) => SingleChildScrollView(
                    padding: const EdgeInsets.only(top: Space.md),
                    child: IngredientsPane(recipe: recipe, isOnSheet: true),
                  ),
                ),
              ),
            ),
            WordKey(
              words: translate('cook.own'),
              glyph: Glyphs.timer,
              kind: KeyKind.soft,
              onPressed: () => unawaited(askOwnTimer(context, ref, away: away, recipe: (slug: recipe.slug, title: recipe.title))),
            ),
          ],
        ),
      ],
    );
  }
}

class _Timers extends StatelessWidget {
  const _Timers();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: Look.of(context).palette.pane, borderRadius: BorderRadius.circular(Corner.pane)),
    child: const Padding(padding: EdgeInsets.all(Space.lg), child: RunningTimers()),
  );
}

/// The end of the last step: ready to serve, and the tips.
class CookReady extends ConsumerWidget {
  const CookReady({required this.recipe, required this.eaten, required this.onAgain, super.key});

  final RecipeDto recipe;
  final Eaten? eaten;
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Space.md,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(color: palette.recommended.withValues(alpha: 0.16), shape: BoxShape.circle),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Glyph(Glyphs.tick, size: 34, color: palette.recommendedInk),
          ),
        ),
        Text(translate('cook.ready'), style: look.largeTitle),
        Text(translate('cook.readyLead', {'n': recipe.amountsFor}), style: look.body.copyWith(color: palette.mutedForeground)),
        if (ref.watch(timersProvider.select((timers) => timers.isNotEmpty))) const _Timers(),
        if (recipe.tips.isNotEmpty) Points(recipe.tips),
        if (eaten case final Eaten eaten when ref.watch(mayLogMealsProvider)) EatKey(eaten),
        WordKey(words: translate('cook.again'), glyph: Glyphs.retry, kind: KeyKind.soft, onPressed: onAgain),
      ],
    );
  }
}
