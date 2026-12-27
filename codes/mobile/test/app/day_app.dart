import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/pathya_app.dart';
import 'package:pathya/app/spotlight/spotlight.dart';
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
  /// whether a dish fits what is asked for
  bool hasIdea = true;
  bool isUp = true;
  bool hasAccount = true;
  final List<Request> asked = [];
  final List<Map<String, Object?>> made = [];

  /// the recipes of the list; none for pages that are not about them
  List<RecipeCardDto> recipes = const [];
  Map<String, Object?> choice = fixture('fasting_choice')! as Map<String, Object?>;

  /// the dishes of the account, by their key
  final Map<String, Map<String, Object?>> dishes = {};

  Map<String, Object?> medicines = fixture('my_medicines')! as Map<String, Object?>;

  static Object? _generic() => (fixture('medicine')! as Map<String, Object?>)['generic'];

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
    if (path.startsWith('/me/dishes')) {
      final key = request.url.pathSegments.last;
      if (request.method == 'DELETE') dishes.remove(key);
      if (request.method == 'PUT') dishes[key] = body! as Map<String, Object?>;
      if (request.method != 'GET') return Response('', 204);
      return jsonAnswer({
        'dishes': [
          for (final MapEntry(:key, value: dish) in dishes.entries)
            {
              ...dish,
              'key': key,
              'kcal': 210,
              'parts': [
                for (final part in dish['parts']! as List<Object?>) {...part! as Map<String, Object?>, 'name': 'Food'},
              ],
            },
        ],
        'most': 5,
      });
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
    if (path.startsWith('/me/profiles/') && path.endsWith('/medicines')) return jsonAnswer(medicines);
    return switch (path) {
      '/library/medicines' => jsonAnswer(fixture('medicines')),
      '/library/medicines/check' => jsonAnswer(fixture('medicine_check')),
      '/library/medicines/warfarin' => jsonAnswer(fixture('medicine')),
      '/medicines/search' => jsonAnswer([
        {'medicine_id': 41, 'brand': 'Warin', 'company': 'Incepta', 'strength': '5 mg', 'form': 'tablet', 'generic': _generic()},
      ]),
      '/auth/me' => jsonAnswer(fixture('me')),
      '/fasting/calendar' when request.url.queryParameters['place'] == null => jsonAnswer(_nowhere()),
      '/fasting/calendar' => jsonAnswer(fixture('calendar')),
      '/places' => jsonAnswer(fixture('places')),
      '/conditions/diabetes' => jsonAnswer(fixture('condition')),
      '/recipes/masoor-dal-low-oil' => jsonAnswer(fixture('recipe')),
      '/kitchen/moods' => jsonAnswer(fixture('moods')),
      '/kitchen/idea' => jsonAnswer(hasIdea ? fixture('idea') : {'idea': null}),
      '/recipes/figures' => jsonAnswer(fixture('dish')),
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
    // to the middle: at the upper edge it would lie under the glass bar, and the bar would be pressed
    await Scrollable.ensureVisible(tester.element(what.last), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(what.last);
    await tester.pumpAndSettle();
  }

  /// scrolls down the open page until [what] is built, for lists that build their rows as they come
  Future<void> reach(Finder what) async {
    final pages = find.byType(CustomScrollView);
    final page = pages.evaluate().isEmpty || find.byType(Spotlight).evaluate().isNotEmpty
        ? find.byWidgetPredicate((widget) => widget is ScrollView).last
        : pages.last;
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
    // the search is a pane with a list of its own over the page
    final page = switch (find.byType(CustomScrollView)) {
      _ when find.byType(Spotlight).evaluate().isNotEmpty => find.byType(ListView),
      // cook mode is pages to turn, each with a scroll of its own
      final slivers when slivers.evaluate().isEmpty => find.byType(SingleChildScrollView),
      final slivers => slivers,
    }.last;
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
  QuietScreen? awake,
  Opener? opener,
  AppTab tab = AppTab.more,
  TargetPlatform? platform,
  String? passesTo,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = phone.size;
  tester.platformDispatcher
    ..textScaleFactorTestValue = phone.text
    ..platformBrightnessTestValue = phone.isDark ? Brightness.dark : Brightness.light;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  if (!server.isUp) calm(tester);
  final foods = readList(fixture('foods'), 'foods', FoodSearchDto.read);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...onPhone(
          pagePhone(session: isSignedIn ? keptSession() : null, store: store),
          answer: server.call,
          bell: bell,
          awake: awake,
        ),
        tabProvider.overrideWith(() => _On(tab)),
        if (opener != null) openerProvider.overrideWithValue(opener),
        minuteProvider.overrideWith(_Morning.new),
        configProvider.overrideWith((ref) async => AppConfigDto.read({...fixture('config')! as Map<String, Object?>, 'passes_to': passesTo}, 'config')),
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
      child: PathyaApp(platform: platform),
    ),
  );
  await tester.pumpAndSettle();
  return DayApp(tester, ProviderScope.containerOf(tester.element(find.byType(PathyaApp))));
}
