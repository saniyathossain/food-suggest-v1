import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/food/food_page.dart';
import 'package:pathya/app/pathya_app.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/too_old_page.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/kit/charts/day_arc.dart';
import 'package:pathya/kit/charts/plate.dart';
import 'package:pathya/kit/charts/trend.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/settings.dart';
import 'package:pathya/state/tab.dart';

import '../infra/phone.dart';

class _On extends TabKeeper {
  _On(this.tab);

  final AppTab tab;

  @override
  AppTab build() => tab;
}

class _Morning extends MinuteClock {
  @override
  DateTime build() => DateTime.utc(2026, 12, 26, 9);
}

Body _of<Body>(String name, Reader<Body> read) => read(fixture(name), name);

List<Body> _all<Body>(String name, Reader<Body> read) => readList(fixture(name), name, read);

typedef _Phone = ({Size size, double text, bool isDark});

const _usual = (size: Size(390, 844), text: 1.0, isDark: false);

Future<void> _open(
  WidgetTester tester,
  AppTab tab, {
  _Phone phone = _usual,
  Future<PersonalPlanDto> Function()? plan,
  Map<String, Object?> config = const {},
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = phone.size;
  tester.platformDispatcher
    ..textScaleFactorTestValue = phone.text
    ..platformBrightnessTestValue = phone.isDark ? Brightness.dark : Brightness.light;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final foods = _all('foods', FoodSearchDto.read);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...onPhone(pagePhone(session: keptSession()), answer: (_) async => jsonAnswer(fixture('me'))),
        tabProvider.overrideWith(() => _On(tab)),
        minuteProvider.overrideWith(_Morning.new),
        configProvider.overrideWith((ref) async => AppConfigDto.read({...fixture('config')! as Map<String, Object?>, ...config}, 'config')),
        startProvider.overrideWith((ref) async => _of('bootstrap', BootstrapDto.read)),
        seasonProvider.overrideWith((ref) async => foods),
        foodsProvider.overrideWith((ref, asked) async => foods),
        foodProvider.overrideWith((ref, slug) async => _of('food', FoodDetailDto.read)),
        recipesProvider.overrideWith((ref) async => const <RecipeCardDto>[]),
        peopleProvider.overrideWith((ref) async => _all('people', PersonDto.read)),
        weeksProvider.overrideWith((ref, person) async => _of('weeks', MealRangeDto.read)),
        planOfProvider.overrideWith((ref, person) => plan?.call() ?? Future.value(_of('plan', PersonalPlanDto.read))),
      ],
      child: const PathyaApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// From the top to the very end: every pane is laid out once, and any overflow fails the test by itself.
Future<Set<Type>> _walk(WidgetTester tester, {Future<void> Function()? onEach}) async {
  final met = <Type>{};
  final page = find.byType(CustomScrollView).last;
  final scroll = tester.state<ScrollableState>(find.descendant(of: page, matching: find.byType(Scrollable)).first).position;
  while (true) {
    met.addAll([
      for (final graph in [DayArc, Trend, Plate])
        if (find.byType(graph).evaluate().isNotEmpty) graph,
    ]);
    await onEach?.call();
    if (scroll.pixels >= scroll.maxScrollExtent) return met;
    scroll.jumpTo((scroll.pixels + 260).clamp(0, scroll.maxScrollExtent));
    await tester.pumpAndSettle();
  }
}

void main() {
  for (final tab in [AppTab.today, AppTab.plan]) {
    testWidgets('${tab.name} of somebody signed in fits the smallest phone with text twice as large', (tester) async {
      await _open(tester, tab, phone: (size: const Size(320, 568), text: 2, isDark: false));
      await _walk(tester);
    });

    for (final isDark in [false, true]) {
      testWidgets('${tab.name}: everything to press is large enough and every word can be read, ${isDark ? 'dark' : 'light'}', (tester) async {
        final handle = tester.ensureSemantics();
        await _open(tester, tab, phone: (size: const Size(390, 844), text: 1, isDark: isDark));
        await _walk(
          tester,
          onEach: () async {
            await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
            await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          },
        );
        handle.dispose();
      });
    }
  }

  testWidgets('today greets by name and draws the day, the weeks and the plan', (tester) async {
    await _open(tester, AppTab.today);
    expect(find.textContaining('Rafia Test'), findsOneWidget);
    expect(await _walk(tester), {DayArc, Trend, Plate});
  });

  testWidgets('the graphs can be turned off by the server', (tester) async {
    await _open(
      tester,
      AppTab.today,
      config: {
        'features': {...(fixture('config')! as Map<String, Object?>)['features']! as Map<String, Object?>, 'graphs': false},
      },
    );
    expect(await _walk(tester), isNot(contains(Trend)));
  });

  testWidgets('a food of the plan opens its own page, and back leads to the plan', (tester) async {
    await _open(tester, AppTab.plan, phone: (size: const Size(320, 568), text: 2, isDark: false));
    final name = _of('plan', PersonalPlanDto.read).plan.meals.first.items.first.name;
    while (find.text(name).evaluate().isEmpty) {
      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -200), warnIfMissed: false);
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.text(name).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(name).first);
    await tester.pumpAndSettle();
    expect(find.byType(FoodPage), findsOneWidget);
    await _walk(tester);
    await tester.tap(find.bySemanticsLabel('আগের ধাপ'));
    await tester.pumpAndSettle();
    expect(find.byType(FoodPage), findsNothing);
  });

  testWidgets('a plan that cannot be read says so and can be asked for again', (tester) async {
    var asked = 0;
    await _open(
      tester,
      AppTab.plan,
      plan: () async {
        asked += 1;
        throw const ApiError(500, '', requestId: '5ec199c9-5cb1');
      },
    );
    expect((find.byType(Failed).evaluate().length, find.text('5ec199c9').evaluate().length), (1, 1));
    await tester.tap(find.text('আবার চেষ্টা করুন'));
    await tester.pumpAndSettle();
    expect(asked, 2);
  });

  testWidgets('an account with nobody in it is asked who the plan is for', (tester) async {
    await _open(tester, AppTab.plan, plan: () async => throw const ApiError(404, '', code: 'not_found'));
    expect(find.byType(Failed), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an app older than the server speaks to says only that', (tester) async {
    await _open(tester, AppTab.today, config: {'min_version': '9.0.0'});
    expect(find.byType(TooOldPage), findsOneWidget);
    expect(find.textContaining('Rafia Test'), findsNothing);
  });
}
