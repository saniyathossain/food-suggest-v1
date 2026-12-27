import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/domain/medicines.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/field.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/ink.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/picks.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/medicines.dart';
import 'package:pathya/state/preferences.dart';

/// What is about to be written down: a brand, a medicine of the library, or a name of the person's own.
class ChosenMedicine {
  ChosenMedicine.generic(GenericBriefDto known)
    : brand = null,
      generic = known.slug,
      name = known.name,
      group = known.groupSlug,
      about = known.group,
      foodTiming = known.foodTiming;

  ChosenMedicine.hit(MedicineHitDto hit)
    : brand = hit.medicineId,
      generic = hit.generic.slug,
      name = [hit.brand ?? hit.generic.name, ?hit.strength].join(' · '),
      group = hit.generic.groupSlug,
      about = [if (hit.brand != null) hit.generic.name, hit.generic.group, ?hit.company].join(' · '),
      foodTiming = hit.generic.foodTiming;

  ChosenMedicine.card(MedicineCardDto card)
    : brand = null,
      generic = card.slug,
      name = card.name,
      group = card.groupSlug,
      about = card.group,
      foodTiming = card.foodTiming;

  const ChosenMedicine.own(this.name) : brand = null, generic = null, group = name, about = '', foodTiming = FoodTiming.any;

  /// the brand's number on the server, when a brand was chosen
  final num? brand;

  /// the library's name for it; null for the person's own
  final String? generic;
  final String name;

  /// decides the colour of its sign
  final String group;
  final String about;
  final FoodTiming foodTiming;
}

/// Finds a medicine by brand or name: common ones before a word is typed, and at the end always a row for what is not listed. Nothing is ever
/// "not allowed".
class FindMedicine extends ConsumerStatefulWidget {
  const FindMedicine({required this.onChosen, this.taken = const [], super.key});

  final ValueChanged<ChosenMedicine> onChosen;

  /// what the person takes already, by the library's names: not suggested again
  final List<String> taken;

  @override
  ConsumerState<FindMedicine> createState() => _FindMedicineState();
}

class _FindMedicineState extends ConsumerState<FindMedicine> {
  static const _least = 2;
  static const _common = 8;

  final _typed = TextEditingController();
  Timer? _pause;
  String _words = '';

  @override
  void dispose() {
    _pause?.cancel();
    _typed.dispose();
    super.dispose();
  }

  void _onTyped(String words) {
    _pause?.cancel();
    void search() => setState(() => _words = words.trim());
    if (words.isEmpty) return search();
    _pause = Timer(const Duration(milliseconds: 280), search);
  }

  @override
  Widget build(BuildContext context) {
    final translate = ref.watch(translateProvider);
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: Space.lg),
      sliver: SliverList.list(
        children: [
          Field(
            controller: _typed,
            label: translate('meds.search'),
            hint: translate('ph.medSearch'),
            glyph: Glyphs.search,
            clearLabel: translate('list.clearSearch'),
            onChanged: _onTyped,
          ),
          const SizedBox(height: Space.lg),
          if (_words.length < _least) ..._suggested() else ..._found(),
        ],
      ),
    );
  }

  List<Widget> _suggested() {
    final look = Look.of(context);
    final common = ref.watch(medicineShelfProvider((words: '', group: '', timing: null, sort: MedicineSort.conflicts))).value?.items;
    if (common == null) return const [];
    final cards = {for (final card in common.where((card) => !widget.taken.contains(card.slug)).take(_common)) card.slug: card};
    return [
      Text(ref.watch(translateProvider)('meds.suggested'), style: look.small.copyWith(color: look.palette.mutedForeground)),
      Picks(
        options: cards.map((slug, card) => MapEntry(slug, card.name)),
        chosen: const {},
        onPressed: (slug) => widget.onChosen(ChosenMedicine.card(cards[slug]!)),
      ),
    ];
  }

  List<Widget> _found() {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final asked = medicineHitsProvider(_words);
    final found = ref.watch(asked);
    final hits = found.value;
    return [
      if (found.hasError && !found.isLoading) Failed(error: found.error, isInPane: true, onRetry: () => ref.invalidate(asked)),
      for (final hit in hits ?? const <MedicineHitDto>[]) ...[_Hit(chosen: ChosenMedicine.hit(hit), onPressed: widget.onChosen), const Hairline()],
      if (hits != null && hits.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.md),
          child: Text(translate('meds.noMatch'), style: look.small.copyWith(color: look.palette.mutedForeground)),
        ),
      Press(
        ink: InkRoom.inset,
        onPressed: () => widget.onChosen(ChosenMedicine.own(_words)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.md),
          child: Row(
            spacing: Space.md,
            children: [
              Glyph(Glyphs.add, size: 20, color: look.palette.primary, growsWithText: true),
              Expanded(
                child: Text(translate('meds.addOwn', {'name': _words}), style: look.strong.copyWith(color: look.palette.primary)),
              ),
            ],
          ),
        ),
      ),
    ];
  }
}

class _Hit extends StatelessWidget {
  const _Hit({required this.chosen, required this.onPressed});

  final ChosenMedicine chosen;
  final ValueChanged<ChosenMedicine> onPressed;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Press(
      ink: InkRoom.inset,
      onPressed: () => onPressed(chosen),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(chosen.name, style: look.strong),
            Text(chosen.about, style: look.small.copyWith(color: look.palette.mutedForeground)),
          ],
        ),
      ),
    );
  }
}
