import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/forms.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/kit/choices.dart';
import 'package:pathya/kit/field.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/picks.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/family.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/tab.dart';

/// The little the first plan needs: who this is, what they live with, what they cannot eat. The rest is for the account page.
class AboutYouPage extends ConsumerStatefulWidget {
  const AboutYouPage({super.key});

  @override
  ConsumerState<AboutYouPage> createState() => _AboutYouPageState();
}

class _AboutYouPageState extends ConsumerState<AboutYouPage> {
  late final _name = TextEditingController(text: ref.read(sessionProvider)?.me.name);
  final _year = TextEditingController();
  Gender _gender = Gender.female;
  Pregnancy _pregnancy = Pregnancy.none;
  final Set<String> _conditions = {};
  final Set<Allergen> _allergens = {};
  Map<String, String> _wrong = const {};
  bool _isBusy = false;

  @override
  void dispose() {
    _name.dispose();
    _year.dispose();
    super.dispose();
  }

  void _turn<Value>(Set<Value> chosen, Value value) => setState(() => chosen.contains(value) ? chosen.remove(value) : chosen.add(value));

  Future<void> _save() async {
    if (_isBusy) return;
    final translate = ref.read(translateProvider);
    final yearFault = birthYearFault(_year.text, thisYear: ref.read(minuteProvider).year);
    final faults = {if (_name.text.trim().isEmpty) 'name': translate('account.wrong.name'), if (yearFault != null) 'birth_year': translate(yearFault)};
    setState(() {
      _wrong = faults;
      _isBusy = faults.isEmpty;
    });
    if (faults.isNotEmpty) return;
    try {
      await ref.read(savePersonProvider)(
        ProfileInputDto(
          name: _name.text.trim(),
          relation: Kinship.me,
          birthYear: int.tryParse(latinDigits(_year.text.trim())),
          gender: _gender,
          pregnancy: _gender == Gender.female ? _pregnancy : null,
          allergies: const [],
          surgeries: const [],
          conditions: [for (final slug in _conditions) ConditionInputDto(slug: slug)],
          allergens: [..._allergens],
        ),
      );
      if (!mounted) return;
      ref.read(tabProvider.notifier).open(AppTab.plan);
      Navigator.of(context).pop();
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _wrong = error is ApiError && error.fields.isNotEmpty ? error.fields : {'': translate('account.saveFailed')};
        _isBusy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final start = ref.watch(startProvider).value;
    // a fault of a field that is not on this page still has to be read somewhere
    final general = [
      for (final MapEntry(:key, :value) in _wrong.entries)
        if (key != 'name' && key != 'birth_year') value,
    ].join(' ');
    return SubPage(
      title: translate('profile.steps.who'),
      note: translate('account.parts.who.hint'),
      slivers: [
        SliverList.list(
          children: [
            Pane(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: Space.lg,
                children: [
                  Field(controller: _name, label: translate('account.name'), error: _wrong['name'] ?? '', action: TextInputAction.next),
                  Field(
                    controller: _year,
                    label: translate('account.birthYear'),
                    error: _wrong['birth_year'] ?? '',
                    keyboard: TextInputType.number,
                    action: TextInputAction.done,
                  ),
                  Choices(
                    options: {
                      for (final gender in const [Gender.female, Gender.male, Gender.other]) gender: translate('gender.${gender.wire}'),
                    },
                    chosen: _gender,
                    onChosen: (gender) => setState(() => _gender = gender),
                  ),
                  if (_gender == Gender.female)
                    Picks(
                      options: {
                        for (final state in const [Pregnancy.none, Pregnancy.pregnant, Pregnancy.breastfeeding])
                          state: translate('account.pregnancyOptions.${state.wire}'),
                      },
                      chosen: {_pregnancy},
                      onPressed: (state) => setState(() => _pregnancy = state),
                    ),
                ],
              ),
            ),
            if (start != null) ...[
              Pane(
                title: translate('profile.conditions'),
                glyph: Glyphs.health,
                lead: translate('profile.conditionsHint'),
                child: Picks(
                  options: {for (final condition in start.conditions) condition.slug: condition.name},
                  chosen: _conditions,
                  onPressed: (slug) => _turn(_conditions, slug),
                ),
              ),
              Pane(
                title: translate('account.allergies'),
                glyph: Glyphs.allergy,
                lead: translate('account.parts.allergies.hint'),
                child: Picks(
                  options: {
                    for (final allergen in start.allergens)
                      if (allergen != Allergen.unknown) allergen: translate('account.allergen.${allergen.wire}'),
                  },
                  chosen: _allergens,
                  onPressed: (allergen) => _turn(_allergens, allergen),
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: Space.md,
                children: [
                  if (general.isNotEmpty)
                    Semantics(
                      liveRegion: true,
                      child: Text(general, style: look.small.copyWith(color: look.palette.avoidInk)),
                    ),
                  WordKey(words: translate('account.finish'), isBusy: _isBusy, isWide: true, onPressed: _save),
                  Text(translate('disclaimer'), style: look.small.copyWith(color: look.palette.mutedForeground)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
