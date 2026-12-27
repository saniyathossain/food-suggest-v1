import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/medicines/findings.dart';
import 'package:pathya/app/medicines/medicine_row.dart';
import 'package:pathya/app/medicines/medicines_page.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/source_line.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/word_key.dart';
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
      glyph: Glyphs.pill,
      lead: translate('meds.checksLead'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.md,
        children: [
          if (drugs.isEmpty && foods.isEmpty) Text(translate('meds.none'), style: look.small),
          if (drugs.isNotEmpty || foods.isNotEmpty) Findings(drugs: drugs, foods: foods),
          if (timing.isNotEmpty) Text(translate('meds.label'), style: look.strong),
          for (final row in timing)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Space.xs,
              children: [
                Text('${row.medicine} · ${timingWords(translate, row.foodTiming)}', style: look.body),
                if (row.howToTake.isNotEmpty) Text(row.howToTake, style: look.small.copyWith(color: look.palette.mutedForeground)),
                SourceLine(row.source),
              ],
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: WordKey(
              words: translate('library.open'),
              glyph: Glyphs.pill,
              kind: KeyKind.soft,
              onPressed: () => openPage(context, const MedicinesPage(start: MedicinePlace.mine)),
            ),
          ),
        ],
      ),
    );
  }
}
