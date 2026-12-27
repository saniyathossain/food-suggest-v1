import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/account/lock_pane.dart';
import 'package:pathya/app/account/sign_in_page.dart';
import 'package:pathya/app/coming_back.dart';
import 'package:pathya/app/lock_gate.dart';
import 'package:pathya/generated/palette.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/language.dart';
import 'package:pathya/state/guard.dart';
import 'package:pathya/state/lock.dart';
import 'package:pathya/state/session.dart';

import '../infra/phone.dart';

const _away = [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused];
const _back = [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed];

void main() {
  late QuietGuard guard;
  late DateTime now;
  setUp(() {
    guard = QuietGuard();
    now = DateTime(2026, 12, 27, 9);
  });

  Future<ProviderContainer> open(WidgetTester tester, {required bool isLocked, double text = 1}) async {
    addTearDown(() => tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      ProviderScope(
        overrides: onPhone(
          pagePhone(session: keptSession(), isLocked: isLocked),
          guard: guard,
        ),
        child: ComingBack(
          now: () => now,
          child: MaterialApp(
            theme: themeOf(lightPalette, Brightness.light, Language.bn),
            builder: (context, pages) => MediaQuery.withClampedTextScaling(
              minScaleFactor: text,
              maxScaleFactor: text,
              child: LockGate(child: pages!),
            ),
            home: Scaffold(body: ListView(children: const [Text('my plan'), LockPane()])),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
  }

  Future<void> go(WidgetTester tester, List<AppLifecycleState> ways) async {
    ways.forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pumpAndSettle();
  }

  testWidgets('a locked app shows nothing at its start until the owner answers; closing the question leaves it shut', (tester) async {
    final handle = tester.ensureSemantics();
    guard.isOwner = false;
    final app = await open(tester, isLocked: true);
    expect((guard.asked, find.byType(LockPage).evaluate().length), (1, 1));
    expect(find.text('my plan'), findsNothing);
    expect(find.semantics.byLabel('my plan'), findsNothing);
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await tester.tap(find.text('তালা খুলুন'));
    await tester.pumpAndSettle();
    expect((guard.asked, app.read(lockProvider).isShut), (2, true));
    guard.isOwner = true;
    await tester.tap(find.text('তালা খুলুন'));
    await tester.pumpAndSettle();
    expect((find.text('my plan').evaluate().length, find.byType(LockPage).evaluate().length), (1, 0));
    handle.dispose();
  });

  testWidgets('it shuts after a while away, not after a moment, and also when the clock was turned back', (tester) async {
    final app = await open(tester, isLocked: true);
    guard.isOwner = false;
    for (final (away, isShut) in [(const Duration(minutes: 4), false), (const Duration(minutes: 5), true), (const Duration(minutes: -30), true)]) {
      await go(tester, _away);
      now = now.add(away);
      await go(tester, _back);
      expect(app.read(lockProvider).isShut, isShut, reason: '$away');
      guard.isOwner = true;
      await app.read(lockProvider.notifier).open('');
      await tester.pumpAndSettle();
      guard.isOwner = false;
    }
  });

  testWidgets('it is off until somebody turns it on, which only the owner of the phone can, on or off', (tester) async {
    final app = await open(tester, isLocked: false);
    final key = find.text('অ্যাপে তালা দিন');
    guard.hasCode = false;
    await tester.tap(key);
    await tester.pumpAndSettle();
    expect((find.textContaining('কিছুই দেওয়া নেই').evaluate().length, guard.asked, app.read(lockProvider).isOn), (1, 0, false));
    guard
      ..hasCode = true
      ..isOwner = false;
    await tester.tap(key);
    await tester.pumpAndSettle();
    expect(app.read(lockProvider).isOn, isFalse);
    guard.isOwner = true;
    await tester.tap(key);
    await tester.pumpAndSettle();
    expect(app.read(lockProvider), (isOn: true, isShut: false));
    guard.isOwner = false;
    await tester.tap(key);
    await tester.pumpAndSettle();
    expect(app.read(lockProvider).isOn, isTrue);
  });

  testWidgets('where nothing personal may be kept, the sign-in page says so in place of its form', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [...onPhone(pagePhone()), isClosedProvider.overrideWithValue(true)],
        child: MaterialApp(theme: themeOf(lightPalette, Brightness.light, Language.bn), home: const SignInPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('নিজের কোনো তথ্য রাখে না'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('whoever cannot answer may sign out, and the lock goes with the person', (tester) async {
    guard.isOwner = false;
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await open(tester, isLocked: true, text: 2);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('সাইন আউট'));
    await tester.tap(find.text('সাইন আউট'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('সাইন আউট').last);
    await tester.tap(find.text('সাইন আউট').last);
    await tester.pumpAndSettle();
    expect((app.read(sessionProvider), app.read(lockProvider)), (null, (isOn: false, isShut: false)));
    expect(find.text('my plan'), findsOneWidget);
  });
}
