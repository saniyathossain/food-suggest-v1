import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/generated/palette.dart';
import 'package:pathya/kit/choices.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/picks.dart';
import 'package:pathya/shared/language.dart';

const _minutes = {15: '15 minutes', 30: '30 minutes', 45: '45 minutes', 60: '60 minutes'};

Future<void> _show(WidgetTester tester, double textSize, ValueChanged<int> onChosen) => tester.pumpWidget(
  MaterialApp(
    theme: themeOf(lightPalette, Brightness.light, Language.en),
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textSize)),
      child: Scaffold(
        body: Center(
          child: SizedBox(
            width: 600,
            child: Choices(options: _minutes, chosen: 45, onChosen: onChosen),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('words that fit stand on one track', (tester) async {
    await _show(tester, 0.8, (_) {});
    expect(find.byType(Picks<int>), findsNothing);
  });

  testWidgets('words too long for it become chips, never cut, and still choose', (tester) async {
    int? chosen;
    await _show(tester, 2, (minutes) => chosen = minutes);
    expect(find.byType(Picks<int>), findsOne);
    for (final words in _minutes.values) {
      expect(find.text(words), findsOne);
    }
    await tester.tap(find.text('60 minutes'));
    expect(chosen, 60);
    expect(tester.takeException(), isNull);
  });
}
