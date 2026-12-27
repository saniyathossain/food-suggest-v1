import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/domain/day_words.dart';
import 'package:pathya/domain/graphs.dart';
import 'package:pathya/domain/numbers.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/generated/palette.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/kit/charts/trend.dart';
import 'package:pathya/kit/choices.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/shelf.dart';

const _shown = [MeterKey.kcal, MeterKey.sugar, MeterKey.sodium, MeterKey.fibre];

Color _hueOf(Palette palette, MeterKey key) => switch (key) {
  MeterKey.sugar => palette.toneRose,
  MeterKey.sodium => palette.chart4,
  MeterKey.fibre => palette.toneLeaf,
  _ => palette.chart1,
};

/// What was eaten in the last two weeks, one figure at a time against its reference, and the days on which a limit was passed. The server says what
/// the limits are and which were passed.
class WeekPane extends ConsumerWidget {
  const WeekPane({required this.person, super.key});

  final int person;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final asked = weeksProvider(person);
    final found = ref.watch(asked);
    final range = found.shown;
    return Pane(
      title: translate('dash.weekTitle'),
      glyph: Glyphs.pie,
      child: switch (range) {
        null when found.hasError && !found.isLoading => Failed(isInPane: true, error: found.error, onRetry: () => ref.invalidate(asked)),
        null => SizedBox(
          height: 260,
          child: Bones(
            label: translate('common.loading'),
            shapes: (size) => [bone(0, 0, size.width, 44, Corner.full), bone(0, 60, size.width, 180, Corner.lg)],
          ),
        ),
        MealRangeDto(days: []) => Text(translate('dash.noMeals'), style: Look.of(context).small),
        final MealRangeDto written => _Days(range: written),
      },
    );
  }
}

class _Days extends ConsumerStatefulWidget {
  const _Days({required this.range});

  final MealRangeDto range;

  @override
  ConsumerState<_Days> createState() => _DaysState();
}

class _DaysState extends ConsumerState<_Days> {
  MeterKey _key = MeterKey.kcal;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final columns = columnsOf(widget.range);
    final reference = widget.range.references.where((one) => one.key == _key).firstOrNull;
    final unit = translate('dash.units.${reference?.unit ?? 'g'}');
    String write(num value) => digits('${value.round()}', isBangla: look.language.isBangla);
    // today is not over yet, so it does not count towards the average
    final whole = [
      for (final (date, day) in columns)
        if (day != null && date != widget.range.to) amountOf(day.totals, _key),
    ];
    final reached = whole.where((value) => value >= (reference?.target ?? double.infinity)).length;
    final isGoal = reference?.kind == MeterKind.goal;
    final quiet = look.small.copyWith(color: look.palette.mutedForeground);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Space.md,
      children: [
        Choices(options: {for (final key in _shown) key: translate('dash.short.${key.wire}')}, chosen: _key, onChosen: (key) => setState(() => _key = key)),
        if (whole.isNotEmpty)
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '${write(whole.reduce((sum, value) => sum + value) / whole.length)} ', style: look.largeTitle),
                      TextSpan(text: translate('dash.meanDay', {'unit': unit}), style: quiet),
                    ],
                  ),
                ),
                if (reference != null) Text(translate(isGoal ? 'dash.reachedOf' : 'dash.passedOf', {'n': reached, 'all': whole.length}), style: quiet),
              ],
            ),
          ),
        Trend(
          lines: [
            (
              label: translate('dash.short.${_key.wire}'),
              color: _hueOf(look.palette, _key),
              values: [for (final (_, day) in columns) day == null ? null : amountOf(day.totals, _key).toDouble()],
            ),
          ],
          names: [for (final (date, _) in columns) fullDay(translate, date)],
          ticks: [for (final (at, (date, _)) in columns.indexed) (columns.length - 1 - at) % 4 == 1 ? briefDay(translate, date) : ''],
          write: (value) => '${write(value)} $unit',
          mark: (value) => digits(brief(value), isBangla: look.language.isBangla),
          label: translate('dash.weekTitle'),
          limit: reference == null
              ? null
              : (value: reference.target.toDouble(), label: '${translate(isGoal ? 'dash.aim' : 'dash.limit')} ${write(reference.target)}'),
        ),
        _LimitDots(
          columns: columns,
          limits: [
            for (final one in widget.range.references)
              if (one.kind == MeterKind.limit) one.key,
          ],
        ),
      ],
    );
  }
}

/// A dot a day for each limit: small when the day stayed under it, a large one when it passed, none when nothing was written.
class _LimitDots extends ConsumerWidget {
  const _LimitDots({required this.columns, required this.limits});

  final List<(String, DaySummaryDto?)> columns;
  final List<MeterKey> limits;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final quiet = look.small.copyWith(color: palette.mutedForeground);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Space.sm,
      children: [
        Text(translate('dash.limitDots'), style: quiet),
        for (final key in limits)
          Semantics(
            label:
                '${translate('planner.meters.${key.wire}')}: ${translate('dash.daysOver', {'n': columns.where((column) => column.$2?.over.contains(key) ?? false).length})}',
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 2,
              children: [
                Text(translate('planner.meters.${key.wire}'), style: look.small),
                Row(
                  children: [
                    for (final (_, day) in columns)
                      Expanded(
                        child: SizedBox(
                          height: 16,
                          child: Center(
                            child: _Dot(isWritten: day != null, isOver: day?.over.contains(key) ?? false),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.isWritten, required this.isOver});

  final bool isWritten;
  final bool isOver;

  @override
  Widget build(BuildContext context) {
    final palette = Look.of(context).palette;
    if (!isWritten) {
      return SizedBox(width: 6, height: 1.5, child: ColoredBox(color: palette.border));
    }
    return DecoratedBox(
      decoration: BoxDecoration(color: isOver ? palette.avoid : palette.recommended.withValues(alpha: 0.6), shape: BoxShape.circle),
      child: SizedBox.square(dimension: isOver ? 13 : 6),
    );
  }
}
