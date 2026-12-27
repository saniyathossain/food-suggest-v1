import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/cook/cook_page.dart';
import 'package:pathya/app/recipe/recipe_page.dart';
import 'package:pathya/domain/timers.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/state/cooking.dart';
import 'package:pathya/state/timers.dart';

import '../infra/phone.dart';
import 'day_app.dart';

const _dal = (slug: 'masoor-dal-low-oil', title: 'ডাল', image: null);
final _recipe = dtoOf('recipe', RecipeDto.read);

/// a running timer moves every second, so a test may not wait for rest
Future<void> _tap(DayApp app, Finder what) async {
  await app.tester.ensureVisible(what.last);
  await app.tester.pump(const Duration(milliseconds: 400));
  await app.tester.tap(what.last);
  for (var frame = 0; frame < 8; frame += 1) {
    await app.tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('a dish is cooked step by step, and the screen stays on only meanwhile', (tester) async {
    final screen = QuietScreen();
    final app = await startDay(tester, DayServer(), awake: screen);
    await app.open(CookPage(recipe: _recipe));
    expect(screen.isOn, isTrue);
    expect(find.text(_recipe.steps.first), findsOneWidget);
    for (final step in _recipe.steps.skip(1)) {
      await app.press(app.words('cook.next'));
      expect(find.text(step), findsOneWidget);
    }
    await app.press(app.words('cook.finish'));
    expect(app.words('cook.ready'), findsOneWidget);
    await app.press(app.words('cook.toRecipe'));
    expect(screen.isOn, isFalse);
    await app.close();
  });

  testWidgets('the place in the dish is still there after a look at another page', (tester) async {
    final app = await startDay(tester, DayServer());
    app.container.read(cookingProvider(_recipe.slug).notifier).turnTo(3);
    await app.open(CookPage(recipe: _recipe));
    expect(find.text(_recipe.steps[3]), findsOneWidget);
    await app.close();
  });

  testWidgets('a step starts its timer; the bell names the step and never the dish', (tester) async {
    final bell = QuietBell();
    final app = await startDay(tester, DayServer(), bell: bell);
    app.container.read(cookingProvider(_recipe.slug).notifier).turnTo(1);
    await app.open(CookPage(recipe: _recipe));
    await _tap(
      app,
      app.words('cook.start', {
        'time': app.translate('cook.minutes', {'n': 15}),
      }),
    );
    final timer = app.container.read(timersProvider).single;
    expect((timer.step, timer.total, timer.more), (1, const Duration(minutes: 15), const Duration(minutes: 5)));
    expect(app.words('cook.running'), findsOneWidget);
    expect(bell.timers.single.at, timer.until);
    final told = '${bell.timers.single.title} ${bell.timers.single.body}';
    expect(told, contains(app.translate('cook.stepName', {'n': 2})));
    expect(told, isNot(contains(_recipe.title)));

    await _tap(app, find.bySemanticsLabel(app.translate('cook.pause')));
    expect(app.container.read(timersProvider).single.isPaused, isTrue);
    expect(bell.timers, isEmpty);
    await _tap(app, find.bySemanticsLabel(app.translate('cook.away')));
    expect(app.container.read(timersProvider), isEmpty);
    await app.close();
  });

  testWidgets('a phone that rings late is asked about once, with the first timer, and the timer runs at once', (tester) async {
    final bell = QuietBell()..ringsLate = true;
    final app = await startDay(tester, DayServer(), bell: bell);
    app.container.read(cookingProvider(_recipe.slug).notifier).turnTo(1);
    await app.open(CookPage(recipe: _recipe));
    final start = app.words('cook.start', {
      'time': app.translate('cook.minutes', {'n': 15}),
    });
    await _tap(app, start);
    expect(app.words('app.exact.title'), findsOneWidget);
    expect(app.container.read(timersProvider), hasLength(1));
    expect(bell.askedToBeExact, 0);
    await _tap(app, app.words('app.exact.no'));
    app.container.read(timersProvider.notifier).putAway(0);
    await tester.pump();
    await _tap(app, start);
    expect(app.words('app.exact.title'), findsNothing);
    expect(bell.askedToBeExact, 0);
    app.container.read(timersProvider.notifier).putAway(0);
    await app.close();
  });

  testWidgets('timers fit the smallest phone with text twice as large, on every step', (tester) async {
    calm(tester);
    final app = await startDay(tester, DayServer(), phone: smallestPhone);
    final keeper = app.container.read(timersProvider.notifier);
    await keeper.start(total: const Duration(hours: 1, minutes: 5), recipe: (slug: _recipe.slug, title: _recipe.title), step: 1);
    await keeper.start(total: const Duration(minutes: 3));
    keeper.pause(1);
    app.container.read(cookingProvider(_recipe.slug).notifier).turnTo(1);
    tester.state<NavigatorState>(find.byType(Navigator).first).push(MaterialPageRoute<void>(builder: (_) => CookPage(recipe: _recipe))).ignore();
    for (var frame = 0; frame < 8; frame += 1) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await _tap(app, app.words('cook.own'));
    expect(tester.takeException(), isNull);
    keeper
      ..putAway(0)
      ..putAway(1);
    await app.close();
  });

  testWidgets('for more people the server counts the amounts again', (tester) async {
    final server = DayServer();
    final app = await startDay(tester, server);
    await app.open(const RecipePage(recipe: _dal));
    await app.reach(find.bySemanticsLabel(app.translate('cook.more')));
    await app.press(find.bySemanticsLabel(app.translate('cook.more')));
    await tester.pump(const Duration(seconds: 1));
    expect(server.asked.last.url.queryParameters['servings'], '${_recipe.servings.toInt() + 1}');
    await app.close();
  });

  test('timers outlive the app, and one that rang long ago does not come back', () async {
    final phone = pagePhone();
    CookTimer timer(int place, Duration ago) =>
        CookTimer(place: place, total: const Duration(minutes: 1), left: Duration.zero, until: DateTime.now().subtract(ago));
    phone.notes['timers'] = jsonEncode([timer(0, const Duration(minutes: 5)), timer(1, const Duration(hours: 3))]);
    final container = ProviderContainer.test(overrides: onPhone(phone));
    expect(container.read(timersProvider).map((timer) => timer.place), [0]);
  });
}
