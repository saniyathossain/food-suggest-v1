import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/condition/condition_page.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/ink.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/kit/verdict_chip.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// The conditions, one under the other: a press opens the page of that condition.
class ConditionRows extends StatelessWidget {
  const ConditionRows({required this.conditions, super.key});

  final List<ConditionSummaryDto> conditions;

  @override
  Widget build(BuildContext context) => SliverList.separated(
    itemCount: conditions.length,
    separatorBuilder: (_, _) => const Hairline(indent: Space.lg + _sign + Space.md),
    itemBuilder: (context, index) => _ConditionRow(
      condition: conditions[index],
      onPressed: () => openPage(context, ConditionPage(condition: conditions[index])),
    ),
  );
}

const double _sign = 40;

/// The sign of a condition on a wash of its colour.
class ConditionSign extends StatelessWidget {
  const ConditionSign({required this.icon, required this.color, super.key});

  final String icon;
  final String color;

  @override
  Widget build(BuildContext context) {
    final palette = Look.of(context).palette;
    final tone = toneFrom(color) ?? palette.primary;
    return DecoratedBox(
      decoration: BoxDecoration(color: tone.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(Corner.md)),
      child: SizedBox.square(
        dimension: _sign,
        child: Center(child: Glyph(conditionGlyphs[icon] ?? conditionGlyphs['']!, size: 22, color: Color.lerp(tone, palette.foreground, 0.35)!)),
      ),
    );
  }
}

class _ConditionRow extends ConsumerWidget {
  const _ConditionRow({required this.condition, required this.onPressed});

  final ConditionSummaryDto condition;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final counts = [(Verdict.recommended, condition.counts.recommended), (Verdict.limit, condition.counts.limit), (Verdict.avoid, condition.counts.avoid)];
    return Press(
      ink: InkRoom.row,
      onPressed: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
        child: Row(
          spacing: Space.md,
          children: [
            ConditionSign(icon: condition.icon, color: condition.color),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(condition.name, style: look.strong),
                  Wrap(
                    spacing: Space.md,
                    children: [
                      for (final (verdict, count) in counts)
                        if (count > 0)
                          Semantics(
                            label: '${translate('verdict.${verdict.wire}')}: ${digits('$count', isBangla: look.language.isBangla)}',
                            excludeSemantics: true,
                            child: SignedWords(
                              glyph: verdictGlyphs[verdict.wire]!,
                              words: digits('$count', isBangla: look.language.isBangla),
                              color: verdictColours(palette, verdict).$2,
                            ),
                          ),
                    ],
                  ),
                ],
              ),
            ),
            Glyph(Glyphs.next, size: 18, color: palette.faintForeground),
          ],
        ),
      ),
    );
  }
}
