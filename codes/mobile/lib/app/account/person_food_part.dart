import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/fasting/place_page.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/person_draft.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/pick_sheet.dart';
import 'package:pathya/kit/picks.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/places.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/session.dart';

/// How a person eats, what they can spend and where they live.
class PersonFoodPart extends ConsumerWidget {
  const PersonFoodPart({required this.draft, required this.onChanged, super.key});

  final PersonDraft draft;
  final VoidCallback onChanged;

  void _pickPlace(BuildContext context) => openPage(
    context,
    PlacePage(
      chosen: draft.place,
      onChosen: (place) async {
        draft.place = place;
        onChanged();
      },
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final hasModes = ref.watch(sessionProvider.select((session) => session?.has(FeatureKey.dietModes) ?? false));
    final place = draft.place;
    final modes = [
      for (final mode in ref.watch(startProvider).value?.modes ?? const <DietModeBriefDto>[])
        // one the person's plan does not hold is only shown while it is chosen
        if (hasModes || !mode.needsTier || mode.slug == draft.mode) mode,
    ];
    Widget named(String name, Widget child) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Space.xs,
      children: [
        Text(name, style: look.small),
        child,
      ],
    );
    return Pane(
      title: translate('account.parts.food.title'),
      glyph: Glyphs.foods,
      lead: translate('account.parts.food.hint'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.lg,
        children: [
          if (modes.length > 1)
            named(
              translate('modes.title'),
              Picks(
                options: {for (final mode in modes) mode.slug: mode.name},
                chosen: {draft.mode},
                onPressed: (mode) {
                  draft.mode = mode;
                  onChanged();
                },
              ),
            ),
          named(
            translate('account.budgetLabel'),
            Picks(
              options: {
                for (final budget in const [Budget.low, Budget.medium, Budget.high]) budget: translate('account.budget.${budget.wire}'),
              },
              chosen: {draft.budget},
              onPressed: (budget) {
                draft.budget = draft.budget == budget ? null : budget;
                onChanged();
              },
            ),
          ),
          ChosenRow(
            name: translate('places.label'),
            words: place == null ? translate('account.notSet') : ref.watch(placeNameProvider(place)).value ?? '',
            onPressed: () => _pickPlace(context),
          ),
        ],
      ),
    );
  }
}
