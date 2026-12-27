import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/domain/recipes.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/verdict_chip.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/library.dart';
import 'package:pathya/state/preferences.dart';

/// How the dish suits each condition and which of its foods decides it, the reader's own conditions first.
class FitPane extends ConsumerWidget {
  const FitPane({required this.fits, super.key});

  final List<RecipeFitDto> fits;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    return Pane(
      title: translate('recipes.fit'),
      glyph: Glyphs.health,
      lead: translate('recipes.fitLead'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (at, fit) in fitsInOrder(fits, ref.watch(myConditionsProvider)).indexed) ...[
            if (at > 0) const Hairline(),
            MergeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: Space.xs,
                  children: [
                    Ends(
                      start: Text(fit.condition.name, style: look.strong),
                      end: VerdictChip(verdict: fit.verdict, words: translate('verdict.${fit.verdict.wire}')),
                    ),
                    if (fit.because.isNotEmpty && (fit.verdict == Verdict.limit || fit.verdict == Verdict.avoid))
                      Text('${translate('recipes.because')} ${fit.because}', style: look.small.copyWith(color: look.palette.mutedForeground)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
