import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/source_line.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// The person's medicines against each other and against this plan's food, and how the label says to take them. Never a dose.
class MedicinePart extends ConsumerWidget {
  const MedicinePart({required this.report, super.key});

  final MedicationReportDto report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final MedicationReportDto(:drugs, :foods, :timing) = report;
    return Pane(
      title: translate('meds.checks'),
      lead: translate('meds.checksLead'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.md,
        children: [
          if (drugs.isEmpty && foods.isEmpty) Text(translate('meds.none'), style: look.small),
          if (drugs.isNotEmpty) Text(translate('meds.together'), style: look.strong),
          for (final row in drugs) _Check(what: '${row.first} + ${row.second}', severity: row.severity, advice: row.reason, source: row.source),
          if (foods.isNotEmpty) Text(translate('meds.withFood'), style: look.strong),
          for (final row in foods)
            _Check(what: '${row.medicine} · ${row.item}', severity: row.severity, advice: row.advice, inPlan: row.inPlan, source: row.source),
          if (timing.isNotEmpty) Text(translate('meds.label'), style: look.strong),
          for (final row in timing)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Space.xs,
              children: [
                Text('${row.medicine} · ${translate('meds.foodOptions.${row.foodTiming.wire}')}', style: look.body),
                if (row.howToTake.isNotEmpty) Text(row.howToTake, style: look.small.copyWith(color: look.palette.mutedForeground)),
                SourceLine(row.source),
              ],
            ),
        ],
      ),
    );
  }
}

class _Check extends ConsumerWidget {
  const _Check({required this.what, required this.severity, required this.advice, required this.source, this.inPlan = const []});

  final String what;
  final Severity severity;
  final String advice;
  final List<String> inPlan;
  final SourceDto? source;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final isSerious = severity == Severity.serious;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Space.xs,
      children: [
        Text(what, style: look.body),
        SignedWords(
          glyph: isSerious ? Glyphs.warning : Glyphs.pill,
          // a word this version does not know is still a reason for care
          words: translate('meds.severity.${isSerious ? 'serious' : 'caution'}'),
          color: isSerious ? palette.avoidInk : palette.limitInk,
        ),
        Text(advice, style: look.small),
        if (inPlan.isNotEmpty) Text('${inPlan.join(', ')} · ${translate('meds.inPlan')}', style: look.small.copyWith(color: palette.limitInk)),
        SourceLine(source),
      ],
    );
  }
}
