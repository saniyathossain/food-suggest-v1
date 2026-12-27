import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/app/coming_back.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/connection.dart';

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
    expect(asked, isEmpty);

    go(away);
    now = now.add(const Duration(hours: 3));
    go(away.reversed.skip(1).toList() + [AppLifecycleState.resumed]);
    await tester.pump();
    expect(asked, contains('/bootstrap'));
    await tester.pumpWidget(const SizedBox());
  });
}
