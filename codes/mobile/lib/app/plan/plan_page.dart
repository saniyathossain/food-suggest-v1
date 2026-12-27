import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/account/sign_in_page.dart';
import 'package:pathya/app/doctor_first.dart';
import 'package:pathya/app/fineprint.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/plan/advice_part.dart';
import 'package:pathya/app/plan/fast_part.dart';
import 'package:pathya/app/plan/foods_part.dart';
import 'package:pathya/app/plan/meals_part.dart';
import 'package:pathya/app/plan/medicine_part.dart';
import 'package:pathya/app/plan/treat_pane.dart';
import 'package:pathya/app/plan_states.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/picks.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/shelf.dart';

/// The day plan of one of the family, as the server built it: the meals, the foods by verdict with their reasons, the medicine checks and the
/// habits.
class PlanPage extends ConsumerWidget {
  const PlanPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    if (ref.watch(sessionProvider.select((session) => session == null))) {
      return PageFrame(
        title: translate('plan.title'),
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Said(
              glyph: Glyphs.plan,
              words: translate('auth.neededLead'),
              action: translate('auth.signIn'),
              actionGlyph: Glyphs.person,
              onAction: () => openPage(context, const SignInPage()),
            ),
          ),
        ],
      );
    }
    final asked = planOfProvider(ref.watch(chosenPersonProvider));
    final found = ref.watch(asked);
    final plan = found.shown;
    return PageFrame(
      title: translate('plan.title'),
      note: plan == null ? '' : _forWhom(translate('plan.noConditions'), plan.plan),
      onRefresh: () => ref.read(shelfProvider).afresh(() => Future.wait([ref.refresh(asked.future), ref.refresh(peopleProvider.future)])),
      slivers: [
        const SliverToBoxAdapter(child: _People()),
        if (plan == null) NoPlan(error: found.isLoading ? null : found.error, onRetry: () => ref.invalidate(asked)) else ..._parts(plan),
      ],
    );
  }

  static String _forWhom(String nobody, PlanDto plan) =>
      plan.profile.conditions.isEmpty ? nobody : plan.profile.conditions.map((condition) => condition.name).join(', ');

  static List<Widget> _parts(PersonalPlanDto personal) {
    final plan = personal.plan;
    final mode = plan.mode;
    // a way of eating with meals of its own replaces the everyday ones: both together would contradict each other
    final hasOwnMeals = mode?.slots.isNotEmpty ?? false;
    return [
      SliverList.list(
        children: [
          _Told(personal: personal),
          DoctorFirst(plan: personal),
          if (mode != null && plan.menu != null) FastPart(menu: plan.menu!, mode: mode),
          if (!hasOwnMeals) MealsPart(plan: personal),
          if (mode != null) ModePart(mode: mode),
          if (personal.treat case final TreatDayDto treat) TreatPane(key: ValueKey(personal.profileId), person: personal.profileId.toInt(), treat: treat),
        ],
      ),
      if (plan.profile.conditions.isNotEmpty) FoodsPart(key: ValueKey(personal.profileId), foods: plan.foods),
      SliverList.list(
        children: [
          if (personal.medication case final MedicationReportDto report) MedicinePart(report: report),
          TimingPart(plan: plan),
          HabitsPart(plan: plan),
          const Fineprint(),
        ],
      ),
    ];
  }
}

/// Whose plan it is, when the account holds more than one person.
class _People extends ConsumerWidget {
  const _People();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final people = ref.watch(peopleProvider).shown ?? const <PersonDto>[];
    if (people.length < 2) return const SizedBox.shrink();
    final chosen = ref.watch(chosenPersonProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.md),
      child: Picks(
        options: {for (final person in people) person.id.toInt(): person.name},
        chosen: {chosen == 0 ? people.first.id.toInt() : chosen},
        onPressed: ref.read(chosenPersonProvider.notifier).choose,
      ),
    );
  }
}

/// The plan in a sentence, and what it does not cover. The gaps are told plainly: a condition that is not in the plan must not look as if it were.
class _Told extends ConsumerWidget {
  const _Told({required this.personal});

  final PersonalPlanDto personal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Look.of(context).palette;
    final translate = ref.watch(translateProvider);
    final PersonalPlanDto(:limited, :plan) = personal;
    final foods = plan.foods;
    final gaps = [
      if (limited.conditions.isNotEmpty) translate('tiers.limitedConditions', {'list': limited.conditions.join(', ')}),
      if (limited.suggestions > 0) translate('tiers.limitedSuggestions', {'n': limited.suggestions}),
      if (limited.medicines) translate('app.notChecked'),
    ];
    final hasConflict = [...foods.recommended, ...foods.limit, ...foods.avoid].any((food) => food.conflict);
    if (plan.profile.conditions.isEmpty && gaps.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Space.sm,
        children: [
          if (plan.profile.conditions.isNotEmpty)
            Text(
              [
                translate('insight.plan', [
                  foods.avoid.length,
                  foods.limit.length,
                  foods.recommended.length,
                  foods.recommended.take(3).map((food) => food.name).join(', '),
                ]),
                if (hasConflict) translate('insight.conflict'),
              ].join(' '),
              style: Look.of(context).body,
            ),
          for (final gap in gaps) SignedWords(glyph: Glyphs.news, words: gap, color: palette.limitInk),
        ],
      ),
    );
  }
}
