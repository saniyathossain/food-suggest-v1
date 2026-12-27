import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/account/account_page.dart';
import 'package:pathya/app/account/delete_page.dart';
import 'package:pathya/app/condition/conditions_page.dart';
import 'package:pathya/app/cook/cook_page.dart';
import 'package:pathya/app/fasting/fast_times_page.dart';
import 'package:pathya/app/fasting/place_page.dart';
import 'package:pathya/app/maker/add_part_page.dart';
import 'package:pathya/app/maker/maker_page.dart';
import 'package:pathya/app/meals/meals_page.dart';
import 'package:pathya/app/medicines/add_medicine_page.dart';
import 'package:pathya/app/medicines/medicines_page.dart';
import 'package:pathya/app/read/posts_page.dart';
import 'package:pathya/app/spotlight/spotlight.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/state/tab.dart';

import 'day_app.dart';

/// The two phones may look different, each like its own; what a person reads and can press on the way has to be the same.

const _tall = (size: Size(390, 9000), text: 1.0, isDark: false);

final Map<String, Widget Function()> _pages = {
  'the meal log': () => const MealsPage(person: 92),
  'suhoor and iftar': () => const FastTimesPage(),
  'the places': () => const PlacePage(),
  'the search': () => const Spotlight(),
  'my account': () => const AccountPage(),
  'delete my account': () => const DeletePage(),
  'the conditions': () => const ConditionsPage(),
  'to read': () => const PostsPage(),
  'making a recipe': () => const MakerPage(),
  'choosing an ingredient': () => const AddPartPage(),
  'cook mode': () => CookPage(recipe: dtoOf('recipe', RecipeDto.read)),
  'my medicines': () => const MedicinesPage(),
  'every medicine': () => const MedicinesPage(start: MedicinePlace.all),
  'a medicine to write down': () => const AddMedicinePage(person: 65),
};

typedef _Seen = ({List<String> words, int keys});

/// every word on the open page, and how many things there are to press; the order is each phone's own
Future<_Seen> _seen(WidgetTester tester, TargetPlatform platform, {AppTab tab = AppTab.today, Widget? page, bool isSignedIn = true}) async {
  final app = await startDay(tester, DayServer(), phone: _tall, platform: platform, tab: tab, isSignedIn: isSignedIn);
  if (page != null) await app.open(page);
  final words = [for (final text in tester.widgetList<Text>(find.byType(Text))) text.data ?? text.textSpan?.toPlainText() ?? '']..sort();
  final seen = (words: words, keys: find.byType(Press).evaluate().length);
  await app.close();
  return seen;
}

void main() {
  for (final isSignedIn in [true, false]) {
    for (final tab in AppTab.values) {
      testWidgets('${tab.name}, ${isSignedIn ? 'signed in' : 'as a guest'}: the same on both phones', (tester) async {
        final iphone = await _seen(tester, TargetPlatform.iOS, tab: tab, isSignedIn: isSignedIn);
        final android = await _seen(tester, TargetPlatform.android, tab: tab, isSignedIn: isSignedIn);
        expect(iphone.words, isNotEmpty);
        expect(android.words, iphone.words);
        expect(android.keys, iphone.keys);
      });
    }
  }

  for (final MapEntry(key: name, value: page) in _pages.entries) {
    testWidgets('$name: the same on both phones', (tester) async {
      final iphone = await _seen(tester, TargetPlatform.iOS, page: page());
      final android = await _seen(tester, TargetPlatform.android, page: page());
      expect(iphone.words, isNotEmpty);
      expect(android.words, iphone.words);
      expect(android.keys, iphone.keys);
    });
  }
}
