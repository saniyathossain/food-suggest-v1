import 'package:flutter_test/flutter_test.dart';
import 'package:pathya/app/counts_question.dart';
import 'package:pathya/kit/toggle.dart';
import 'package:pathya/state/counts_answer.dart';

import 'day_app.dart';

const _service = 'Google Analytics';

void main() {
  for (final (key, isYes) in [('counts.yes', true), ('counts.no', false)]) {
    testWidgets('the question is asked once in a line, and the answer $isYes is kept and can be changed', (tester) async {
      final app = await startDay(tester, DayServer(), phone: smallestPhone, passesTo: _service);
      final question = app.words('counts.short', {'service': _service});
      expect(question, findsWidgets);
      await tester.tap(question.first);
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await app.press(app.words(key));
      expect(app.container.read(countsAnswerProvider).isPassedOn, isYes);
      await app.reach(find.byType(CountsSwitch));
      final toggle = find.descendant(of: find.byType(CountsSwitch), matching: find.byType(Toggle));
      expect(tester.widget<Toggle>(toggle).isOn, isYes);
      tester.widget<Toggle>(toggle).onChanged(!isYes);
      await tester.pumpAndSettle();
      expect(app.container.read(countsAnswerProvider).isPassedOn, !isYes);
      expect(tester.takeException(), isNull);
      await app.close();
    });
  }

  testWidgets('nothing is asked while the server passes nothing on', (tester) async {
    final app = await startDay(tester, DayServer());
    expect(app.container.read(countsAnswerProvider).service, isEmpty);
    expect(find.textContaining(_service), findsNothing);
    await app.close();
  });
}
