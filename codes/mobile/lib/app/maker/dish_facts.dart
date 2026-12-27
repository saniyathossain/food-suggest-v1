import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/meter_rows.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/recipe/fit_pane.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// Under the sum: what could not be counted, one serving against a day, and how the dish suits each condition.
class DishFacts extends ConsumerWidget {
  const DishFacts({required this.figures, super.key});

  final DishFiguresDto figures;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final missing = [
      if (figures.uncounted.isNotEmpty) translate('maker.uncounted', {'names': figures.uncounted.join(', ')}),
      if (figures.gone.isNotEmpty) translate('maker.gone', {'names': figures.gone.join(', ')}),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final words in missing)
          Pane(
            child: SignedWords(glyph: Glyphs.info, words: words, color: look.palette.limitInk),
          ),
        Pane(
          title: translate('maker.day'),
          glyph: Glyphs.rise,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Space.md,
            children: [
              MeterRows(meters: figures.meters),
              Text(figures.note, style: look.small.copyWith(color: look.palette.mutedForeground)),
            ],
          ),
        ),
        if (figures.fit.isNotEmpty) FitPane(fits: figures.fit),
      ],
    );
  }
}
