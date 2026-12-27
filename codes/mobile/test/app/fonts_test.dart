// Every word of every page is written in the app's own faces, in both languages: nothing may fall to the phone's face.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/account/account_page.dart';
import 'package:pathya/app/account/person_page.dart';
import 'package:pathya/app/fasting/fast_times_page.dart';
import 'package:pathya/app/idea/idea_choices_page.dart';
import 'package:pathya/app/idea/idea_page.dart';
import 'package:pathya/app/maker/maker_page.dart';
import 'package:pathya/app/medicines/medicines_page.dart';
import 'package:pathya/app/spotlight/spotlight.dart';
import 'package:pathya/generated/palette.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/language.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/tab.dart';

import 'day_app.dart';

/// The words under [root] that another face would draw, each with the name of that face.
Set<String> _strangers(RenderObject root) {
  final found = <String>{};
  void read(InlineSpan? span, TextStyle above) {
    if (span is! TextSpan) return;
    final style = above.merge(span.style);
    final faces = {style.fontFamily, ...?style.fontFamilyFallback};
    final words = span.text?.trim() ?? '';
    // both the Latin and the Bangla face have to be in the line, for a name may be written in either
    if (words.isNotEmpty && (!faces.every(appFaces.contains) || faces.length < 2)) found.add('$words: $faces');
    for (final child in span.children ?? const <InlineSpan>[]) {
      read(child, style);
    }
  }

  void walk(RenderObject object) {
    if (object is RenderParagraph) read(object.text, const TextStyle());
    if (object is RenderEditable) read(object.text, const TextStyle());
    object.visitChildren(walk);
  }

  walk(root);
  return found;
}

void main() {
  test('titles and large figures wear the round large cut, as on the website; a sign it lacks comes from the text cut', () {
    for (final language in Language.values) {
      final look = Look(palette: lightPalette, language: language);
      for (final style in [look.title, look.largeTitle]) {
        expect({style.fontFamily, ...style.fontFamilyFallback!}, appFaces);
        expect(style.fontVariations, contains(const FontVariation('ROND', 100)));
        expect(style.fontWeight, FontWeight.w600);
      }
      expect({look.body.fontFamily, ...look.body.fontFamilyFallback!}, appFaces.difference({'Allo Display'}));
    }
  });

  final pages = <Widget>[
    const AccountPage(),
    const PersonPage(),
    const FastTimesPage(),
    const IdeaChoicesPage(),
    const IdeaPage(),
    const MakerPage(),
    const MedicinesPage(),
    const Spotlight(),
  ];
  for (final language in Language.values) {
    for (final tab in AppTab.values) {
      testWidgets('${tab.name} in ${language.name} wears only our faces', (tester) async {
        final app = await startDay(tester, DayServer(), tab: tab);
        app.container.read(preferencesProvider.notifier).speak(language);
        await tester.pumpAndSettle();
        await app.walk(onEach: () async => expect(_strangers(tester.renderObject(find.byType(MaterialApp))), isEmpty));
        await app.close();
      });
    }
    for (final page in pages) {
      testWidgets('${page.runtimeType} in ${language.name} wears only our faces', (tester) async {
        final app = await startDay(tester, DayServer());
        app.container.read(preferencesProvider.notifier).speak(language);
        await app.open(page);
        await app.walk(onEach: () async => expect(_strangers(tester.renderObject(find.byType(MaterialApp))), isEmpty));
        await app.close();
      });
    }
  }
}
