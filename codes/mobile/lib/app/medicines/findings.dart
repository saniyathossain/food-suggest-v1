import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/food_tile.dart';
import 'package:pathya/app/medicines/medicine_row.dart';
import 'package:pathya/app/source_line.dart';
import 'package:pathya/domain/medicines.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// What is recorded about some medicines: those that need care together, and what to watch in food and drink. Every line names its source; what is
/// important stands first and says so in words.
class Findings extends ConsumerWidget {
  const Findings({this.drugs = const [], this.foods = const [], this.isNamed = true, this.hasTitles = true, super.key});

  final List<DrugConflictDto> drugs;
  final List<FoodConflictDto> foods;

  /// the medicine's name before each food, where there are several
  final bool isNamed;

  /// a name over each of the two lists
  final bool hasTitles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Space.lg,
      children: [
        if (drugs.isNotEmpty && hasTitles) Semantics(header: true, child: Text(translate('meds.together'), style: look.strong)),
        for (final row in heavyFirst(drugs, (row) => row.severity)) _DrugNote(row),
        if (foods.isNotEmpty && hasTitles) Semantics(header: true, child: Text(translate('meds.withFood'), style: look.strong)),
        for (final row in heavyFirst(foods, (row) => row.severity)) _FoodNote(row, isNamed: isNamed),
      ],
    );
  }
}

class _DrugNote extends StatelessWidget {
  const _DrugNote(this.row);

  final DrugConflictDto row;

  @override
  Widget build(BuildContext context) => _Note(
    what: '${row.first} + ${row.second}',
    severity: row.severity,
    advice: row.reason,
    source: row.source,
    ways: {
      for (final (slug, name) in [(row.firstSlug, row.first), (row.secondSlug, row.second)]) name: () => openMedicine(context, (slug: slug, name: name)),
    },
  );
}

class _FoodNote extends ConsumerWidget {
  const _FoodNote(this.row, {required this.isNamed});

  final FoodConflictDto row;
  final bool isNamed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planned = ref.watch(translateProvider)('meds.inPlan');
    return _Note(
      what: isNamed ? '${row.medicine} + ${row.item}' : row.item,
      severity: row.severity,
      advice: row.advice,
      source: row.source,
      ways: {
        for (final food in row.foods)
          if (food case [final slug, final name, ...])
            row.inPlan.contains(name) ? '$name · $planned' : name: () => openFood(context, (slug: slug, name: name, image: null, cutout: null, group: '')),
      },
    );
  }
}

class _Note extends ConsumerWidget {
  const _Note({required this.what, required this.severity, required this.advice, required this.source, required this.ways});

  final String what;
  final Severity severity;
  final String advice;
  final SourceDto? source;

  /// the pages it speaks of, by their names
  final Map<String, VoidCallback> ways;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final isSerious = severity == Severity.serious;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Space.xs,
      children: [
        Text(what, style: look.strong),
        SignedWords(
          glyph: isSerious ? Glyphs.warning : Glyphs.info,
          // a word this version does not know is still a reason for care
          words: ref.watch(translateProvider)('meds.severity.${isSerious ? 'serious' : 'caution'}'),
          color: isSerious ? palette.avoidInk : palette.limitInk,
        ),
        Text(advice, style: look.body),
        if (ways.isNotEmpty)
          Wrap(
            spacing: Space.sm,
            children: [for (final MapEntry(key: name, value: open) in ways.entries) _Way(name: name, onPressed: open)],
          ),
        SourceLine(source),
      ],
    );
  }
}

class _Way extends StatelessWidget {
  const _Way({required this.name, required this.onPressed});

  final String name;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Press(
      onPressed: onPressed,
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 3),
          padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 6),
          decoration: BoxDecoration(color: look.palette.secondary, borderRadius: BorderRadius.circular(Corner.full)),
          child: Text(name, style: look.small),
        ),
      ),
    );
  }
}
