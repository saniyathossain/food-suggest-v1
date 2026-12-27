import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/food_tile.dart';
import 'package:pathya/domain/dish.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/counter.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/pick_sheet.dart';
import 'package:pathya/kit/picks.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/kit/round_counter.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// One ingredient of the dish: its picture and name, in which form it was weighed, its weight (by the spoon, the cup or the piece where
/// one is known), the calories it brings.
class PartRow extends ConsumerWidget {
  const PartRow({
    required this.part,
    required this.food,
    required this.counted,
    required this.color,
    required this.onChanged,
    required this.onRemoved,
    super.key,
  });

  final DishPart part;

  /// what the catalogue on this phone knows of it
  final FoodSearchDto? food;

  /// what the server counted; null until its first answer
  final DishPartDto? counted;
  final Color color;
  final ValueChanged<DishPart> onChanged;
  final VoidCallback onRemoved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final counted = this.counted;
    final name = food?.name ?? counted?.name ?? part.name;
    final forms = counted?.forms ?? const <DishFormDto>[];
    final brief = food == null ? (slug: part.food, name: name, image: counted?.image, cutout: null, group: counted?.category ?? '') : briefOf(food!);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.sm,
        children: [
          Row(
            spacing: Space.md,
            children: [
              FoodThumb(food: brief, size: 48, corner: Corner.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: look.strong),
                    if (forms.length == 1) Text(forms.first.name, style: look.small.copyWith(color: palette.mutedForeground)),
                  ],
                ),
              ),
              Press(
                label: translate('maker.remove', {'food': name}),
                onPressed: onRemoved,
                child: Center(widthFactor: 1, heightFactor: 1, child: Glyph(Glyphs.close, size: 18, color: palette.mutedForeground)),
              ),
            ],
          ),
          if (forms.length > 1)
            PickRow(
              name: translate('maker.form'),
              options: {for (final form in forms) form.slug: form.name},
              chosen: counted?.form,
              onChosen: (form) => onChanged(part.formed(form)),
            ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: Space.md,
            runSpacing: Space.xs,
            children: [
              Counter(
                value: part.grams,
                most: mostGrams,
                step: stepFor(part.grams),
                unit: translate('maker.gram'),
                label: translate('maker.grams', {'food': name}),
                less: translate('kit.counter.less', {'0': name}),
                more: translate('kit.counter.more', {'0': name}),
                onChanged: (grams) => onChanged(part.weighed(grams)),
              ),
              _Energy(counted: counted, color: color),
            ],
          ),
          if (counted != null && counted.measures.isNotEmpty)
            Picks(
              options: {
                for (final held in counted.measures)
                  if (held.measure != Measure.unknown) held.grams: translate('maker.measures.${held.measure.wire}', {'n': 1}),
              },
              chosen: {part.grams},
              onPressed: (grams) => onChanged(part.weighed(grams.toInt())),
            ),
        ],
      ),
    );
  }
}

/// The calories an ingredient brings, with its colour on the plate.
class _Energy extends ConsumerWidget {
  const _Energy({required this.counted, required this.color});

  final DishPartDto? counted;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final quiet = look.small.copyWith(color: look.palette.mutedForeground);
    final translate = ref.watch(translateProvider);
    final kcal = counted?.kcal;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: const SizedBox.square(dimension: 9),
        ),
        if (kcal != null) ...[
          RollingFigure(digits('${kcal.round()}', isBangla: look.language.isBangla), style: look.strong),
          Text(translate('food.kcal'), style: quiet),
        ] else
          Text(counted == null ? '…' : translate('maker.noFigure'), style: quiet),
      ],
    );
  }
}
