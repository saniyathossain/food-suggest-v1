import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/idea/idea_page.dart';
import 'package:pathya/app/maker/maker_page.dart';
import 'package:pathya/app/pathya_app.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/app/tab_bar.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/tab.dart';

import '../infra/phone.dart';

/// A pull at the top asks again on every page, also on those without data of their own.
void main() {
  Future<int Function()> open(WidgetTester tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    var asked = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...onPhone(pagePhone()),
          startProvider.overrideWith((ref) async {
            asked += 1;
            throw StateError('no start in this test');
          }),
          seasonProvider.overrideWith((ref) async => []),
          foodsProvider.overrideWith((ref, about) async => []),
          recipesProvider.overrideWith((ref) async => []),
        ],
        child: const PathyaApp(),
      ),
    );
    await tester.pumpAndSettle();
    return () => asked;
  }

  Future<void> pull(WidgetTester tester) async {
    await tester.fling(find.byType(CustomScrollView).last, const Offset(0, 420), 1000);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  testWidgets('every tab can be pulled', (tester) async {
    await open(tester);
    final container = ProviderScope.containerOf(tester.element(find.byType(TabBarOfGlass)));
    for (final tab in AppTab.values) {
      container.read(tabProvider.notifier).open(tab);
      await tester.pumpAndSettle();
      expect(find.byType(RefreshIndicator), findsOneWidget, reason: tab.name);
    }
  });

  testWidgets('More asks again for what the whole app stands on', (tester) async {
    final asked = await open(tester);
    ProviderScope.containerOf(tester.element(find.byType(TabBarOfGlass))).read(tabProvider.notifier).open(AppTab.more);
    await tester.pumpAndSettle();
    final before = asked();
    await pull(tester);
    expect(asked(), before + 1);
  });

  for (final page in [const IdeaPage(), const MakerPage()]) {
    testWidgets('$page can be pulled', (tester) async {
      final asked = await open(tester);
      openPage(tester.element(find.byType(TabBarOfGlass)), page);
      await tester.pumpAndSettle();
      final before = asked();
      await pull(tester);
      expect(asked(), before + 1);
    });
  }
}
