import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/domain/numbers.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/palette.dart';
import 'package:pathya/kit/charts/plate.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/round_counter.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// What gives calories: its word, its grams in a serving, the calories in a gram of it, and its
/// colour on the plate, the same as on the page of a food.
List<({String word, num? grams, int perGram, Color color})> _macros(NutrientsDto? each, Palette palette) => [
  (word: 'food.protein', grams: each?.proteinG, perGram: 4, color: palette.toneTeal),
  (word: 'food.carbs', grams: each?.carbG, perGram: 4, color: palette.toneSun),
  (word: 'food.fat', grams: each?.fatG, perGram: 9, color: palette.coral),
];

/// One serving at a glance: a plate with its calories in the middle and a divided rim, protein, carbohydrate and fat beside it, and a line at the
/// foot.
class ServingPane extends ConsumerWidget {
  const ServingPane({required this.each, this.portions, this.foot = '', super.key});

  /// null until it was counted
  final NutrientsDto? each;

  /// How the rim is divided. Null for a recipe of ours, whose figures are estimates: every one says "about", and the rim shows what the calories
  /// come from.
  final List<(double, Color)>? portions;
  final String foot;

  /// text from this size on takes the room beside the plate, so it goes under it
  static const _large = 1.3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final quiet = look.small.copyWith(color: look.palette.mutedForeground);
    final translate = ref.watch(translateProvider);
    final isBangla = look.language.isBangla;
    final isAbout = portions == null;
    final macros = _macros(each, look.palette);
    final plate = Plate(
      size: 136,
      portions: portions ?? [for (final macro in macros) ((macro.grams ?? 0) * macro.perGram.toDouble(), macro.color)],
      child: Padding(
        // a square that stands inside the round, corners too
        padding: const EdgeInsets.all(30),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isAbout) Text(translate('eat.about'), style: quiet),
              RollingFigure(digits('${each?.kcal?.round() ?? 0}', isBangla: isBangla), style: look.largeTitle),
              Text(translate('food.kcal'), style: quiet),
            ],
          ),
        ),
      ),
    );
    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Space.xs,
      children: [
        Text(translate('maker.each'), style: look.strong),
        for (final macro in macros)
          Ends(
            start: isAbout ? _Dotted(words: translate(macro.word), color: macro.color) : Text(translate(macro.word), style: quiet),
            end: Text(
              '${digits(isAbout ? '${(macro.grams ?? 0).round()}' : amount(macro.grams ?? 0), isBangla: isBangla)} ${translate('maker.gram')}',
              style: look.small.copyWith(color: look.palette.foreground),
            ),
          ),
      ],
    );
    final isLarge = MediaQuery.textScalerOf(context).scale(1) >= _large;
    return Pane(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.md,
        children: [
          MergeSemantics(
            child: isLarge
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: Space.md,
                    children: [
                      Center(child: plate),
                      list,
                    ],
                  )
                : Row(
                    spacing: Space.xl,
                    children: [
                      plate,
                      Expanded(child: list),
                    ],
                  ),
          ),
          if (foot.isNotEmpty) Text(foot, style: quiet),
        ],
      ),
    );
  }
}

/// A word with its colour on the plate before it.
class _Dotted extends StatelessWidget {
  const _Dotted({required this.words, required this.color});

  final String words;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: const SizedBox.square(dimension: 9),
        ),
        Flexible(
          child: Text(words, style: look.small.copyWith(color: look.palette.mutedForeground)),
        ),
      ],
    );
  }
}
