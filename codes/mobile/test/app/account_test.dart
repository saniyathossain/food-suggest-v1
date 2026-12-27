import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/account/about_you_page.dart';
import 'package:pathya/app/account/sign_in_page.dart';
import 'package:pathya/app/pathya_app.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/tab.dart';

import '../infra/phone.dart';

class _OnMore extends TabKeeper {
  @override
  AppTab build() => AppTab.more;
}

Future<ProviderContainer> _open(WidgetTester tester, {String? session, Future<Response> Function(Request)? answer}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...onPhone(pagePhone(session: session), answer: answer),
        tabProvider.overrideWith(_OnMore.new),
        startProvider.overrideWith((ref) async => BootstrapDto.read(fixture('bootstrap'), 'bootstrap')),
        for (final list in [seasonProvider]) list.overrideWith((ref) async => throw const ApiError(0, '')),
      ],
      child: const PathyaApp(),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(PathyaApp)));
}

Finder _field(int at) => find.byType(TextField).at(at);

/// the wide key at the end of a form; its words stand in the title too
Future<void> _send(WidgetTester tester) async {
  await tester.ensureVisible(find.byType(WordKey).last);
  await tester.pumpAndSettle();
  await tester.tap(find.byType(WordKey).last);
  await tester.pumpAndSettle();
}

Future<void> _press(WidgetTester tester, String words) async {
  await tester.ensureVisible(find.text(words).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(words).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sign-in: faults stand under their fields, the server\'s refusal too, and a good answer goes back signed in', (tester) async {
    final handle = tester.ensureSemantics();
    var tries = 0;
    final app = await _open(
      tester,
      answer: (request) async {
        if (!request.url.path.endsWith('/auth/token')) throw ClientException('not in this test');
        tries += 1;
        expect(jsonDecode(request.body), {'email': 'somebody@example.test', 'password': 'a password'});
        return tries == 1
            ? jsonAnswer({
                'error': 'validation failed',
                'code': 'validation_failed',
                'fields': {'email': 'ইমেইল বা পাসওয়ার্ড ঠিক নেই'},
              }, status: 422)
            : jsonAnswer({'token': 'x', 'expires_at': 4102444800, 'seal': null, 'me': fixture('me')});
      },
    );
    await _press(tester, 'সাইন ইন');
    expect(find.byType(SignInPage), findsOneWidget);
    await _send(tester);
    expect((find.textContaining('পুরো ইমেইল লিখুন').evaluate().length, find.text('পাসওয়ার্ড লিখুন।').evaluate().length, tries), (1, 1, 0));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));

    await tester.enterText(_field(0), 'somebody@example.test');
    await tester.enterText(_field(1), 'a password');
    await _send(tester);
    expect(find.text('ইমেইল বা পাসওয়ার্ড ঠিক নেই'), findsOneWidget);
    await _send(tester);
    expect(find.byType(SignInPage), findsNothing);
    expect(app.read(sessionProvider)?.token, 'x');
    expect(find.text('Rafia Test'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('without a connection sign-in says it did not work and keeps what was typed', (tester) async {
    await _open(tester);
    await _press(tester, 'সাইন ইন');
    await tester.enterText(_field(0), 'somebody@example.test');
    await tester.enterText(_field(1), 'a password');
    await _send(tester);
    expect(find.byType(SignInPage), findsOneWidget);
    expect(find.text('somebody@example.test'), findsOneWidget);
    // the connection keeps knocking for a while; nothing may be left running
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a new account asks for the name and a longer password, then who the plan is for', (tester) async {
    // tall enough that the whole form is built at once
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 3200);
    addTearDown(tester.view.reset);
    final sent = <String, Object?>{};
    await _open(
      tester,
      answer: (request) async {
        final path = request.url.path.replaceFirst('/api/v1', '');
        if (request.method == 'POST') sent[path] = jsonDecode(request.body);
        return switch (path) {
          '/auth/token/register' => jsonAnswer({'token': 'x', 'expires_at': 4102444800, 'seal': null, 'me': fixture('me')}),
          '/me/profiles' when request.method == 'POST' => jsonAnswer({'id': 7}, status: 201),
          '/me/profiles' => jsonAnswer(fixture('people')),
          _ => jsonAnswer({'error': 'not found', 'code': 'not_found'}, status: 404),
        };
      },
    );
    await _press(tester, 'সাইন ইন');
    await _press(tester, 'অ্যাকাউন্ট খুলুন');
    await tester.enterText(_field(0), 'Rafia');
    await tester.enterText(_field(1), 'somebody@example.test');
    await tester.enterText(_field(2), 'short');
    await _send(tester);
    expect(sent, isEmpty);
    await tester.enterText(_field(2), 'long enough');
    await _send(tester);
    expect(find.byType(AboutYouPage), findsOneWidget);

    await tester.enterText(_field(1), '২০৯০');
    await _send(tester);
    expect(sent.keys, isNot(contains('/me/profiles')));
    await tester.enterText(_field(1), '১৯৮১');
    await _press(tester, 'ডায়াবেটিস');
    await _send(tester);
    final person = sent['/me/profiles']! as Map<String, Object?>;
    expect((person['birth_year'], person['relation']), (1981, 'me'));
    expect(jsonEncode(person['conditions']), contains('diabetes'));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('signing out asks first, and "no" changes nothing', (tester) async {
    final app = await _open(tester, session: keptSession());
    await _press(tester, 'সাইন আউট');
    expect(find.text('সাইন আউট?'), findsOneWidget);
    await _press(tester, 'বাতিল');
    expect(app.read(sessionProvider), isNotNull);
    await _press(tester, 'সাইন আউট');
    await _press(tester, 'সাইন আউট');
    expect(app.read(sessionProvider), isNull);
    expect(find.text('Rafia Test'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
