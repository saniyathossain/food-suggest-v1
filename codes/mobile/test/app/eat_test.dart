import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/cook/cook_page.dart';
import 'package:pathya/app/eat/eat_sheet.dart';
import 'package:pathya/app/maker/maker_page.dart';
import 'package:pathya/app/meals/meals_page.dart';
import 'package:pathya/app/medicines/daily_pane.dart';
import 'package:pathya/app/medicines/medicines_page.dart';
import 'package:pathya/app/recipe/recipe_page.dart';
import 'package:pathya/domain/dish.dart';
import 'package:pathya/domain/eaten.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/state/cooking.dart';
import 'package:pathya/state/daily.dart';
import 'package:pathya/state/dishes.dart';

import '../infra/phone.dart';
import 'day_app.dart';

const _dal = (slug: 'masoor-dal-low-oil', title: 'ডাল', image: null);
const _person = 65;
final _recipe = dtoOf('recipe', RecipeDto.read);

/// every size and look a sheet is tried in
const _phones = [smallestPhone, (size: Size(390, 844), text: 1.0, isDark: true)];

Future<void> _isFine(WidgetTester tester, Type sheet) async {
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
  final scroll = tester.state<ScrollableState>(find.descendant(of: find.byType(sheet), matching: find.byType(Scrollable)).first).position;
  scroll.jumpTo(scroll.maxScrollExtent);
  await tester.pumpAndSettle();
  await expectLater(tester, meetsGuideline(textContrastGuideline));
  expect(tester.takeException(), isNull);
}

void main() {
  testWidgets('a cooked recipe goes into the meals: who, how much, which meal, and sent once by its name', (tester) async {
    final server = DayServer();
    final app = await startDay(tester, server);
    app.container.read(cookingProvider(_recipe.slug).notifier).turnTo(_recipe.steps.length);
    await app.open(CookPage(recipe: _recipe, eaten: Eaten.recipe(_recipe)));
    await app.press(app.words('eat.add'));
    await app.press(app.words('eat.shares.half'));
    await app.press(app.words('planner.meals.dinner'));
    await app.press(app.words('eat.save'));
    expect(app.words('eat.done', {'meal': app.translate('planner.meals.dinner')}), findsOneWidget);
    final sent = server.asked.where((request) => request.url.path.endsWith('/meals/dishes')).single;
    expect(jsonDecode(sent.body), {'recipe': _recipe.slug, 'eaten': 0.5, 'eaten_on': '2026-12-27', 'meal': 'dinner'});
    expect(sent.headers.keys.map((name) => name.toLowerCase()), contains('idempotency-key'));
    await app.press(app.words('kit.dialog.close'));
    expect(find.byType(EatSheet), findsNothing);
    await app.close();
  });

  testWidgets('a visitor sees what a serving comes to, and no key for a meal log', (tester) async {
    final app = await startDay(tester, DayServer(), isSignedIn: false);
    await app.open(const RecipePage(recipe: _dal));
    await app.reach(app.words('eat.about'));
    expect(app.words('eat.add'), findsNothing);
    await app.close();
  });

  testWidgets('a dish of a day says how many servings, and is removed as a dish', (tester) async {
    final server = DayServer();
    final app = await startDay(tester, server);
    await app.open(const MealsPage(person: _person));
    final dish = dtoOf('day_log', DayLogDto.read).dishes.single;
    final key = find.bySemanticsLabel('${dish.name}: ${app.translate('planner.remove')}');
    await app.reach(key);
    expect(find.textContaining(app.translate('eat.shares.oneAndHalf')), findsOneWidget);
    await app.press(key);
    await app.press(app.words('planner.remove'));
    expect(server.asked.where((request) => request.method == 'DELETE').single.url.path, endsWith('/meals/dishes/${dish.id}'));
    await app.close();
  });

  testWidgets('a visitor is told that a dish stays on this phone', (tester) async {
    final server = DayServer();
    final app = await startDay(tester, server, isSignedIn: false);
    app.container.read(dishesProvider.notifier).change((dish) => dish.changed(name: 'Dal').having(const DishPart(food: 'rice', name: 'Rice', grams: 100)));
    await app.open(const MakerPage());
    await app.reach(app.words('maker.kept'));
    expect(app.words('maker.takeAlong'), findsNothing);
    await app.close();
  });

  testWidgets('a visitor can be reminded every day too', (tester) async {
    final app = await startDay(tester, DayServer(), isSignedIn: false);
    await app.open(const MedicinesPage(start: MedicinePlace.mine));
    await app.reach(find.byType(DailyPane));
    await app.close();
  });

  for (final phone in _phones) {
    final size = '${phone.size.width.round()} wide with text times ${phone.text}';
    testWidgets('the sheet of a meal fits $size', (tester) async {
      final handle = tester.ensureSemantics();
      final app = await startDay(tester, DayServer(), phone: phone);
      app.container.read(cookingProvider(_recipe.slug).notifier).turnTo(_recipe.steps.length);
      await app.open(CookPage(recipe: _recipe, eaten: Eaten.recipe(_recipe)));
      await app.press(app.words('eat.add'));
      await _isFine(tester, EatSheet);
      handle.dispose();
      await app.close();
    });

    testWidgets('a daily time is set on two wheels and taken away again, $size', (tester) async {
      final handle = tester.ensureSemantics();
      final bell = QuietBell();
      final app = await startDay(tester, DayServer(), phone: phone, bell: bell);
      await app.open(const MedicinesPage());
      await app.reach(app.words('app.daily.add'));
      await app.press(app.words('app.daily.add'));
      expect(bell.asked, 0);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await app.press(app.words('app.daily.done'));
      expect(app.container.read(dailyProvider).value, [480]);
      expect((bell.asked, bell.daily.single.isDaily), (1, true));
      expect(tester.takeException(), isNull);
      await app.press(find.descendant(of: find.byType(DailyPane), matching: find.bySemanticsLabel(RegExp(app.translate('app.daily.remove', {'time': '.*'})))));
      expect(app.container.read(dailyProvider).value, isEmpty);
      handle.dispose();
      await app.close();
    });
  }
}
