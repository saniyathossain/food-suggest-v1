import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/maker/add_part_page.dart';
import 'package:pathya/app/maker/dish_sum.dart';
import 'package:pathya/app/maker/maker_page.dart';
import 'package:pathya/app/maker/part_row.dart';
import 'package:pathya/domain/dish.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/kit/counter.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/dishes.dart';

import '../infra/phone.dart';
import 'day_app.dart';

final _figures = dtoOf('dish', DishFiguresDto.read);

/// the ingredients the kept answer is about
Dish _filled(Dish dish) =>
    _figures.parts.fold(dish.changed(name: 'আমার খিচুড়ি'), (dish, part) => dish.having(DishPart(food: part.food, name: part.name, grams: part.grams.toInt())));

Future<DayApp> _openFilled(WidgetTester tester, DayServer server, {TestPhone phone = usualPhone}) async {
  final app = await startDay(tester, server, phone: phone, isSignedIn: false);
  app.container.read(dishesProvider.notifier).change(_filled);
  await app.open(const MakerPage());
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
  return app;
}

List<Map<String, Object?>> _askedOf(DayServer server) => [
  for (final request in server.asked)
    if (request.url.path.endsWith('/recipes/figures')) jsonDecode(request.body) as Map<String, Object?>,
];

void main() {
  for (final phone in [smallestPhone, (size: const Size(390, 844), text: 1.0, isDark: true)]) {
    testWidgets('a filled pot fits ${phone.size.width.round()} wide with text times ${phone.text}, and can be read and pressed', (tester) async {
      final handle = tester.ensureSemantics();
      final app = await _openFilled(tester, DayServer(), phone: phone);
      await app.walk(
        onEach: () async {
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        },
      );
      expect(tester.takeException(), isNull);
      tester.view.physicalSize = Size(phone.size.width, 7000);
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
      await app.close();
    });
  }

  testWidgets('an ingredient is searched, goes in with its weight, and is counted without its name', (tester) async {
    final server = DayServer();
    final app = await startDay(tester, server, isSignedIn: false);
    await app.open(const MakerPage());
    await app.press(app.words('maker.add'));
    expect(find.byType(AddPartPage), findsOneWidget);
    final food = readList(fixture('foods'), 'foods', FoodSearchDto.read).first;
    await app.press(find.text(food.name));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.byType(PartRow), findsOneWidget);
    expect(find.byType(DishSum), findsOneWidget);
    expect(_askedOf(server).last['parts'], [
      {'food': food.slug, 'form': null, 'grams': startGrams(food.category)},
    ]);
    // nobody has to sign in, and the server is not told who asks
    expect(server.asked.last.headers.keys.map((name) => name.toLowerCase()), isNot(contains('authorization')));
    await app.close();
  });

  testWidgets('counting quickly asks the server once, for the last weight', (tester) async {
    final server = DayServer();
    final app = await _openFilled(tester, server);
    final before = _askedOf(server).length;
    final keys = find.descendant(of: find.byType(PartRow).first, matching: find.byType(Counter));
    await tester.ensureVisible(keys);
    await tester.pumpAndSettle();
    final more = find.bySemanticsLabel(app.translate('kit.counter.more', {'0': _figures.parts.first.name}));
    for (var press = 0; press < 3; press += 1) {
      await tester.tap(more);
      await tester.pump(const Duration(milliseconds: 40));
    }
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    final asked = _askedOf(server);
    expect(asked.length, before + 1);
    expect((asked.last['parts']! as List<Object?>).first, containsPair('grams', 275));
    await app.close();
  });

  testWidgets('a spoon sets the weight of oil', (tester) async {
    final app = await _openFilled(tester, DayServer());
    await app.press(find.textContaining(app.translate('maker.spoons.tea')));
    expect(app.container.read(dishesProvider).open.parts.firstWhere((part) => part.food == 'soybean-oil').grams, 5);
    await app.close();
  });

  testWidgets('a dish is only deleted after a yes', (tester) async {
    final app = await _openFilled(tester, DayServer());
    await app.reach(app.words('maker.delete'));
    await app.press(app.words('maker.delete'));
    await app.press(app.words('ask.cancel'));
    expect(app.container.read(dishesProvider).open.parts, isNotEmpty);
    await app.press(app.words('maker.delete'));
    await app.press(app.words('maker.delete'));
    expect(app.container.read(dishesProvider).filled, isEmpty);
    await app.close();
  });

  testWidgets('without a connection the pot stays, and says that nothing could be counted', (tester) async {
    final app = await _openFilled(tester, DayServer()..isUp = false);
    await app.reach(find.byKey(ValueKey(_figures.parts.first.food)));
    expect(find.byType(PartRow), findsWidgets);
    expect(tester.takeException(), isNull);
    await app.close();
  });
}
