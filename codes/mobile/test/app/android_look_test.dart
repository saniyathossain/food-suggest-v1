import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/condition/conditions_page.dart';
import 'package:pathya/app/pathya_app.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/app/tab_bar.dart';
import 'package:pathya/domain/words.dart';
import 'package:pathya/generated/palette.dart';
import 'package:pathya/generated/words_bn.dart';
import 'package:pathya/kit/glass.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/language.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/tab.dart';

import '../infra/phone.dart';

const _keys = 24.0;

Future<ProviderContainer> _open(WidgetTester tester, TargetPlatform platform, {double text = 1}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(320, 568)
    ..padding = const FakeViewPadding(top: 30, bottom: _keys);
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...onPhone(pagePhone()),
        startProvider.overrideWith((ref) async => throw StateError('no start in this test')),
        seasonProvider.overrideWith((ref) async => []),
        foodsProvider.overrideWith((ref, asked) async => []),
        recipesProvider.overrideWith((ref) async => []),
      ],
      child: PathyaApp(platform: platform),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(TabBarOfGlass)));
}

void main() {
  for (final (platform, under) in [(TargetPlatform.android, 8), (TargetPlatform.iOS, 4)]) {
    testWidgets('the bar floats above the keys of the phone, ${platform.name}', (tester) async {
      await _open(tester, platform);
      final bar = tester.getRect(find.byType(TabBarOfGlass));
      expect((bar.left, bar.right, bar.bottom), (12, 308, 568 - _keys - under));
      final keys = find.descendant(of: find.byType(TabBarOfGlass), matching: find.byType(Press));
      expect(keys, findsNWidgets(AppTab.values.length + 1), reason: 'the pages and the search');
      for (final key in keys.evaluate()) {
        final room = tester.getRect(find.byWidget(key.widget));
        expect(room.height, greaterThan(platform == TargetPlatform.android ? 47.9 : 43.9));
        expect(room.width, greaterThan(43.9));
      }
    });
  }

  testWidgets('the bar draws in on the way down and comes back on the way up', (tester) async {
    await _open(tester, TargetPlatform.iOS);
    final bar = find.byType(TabBarOfGlass);
    Rect capsule() => tester.getRect(find.descendant(of: bar, matching: find.byType(Glass)).first);
    final wide = capsule().width;
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(capsule().size, const Size(Bars.dockSmall, Bars.dockSmall));
    // a press on the drop only widens it again
    await tester.tapAt(capsule().center);
    await tester.pumpAndSettle();
    expect(capsule().width, wide);
  });

  testWidgets('the lens can be dragged to another page', (tester) async {
    final container = await _open(tester, TargetPlatform.iOS);
    final signs = find.descendant(of: find.byType(TabBarOfGlass), matching: find.byType(Press));
    final way = tester.getCenter(signs.at(3)) - tester.getCenter(signs.first);
    await tester.timedDragFrom(tester.getCenter(signs.first), way, const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(container.read(tabProvider), AppTab.values[3]);
  });

  testWidgets('back leads to Today first, and out of the app only from there', (tester) async {
    final container = await _open(tester, TargetPlatform.android);
    for (final tab in AppTab.values.skip(1)) {
      container.read(tabProvider.notifier).open(tab);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(container.read(tabProvider), AppTab.today);
    }
    final way = find.byWidgetPredicate((widget) => widget is PopScope);
    expect(tester.widget<PopScope<dynamic>>(way.first).canPop, isTrue);
  });

  testWidgets('every page fits with text twice as large', (tester) async {
    final container = await _open(tester, TargetPlatform.android, text: 2);
    for (final tab in AppTab.values) {
      container.read(tabProvider.notifier).open(tab);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a page over the tabs has its arrow in the bar, 48 wide', (tester) async {
    await _open(tester, TargetPlatform.android);
    openPage(tester.element(find.byType(TabBarOfGlass)), const ConditionsPage());
    await tester.pumpAndSettle();
    final back = find.byWidgetPredicate((widget) => widget is Press && widget.label == translator(banglaWords, Language.bn)('profile.back'));
    final room = tester.getRect(back);
    expect((room.left, room.size), (4, const Size(48, 48)));
    expect(find.descendant(of: back, matching: find.byType(Glass)), findsNothing);
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(back, findsNothing);
  });

  testWidgets('a phone that cannot blur gets the same bar without a live blur', (tester) async {
    for (final isPlain in [true, false]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: themeOf(lightPalette, Brightness.light, Language.bn),
          home: PlainGlass(
            isPlain: isPlain,
            child: const Glass(radius: BorderRadius.all(Radius.circular(20)), child: SizedBox.square(dimension: 60)),
          ),
        ),
      );
      expect(find.byType(BackdropFilter), isPlain ? findsNothing : findsOneWidget);
    }
  });
}
