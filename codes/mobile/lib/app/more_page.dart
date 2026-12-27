import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/account/account_pane.dart';
import 'package:pathya/app/condition/conditions_page.dart';
import 'package:pathya/app/counts_question.dart';
import 'package:pathya/app/fasting/fast_times_page.dart';
import 'package:pathya/app/idea/idea_page.dart';
import 'package:pathya/app/maker/maker_page.dart';
import 'package:pathya/app/meals/meals_page.dart';
import 'package:pathya/app/medicines/medicines_page.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/read/posts_page.dart';
import 'package:pathya/app/spotlight/spotlight.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/app/way_row.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/choices.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/language.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/shelf.dart';

/// The account, the language, and light or dark.
class MorePage extends ConsumerWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final chosen = ref.watch(preferencesProvider);
    final keeper = ref.read(preferencesProvider.notifier);
    return PageFrame(
      title: translate('nav.more'),
      slivers: [
        const SliverToBoxAdapter(child: AccountPane()),
        const SliverToBoxAdapter(child: _Ways()),
        const SliverToBoxAdapter(child: CountsSwitch()),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          sliver: SliverList.list(
            children: [
              _Setting(
                glyph: Glyphs.language,
                name: translate('prefs.language'),
                child: Choices(options: {for (final language in Language.values) language: language.ownName}, chosen: chosen.language, onChosen: keeper.speak),
              ),
              const SizedBox(height: Space.md),
              _Setting(
                glyph: chosen.theme == ThemeMode.dark ? Glyphs.moon : Glyphs.sun,
                name: translate('prefs.theme'),
                child: Choices(
                  options: {ThemeMode.system: translate('theme.auto'), ThemeMode.light: translate('theme.light'), ThemeMode.dark: translate('theme.dark')},
                  glyphs: const {ThemeMode.system: Glyphs.screen, ThemeMode.light: Glyphs.sun, ThemeMode.dark: Glyphs.moon},
                  chosen: chosen.theme,
                  onChosen: keeper.wear,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The pages that have no tab of their own.
class _Ways extends ConsumerWidget {
  const _Ways();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final hasLog = ref.watch(sessionProvider.select((session) => session?.has(FeatureKey.mealLog) ?? false));
    final self = hasLog ? ref.watch(ownPlanProvider).shown?.profileId : null;
    return Pane(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WayRow(glyph: Glyphs.search, name: translate('spotlight.button'), onPressed: () => openSpotlight(context)),
          if (self != null) ...[
            const Hairline(),
            WayRow(
              glyph: Glyphs.meals,
              name: translate('planner.title'),
              onPressed: () => openPage(context, MealsPage(person: self.toInt())),
            ),
          ],
          const Hairline(),
          WayRow(glyph: Glyphs.pill, name: translate('library.title'), onPressed: () => openPage(context, const MedicinesPage())),
          const Hairline(),
          WayRow(glyph: Glyphs.idea, name: translate('idea.title'), onPressed: () => openPage(context, const IdeaPage())),
          const Hairline(),
          WayRow(glyph: Glyphs.pot, name: translate('maker.title'), onPressed: () => openPage(context, const MakerPage())),
          const Hairline(),
          WayRow(glyph: Glyphs.health, name: translate('nav.conditions'), onPressed: () => openPage(context, const ConditionsPage())),
          const Hairline(),
          WayRow(glyph: Glyphs.source, name: translate('blog.title'), onPressed: () => openPage(context, const PostsPage())),
          const Hairline(),
          WayRow(glyph: Glyphs.moon, name: translate('fastTimes.title'), onPressed: () => openPage(context, const FastTimesPage())),
        ],
      ),
    );
  }
}

class _Setting extends StatelessWidget {
  const _Setting({required this.glyph, required this.name, required this.child});

  final String glyph;
  final String name;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(color: look.palette.pane, borderRadius: BorderRadius.circular(Corner.pane)),
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Space.md,
          children: [
            Row(
              spacing: 10,
              children: [
                Glyph(glyph, size: 20, color: look.palette.foreground, growsWithText: true),
                Expanded(child: Text(name, style: look.strong)),
              ],
            ),
            child,
          ],
        ),
      ),
    );
  }
}
