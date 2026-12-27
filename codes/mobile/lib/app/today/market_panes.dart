import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/food/glycemic_pane.dart';
import 'package:pathya/app/food_tile.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/domain/day_words.dart';
import 'package:pathya/domain/days.dart';
import 'package:pathya/domain/graphs.dart';
import 'package:pathya/domain/numbers.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/charts/meter.dart';
import 'package:pathya/kit/charts/trend.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/shelf.dart';

final _all = foodsProvider((words: '', group: ''));

/// How fast foods of the person's own plan turn into blood sugar, on one scale, slowest first. Only measured foods stand here, others tomorrow.
class LadderPane extends ConsumerWidget {
  const LadderPane({required this.plan, super.key});

  final PlanFoodsDto plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final rows = ladderOf(ref.watch(_all).shown ?? const [], plan, numberOf(ref.watch(todayProvider)));
    if (rows.isEmpty) return const SizedBox.shrink();
    return Pane(
      title: translate('dash.gi'),
      glyph: Glyphs.rise,
      lead: translate('dash.giLead'),
      child: Column(
        children: [
          for (final food in rows)
            Press(
              onPressed: () => openFood(context, briefOf(food)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  spacing: Space.md,
                  children: [
                    FoodThumb(food: briefOf(food), size: 40, corner: Corner.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 5,
                        children: [
                          Ends(
                            start: Text(food.name, style: look.small.copyWith(color: palette.foreground)),
                            end: Text(
                              '${translate('glycemic.band.${bandOf(food.gi!).wire}')} · ${digits('${food.gi!.round()}', isBangla: look.language.isBangla)}',
                              style: look.small.copyWith(color: palette.mutedForeground),
                            ),
                          ),
                          Meter(share: food.gi! / 100, color: bandColour(palette, bandOf(food.gi!))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The year of the bazaar: how many foods are in season in each month, with this month marked.
class SeasonPane extends ConsumerWidget {
  const SeasonPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final foods = ref.watch(_all).shown;
    if (foods == null || foods.isEmpty) return const SizedBox.shrink();
    final counts = seasonCounts(foods);
    final now = ref.watch(minuteProvider.select((now) => now.month)) - 1;
    final richest = counts.indexOf(counts.reduce(max));
    return Pane(
      title: translate('dash.perMonth'),
      glyph: Glyphs.season,
      lead: richest == now ? translate('dash.richestNow') : translate('dash.richest', {'month': monthName(translate, richest + 1), 'n': counts[richest]}),
      child: Trend(
        lines: [
          (label: translate('dash.inSeason'), color: look.palette.toneLeaf, values: [for (final count in counts) count.toDouble()]),
        ],
        names: [for (var month = 1; month <= 12; month += 1) monthName(translate, month)],
        ticks: [for (var month = 1; month <= 12; month += 1) month % 3 == 1 ? shortMonth(translate, month) : ''],
        write: (value) => translate('dash.foods', {'n': value.round()}),
        mark: (value) => digits(brief(value), isBangla: look.language.isBangla),
        label: translate('dash.perMonth'),
        height: 150,
        marked: now,
      ),
    );
  }
}
