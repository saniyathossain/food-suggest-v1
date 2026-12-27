import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/app/medicines/add_medicine_page.dart';
import 'package:pathya/app/medicines/medicine_page.dart';
import 'package:pathya/app/medicines/medicines_page.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/state/medicines.dart';

import '../infra/phone.dart';
import 'day_app.dart';

Iterable<Request> _written(DayServer server) => server.asked.where((request) => request.method != 'GET');

void main() {
  testWidgets('the page is one press away from "More", and opens at the own medicines', (tester) async {
    final app = await startDay(tester, DayServer());
    await app.press(app.words('library.title'));
    expect(app.words('library.mineTitle'), findsOneWidget);
    expect(find.text('Levothyroxine'), findsWidgets);
    expect(app.words('library.now'), findsOneWidget);
    await app.close();
  });

  testWidgets('a visitor starts at the library, and is told what the own part is for', (tester) async {
    final server = DayServer();
    final app = await startDay(tester, server, isSignedIn: false);
    await app.press(app.words('library.title'));
    expect(find.text('Allopurinol'), findsOneWidget);
    await app.press(app.words('library.parts.mine'));
    expect(app.words('library.outTitle'), findsOneWidget);
    expect(server.asked.where((request) => request.url.path.contains('/me/')), isEmpty);
    await app.close();
  });

  testWidgets('a medicine is stopped on a day, and removed only after a question', (tester) async {
    final server = DayServer();
    final app = await startDay(tester, server);
    await app.open(const MedicinesPage());
    await app.reach(app.words('meds.stop').first);
    await app.press(app.words('meds.stop').first);
    expect(_written(server).last.method, 'PATCH');
    expect(jsonDecode(_written(server).last.body), {'stopped_on': '2026-12-27'});

    final before = _written(server).length;
    await app.press(app.words('meds.remove').first);
    expect(_written(server), hasLength(before));
    await app.press(app.words('meds.remove').last);
    expect(jsonDecode(_written(server).last.body), {'stopped_on': null});
    await app.close();
  });

  testWidgets('a medicine is written down in the doctor’s words, with the label’s way to take it', (tester) async {
    final server = DayServer();
    final app = await startDay(tester, server);
    await app.open(const AddMedicinePage(person: 65));
    await app.type('wari');
    await app.press(find.textContaining('Warin'));
    await app.type('1 tablet at night');
    await app.press(app.words('meds.timeOptions.night'));
    await app.press(find.widgetWithText(WordKey, app.translate('meds.add')));
    final sent = jsonDecode(_written(server).single.body) as Map<String, Object?>;
    expect(sent['medicine_id'], 41);
    expect(sent['dose_text'], '1 tablet at night');
    expect(sent['times'], ['night']);
    expect(sent['food_timing'], 'any');
    expect(find.byType(AddMedicinePage), findsNothing);
    await app.close();
  });

  testWidgets('what is not in the library can be written down too', (tester) async {
    final server = DayServer();
    final app = await startDay(tester, server);
    await app.open(const AddMedicinePage(person: 65));
    await app.type('Homeo drops');
    await app.press(app.words('meds.addOwn', {'name': 'Homeo drops'}));
    await app.reach(find.widgetWithText(WordKey, app.translate('meds.add')));
    await app.press(find.widgetWithText(WordKey, app.translate('meds.add')));
    final sent = jsonDecode(_written(server).single.body) as Map<String, Object?>;
    expect(sent['custom_name'], 'Homeo drops');
    expect(sent.containsKey('generic'), isFalse);
    await app.close();
  });

  testWidgets('medicines are checked together from the page of one, without telling who asks', (tester) async {
    final server = DayServer();
    final app = await startDay(tester, server);
    await app.open(const MedicinePage(medicine: (slug: 'warfarin', name: 'Warfarin')));
    await app.press(app.words('library.checkThis'));
    expect(app.container.read(pickedMedicinesProvider), ['warfarin']);
    await app.press(app.words('library.checkMine'));
    final asked = server.asked.lastWhere((request) => request.url.path.endsWith('/check'));
    expect(asked.url.queryParameters['with']!.split(','), containsAll(['warfarin', 'metformin']));
    expect(asked.headers.containsKey('authorization'), isFalse);
    expect(app.words('library.checkFound', {'n': 1}), findsOneWidget);
    await app.press(app.words('library.checkClear'));
    expect(app.container.read(pickedMedicinesProvider), isEmpty);
    await app.close();
  });
}
