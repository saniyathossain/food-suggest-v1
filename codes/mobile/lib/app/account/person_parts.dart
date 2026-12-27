import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/account/person_food_part.dart';
import 'package:pathya/app/account/typed_field.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/domain/person_draft.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/choices.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/pick_sheet.dart';
import 'package:pathya/kit/picks.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/session.dart';

/// The panes of the form of a person. They write into the [draft] and tell the page each time.
class PersonParts extends StatelessWidget {
  const PersonParts({required this.draft, required this.wrong, required this.onChanged, super.key});

  final PersonDraft draft;
  final Map<String, String> wrong;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _Who(draft: draft, wrong: wrong, onChanged: onChanged),
      _Conditions(draft: draft, wrong: wrong, onChanged: onChanged),
      _Allergies(draft: draft, onChanged: onChanged),
      PersonFoodPart(draft: draft, onChanged: onChanged),
      _Body(draft: draft, wrong: wrong, onChanged: onChanged),
    ],
  );
}

class _Who extends ConsumerWidget {
  const _Who({required this.draft, required this.wrong, required this.onChanged});

  final PersonDraft draft;
  final Map<String, String> wrong;
  final VoidCallback onChanged;

  static const _relations = [Kinship.spouse, Kinship.child, Kinship.parent, Kinship.sibling, Kinship.other];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    void write(void Function() change) {
      change();
      onChanged();
    }

    return Pane(
      title: translate('account.parts.who.title'),
      glyph: Glyphs.person,
      lead: translate('account.parts.who.hint'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.lg,
        children: [
          TypedField(start: draft.name, label: translate('account.name'), error: wrong['name'] ?? '', onChanged: (name) => write(() => draft.name = name)),
          if (draft.relation != Kinship.me)
            PickRow(
              name: translate('account.relationLabel'),
              options: {for (final relation in _relations) relation: translate('account.relation.${relation.wire}')},
              chosen: draft.relation,
              onChosen: (relation) => write(() => draft.relation = relation),
            ),
          TypedField(
            start: draft.birthYear,
            label: translate('account.birthYear'),
            error: wrong['birth_year'] ?? '',
            keyboard: TextInputType.number,
            onChanged: (year) => write(() => draft.birthYear = year),
          ),
          Choices(
            options: {
              for (final gender in const [Gender.female, Gender.male, Gender.other]) gender: translate('gender.${gender.wire}'),
            },
            chosen: draft.gender,
            onChosen: (gender) => write(() => draft.gender = gender),
          ),
          if (draft.gender == Gender.female)
            Picks(
              options: {
                for (final state in const [Pregnancy.none, Pregnancy.pregnant, Pregnancy.breastfeeding])
                  state: translate('account.pregnancyOptions.${state.wire}'),
              },
              chosen: {draft.pregnancy},
              onPressed: (state) => write(() => draft.pregnancy = state),
            ),
        ],
      ),
    );
  }
}

class _Conditions extends ConsumerWidget {
  const _Conditions({required this.draft, required this.wrong, required this.onChanged});

  final PersonDraft draft;
  final Map<String, String> wrong;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final names = ref.watch(conditionNamesProvider);
    final most = ref.watch(sessionProvider.select((session) => session?.most(FeatureKey.conditions)));
    final chosen = draft.conditions;
    return Pane(
      title: translate('account.conditions'),
      glyph: Glyphs.health,
      lead: translate('account.parts.conditions.hint'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.lg,
        children: [
          Picks(
            options: names,
            chosen: chosen.keys.toSet(),
            onPressed: (slug) {
              chosen.containsKey(slug) ? chosen.remove(slug) : chosen[slug] = '';
              onChanged();
            },
          ),
          if (most != null && chosen.length > most)
            SignedWords(glyph: Glyphs.news, words: translate('app.account.mostConditions', {'n': most}), color: look.palette.limitInk),
          for (final slug in chosen.keys)
            if (names[slug] case final String name)
              TypedField(
                key: ValueKey(slug),
                start: chosen[slug]!,
                label: translate('account.foundIn', {'name': name}),
                hint: translate('account.foundInHint'),
                keyboard: TextInputType.number,
                onChanged: (year) {
                  chosen[slug] = year;
                  onChanged();
                },
              ),
          if (wrong['conditions'] case final String fault) Text(fault, style: look.small.copyWith(color: look.palette.avoidInk)),
          TypedField(
            start: draft.surgeries,
            label: translate('account.surgeries'),
            hint: translate('account.surgeriesHint'),
            lines: 2,
            onChanged: (surgeries) {
              draft.surgeries = surgeries;
              onChanged();
            },
          ),
        ],
      ),
    );
  }
}

class _Allergies extends ConsumerWidget {
  const _Allergies({required this.draft, required this.onChanged});

  final PersonDraft draft;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final allergens = ref.watch(startProvider).value?.allergens ?? const <Allergen>[];
    return Pane(
      title: translate('account.allergies'),
      glyph: Glyphs.allergy,
      lead: translate('account.parts.allergies.hint'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.lg,
        children: [
          Picks(
            options: {
              for (final allergen in allergens)
                if (allergen != Allergen.unknown) allergen: translate('account.allergen.${allergen.wire}'),
            },
            chosen: draft.allergens,
            onPressed: (allergen) {
              if (!draft.allergens.remove(allergen)) draft.allergens.add(allergen);
              onChanged();
            },
          ),
          TypedField(
            start: draft.allergies,
            label: translate('account.otherAllergies'),
            hint: translate('account.allergiesHint'),
            lines: 2,
            onChanged: (allergies) {
              draft.allergies = allergies;
              onChanged();
            },
          ),
        ],
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.draft, required this.wrong, required this.onChanged});

  final PersonDraft draft;
  final Map<String, String> wrong;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final fields = [
      ('height_cm', 'account.heightCm', draft.height, (String typed) => draft.height = typed),
      ('waist_cm', 'account.waistCm', draft.waist, (String typed) => draft.waist = typed),
      ('sleep_hours', 'account.sleepHours', draft.sleep, (String typed) => draft.sleep = typed),
    ];
    return Pane(
      title: translate('account.parts.body.title'),
      glyph: Glyphs.body,
      lead: translate('account.aboutYouHint'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.lg,
        children: [
          for (final (field, word, start, write) in fields)
            TypedField(
              start: start,
              label: translate(word),
              error: wrong[field] ?? '',
              keyboard: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (typed) {
                write(typed);
                onChanged();
              },
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Space.xs,
            children: [
              Text(translate('account.activityLabel'), style: look.small),
              Picks(
                options: {
                  for (final activity in const [Activity.sedentary, Activity.light, Activity.moderate, Activity.active])
                    activity: translate('account.activity.${activity.wire}'),
                },
                chosen: {draft.activity},
                onPressed: (activity) {
                  draft.activity = draft.activity == activity ? null : activity;
                  onChanged();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
