import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/fasting/fast_times_page.dart';
import 'package:pathya/app/idea/idea_page.dart';
import 'package:pathya/app/maker/maker_page.dart';
import 'package:pathya/app/meals/meals_page.dart';
import 'package:pathya/app/medicines/medicines_page.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/kit/sign.dart';
import 'package:pathya/kit/strip.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/shelf.dart';

/// What people open the app for, one press from Today.
class QuickWays extends ConsumerWidget {
  const QuickWays({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final hasLog = ref.watch(sessionProvider.select((session) => session?.has(FeatureKey.mealLog) ?? false));
    final self = hasLog ? ref.watch(ownPlanProvider).shown?.profileId.toInt() : null;
    void open(Widget page) => openPage(context, page);
    return Strip(
      children: [
        if (self != null)
          _Way(
            glyph: Glyphs.meals,
            words: translate('planner.title'),
            onPressed: () => open(MealsPage(person: self)),
          ),
        _Way(glyph: Glyphs.idea, words: translate('idea.title'), onPressed: () => open(const IdeaPage())),
        _Way(glyph: Glyphs.pill, words: translate('library.title'), onPressed: () => open(const MedicinesPage())),
        _Way(glyph: Glyphs.pot, words: translate('maker.title'), onPressed: () => open(const MakerPage())),
        _Way(glyph: Glyphs.moon, words: translate('fastTimes.title'), onPressed: () => open(const FastTimesPage())),
      ],
    );
  }
}

class _Way extends StatelessWidget {
  const _Way({required this.glyph, required this.words, required this.onPressed});

  final String glyph;
  final String words;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Press(
      onPressed: onPressed,
      child: DecoratedBox(
        decoration: BoxDecoration(color: look.palette.pane, borderRadius: BorderRadius.circular(Corner.lg)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.sm, Space.sm, 14, Space.sm),
          child: Row(
            spacing: 10,
            children: [
              Sign(glyph, size: 32),
              Text(words, style: look.small.weighing(550)),
            ],
          ),
        ),
      ),
    );
  }
}
