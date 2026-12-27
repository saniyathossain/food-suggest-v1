import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/food/food_page.dart';
import 'package:pathya/app/picture.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/kit/ink.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';

/// The little every list knows of a food: enough to draw it and to open its page.
typedef FoodBrief = ({String slug, String name, String? image, String? cutout, String group});

FoodBrief briefOf(FoodSearchDto food) => (slug: food.slug, name: food.name, image: food.image, cutout: food.cutout, group: food.category);

void openFood(BuildContext context, FoodBrief food) => openPage(context, FoodPage(food: food));

/// A food's picture on a soft square, or the sign of its group.
class FoodThumb extends StatelessWidget {
  const FoodThumb({required this.food, required this.size, this.corner = Corner.lg, super.key});

  final FoodBrief food;
  final double size;
  final double corner;

  @override
  Widget build(BuildContext context) {
    final (:cutout, :group, :image, name: _, slug: _) = food;
    return ClipRRect(
      borderRadius: BorderRadius.circular(corner),
      child: ColoredBox(
        color: Look.of(context).palette.secondary,
        child: SizedBox.square(
          dimension: size,
          child: Padding(
            padding: EdgeInsets.all(cutout == null ? 0 : size * 0.08),
            child: Picture(path: cutout ?? image, group: group, isCutout: cutout != null, signSize: size * 0.4),
          ),
        ),
      ),
    );
  }
}

/// Foods beside each other, to be moved sideways: each a picture with its name, opening its page.
class FoodRail extends ConsumerWidget {
  const FoodRail({required this.foods, this.size = 104, this.margin = Space.lg, this.onPressed = openFood, super.key});

  final List<FoodBrief> foods;
  final double size;
  final double margin;
  final void Function(BuildContext context, FoodBrief food) onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: margin),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Space.md,
        children: [
          for (final food in foods)
            SizedBox(
              width: size,
              child: Press(
                onPressed: () => onPressed(context, food),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: Space.sm,
                  children: [
                    FoodThumb(food: food, size: size),
                    Text(food.name, style: look.small.copyWith(color: look.palette.foreground)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A row that opens a food: its picture, its name, and what a page has to say about it.
class FoodLine extends StatelessWidget {
  const FoodLine({required this.food, this.children = const [], super.key});

  final FoodBrief food;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Press(
    ink: InkRoom.inset,
    onPressed: () => openFood(context, food),
    child: FoodFacts(food: food, children: children),
  );
}

/// The same row for something that has no page to open.
class FoodFacts extends StatelessWidget {
  const FoodFacts({required this.food, this.children = const [], super.key});

  final FoodBrief food;
  final List<Widget> children;

  static const double thumb = 52;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      crossAxisAlignment: children.isEmpty ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      spacing: Space.md,
      children: [
        FoodThumb(food: food, size: thumb, corner: Corner.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Space.xs,
            children: [
              Text(food.name, style: Look.of(context).strong),
              ...children,
            ],
          ),
        ),
      ],
    ),
  );
}
