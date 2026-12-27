import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/food_tile.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/kit/verdict_chip.dart';

/// What the plan puts on a plate; each opens its food.
class PlateChips extends StatelessWidget {
  const PlateChips({required this.items, super.key});

  final List<MealItemDto> items;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    children: [
      for (final item in items)
        Press(
          onPressed: () => openFood(context, (slug: item.slug, name: item.name, image: null, cutout: null, group: '')),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: VerdictChip(verdict: item.verdict, words: item.name, isPressed: true),
          ),
        ),
    ],
  );
}
