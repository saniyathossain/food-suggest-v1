import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/cook/start_keys.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// How it is made, step by step, each with a key for the times it names.
class StepsPane extends ConsumerWidget {
  const StepsPane({required this.recipe, super.key});

  final RecipeDto recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    return Pane(
      title: translate('recipes.steps'),
      glyph: Glyphs.pot,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.lg,
        children: [
          for (final (at, step) in recipe.steps.indexed)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Space.md,
              children: [
                Semantics(
                  label: translate('recipes.stepOf', {'n': at + 1, 'm': recipe.steps.length}),
                  excludeSemantics: true,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: MediaQuery.textScalerOf(context).scale(20)),
                    child: Text(
                      digits('${at + 1}', isBangla: look.language.isBangla),
                      style: look.strong.copyWith(color: look.palette.primary, height: look.body.height),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(step, style: look.body),
                      StartKeys(recipe: recipe, step: at),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
