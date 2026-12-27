import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/plan/meals_part.dart';
import 'package:pathya/app/source_line.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// A piece of advice: a sign, what to do, and why.
class Advice extends StatelessWidget {
  const Advice({required this.glyph, required this.color, required this.title, this.detail = '', this.about = '', this.source, super.key});

  final String glyph;
  final Color color;
  final String title;
  final String detail;

  /// an hour, a condition: what it belongs to
  final String about;
  final SourceDto? source;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Space.xs,
      children: [
        if (about.isNotEmpty) SignedWords(glyph: glyph, words: about, color: color),
        if (title.isNotEmpty) Text(title, style: look.body),
        if (detail.isNotEmpty) Text(detail, style: look.small.copyWith(color: look.palette.mutedForeground)),
        SourceLine(source),
      ],
    );
  }
}

/// Pieces of advice one under the other.
class AdviceColumn extends StatelessWidget {
  const AdviceColumn({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: Space.lg, children: children);
}

/// The way of eating the person chose: its own meals, what to mind in it, and how it fits this person's conditions, the gravest first.
class ModePart extends ConsumerWidget {
  const ModePart({required this.mode, super.key});

  final DietModeDto mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final fits = [
      for (final caution in mode.cautions) (caution.title, caution.stance, caution.reason, caution.source),
      for (final fit in mode.conditions) (fit.condition.name, fit.stance, fit.reason, fit.source),
    ]..sort((one, other) => _gravity(other.$2).compareTo(_gravity(one.$2)));
    return Pane(
      title: mode.name,
      lead: mode.summary,
      child: AdviceColumn(
        children: [
          for (final slot in mode.slots)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Space.xs,
              children: [
                MealHead(
                  slug: slot.slug,
                  name: slot.name,
                  aside: slot.time == null ? slot.moment : clock(slot.time!, isBangla: look.language.isBangla),
                ),
                if (slot.note.isNotEmpty) Text(slot.note, style: look.small.copyWith(color: palette.mutedForeground)),
              ],
            ),
          for (final (name, stance, reason, source) in fits)
            Advice(
              glyph: stance == ModeStance.suits ? Glyphs.check : Glyphs.doctor,
              color: stance == ModeStance.suits ? palette.recommendedInk : palette.limitInk,
              about: '$name · ${translate('modes.stance.${stance == ModeStance.unknown ? ModeStance.caution.wire : stance.wire}')}',
              title: reason,
              source: source,
            ),
          for (final tip in mode.tips)
            if (tip.kind != ModeTipKind.unknown)
              Advice(
                glyph: tip.kind == ModeTipKind.doValue || tip.kind == ModeTipKind.order ? Glyphs.check : Glyphs.warning,
                color: tip.kind == ModeTipKind.doValue || tip.kind == ModeTipKind.order ? palette.recommendedInk : palette.limitInk,
                about: translate('modes.tips.${tip.kind.wire}'),
                title: tip.text,
                source: tip.source,
              ),
        ],
      ),
    );
  }

  static int _gravity(ModeStance stance) => switch (stance) {
    ModeStance.doctorFirst => 2,
    ModeStance.suits => 0,
    _ => 1,
  };
}

/// When to eat and when not to. A fast has hours of its own, so the everyday hours are left out while it lasts.
class TimingPart extends ConsumerWidget {
  const TimingPart({required this.plan, super.key});

  final PlanDto plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final hasOwnMeals = plan.mode?.slots.isNotEmpty ?? false;
    final items = [
      for (final item in [...plan.timing.doValue, ...plan.timing.dont])
        if (!hasOwnMeals || item.time == null) item,
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    return TimingPane(title: translate('plan.when'), items: items);
  }
}

/// What to do at which hour, and what not to.
class TimingPane extends ConsumerWidget {
  const TimingPane({required this.title, required this.items, this.hasConditions = true, super.key});

  final String title;
  final List<TimingDto> items;

  /// names the condition of each, which a page about one condition does not need
  final bool hasConditions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    return Pane(
      title: title,
      glyph: Glyphs.clock,
      child: AdviceColumn(
        children: [
          for (final item in items)
            Advice(
              glyph: item.kind == TimingKind.dont ? Glyphs.close : Glyphs.check,
              color: item.kind == TimingKind.dont ? palette.avoidInk : palette.recommendedInk,
              about: [
                translate(item.kind == TimingKind.dont ? 'timing.dont' : 'timing.do'),
                if (item.time case final String time) clock(time, isBangla: look.language.isBangla),
                if (hasConditions)
                  if (item.condition case final ConditionTagDto condition) condition.name,
              ].join(' · '),
              title: item.title,
              detail: item.detail,
            ),
        ],
      ),
    );
  }
}

/// Small habits, and what else is worth knowing.
class HabitsPart extends ConsumerWidget {
  const HabitsPart({required this.plan, super.key});

  final PlanDto plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    return Column(
      children: [
        if (plan.habits.isNotEmpty)
          Pane(
            title: translate('plan.habits'),
            glyph: Glyphs.footsteps,
            child: AdviceColumn(
              children: [
                for (final habit in plan.habits)
                  Advice(
                    glyph: Glyphs.health,
                    color: look.palette.mutedForeground,
                    about: habit.condition?.name ?? '',
                    title: habit.title,
                    detail: habit.detail,
                  ),
              ],
            ),
          ),
        if (plan.notes.isNotEmpty)
          Pane(
            title: translate('plan.notes'),
            glyph: Glyphs.note,
            child: AdviceColumn(children: [for (final note in plan.notes) Text(note, style: look.body)]),
          ),
        if (plan.sources.isNotEmpty)
          Pane(
            title: translate('sources.title'),
            glyph: Glyphs.source,
            child: SourceList(sources: plan.sources),
          ),
      ],
    );
  }
}
