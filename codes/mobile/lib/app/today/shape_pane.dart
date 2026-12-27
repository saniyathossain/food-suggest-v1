import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/domain/graphs.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/charts/plate.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/kit/verdict_chip.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/tab.dart';

/// The whole plan in one drawing: the plate divided into eat more, go easy and avoid, and the same division for each group of food.
class ShapePane extends ConsumerWidget {
  const ShapePane({required this.plan, super.key});

  final PersonalPlanDto plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final conditions = plan.plan.profile.conditions.map((condition) => condition.name).join(', ');
    final alerts = (plan.medication?.drugs.length ?? 0) + (plan.medication?.foods.length ?? 0);
    return Pane(
      title: translate('dash.yourPlan'),
      glyph: Glyphs.meals,
      lead: conditions.isEmpty ? translate('plan.noConditions') : conditions,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.lg,
        children: [
          PlanPlate(foods: plan.plan.foods),
          _GroupBars(foods: plan.plan.foods),
          if (alerts > 0) SignedWords(glyph: Glyphs.pill, words: translate('dash.alerts', {'n': alerts}), color: Look.of(context).palette.limitInk),
          WordKey(words: translate('dash.openPlan'), glyph: Glyphs.plan, kind: KeyKind.soft, onPressed: () => ref.read(tabProvider.notifier).open(AppTab.plan)),
        ],
      ),
    );
  }
}

/// The plate and its three counts with a few names each, so that the colours never carry them alone.
class PlanPlate extends ConsumerWidget {
  const PlanPlate({required this.foods, super.key});

  final PlanFoodsDto foods;

  static const _named = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final lists = [(Verdict.recommended, foods.recommended), (Verdict.limit, foods.limit), (Verdict.avoid, foods.avoid)];
    String write(int count) => digits('$count', isBangla: look.language.isBangla);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Space.lg,
      children: [
        Center(
          child: Plate(
            size: 168,
            portions: [for (final (verdict, list) in lists) (list.length.toDouble(), verdictColours(palette, verdict).$1)],
            child: FittedBox(
              child: Padding(
                padding: const EdgeInsets.all(Space.xxl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(write(lists.fold(0, (sum, list) => sum + list.$2.length)), style: look.largeTitle),
                    Text(translate('dayHeader.foods'), style: look.small.copyWith(color: palette.mutedForeground)),
                  ],
                ),
              ),
            ),
          ),
        ),
        for (final (verdict, list) in lists)
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                SignedWords(
                  glyph: verdictGlyphs[verdict.wire]!,
                  words: '${translate('verdict.${verdict.wire}')} · ${write(list.length)}',
                  color: verdictColours(palette, verdict).$2,
                ),
                Text(list.isEmpty ? translate('overview.none') : list.take(_named).map((food) => food.name).join(', '), style: look.small),
              ],
            ),
          ),
      ],
    );
  }
}

/// The groups of food, the fullest first: a bar as long as its count, divided by verdict. A press opens the group's foods.
class _GroupBars extends ConsumerWidget {
  const _GroupBars({required this.foods});

  final PlanFoodsDto foods;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final names = ref.watch(groupNamesProvider);
    final rows = groupCounts(foods, names.keys);
    if (rows.isEmpty) return const SizedBox.shrink();
    final most = sumOf(rows.first);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final row in rows)
          Press(
            onPressed: () {
              ref.read(foodFilterProvider.notifier).only(group: row.group);
              ref.read(tabProvider.notifier).open(AppTab.foods);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 3,
                children: [
                  SignedWords(glyph: groupGlyphs[row.group] ?? groupGlyphs['']!, words: names[row.group]!, color: look.palette.foreground),
                  _Bar(row: row, share: sumOf(row) / most),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Bar extends ConsumerWidget {
  const _Bar({required this.row, required this.share});

  final GroupCount row;
  final double share;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4);
    final parts = [(Verdict.recommended, row.recommended), (Verdict.limit, row.limit), (Verdict.avoid, row.avoid)].where((part) => part.$2 > 0).toList();
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: share),
      duration: paceOf(context, const Duration(milliseconds: 700)),
      curve: Curves.easeOutCubic,
      // never so short that a count has no room
      builder: (context, shown, bar) => FractionallySizedBox(widthFactor: 0.12 * parts.length + (1 - 0.12 * parts.length) * shown, child: bar),
      child: Row(
        spacing: 2,
        children: [
          for (final (verdict, count) in parts)
            Expanded(
              flex: 10 + count * 10,
              child: Semantics(
                label: '${translate('verdict.${verdict.wire}')}: ${digits('$count', isBangla: look.language.isBangla)}',
                excludeSemantics: true,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color.alphaBlend(verdictColours(palette, verdict).$1.withValues(alpha: 0.24), palette.pane),
                    borderRadius: BorderRadius.circular(Corner.sm),
                  ),
                  child: Text(
                    digits('$count', isBangla: look.language.isBangla),
                    textAlign: TextAlign.center,
                    textScaler: scaler,
                    style: look.tab.copyWith(color: verdictColours(palette, verdict).$2),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
