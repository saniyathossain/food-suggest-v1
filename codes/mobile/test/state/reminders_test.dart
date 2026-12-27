import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/domain/reminders.dart';
import 'package:pathya/infra/phone.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/reminders.dart';
import 'package:pathya/state/session.dart';

import '../infra/phone.dart';

class _Morning extends MinuteClock {
  @override
  DateTime build() => DateTime.utc(2026, 12, 27, 9);
}

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 60));

void main() {
  late RealPhone real;
  late QuietBell bell;
  var isAllowed = true;
  final asked = <String>[];

  Future<Response> answer(Request request) async {
    final path = request.url.path.replaceFirst('/api/v1', '');
    asked.add(path);
    return jsonAnswer(switch (path) {
      '/app/config' => {
        ...fixture('config')! as Map<String, Object?>,
        'features': {...(fixture('config')! as Map<String, Object?>)['features']! as Map<String, Object?>, 'fasting_reminders': isAllowed},
      },
      '/me/profiles' => fixture('people'),
      '/fasting/calendar' => fixture('calendar'),
      _ when path.endsWith('/fasting') => fixture('fasting_choice'),
      _ => fixture('me'),
    });
  }

  ProviderContainer app(Phone phone) => ProviderContainer.test(
    overrides: [
      ...onPhone(phone, bell: bell, answer: answer),
      minuteProvider.overrideWith(_Morning.new),
    ],
  )..listen(ringerProvider, (_, _) {});

  setUp(() async {
    real = RealPhone();
    bell = QuietBell();
    isAllowed = true;
    asked.clear();
    await real.open();
    real.store.held['session'] = keptSession();
  });

  test('nothing is asked of the phone or the server before somebody wants a reminder', () async {
    final container = app(await real.open());
    await _settle();
    expect(bell.asked, 0);
    expect(container.read(remindersProvider), isEmpty);
    expect(asked.where((path) => path.contains('fasting')), isEmpty);
  });

  test('the days of Ramadan ring, in words that do not say why', () async {
    final container = app(await real.open());
    await container.read(reminderChoiceProvider.future);
    expect(await container.read(reminderChoiceProvider.notifier).choose(const ReminderChoice(suhoorLead: 45, iftar: true)), isTrue);
    await until(() => bell.rings.isNotEmpty);
    expect((bell.asked, bell.rings.length), (1, 36));
    expect(bell.rings.map((ring) => ring.id).toSet(), hasLength(36));
    for (final ring in bell.rings) {
      expect('${ring.title} ${ring.body}', isNot(matches(RegExp('সিয়াম|সুহুর|ইফতার|রমজান|ডায়াবেটিস|Rafia'))));
    }
    expect(real.readable, isNot(contains('suhoor')));

    // the next start sets them again by itself
    final next = bell = QuietBell();
    app(await real.open());
    await _settle();
    expect((next.asked, next.rings.length), (0, 36));

    await container.read(sessionProvider.notifier).signOut();
    await _settle();
    expect(real.store.held.keys, isNot(contains('reminders')));
  });

  test('signing out silences the phone', () async {
    final container = app(await real.open());
    await container.read(reminderChoiceProvider.future);
    await container.read(reminderChoiceProvider.notifier).choose(const ReminderChoice(iftar: true));
    await _settle();
    expect(bell.rings, isNotEmpty);
    await container.read(sessionProvider.notifier).signOut();
    await _settle();
    expect(bell.rings, isEmpty);
  });

  test('a phone that says no turns nothing on, and the server can turn all of it off', () async {
    bell.isAllowed = false;
    final container = app(await real.open());
    await container.read(reminderChoiceProvider.future);
    expect(await container.read(reminderChoiceProvider.notifier).choose(const ReminderChoice(iftar: true)), isFalse);
    expect(container.read(reminderChoiceProvider).value?.isOn, isFalse);

    bell.isAllowed = true;
    isAllowed = false;
    await container.read(reminderChoiceProvider.notifier).choose(const ReminderChoice(iftar: true));
    await _settle();
    expect(bell.rings, isEmpty);
  });
}
