import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/account/person_page.dart';
import 'package:pathya/app/condition/condition_page.dart';
import 'package:pathya/app/condition/conditions_page.dart';
import 'package:pathya/app/cook/cook_page.dart';
import 'package:pathya/app/medicines/add_medicine_page.dart';
import 'package:pathya/app/medicines/medicine_page.dart';
import 'package:pathya/app/medicines/medicines_page.dart';
import 'package:pathya/app/plan/treat_pane.dart';
import 'package:pathya/app/read/post_page.dart';
import 'package:pathya/app/read/posts_page.dart';
import 'package:pathya/app/recipe/recipe_page.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/opener.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/tab.dart';

import '../infra/phone.dart';
import 'day_app.dart';

final _condition = dtoOf('bootstrap', BootstrapDto.read).conditions.firstWhere((condition) => condition.slug == 'diabetes');
final _post = readList(fixture('posts'), 'posts', PostCardDto.read).firstWhere((post) => post.slug == 'ramadan-and-diabetes');
final _person = readList(fixture('people'), 'people', PersonDto.read).last;
final _recipes = readList(fixture('recipes'), 'recipes', RecipeCardDto.read);
const _dal = (slug: 'masoor-dal-low-oil', title: 'ডাল', image: null);

Widget _treat() => SubPage(
  title: 'x',
  slivers: [SliverToBoxAdapter(child: TreatPane(person: 65, treat: dtoOf('plan', PersonalPlanDto.read).treat!))],
);

final Map<String, Widget Function()> _pages = {
  'the conditions': () => const ConditionsPage(),
  'a condition': () => ConditionPage(condition: _condition),
  'a recipe': () => const RecipePage(recipe: _dal),
  'cook mode': () => CookPage(recipe: dtoOf('recipe', RecipeDto.read)),
  'my medicines': () => const MedicinesPage(),
  'the check of medicines': () => const MedicinesPage(start: MedicinePlace.check),
  'every medicine': () => const MedicinesPage(start: MedicinePlace.all),
  'a medicine': () => const MedicinePage(medicine: (slug: 'warfarin', name: 'Warfarin')),
  'a medicine to write down': () => AddMedicinePage(person: 65, preset: dtoOf('medicine', MedicineDetailDto.read).generic),
  'the articles': () => const PostsPage(),
  'an article': () => PostPage(post: _post),
  'one of the family': () => PersonPage(person: _person),
  'the treat day': _treat,
};

class _Opener implements Opener {
  _Opener({required this.can});

  final bool can;
  final List<Uri> asked = [];

  @override
  Future<bool> open(Uri address) async {
    asked.add(address);
    return can;
  }
}

void main() {
  for (final MapEntry(key: name, value: page) in _pages.entries) {
    testWidgets('$name fits the smallest phone with text twice as large', (tester) async {
      final app = await startDay(tester, DayServer(), phone: smallestPhone);
      await app.open(page());
      await app.walk();
      expect(tester.takeException(), isNull);
      await app.close();
    });

    for (final isDark in [false, true]) {
      testWidgets('$name: everything to press is large enough and named, every word can be read, ${isDark ? 'dark' : 'light'}', (tester) async {
        final handle = tester.ensureSemantics();
        // so tall that the whole page is in sight: words that lie under the glass bar while a page is scrolled are not there to be read
        final app = await startDay(tester, DayServer(), phone: (size: const Size(390, 6000), text: 1, isDark: isDark));
        await app.open(page());
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
        await app.close();
      });
    }
  }

  testWidgets('a page that cannot be loaded says so and loads when asked again', (tester) async {
    for (final page in [ConditionPage(condition: _condition), const RecipePage(recipe: _dal), PostPage(post: _post), const PostsPage()]) {
      final server = DayServer()..isUp = false;
      final app = await startDay(tester, server);
      await app.open(page);
      expect(app.words('outage.checkNow'), findsOneWidget);
      server.isUp = true;
      await app.press(app.words('outage.checkNow'));
      expect(app.words('outage.checkNow'), findsNothing);
      await app.close();
    }
  });

  testWidgets('from a condition to its foods', (tester) async {
    final app = await startDay(tester, DayServer());
    await app.open(ConditionPage(condition: _condition));
    await app.reach(app.words('dash.seeFoods'));
    await app.press(app.words('dash.seeFoods'));
    expect(find.byType(ConditionPage), findsNothing);
    expect([app.container.read(foodFilterProvider).condition, app.container.read(tabProvider)], ['diabetes', AppTab.foods]);
    await app.close();
  });

  testWidgets('the recipes: search, kind, what suits the reader, and nothing found', (tester) async {
    final app = await startDay(tester, DayServer()..recipes = _recipes, tab: AppTab.recipes);
    int count() => _recipes.where((recipe) => find.text(recipe.title).evaluate().isNotEmpty).length;
    expect(count(), greaterThan(0));
    await app.press(app.words('recipes.kinds.drink'));
    expect(count(), 1);
    await app.type('zzzz');
    expect(app.words('recipes.none'), findsOneWidget);
    await app.press(app.words('list.reset'));
    expect(app.words('recipes.none'), findsNothing);
    expect(app.words('recipes.forMe'), findsOneWidget);
    await app.press(app.words('list.sort'));
    await app.press(app.words('list.sorts.az'));
    expect(app.words('list.sorts.az'), findsOneWidget);
    await app.close();
  });

  testWidgets('a recipe: ingredients are ticked, the video opens outside, and a phone that cannot says so', (tester) async {
    for (final can in [true, false]) {
      final opener = _Opener(can: can);
      final app = await startDay(tester, DayServer(), opener: opener);
      await app.open(const RecipePage(recipe: _dal));
      final recipe = dtoOf('recipe', RecipeDto.read);
      await app.press(app.words('video.openOn'));
      expect(opener.asked, [Uri.parse(recipe.videoUrl!)]);
      expect(app.words('app.video.failed'), can ? findsNothing : findsOneWidget);
      await app.reach(find.text(recipe.ingredients.first.item));
      await app.press(find.text(recipe.ingredients.first.item));
      expect(app.words('recipes.ticked', {'n': 1, 'm': recipe.ingredients.length}), findsOneWidget);
      await app.close();
    }
  });
}
