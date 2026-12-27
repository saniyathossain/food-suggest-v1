import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/food_tile.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/ink.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/kit/verdict_chip.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/preferences.dart';

const double thumbSize = 64;

/// where the words of a row begin
const double wordsStart = Space.lg + thumbSize + Space.md;

/// One food in the list: its picture, its name, its group and energy, and its two strictest verdicts, or the one of the [condition] asked for.
class FoodRow extends ConsumerWidget {
  const FoodRow({required this.food, this.condition = '', super.key});

  final FoodSearchDto food;
  final String condition;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final names = ref.watch(conditionNamesProvider);
    final group = ref.watch(groupNamesProvider)[food.category];
    final energy = food.macros?.kcal;
    final shown = condition.isEmpty
        ? ([...food.verdicts]..sort((one, other) => one.verdict.index.compareTo(other.verdict.index))).take(2)
        : food.verdicts.where((said) => said.condition == condition);
    return Press(
      ink: InkRoom.row,
      onPressed: () => openFood(context, briefOf(food)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FoodThumb(food: briefOf(food), size: thumbSize),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(food.name, style: look.strong),
                  Wrap(
                    spacing: Space.md,
                    children: [
                      if (group != null) SignedWords(glyph: groupGlyphs[food.category] ?? groupGlyphs['']!, words: group),
                      if (energy != null)
                        SignedWords(
                          glyph: Glyphs.energy,
                          words: '${digits('${energy.round()}', isBangla: look.language.isBangla)} ${translate('foods.kcalPer')}',
                        ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final said in shown)
                        if (names[said.condition] case final String name)
                          VerdictChip(verdict: said.verdict, words: '$name · ${translate('verdict.${said.verdict.wire}')}'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
