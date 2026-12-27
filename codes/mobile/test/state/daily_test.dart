import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/domain/reminders.dart';
import 'package:pathya/infra/phone.dart';
import 'package:pathya/state/daily.dart';
import 'package:pathya/state/session.dart';

import '../infra/phone.dart';

void main() {
  late RealPhone real;
  late QuietBell bell;

  ProviderContainer app(Phone phone) => ProviderContainer.test(
    overrides: onPhone(phone, bell: bell, answer: (_) async => jsonAnswer(fixture('me'))),
  )..listen(dailyRingerProvider, (_, _) {});

  setUp(() async {
    real = RealPhone();
    bell = QuietBell();
    await real.open();
  });

  test('the next ring is today when the hour is still to come, and tomorrow otherwise', () {
    final now = DateTime(2026, 12, 31, 9, 30);
    expect(nextAt(21 * 60 + 5, now), DateTime(2026, 12, 31, 21, 5));
    expect(nextAt(9 * 60 + 30, now), DateTime(2027, 1, 1, 9, 30));
    expect(readDaily([480, 480, -1, 1440, 60], 'daily'), [60, 480]);
  });

  test('a time rings every day, comes back after a restart, and never says what for', () async {
    final first = app(await real.open());
    await first.read(dailyProvider.future);
    expect(bell.asked, 0);
    expect(await first.read(dailyProvider.notifier).add(21 * 60), isTrue);
    expect(await first.read(dailyProvider.notifier).add(8 * 60), isTrue);
    await until(() => bell.daily.length == 2);
    expect(bell.daily.every((ring) => ring.isDaily && ring.at.isAfter(DateTime.now())), isTrue);
    expect(bell.daily.map((ring) => ring.at.hour), [8, 21]);
    for (final ring in bell.daily) {
      expect('${ring.title} ${ring.body}'.toLowerCase(), isNot(anyOf(contains('medicine'), contains('ওষুধ'))));
    }
    first.dispose();
    bell = QuietBell();
    final again = app(await real.open());
    await until(() => bell.daily.length == 2);
    again.read(dailyProvider.notifier)
      ..remove(8 * 60)
      ..remove(21 * 60);
    await until(() => bell.daily.isEmpty);
  });

  test('a phone that may not ring keeps no time', () async {
    bell.isAllowed = false;
    final container = app(await real.open());
    await container.read(dailyProvider.future);
    expect(await container.read(dailyProvider.notifier).add(480), isFalse);
    expect(container.read(dailyProvider).value, isEmpty);
  });

  test('at sign-out the times go with the person', () async {
    real.store.held['session'] = keptSession();
    final container = app(await real.open());
    await container.read(dailyProvider.future);
    await container.read(dailyProvider.notifier).add(480);
    await until(() => bell.daily.isNotEmpty);
    await container.read(sessionProvider.notifier).signOut();
    await until(() => bell.daily.isEmpty);
    expect(real.store.held.containsKey('daily'), isFalse);
  });
}
