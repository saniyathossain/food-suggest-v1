import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/domain/dish.dart';
import 'package:pathya/infra/phone.dart';
import 'package:pathya/state/connection.dart';
import 'package:pathya/state/dishes.dart';
import 'package:pathya/state/session.dart';

import '../infra/phone.dart';

const _rice = DishPart(food: 'rice', name: 'Rice', grams: 100);

/// longer than the hand rests
const _rest = Duration(milliseconds: 1100);

void main() {
  late RealPhone real;
  late List<String> asked;
  late Map<String, Map<String, Object?>> kept;
  var isUp = true;
  var most = 5;

  Future<Response> answer(Request request) async {
    if (!isUp) throw ClientException('gone');
    final path = request.url.path.replaceFirst('/api/v1', '');
    if (!path.startsWith('/me/dishes')) return jsonAnswer(path == '/auth/me' ? fixture('me') : <String, Object?>{});
    asked.add('${request.method} ${request.url.pathSegments.last}');
    final key = request.url.pathSegments.last;
    if (request.method == 'PUT') {
      if (!kept.containsKey(key) && kept.length >= most) return jsonAnswer({'error': 'full', 'code': 'upgrade_required', 'feature': 'dishes'}, status: 402);
      kept[key] = jsonDecode(request.body) as Map<String, Object?>;
    }
    if (request.method == 'DELETE') kept.remove(key);
    if (request.method != 'GET') return Response('', 204);
    return jsonAnswer({
      'dishes': [
        for (final MapEntry(:key, value: dish) in kept.entries)
          {
            ...dish,
            'key': key,
            'kcal': 210,
            'parts': [
              for (final part in dish['parts']! as List<Object?>) {...part! as Map<String, Object?>, 'name': 'Rice'},
            ],
          },
      ],
      'most': most,
    });
  }

  ProviderContainer app(Phone phone) => ProviderContainer.test(overrides: onPhone(phone, answer: answer))..listen(kitchenProvider, (_, _) {});

  Future<ProviderContainer> signedIn() async {
    real.store.held['session'] = keptSession();
    final container = app(await real.open());
    await until(() => container.read(kitchenProvider).most == most);
    return container;
  }

  setUp(() async {
    real = RealPhone();
    asked = [];
    kept = {};
    isUp = true;
    most = 5;
    await real.open();
  });

  test('a visitor keeps a dish on the phone, and nobody hears of it', () async {
    final phone = await real.open();
    final container = app(phone);
    container.read(dishesProvider.notifier).change((dish) => dish.changed(name: 'Dal').having(_rice));
    await Future<void>.delayed(_rest);
    expect(asked, isEmpty);
    expect(phone.notes['dishes'], contains('Dal'));
  });

  test('signed in, a dish goes to the account when the hand rests, and this phone lets go of it', () async {
    final container = await signedIn();
    final keeper = container.read(dishesProvider.notifier)
      ..change((dish) => dish.changed(name: 'D'))
      ..change((dish) => dish.changed(name: 'Dal').having(_rice));
    final id = container.read(dishesProvider).open.id;
    await until(() => container.read(dishesProvider).open.isSent);
    expect(asked.where((one) => one.startsWith('PUT')), ['PUT $id']);
    expect(kept[id]!['name'], 'Dal');
    keeper.startNew();
    expect(container.read(dishesProvider).others, isEmpty);
    // it still stands on the shelf, out of the account
    expect(container.read(kitchenProvider).filled.single.id, id);
    // the name of a dish of an account lies with what belongs to the person
    expect((await real.open()).notes['dishes'], isNot(contains('Dal')));
  });

  test('without a connection it waits, also through a restart, and goes when the server is back', () async {
    final first = await signedIn();
    isUp = false;
    first.read(dishesProvider.notifier).change((dish) => dish.changed(name: 'Dal').having(_rice));
    await Future<void>.delayed(_rest);
    expect(kept, isEmpty);
    first.dispose();
    isUp = true;
    final again = app(await real.open());
    await until(() => kept.isNotEmpty);
    await until(() => again.read(dishesProvider).unsent == 0);
    expect(again.read(connectionProvider), isTrue);
    expect(kept.values.single['name'], 'Dal');
  });

  test('when the plan is full it stays on this phone, and can be taken along once there is room', () async {
    most = 1;
    kept['a-first-one'] = {'name': 'First', 'method': '', 'servings': 2, 'parts': <Object?>[]};
    real.store.held['session'] = keptSession();
    final container = app(await real.open());
    await until(() => container.read(kitchenProvider).most == 1);
    container.read(dishesProvider.notifier).change((dish) => dish.changed(name: 'Dal').having(_rice));
    await until(() => container.read(kitchenProvider).hereOnly == 1);
    expect(container.read(kitchenProvider).room, 0);
    expect(container.read(dishesProvider).open.name, 'Dal');
    kept.clear();
    await container.refresh(myDishesProvider.future);
    await until(() => container.read(kitchenProvider).room == 1);
    container.read(dishesProvider.notifier).takeAlong(1);
    await until(() => kept.length == 1 && container.read(kitchenProvider).hereOnly == 0);
  });

  test('a deleted dish leaves the account too, and does not come back meanwhile', () async {
    kept['a-first-one'] = {'name': 'First', 'method': '', 'servings': 2, 'parts': <Object?>[]};
    final container = await signedIn();
    final keeper = container.read(dishesProvider.notifier)
      ..open(container.read(kitchenProvider).filled.single)
      ..remove();
    expect(container.read(kitchenProvider).filled, isEmpty);
    await keeper.send();
    expect(kept, isEmpty);
    expect(container.read(dishesProvider).gone, isEmpty);
  });

  test('whoever signs out takes their dishes along; one of nobody stays', () async {
    final phone = await real.open();
    phone.notes['dishes'] = jsonEncode(
      DishShelf(
        open: const Dish(id: 'nobodys-dish'),
        others: [const Dish(id: 'nobodys-other', name: 'Everybody').having(_rice)],
      ).partOf(null),
    );
    real.store.held['session'] = keptSession();
    final container = app(await real.open());
    await until(() => container.read(kitchenProvider).room == 5);
    isUp = false;
    container.read(dishesProvider.notifier).change((dish) => dish.changed(name: 'Mine').having(_rice));
    await Future<void>.delayed(_rest);
    await container.read(sessionProvider.notifier).signOut();
    expect(container.read(dishesProvider).filled.map((dish) => dish.name), ['Everybody']);
    expect(real.store.held.values.any((value) => value.contains('Mine')), isFalse);
  });
}
