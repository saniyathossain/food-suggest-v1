import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show CustomScrollView, Opacity, Size;
import 'package:pathya/app/pathya_app.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/tab.dart';

import '../infra/phone.dart';

const _rice = FoodSearchDto(
  slug: 'white-rice',
  name: 'সাদা ভাত',
  origin: FoodOrigin.local,
  season: [],
  inSeason: false,
  category: 'grains',
  macros: MacrosDto(kcal: 130, form: ''),
  hasSwaps: true,
  verdicts: [
    FoodVerdictDto(condition: 'fatty-liver', verdict: Verdict.limit, reason: ''),
    FoodVerdictDto(condition: 'diabetes', verdict: Verdict.avoid, reason: ''),
  ],
);

class _OnFoods extends TabKeeper {
  @override
  AppTab build() => AppTab.foods;
}

Future<void> _open(WidgetTester tester, Future<List<FoodSearchDto>> Function() foods) => tester.pumpWidget(
  ProviderScope(
    overrides: [
      ...onPhone(pagePhone()),
      tabProvider.overrideWith(_OnFoods.new),
      startProvider.overrideWith((ref) => Completer<BootstrapDto>().future),
      foodsProvider.overrideWith((ref, asked) => foods()),
      conditionNamesProvider.overrideWithValue({'diabetes': 'ডায়াবেটিস', 'fatty-liver': 'ফ্যাটি লিভার'}),
    ],
    child: const PathyaApp(),
  ),
);

void main() {
  testWidgets('loading shows the shape of the list', (tester) async {
    await _open(tester, () => Completer<List<FoodSearchDto>>().future);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(Bones), findsOneWidget);
  });

  testWidgets('a food shows its name, its energy in Bangla digits and its strictest verdict first', (tester) async {
    await _open(tester, () async => [_rice]);
    await tester.pumpAndSettle();
    expect(find.text('সাদা ভাত'), findsOneWidget);
    expect(find.textContaining('১৩০'), findsOneWidget);
    expect(tester.getTopLeft(find.textContaining('ডায়াবেটিস')).dx, lessThan(tester.getTopLeft(find.textContaining('ফ্যাটি লিভার')).dx));
  });

  testWidgets('no answer says so, shows the request id, and "try again" asks again', (tester) async {
    var asked = 0;
    await _open(tester, () async {
      asked += 1;
      if (asked == 1) throw const ApiError(500, '', requestId: '5ec199c9-5cb1');
      return [_rice];
    });
    await tester.pumpAndSettle();
    expect(find.text('5ec199c9'), findsOneWidget);
    await tester.tap(find.text('আবার চেষ্টা করুন'));
    await tester.pumpAndSettle();
    expect((asked, find.text('সাদা ভাত').evaluate().length), (2, 1));
  });

  testWidgets('the language changes every word, and everything to press is large enough', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester, () async => []);
    await tester.pumpAndSettle();
    await tester.tap(find.text('আরও').last);
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    // tall enough that no word stands under the glass, where words are meant to fade
    tester.view.physicalSize = const Size(800, 3000) * tester.view.devicePixelRatio;
    addTearDown(tester.view.reset);
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await tester.ensureVisible(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Foods'), findsWidgets);
    handle.dispose();
  });

  testWidgets('the bar takes the name of the page only after its large title has scrolled away', (tester) async {
    await _open(tester, () async => List.filled(40, _rice));
    await tester.pumpAndSettle();
    double shown() => tester.widget<Opacity>(find.ancestor(of: find.text('খাবার'), matching: find.byType(Opacity)).first).opacity;
    expect(shown(), 0);
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(shown(), 1);
  });
}
