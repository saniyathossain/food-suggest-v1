import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/account/account_page.dart';
import 'package:pathya/app/account/person_page.dart';
import 'package:pathya/app/plan/treat_pane.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/shared/reading.dart';

import '../infra/phone.dart';
import 'day_app.dart';

List<PersonDto> get _people => readList(fixture('people'), 'people', PersonDto.read);

/// what was written about the family, in short: the way, the path and the body
List<(String, String, Object?)> _written(DayServer server) => [
  for (final request in server.asked)
    if (request.method != 'GET' && request.url.path.contains('/me/profiles'))
      (request.method, request.url.path.replaceFirst('/api/v1', ''), request.body.isEmpty ? null : jsonDecode(request.body)),
];

void main() {
  testWidgets('a person is changed as a whole, and nothing else about them is lost', (tester) async {
    final server = DayServer();
    final app = await startDay(tester, server);
    final person = _people.last;
    await app.open(PersonPage(person: person));
    await app.type('আব্বা');
    await app.reach(app.words('account.save'));
    await app.press(app.words('account.save'));
    expect(find.byType(PersonPage), findsNothing);
    final (method, path, body) = _written(server).single;
    expect((method, path), ('PUT', '/me/profiles/${person.id}'));
    expect(body, containsPair('name', 'আব্বা'));
    expect(body, containsPair('relation', person.relation.wire));
    expect((body! as Map<String, Object?>)['conditions'], hasLength(person.conditions.length));
    await app.close();
  });

  testWidgets('a fault is said and nothing is sent; leaving with something changed asks first', (tester) async {
    final server = DayServer();
    final app = await startDay(tester, server);
    await app.open(const PersonPage());
    await app.reach(app.words('account.save'));
    await app.press(app.words('account.save'));
    expect(app.words('account.wrong.name'), findsWidgets);
    tester.state<ScrollableState>(find.byType(Scrollable).last).position.jumpTo(0);
    await tester.pumpAndSettle();
    await app.type('ভাই');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(app.words('account.leaveTitle'), findsOneWidget);
    await app.press(app.words('ask.cancel'));
    expect(find.byType(PersonPage), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await app.press(app.words('account.leaveAction'));
    expect(find.byType(PersonPage), findsNothing);
    expect(_written(server), isEmpty);
    await app.close();
  });

  testWidgets('one of the family is deleted after a yes; whoever holds the account cannot be', (tester) async {
    final server = DayServer();
    final app = await startDay(tester, server);
    await app.open(PersonPage(person: _people.first));
    await app.reach(app.words('account.save'));
    expect(app.words('account.delete'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await app.open(PersonPage(person: _people.last));
    await app.reach(app.words('account.delete'));
    await app.press(app.words('account.delete'));
    await app.press(app.words('ask.cancel'));
    expect(_written(server), isEmpty);
    await app.press(app.words('account.delete'));
    await app.press(app.words('account.delete'));
    expect(_written(server).single, ('DELETE', '/me/profiles/${_people.last.id}', null));
    expect(find.byType(PersonPage), findsNothing);
    await app.close();
  });

  testWidgets('the account leads to each person and to a new one', (tester) async {
    final app = await startDay(tester, DayServer());
    await app.open(const AccountPage());
    await app.press(app.words('account.addPerson'));
    expect(find.byType(PersonPage), findsOneWidget);
    await app.close();
  });

  testWidgets('the treat day: a change, a move, off, and a failure is said', (tester) async {
    final server = DayServer();
    final app = await startDay(tester, server);
    await app.open(
      SubPage(
        title: 'x',
        slivers: [SliverToBoxAdapter(child: TreatPane(person: 65, treat: dtoOf('plan', PersonalPlanDto.read).treat!))],
      ),
    );
    await app.press(app.words('treat.day'));
    await app.press(find.text(app.translate('date.weekdays').split('|')[6]));
    await app.press(app.words('treat.move'));
    await app.press(find.textContaining(app.translate('date.weekdays').split('|')[0]));
    await app.press(app.words('treat.turnOff'));
    final written = _written(server);
    expect(
      [for (final (method, path, _) in written) '$method $path'],
      ['PUT /me/profiles/65/treat-day', 'POST /me/profiles/65/treat-day/move', 'PUT /me/profiles/65/treat-day'],
    );
    expect(
      [for (final (_, _, body) in written) body],
      [
        {'weekday': 6, 'meal': 'lunch', 'dish': null, 'asked': false},
        {'day': '2027-01-03'},
        {'weekday': null, 'meal': 'lunch', 'dish': null, 'asked': false},
      ],
    );
    server.isUp = false;
    await app.press(app.words('treat.turnOff'));
    expect(app.words('treat.saveFailed'), findsOneWidget);
    await app.close();
  });
}
