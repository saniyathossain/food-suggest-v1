import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/food_finder.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/dish.dart';
import 'package:pathya/state/dishes.dart';
import 'package:pathya/state/preferences.dart';

/// The search for the next ingredient. What is in the pot already is left out.
class AddPartPage extends ConsumerWidget {
  const AddPartPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final held = {for (final part in ref.watch(dishesProvider).open.parts) part.food};
    return SubPage(
      title: translate('maker.add'),
      slivers: [
        FoodFinder(
          hint: translate('maker.addHint'),
          isShown: (food) => !held.contains(food.slug),
          onChosen: (food) {
            Navigator.pop(context);
            ref.read(dishesProvider.notifier).change((dish) => dish.having(DishPart(food: food.slug, name: food.name, grams: startGrams(food.category))));
          },
        ),
      ],
    );
  }
}
