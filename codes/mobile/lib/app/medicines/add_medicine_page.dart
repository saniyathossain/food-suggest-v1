import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/account/typed_field.dart';
import 'package:pathya/app/medicines/find_medicine.dart';
import 'package:pathya/app/medicines/medicine_row.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/day_words.dart';
import 'package:pathya/domain/days.dart';
import 'package:pathya/domain/medicines.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/kit/day_sheet.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/pick_sheet.dart';
import 'package:pathya/kit/picks.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/medicines.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/shelf.dart';

/// Writes down a medicine: which one, the dose in the doctor's words, when in the day, and how it stands to food (as the label says, when that is
/// known). The app never suggests a dose.
class AddMedicinePage extends ConsumerStatefulWidget {
  const AddMedicinePage({required this.person, this.preset, super.key});

  final int person;
  final GenericBriefDto? preset;

  @override
  ConsumerState<AddMedicinePage> createState() => _AddMedicinePageState();
}

class _AddMedicinePageState extends ConsumerState<AddMedicinePage> {
  late ChosenMedicine? _chosen = switch (widget.preset) {
    null => null,
    final generic => ChosenMedicine.generic(generic),
  };
  late FoodTiming _timing = widget.preset?.foodTiming ?? FoodTiming.any;
  final Set<DayPart> _times = {};
  String _dose = '';
  String? _started;
  String _wrong = '';
  bool _isBusy = false;

  void _choose(ChosenMedicine chosen) => setState(() {
    _chosen = chosen;
    _timing = chosen.foodTiming;
    _wrong = '';
  });

  Future<void> _add(ChosenMedicine chosen) async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _wrong = '';
    });
    final medicine = MedicineInputDto(
      medicineId: chosen.brand,
      generic: chosen.brand == null ? chosen.generic : null,
      customName: chosen.generic == null ? chosen.name : '',
      doseText: _dose.trim(),
      times: [
        for (final part in DayPart.values)
          if (_times.contains(part)) part,
      ],
      foodTiming: _timing,
      startedOn: _started,
      note: '',
    );
    try {
      await ref.read(addMedicineProvider)(widget.person, medicine);
      if (mounted) Navigator.pop(context);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _wrong = switch (error) {
          ApiError(:final fields) when fields.isNotEmpty => fields.values.first,
          ApiError(status: 402) => ref.read(translateProvider)('tiers.limitedMedicines'),
          _ => ref.read(translateProvider)('account.saveFailed'),
        };
      });
    }
  }

  Future<void> _pickStart() async {
    final translate = ref.read(translateProvider);
    final started = _started;
    final answer = await pickDay(
      context,
      words: (title: translate('meds.started'), done: translate('ask.ok'), clear: translate('date.clear'), months: translate('date.months').split('|')),
      chosen: started == null ? null : dateOf(started),
      last: dateOf(ref.read(todayProvider)),
    );
    if (answer == null || !mounted) return;
    setState(() => _started = answer.day == null ? null : dayOf(answer.day!));
  }

  @override
  Widget build(BuildContext context) {
    final translate = ref.watch(translateProvider);
    final chosen = _chosen;
    final kept = ref.watch(myMedicinesProvider(widget.person)).shown;
    return SubPage(
      title: translate('meds.add'),
      slivers: chosen == null
          ? [FindMedicine(onChosen: _choose, taken: kept == null ? const [] : genericsOf(kept))]
          : [
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Space.lg),
                sliver: SliverList.list(children: _form(chosen)),
              ),
            ],
    );
  }

  List<Widget> _form(ChosenMedicine chosen) {
    final look = Look.of(context);
    final quiet = look.small.copyWith(color: look.palette.mutedForeground);
    final translate = ref.watch(translateProvider);
    final started = _started;
    const gap = SizedBox(height: Space.xl);
    return [
      _Chosen(chosen: chosen, onOther: () => setState(() => _chosen = null)),
      gap,
      TypedField(start: _dose, label: translate('meds.dose'), hint: translate('ph.dose'), onChanged: (dose) => _dose = dose),
      Padding(
        padding: const EdgeInsets.fromLTRB(Space.lg, 6, Space.lg, 0),
        child: Text(translate('meds.doseHint'), style: quiet),
      ),
      gap,
      _Question(
        title: translate('meds.times'),
        child: Picks(
          options: {
            for (final part in DayPart.values)
              if (part != DayPart.unknown) part: translate('meds.timeOptions.${part.wire}'),
          },
          chosen: _times,
          onPressed: (part) => setState(() => _times.contains(part) ? _times.remove(part) : _times.add(part)),
        ),
      ),
      gap,
      _Question(
        title: translate('meds.food'),
        child: Picks(
          options: {
            for (final timing in FoodTiming.values)
              if (timing != FoodTiming.unknown) timing: timingWords(translate, timing),
          },
          chosen: {_timing},
          onPressed: (timing) => setState(() => _timing = timing),
        ),
      ),
      const SizedBox(height: Space.lg),
      ChosenRow(
        name: translate('meds.started'),
        words: started == null
            ? translate('account.notSet')
            : '${dayAndMonth(translate, started)} ${digits(started.substring(0, 4), isBangla: look.language.isBangla)}',
        onPressed: () => unawaited(_pickStart()),
      ),
      const SizedBox(height: Space.lg),
      if (_wrong.isNotEmpty)
        Semantics(
          liveRegion: true,
          child: Padding(
            padding: const EdgeInsets.only(bottom: Space.md),
            child: Text(_wrong, style: look.small.copyWith(color: look.palette.avoidInk)),
          ),
        ),
      WordKey(words: translate('meds.add'), glyph: Glyphs.add, isWide: true, isBusy: _isBusy, onPressed: () => unawaited(_add(chosen))),
    ];
  }
}

class _Chosen extends ConsumerWidget {
  const _Chosen({required this.chosen, required this.onOther});

  final ChosenMedicine chosen;
  final VoidCallback onOther;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Space.md,
      children: [
        MedicineSign(group: chosen.group),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(chosen.name, style: look.strong),
              Text(chosen.generic == null ? translate('meds.own') : chosen.about, style: look.small.copyWith(color: look.palette.mutedForeground)),
              const SizedBox(height: Space.sm),
              WordKey(words: translate('planner.change'), glyph: Glyphs.swap, kind: KeyKind.soft, onPressed: onOther),
            ],
          ),
        ),
      ],
    );
  }
}

class _Question extends StatelessWidget {
  const _Question({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(header: true, child: Text(title, style: Look.of(context).strong)),
      child,
    ],
  );
}
