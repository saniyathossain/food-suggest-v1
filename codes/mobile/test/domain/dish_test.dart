import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/domain/dish.dart';
import 'package:pathya/shared/reading.dart';

const _rice = DishPart(food: 'rice', name: 'Rice', grams: 100);
const _oil = DishPart(food: 'oil', name: 'Oil', grams: 5, form: 'raw');

void main() {
  test('salt, spices and oil go in by the spoon, the rest by the hundred grams', () {
    expect(startGrams('kitchen'), 5);
    expect(startGrams('grains'), 100);
    expect([1, 29, 30, 199, 200].map(stepFor), [1, 1, 10, 10, 25]);
  });

  test('a food is in the pot once, and can be taken out', () {
    final dish = const Dish(id: 'a').having(_rice).having(_oil).having(_rice.weighed(150));
    expect(dish.parts.map((part) => (part.food, part.grams)), [('rice', 150), ('oil', 5)]);
    expect(dish.without('rice').parts.single.food, 'oil');
  });

  test('the server learns the weights only, not the name or the method', () {
    final dish = const Dish(id: 'a', name: 'For my mother', method: 'secret').having(_oil);
    expect(dish.ask, {
      'servings': 2,
      'parts': [
        {'food': 'oil', 'form': 'raw', 'grams': 5},
      ],
    });
  });

  test('an empty dish is not put on the shelf, a filled one is', () {
    const shelf = DishShelf(open: Dish(id: 'a'));
    expect(shelf.opened(const Dish(id: 'b')).others, isEmpty);
    final filled = shelf.changed(shelf.open.having(_rice)).opened(const Dish(id: 'b'));
    expect(filled.others.single.id, 'a');
    // opened again, it is no longer among the others
    final back = filled.opened(filled.others.single);
    expect(back.open.id, 'a');
    expect(back.others, isEmpty);
  });

  test('a shelf is read back as it was written, and anything else is refused', () {
    final shelf = DishShelf(
      open: const Dish(id: 'a', kcal: 210).having(_oil),
      others: const [Dish(id: 'b', name: 'Dal')],
    );
    final written = jsonEncode(shelf);
    expect(jsonEncode(DishShelf.read(jsonDecode(written), 'dishes')), written);
    expect(() => DishShelf.read({'open': 1}, 'dishes'), throwsA(isA<ShapeError>()));
  });
}
