import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/account/account_page.dart';
import 'package:pathya/app/account/delete_page.dart';
import 'package:pathya/app/fasting/fast_times_page.dart';
import 'package:pathya/app/fasting/place_page.dart';
import 'package:pathya/app/maker/add_part_page.dart';
import 'package:pathya/app/maker/maker_page.dart';
import 'package:pathya/app/meals/add_food_page.dart';
import 'package:pathya/app/meals/meals_page.dart';
import 'package:pathya/app/spotlight/spotlight.dart';
import 'package:pathya/app/today/water_pane.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/kit/toggle.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/reminders.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/waiting.dart';
import 'package:pathya/state/water.dart';

import '../infra/phone.dart';
import 'day_app.dart';

const _person = 92;
const _asked = (person: _person, day: '2026-12-27');

FoodSearchDto _food() => readList(fixture('foods'), 'foods', FoodSearchDto.read).firstWhere((food) => food.macros != null);

final Map<String, Widget Function()> _pages = {
  'the meal log': () => const MealsPage(person: _person),
  'choosing a food': () => const AddFoodPage(asked: _asked, meal: MealTime.lunch),
  'choosing a portion': () => AddFoodPage(asked: _asked, meal: MealTime.lunch, food: _food()),
  'suhoor and iftar': () => const FastTimesPage(),
  'the places': () => const PlacePage(),
  'the search': () => const Spotlight(),
  'making a recipe': () => const MakerPage(),
  'choosing an ingredient': () => const AddPartPage(),
  'my account': () => const AccountPage(),
  'delete my account': () => const DeletePage(),
};

void main() {
  for (final MapEntry(key: name, value: page) in _pages.entries) {
    testWidgets('$name fits the smallest phone with text twice as large', (tester) async {
      final app = await startDay(tester, DayServer(), phone: smallestPhone);
      await app.open(page());
      if (name == 'the search') await app.type('ডা');
      await app.walk();
      expect(tester.takeException(), isNull);
      await app.close();
    });

    for (final isDark in [false, true]) {
      testWidgets('$name: everything to press is large enough and named, every word can be read, ${isDark ? 'dark' : 'light'}', (tester) async {
        final handle = tester.ensureSemantics();
        final app = await startDay(tester, DayServer(), phone: (size: const Size(390, 844), text: 1, isDark: isDark));
        await app.open(page());
        if (name == 'the search') await app.type('ডা');
        await app.walk(
          onEach: () async {
            await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
            await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          },
        );
        // on a phone so tall that no word stands under the glass, where words are meant to fade
        tester.view.physicalSize = const Size(390, 5000) * tester.view.devicePixelRatio;
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
        await app.close();
      });
    }

    testWidgets('$name without a connection says so and does not break', (tester) async {
      final app = await startDay(tester, DayServer()..isUp = false);
      await app.open(page());
      expect(tester.takeException(), isNull);
      await app.close();
    });
  }

  testWidgets('a meal is logged without a connection, shown as waiting, and sent when the way is open', (tester) async {
    final server = DayServer()..isUp = false;
    final app = await startDay(tester, server);
    await app.open(const MealsPage(person: _person));
    expect(app.words('app.meals.unknown'), findsOneWidget);
    await app.press(find.bySemanticsLabel(RegExp(RegExp.escape('${app.translate('planner.meals.lunch')}: ${app.translate('planner.addFood')}'))));
    expect(find.byType(AddFoodPage), findsOneWidget);
    final food = _food();
    await app.press(find.text(food.name));
    await app.type('০', at: 0);
    await app.press(app.words('planner.add'));
    expect(app.words('app.meals.gramsNeeded'), findsOneWidget);
    await app.press(app.words('app.meals.grams', {'n': 150}));
    await app.press(app.words('planner.add'));
    expect(find.byType(AddFoodPage), findsNothing);
    expect(app.words('app.meals.waiting'), findsOneWidget);
    expect((app.container.read(unsentProvider), server.made.length), (1, 0));

    server.isUp = true;
    await app.container.read(waitingProvider.notifier).send();
    await tester.pumpAndSettle();
    expect(server.made.single, {'food': food.slug, 'grams': 150, 'eaten_on': '2026-12-27', 'meal': 'lunch', 'id': 900});
    expect(app.words('app.meals.waiting'), findsNothing);
    expect(app.container.read(unsentProvider), 0);
    await app.close();
  });

  testWidgets('removing a food asks first; "no" keeps it', (tester) async {
    final server = DayServer();
    final app = await startDay(tester, server);
    await app.open(const MealsPage(person: _person));
    final name = dtoOf('day_log', DayLogDto.read).entries.first.name;
    final key = find.bySemanticsLabel('$name: ${app.translate('planner.remove')}');
    await tester.scrollUntilVisible(key, 200, scrollable: find.byType(Scrollable).last);
    await app.press(key);
    await app.press(app.words('ask.cancel'));
    expect(server.asked.where((request) => request.method == 'DELETE'), isEmpty);
    await app.press(key);
    await app.press(app.words('planner.remove'));
    expect(server.asked.where((request) => request.method == 'DELETE'), hasLength(1));
    await app.close();
  });

  testWidgets('water is counted, taken back, and kept in the Keychain only', (tester) async {
    final store = MemoryStore();
    final server = DayServer();
    final app = await startDay(tester, server, store: store);
    server.asked.clear();
    app.container.listen(glassesProvider, (_, _) {});
    await app.open(const Scaffold(body: SingleChildScrollView(child: WaterPane())));
    await app.press(app.words('front.addGlass'));
    await app.press(app.words('front.addGlass'));
    expect(app.container.read(glassesProvider)?.count, 2);
    await app.press(app.words('front.takeBack'));
    expect(app.container.read(glassesProvider)?.count, 1);
    expect(jsonDecode(store.held['water']!), containsPair('glasses', 1));
    expect(server.asked.where((request) => request.method != 'GET'), isEmpty);
    await app.close();
  });

  testWidgets('a reminder is asked for only when it is turned on, and a refusal is said', (tester) async {
    final bell = QuietBell()..isAllowed = false;
    final app = await startDay(tester, DayServer(), bell: bell);
    await app.open(const FastTimesPage());
    expect(bell.asked, 0);
    final iftar = find.widgetWithText(Toggle, app.translate('app.remind.iftar'));
    await app.press(iftar);
    expect(bell.asked, 1);
    expect(app.words('app.remind.blocked'), findsOneWidget);
    bell.isAllowed = true;
    await app.press(iftar);
    expect(app.words('app.remind.blocked'), findsNothing);
    expect(bell.rings, hasLength(18));
    expect(app.container.read(reminderChoiceProvider).value?.iftar, isTrue);
    await app.close();
  });

  testWidgets('a kept fast is saved with the place and rules that were there', (tester) async {
    final server = DayServer();
    final app = await startDay(tester, server);
    await app.open(const FastTimesPage());
    final calendar = dtoOf('calendar', FastCalendarDto.read);
    final monday = calendar.fasts.firstWhere((fast) => fast.slug == 'monday');
    await tester.scrollUntilVisible(find.widgetWithText(Toggle, monday.name), 200, scrollable: find.byType(Scrollable).last);
    await app.press(find.widgetWithText(Toggle, monday.name));
    expect(server.choice['place'], 'dhaka');
    expect(server.choice['fasts'], ['monday']);
    await app.close();
  });

  testWidgets('a visitor picks a place; it stays on the phone and nobody is told whose it is', (tester) async {
    final store = MemoryStore();
    final server = DayServer();
    final app = await startDay(tester, server, isSignedIn: false, store: store);
    await app.open(const FastTimesPage());
    await app.press(find.widgetWithText(WordKey, app.translate('fastTimes.pick')));
    expect(find.byType(PlacePage), findsOneWidget);
    await app.type('ঢাকা');
    await app.press(find.text('ঢাকা'));
    expect(find.byType(PlacePage), findsNothing);
    expect(app.words('fastTimes.pick'), findsNothing);
    expect(jsonDecode(store.held['fasting']!), containsPair('place', 'dhaka'));
    expect(server.asked.where((request) => request.method != 'GET' || request.headers.containsKey('authorization')), isEmpty);
    await app.close();
  });

  testWidgets('the search finds conditions and foods, and says when there is nothing', (tester) async {
    final app = await startDay(tester, DayServer());
    await app.open(const Spotlight());
    await app.type('ডায়াবেটিস');
    expect(find.text('ডায়াবেটিস'), findsWidgets);
    await app.type(_food().name);
    expect(find.text(_food().name), findsWidgets);
    await app.type('qqqq');
    expect(app.words('spotlight.none'), findsOneWidget);
    await app.close();
  });

  testWidgets('another device is signed out after a question', (tester) async {
    final server = DayServer();
    final app = await startDay(tester, server);
    await app.open(const AccountPage());
    await tester.scrollUntilVisible(find.text('Chrome · Windows'), 200, scrollable: find.byType(Scrollable).last);
    await app.press(find.bySemanticsLabel('Chrome · Windows: ${app.translate('auth.signOut')}'));
    await app.press(app.words('auth.signOut'));
    expect(
      [
        for (final request in server.asked)
          if (request.method == 'DELETE') request.url.path,
      ],
      ['/api/v1/me/devices/7'],
    );
    await app.close();
  });

  testWidgets('deleting the account: a wrong password changes nothing, the right one leaves nothing on the phone', (tester) async {
    final server = DayServer();
    final store = MemoryStore();
    final app = await startDay(tester, server, store: store);
    await app.container.read(waterProvider.future);
    app.container.read(waterProvider.notifier).keep(app.container.read(waterProvider).value!.counted(2, until: DateTime.utc(2030), now: DateTime.utc(2026)));
    await app.open(const AccountPage());
    await tester.scrollUntilVisible(app.words('app.account.delete'), 200, scrollable: find.byType(Scrollable).last);
    await app.press(app.words('app.account.delete'));
    expect(find.byType(DeletePage), findsOneWidget);

    await app.press(find.byType(WordKey));
    expect(app.words('app.account.deleteAsk'), findsNothing);
    await app.type('wrong password');
    await app.press(find.byType(WordKey));
    expect(app.words('app.account.deleteAsk'), findsOneWidget);
    await app.press(app.words('ask.cancel'));
    expect(server.asked.where((request) => request.method == 'DELETE'), isEmpty);
    await app.press(find.byType(WordKey));
    await app.press(app.words('app.account.delete'));
    expect(find.text('পাসওয়ার্ড ঠিক নেই'), findsOneWidget);
    expect((server.hasAccount, app.container.read(sessionProvider) == null), (true, false));

    await app.type(testPassword);
    await app.press(find.byType(WordKey));
    await app.press(app.words('app.account.delete'));
    expect((server.hasAccount, app.container.read(sessionProvider)), (false, null));
    expect((find.byType(DeletePage).evaluate().length, find.byType(AccountPage).evaluate().length), (0, 0));
    expect(app.words('app.account.deleted'), findsWidgets);
    expect(store.held.keys.where((name) => name != 'device'), isEmpty);
    await app.close();
  });
}
