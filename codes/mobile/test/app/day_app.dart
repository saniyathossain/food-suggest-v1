import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/pathya_app.dart';
import 'package:pathya/domain/words.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/infra/opener.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/opener.dart';
import 'package:pathya/state/preferences.dart';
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
  DateTime build() => DateTime.utc(2026, 12, 27, 9);
}

const testPassword = 'a password';

/// The private server as far as these pages need it.
class DayServer {
  bool isUp = true;
  bool hasAccount = true;
  final List<Request> asked = [];
  final List<Map<String, Object?>> made = [];

  /// the recipes of the list; none for pages that are not about them
  List<RecipeCardDto> recipes = const [];
  Map<String, Object?> choice = fixture('fasting_choice')! as Map<String, Object?>;

  Future<Response> call(Request request) async {
    if (!isUp) throw ClientException('gone');
    asked.add(request);
    final path = request.url.path.replaceFirst('/api/v1', '');
    final body = request.body.isEmpty ? null : jsonDecode(request.body);
    if (request.method == 'DELETE' && path == '/me') {
      if ((body! as Map<String, Object?>)['password'] != testPassword) {
        return jsonAnswer({
          'error': 'validation failed',
          'code': 'validation_failed',
          'fields': {'password': 'পাসওয়ার্ড ঠিক নেই'},
        }, status: 422);
      }
      hasAccount = false;
      return Response('', 204);
    }
    if (request.method == 'DELETE' || path.contains('/treat-day')) return Response('', 204);
    if (path.startsWith('/me/profiles') && !path.endsWith('/meals') && !path.endsWith('/fasting') && request.method != 'GET') return jsonAnswer({'id': 65});
    if (path.endsWith('/meals') && request.method == 'POST') {
      made.add({...body! as Map<String, Object?>, 'id': 900 + made.length});
      return jsonAnswer({'id': made.last['id']}, status: 201);
    }
    if (path.endsWith('/meals')) return jsonAnswer(_log(request.url.queryParameters['date']!));
    if (path.startsWith('/me/profiles/') && path.endsWith('/fasting')) {
      if (request.method == 'PUT') choice = {...choice, ...body! as Map<String, Object?>};
      return jsonAnswer(choice);
    }
    return switch (path) {
      '/auth/me' => jsonAnswer(fixture('me')),
      '/fasting/calendar' when request.url.queryParameters['place'] == null => jsonAnswer(_nowhere()),
      '/fasting/calendar' => jsonAnswer(fixture('calendar')),
      '/places' => jsonAnswer(fixture('places')),
      '/conditions/diabetes' => jsonAnswer(fixture('condition')),
      '/recipes/masoor-dal-low-oil' => jsonAnswer(fixture('recipe')),
      '/posts' => jsonAnswer(fixture('posts')),
      '/posts/ramadan-and-diabetes' => jsonAnswer(fixture('post')),
      '/me/devices' => jsonAnswer([
        ...fixture('devices')! as List<Object?>,
        {'id': 7, 'kind': 'web', 'name': 'Chrome · Windows', 'last_seen_on': '2026-12-20', 'is_this': false},
        {'id': 8, 'kind': 'app', 'name': 'iPhone 13 mini', 'last_seen_on': '2026-12-02', 'is_this': false},
      ]),
      _ => jsonAnswer({'error': 'not found', 'code': 'not_found'}, status: 404),
    };
  }

  static Map<String, Object?> _nowhere() {
    final calendar = fixture('calendar')! as Map<String, Object?>;
    return {
      ...calendar,
      'place': null,
      'days': [
        for (final day in calendar['days']! as List<Object?>) {...day! as Map<String, Object?>, 'times': null},
      ],
    };
  }

  Map<String, Object?> _log(String day) {
    final log = fixture('day_log')! as Map<String, Object?>;
    final entries = log['entries']! as List<Object?>;
    return {
      ...log,
      'date': day,
      'entries': [
        if (day == '2026-12-27') ...entries,
        for (final meal in made)
          if (meal['eaten_on'] == day)
            {
              ...entries.first! as Map<String, Object?>,
              'id': meal['id'],
              'food': meal['food'],
              'name': meal['food'],
              'meal': meal['meal'],
              'grams': meal['grams'],
            },
      ],
    };
  }
}

Body dtoOf<Body>(String name, Reader<Body> read) => read(fixture(name), name);

typedef TestPhone = ({Size size, double text, bool isDark});

const usualPhone = (size: Size(390, 844), text: 1.0, isDark: false);
const smallestPhone = (size: Size(320, 568), text: 2.0, isDark: false);

class DayApp {
  DayApp(this.tester, this.container);

  final WidgetTester tester;
  final ProviderContainer container;

  Translate get translate => container.read(translateProvider);

  Future<void> open(Widget page) async {
    tester.state<NavigatorState>(find.byType(Navigator).first).push(MaterialPageRoute<void>(builder: (_) => page)).ignore();
    await tester.pumpAndSettle();
  }

  Finder words(String key, [Map<String, Object> values = const {}]) => find.text(translate(key, values));

  Future<void> press(Finder what) async {
    await tester.ensureVisible(what.last);
    await tester.pumpAndSettle();
    await tester.tap(what.last);
    await tester.pumpAndSettle();
  }

  /// scrolls down the open page until [what] is built, for lists that build their rows as they come
  Future<void> reach(Finder what) async {
    final page = find.byType(CustomScrollView).last;
    await tester.scrollUntilVisible(
      what,
      300,
      scrollable: find.descendant(of: page, matching: find.byType(Scrollable)).first,
    );
    await tester.pumpAndSettle();
  }

  Future<void> type(String words, {int at = 0}) async {
    await tester.enterText(find.byType(TextField).at(at), words);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  /// From the top to the very end: every pane is laid out once, and any overflow fails the test by itself.
  Future<void> walk({Future<void> Function()? onEach}) async {
    final page = find.byType(CustomScrollView).last;
    final scroll = tester.state<ScrollableState>(find.descendant(of: page, matching: find.byType(Scrollable)).first).position;
    while (true) {
      await onEach?.call();
      if (scroll.pixels >= scroll.maxScrollExtent) return;
      scroll.jumpTo((scroll.pixels + 260).clamp(0, scroll.maxScrollExtent));
      await tester.pumpAndSettle();
    }
  }

  Future<void> close() => tester.pumpWidget(const SizedBox());
}

Future<DayApp> startDay(
  WidgetTester tester,
  DayServer server, {
  TestPhone phone = usualPhone,
  bool isSignedIn = true,
  MemoryStore? store,
  QuietBell? bell,
  Opener? opener,
  AppTab tab = AppTab.more,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = phone.size;
  tester.platformDispatcher
    ..textScaleFactorTestValue = phone.text
    ..platformBrightnessTestValue = phone.isDark ? Brightness.dark : Brightness.light;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final foods = readList(fixture('foods'), 'foods', FoodSearchDto.read);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...onPhone(
          pagePhone(session: isSignedIn ? keptSession() : null, store: store),
          answer: server.call,
          bell: bell,
        ),
        tabProvider.overrideWith(() => _On(tab)),
        if (opener != null) openerProvider.overrideWithValue(opener),
        minuteProvider.overrideWith(_Morning.new),
        configProvider.overrideWith((ref) async => dtoOf('config', AppConfigDto.read)),
        startProvider.overrideWith((ref) async => dtoOf('bootstrap', BootstrapDto.read)),
        seasonProvider.overrideWith((ref) async => foods),
        foodsProvider.overrideWith(
          (ref, asked) async => [
            for (final food in foods)
              if (food.name.contains(asked.words)) food,
          ],
        ),
        recipesProvider.overrideWith((ref) async => server.recipes),
        peopleProvider.overrideWith((ref) async => readList(fixture('people'), 'people', PersonDto.read)),
        weeksProvider.overrideWith((ref, person) async => dtoOf('weeks', MealRangeDto.read)),
        planOfProvider.overrideWith((ref, person) async => dtoOf('plan', PersonalPlanDto.read)),
      ],
      child: const PathyaApp(),
    ),
  );
  await tester.pumpAndSettle();
  return DayApp(tester, ProviderScope.containerOf(tester.element(find.byType(PathyaApp))));
}
