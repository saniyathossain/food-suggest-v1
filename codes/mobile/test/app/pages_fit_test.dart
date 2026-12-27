import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show CustomScrollView, Offset, Size;
import 'package:pathya/app/pathya_app.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/kit/verdict_chip.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/tab.dart';

import '../infra/phone.dart';

const _food = FoodSearchDto(
  slug: 'rice',
  name: 'লাল চালের ভাত, সঙ্গে লম্বা একটি নাম',
  origin: FoodOrigin.local,
  season: [],
  inSeason: true,
  category: 'grains',
  macros: MacrosDto(kcal: 123, form: ''),
  hasSwaps: false,
  verdicts: [FoodVerdictDto(condition: 'thyroid', verdict: Verdict.limit, reason: '')],
);
const _other = FoodSearchDto(
  slug: 'fish',
  name: 'ইলিশ',
  origin: FoodOrigin.local,
  season: [],
  inSeason: true,
  category: 'proteins',
  hasSwaps: false,
  verdicts: [
    FoodVerdictDto(condition: 'thyroid', verdict: Verdict.recommended, reason: ''),
    FoodVerdictDto(condition: 'gout', verdict: Verdict.avoid, reason: ''),
  ],
);
const _recipe = RecipeCardDto(
  slug: 'oats',
  kind: RecipeKind.main,
  title: 'দই দিয়ে রাতে ভেজানো ওটস',
  summary: '',
  minutes: 10,
  servings: 2,
  difficulty: Difficulty.easy,
  fit: [],
  hasVideo: true,
  prepMinutes: 10,
  cookMinutes: 0,
  ingredientCount: 4,
);

class _On extends TabKeeper {
  _On(this.tab);

  final AppTab tab;

  @override
  AppTab build() => tab;
}

Future<void> _open(WidgetTester tester, AppTab tab, {double text = 1}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(320, 568);
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...onPhone(pagePhone()),
        tabProvider.overrideWith(() => _On(tab)),
        startProvider.overrideWith((ref) async => throw StateError('no start in this test')),
        conditionNamesProvider.overrideWithValue({'thyroid': 'থাইরয়েড (হাইপোথাইরয়েড)', 'gout': 'গেঁটে বাত (গাউট)'}),
        groupNamesProvider.overrideWithValue({'grains': 'ভাত, রুটি ও শস্য', 'proteins': 'মাছ, মাংস ও ডিম'}),
        seasonProvider.overrideWith((ref) async => [_food, _other]),
        foodsProvider.overrideWith((ref, asked) async => [_food, _other]),
        recipesProvider.overrideWith((ref) async => [_recipe, _recipe]),
      ],
      child: const PathyaApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  // an overflow of any row fails the test by itself
  for (final tab in AppTab.values) {
    testWidgets('${tab.name} fits the smallest phone with text twice as large', (tester) async {
      await _open(tester, tab, text: 2);
      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -400), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the names in the tab bar stay whole with very large text', (tester) async {
    await _open(tester, AppTab.today, text: 2.6);
    for (final word in ['আজ', 'আমার প্ল্যান', 'খাবার', 'রেসিপি', 'আরও']) {
      final paragraph = tester.renderObject<RenderParagraph>(find.descendant(of: find.byType(Press), matching: find.text(word)).last);
      expect(paragraph.didExceedMaxLines, isFalse, reason: word);
      expect(paragraph.size.width, greaterThanOrEqualTo(paragraph.getMaxIntrinsicWidth(double.infinity).floorToDouble()), reason: word);
    }
  });

  testWidgets('a condition narrows the foods to those it speaks of, the advised first, and its key takes it off', (tester) async {
    await _open(tester, AppTab.foods);
    final container = ProviderScope.containerOf(tester.element(find.byType(CustomScrollView)));
    container.read(foodFilterProvider.notifier).only(condition: 'thyroid');
    await tester.pumpAndSettle();
    expect(tester.widgetList<VerdictChip>(find.byType(VerdictChip)).map((chip) => chip.verdict), [Verdict.recommended, Verdict.limit]);
    container.read(foodFilterProvider.notifier).only(condition: 'gout');
    await tester.pumpAndSettle();
    expect(find.text('ইলিশ'), findsOneWidget);
    expect(find.text(_food.name), findsNothing);
    await tester.tap(find.bySemanticsLabel(RegExp('গেঁটে বাত.*, সরান')));
    await tester.pumpAndSettle();
    expect(find.text(_food.name), findsOneWidget);
  });
}
