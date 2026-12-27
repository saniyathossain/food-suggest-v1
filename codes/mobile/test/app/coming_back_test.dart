import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/app/coming_back.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/connection.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/settings.dart';

import '../infra/phone.dart';

void main() {
  testWidgets('the app asks nothing in the background, and at once when somebody is back', (tester) async {
    final asked = <String>[];
    var now = DateTime(2026, 12, 27, 9);
    var isUp = false;
    Future<Response> answer(Request request) async {
      asked.add(request.url.path.replaceFirst('/api/v1', ''));
      return isUp ? jsonAnswer(fixture('bootstrap')) : throw ClientException('gone');
    }

    late WidgetRef ref;
    await tester.pumpWidget(
      ProviderScope(
        overrides: onPhone(pagePhone(), answer: answer),
        child: ComingBack(
          now: () => now,
          child: Consumer(
            builder: (_, inner, _) {
              ref = inner;
              inner
                ..watch(startProvider)
                ..watch(connectionProvider);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    await tester.pump();
    // the settings are read at the start: what to do on a rooted phone and whether to count stand there
    expect(asked, unorderedEquals(['/bootstrap', '/app/config']));
    expect(ref.read(connectionProvider), isFalse);

    void go(List<AppLifecycleState> ways) => ways.forEach(tester.binding.handleAppLifecycleStateChanged);
    const away = [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused];
    go(away);
    await tester.pump(const Duration(hours: 1));
    expect(asked, hasLength(2));

    isUp = true;
    now = now.add(const Duration(minutes: 1));
    go(away.reversed.skip(1).toList() + [AppLifecycleState.resumed]);
    await tester.pump();
    await tester.pump();
    expect((asked[2], ref.read(connectionProvider)), ('/app/config', true));

    asked.clear();
    go(away);
    now = now.add(const Duration(minutes: 5));
    go(away.reversed.skip(1).toList() + [AppLifecycleState.resumed]);
    await tester.pump();
    expect(asked, isEmpty, reason: 'nobody is signed in, and the catalogue is still fresh');

    go(away);
    now = now.add(const Duration(hours: 3));
    go(away.reversed.skip(1).toList() + [AppLifecycleState.resumed]);
    await tester.pump();
    expect(asked, contains('/bootstrap'));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets("a person's own things are asked again after half a minute away, the catalogue is not", (tester) async {
    final asked = <String>[];
    var now = DateTime(2026, 12, 27, 9);
    Future<Response> answer(Request request) async {
      final path = request.url.path.replaceFirst('/api/v1', '');
      asked.add(path);
      return path == '/me/profiles'
          ? jsonAnswer(fixture('people'))
          : path == '/auth/me'
          ? jsonAnswer(fixture('me'))
          : throw ClientException('gone');
    }

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...onPhone(pagePhone(session: keptSession()), answer: answer),
          configProvider.overrideWith((ref) async => AppConfigDto.read(fixture('config'), 'config')),
        ],
        child: ComingBack(
          now: () => now,
          child: Consumer(
            builder: (_, ref, _) {
              ref.watch(peopleProvider);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(asked, contains('/me/profiles'));

    Future<List<String>> awayFor(Duration time) async {
      asked.clear();
      const away = [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused];
      away.forEach(tester.binding.handleAppLifecycleStateChanged);
      now = now.add(time);
      for (final way in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        tester.binding.handleAppLifecycleStateChanged(way);
      }
      await tester.pumpAndSettle();
      return [...asked];
    }

    expect(await awayFor(const Duration(seconds: 5)), isNot(contains('/me/profiles')));
    final afterAMoment = await awayFor(const Duration(seconds: 40));
    expect(afterAMoment, contains('/me/profiles'));
    expect(afterAMoment, isNot(contains('/bootstrap')));
    await tester.pumpWidget(const SizedBox());
  });
}
