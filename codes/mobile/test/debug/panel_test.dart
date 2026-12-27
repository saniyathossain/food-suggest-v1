import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/pathya_app.dart';
import 'package:pathya/config/build.dart';
import 'package:pathya/debug/frames.dart';
import 'package:pathya/debug/speed.dart';
import 'package:pathya/debug/store.dart';
import 'package:pathya/debug/tools.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/state/catalog.dart';

import '../infra/phone.dart';
import 'store_test.dart' show callOf;

void main() {
  testWidgets('opens over the app, finds a call, shows it, and hides its button', (tester) async {
    calm(tester);
    final calls = CallStore()
      ..add(callOf({'condition': 'diabetes'}))
      ..add(callOf(const {}, status: 500));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...onPhone(
            pagePhone(),
            build: const Build(variant: Variant.debug, server: 'http://localhost:8110', version: '0.1.0'),
          ),
          foodsProvider.overrideWith((ref, asked) async => <FoodSearchDto>[]),
          startProvider.overrideWith((ref) async => throw const ApiError(0, '')),
        ],
        child: PathyaApp(
          over: (context, page) => DebugTools(
            calls: calls,
            speed: SpeedWatch(frames: FrameWatch()),
            child: page!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Open the debug tools'));
    await tester.pumpAndSettle();
    expect(find.text('GET /foods'), findsNWidgets(2));

    await tester.enterText(find.byType(TextField), '500');
    await tester.pumpAndSettle();
    expect(find.text('GET /foods'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '200');
    await tester.pumpAndSettle();
    await tester.tap(find.text('GET /foods'));
    await tester.pumpAndSettle();
    expect(find.text('Copy the curl'), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('[masked]').last, 300, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('diabetes'), findsNothing);

    await tester.scrollUntilVisible(find.bySemanticsLabel('Back to the list'), -300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.bySemanticsLabel('Back to the list'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('App'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.textContaining('Hide the button'), 300, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.textContaining('Hide the button'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Open the debug tools'), findsNothing);
  });
}
