import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/cook/cook_page.dart';
import 'package:pathya/app/idea/idea_choices_page.dart';
import 'package:pathya/app/idea/idea_dish.dart';
import 'package:pathya/app/idea/idea_page.dart';
import 'package:pathya/app/maker/maker_page.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/dishes.dart';
import 'package:pathya/state/idea.dart';

import '../infra/phone.dart';
import 'day_app.dart';

final _idea = dtoOf('idea', IdeaAnswerDto.read).idea!;
final _rainy = dtoOf('moods', MoodsDto.read).moods.firstWhere((mood) => mood.slug == 'rainy');

List<Map<String, Object?>> _askedOf(DayServer server) => [
  for (final request in server.asked)
    if (request.url.path.endsWith('/kitchen/idea')) jsonDecode(request.body) as Map<String, Object?>,
];

Future<DayApp> _openWithDish(WidgetTester tester, DayServer server, {TestPhone phone = usualPhone, bool isSignedIn = false}) async {
  final app = await startDay(tester, server, phone: phone, isSignedIn: isSignedIn);
  await app.open(const IdeaPage());
  await app.reach(find.text(_rainy.name));
  await app.press(find.text(_rainy.name));
  return app;
}

void main() {
  for (final phone in [smallestPhone, (size: const Size(390, 844), text: 1.0, isDark: true)]) {
    testWidgets('a dish fits ${phone.size.width.round()} wide with text times ${phone.text}, and can be read and pressed', (tester) async {
      final handle = tester.ensureSemantics();
      final app = await _openWithDish(tester, DayServer(), phone: phone);
      expect(app.container.read(ideaProvider).value?.idea?.recipe.title, _idea.recipe.title);
      await app.walk(
        onEach: () async {
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        },
      );
      expect(tester.takeException(), isNull);
      tester.view.physicalSize = Size(phone.size.width, 9000);
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
      await app.close();
    });

    testWidgets('the choices fit ${phone.size.width.round()} wide with text times ${phone.text}', (tester) async {
      final app = await startDay(tester, DayServer(), phone: phone, isSignedIn: false);
      await app.open(const IdeaChoicesPage());
      await app.walk(onEach: () async {});
      expect(tester.takeException(), isNull);
      await app.close();
    });
  }

  testWidgets('nothing is asked before a mood is chosen; then once, in the body, by nobody', (tester) async {
    final server = DayServer();
    final app = await startDay(tester, server, isSignedIn: false);
    await app.open(const IdeaPage());
    expect(_askedOf(server), isEmpty);
    await app.press(find.text(_rainy.name));
    expect(_askedOf(server).single, allOf(containsPair('mood', 'rainy'), containsPair('servings', 2), containsPair('conditions', isEmpty)));
    final request = server.asked.lastWhere((request) => request.url.path.endsWith('/kitchen/idea'));
    expect(request.headers.keys.map((name) => name.toLowerCase()), isNot(contains('authorization')));
    expect(request.url.query, isNot(contains('rainy')));
    await app.close();
  });

  testWidgets('whoever is signed in starts with their own conditions and allergens', (tester) async {
    final server = DayServer();
    final self = readList(fixture('people'), 'people', PersonDto.read).first;
    final app = await _openWithDish(tester, server, isSignedIn: true);
    expect(_askedOf(server).last['conditions'], [for (final row in self.conditions) row.condition.slug]);
    expect(_askedOf(server).last['allergens'], [for (final allergen in self.allergens) allergen.wire]);
    await app.close();
  });

  testWidgets('another dish has another seed and does not repeat the last one', (tester) async {
    final server = DayServer();
    final app = await _openWithDish(tester, server);
    await app.reach(app.words('idea.another'));
    await app.press(app.words('idea.another'));
    final [first, second] = _askedOf(server);
    expect(second['seed'], isNot(first['seed']));
    expect(first['seen'], isEmpty);
    expect(second['seen'], [_idea.pattern]);
    await app.close();
  });

  testWidgets('it is cooked step by step, and opens in the recipe maker with its weights', (tester) async {
    final app = await _openWithDish(tester, DayServer());
    await app.reach(app.words('recipes.cookNow'));
    await app.press(app.words('recipes.cookNow'));
    expect(find.byType(CookPage), findsOneWidget);
    Navigator.of(tester.element(find.byType(CookPage))).pop();
    await tester.pumpAndSettle();
    await app.reach(app.words('idea.keep'));
    await app.press(app.words('idea.keep'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.byType(MakerPage), findsOneWidget);
    final dish = app.container.read(dishesProvider).open;
    expect((dish.name, dish.parts.length), (_idea.recipe.title, _idea.ask.parts.length));
    await app.close();
  });

  testWidgets('when nothing fits it says so, and the choices can be cleared', (tester) async {
    final server = DayServer()..hasIdea = false;
    final app = await startDay(tester, server, isSignedIn: false);
    await app.open(const IdeaPage());
    app.container.read(ideaWishProvider.notifier).change(app.container.read(ideaWishProvider).changed(minutes: () => 15, mood: () => 'rainy', seed: 3));
    await tester.pumpAndSettle();
    expect(find.byType(IdeaDish), findsNothing);
    await app.reach(app.words('idea.reset'));
    await app.press(app.words('idea.reset'));
    final wish = app.container.read(ideaWishProvider);
    expect((wish.minutes, wish.mood, wish.choices), (null, 'rainy', 0));
    await app.close();
  });
}
