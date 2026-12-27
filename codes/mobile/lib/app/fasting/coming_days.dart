import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/domain/day_words.dart';
import 'package:pathya/domain/words.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// The days ahead with their lunar date, their two times, and what falls on them: a week at first, a month when asked.
class ComingDays extends ConsumerStatefulWidget {
  const ComingDays({required this.days, required this.calendar, required this.fasts, super.key});

  final List<CalendarDayDto> days;
  final FastCalendarDto calendar;

  /// Ramadan and the fasts this person keeps
  final Set<String> fasts;

  @override
  ConsumerState<ComingDays> createState() => _ComingDaysState();
}

class _ComingDaysState extends ConsumerState<ComingDays> {
  bool _isWhole = false;

  @override
  Widget build(BuildContext context) {
    final translate = ref.watch(translateProvider);
    final names = {for (final fast in widget.calendar.fasts) fast.slug: fast};
    return Pane(
      title: translate('fastYear.calendar'),
      glyph: Glyphs.plan,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, day) in widget.days.take(_isWhole ? 30 : 7).indexed) ...[
            if (index > 0) const Hairline(),
            _DayRow(day: day, fasts: [for (final slug in day.fasts) ?names[slug]], kept: widget.fasts),
          ],
          const SizedBox(height: Space.md),
          WordKey(
            words: translate(_isWhole ? 'fastTimes.week' : 'fastTimes.whole'),
            glyph: Glyphs.season,
            kind: KeyKind.soft,
            onPressed: () => setState(() => _isWhole = !_isWhole),
          ),
        ],
      ),
    );
  }
}

String lunarWords(Translate translate, LunarDateDto lunar) =>
    translate('fastYear.lunar', {'day': lunar.day, 'month': translate('fastYear.months.${lunar.month.toInt() - 1}'), 'year': lunar.year});

class _DayRow extends ConsumerWidget {
  const _DayRow({required this.day, required this.fasts, required this.kept});

  final CalendarDayDto day;
  final List<FastDto> fasts;

  /// the slugs of the fasts this person keeps
  final Set<String> kept;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final quiet = look.small.copyWith(color: palette.mutedForeground);
    String hour(String time) => clock(time, isBangla: look.language.isBangla);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 2,
          children: [
            Ends(
              start: Text(fullDay(translate, day.day), style: look.strong),
              end: day.lunar == null ? const SizedBox.shrink() : Text(lunarWords(translate, day.lunar!), style: quiet),
            ),
            if (day.times case final DayTimesDto times)
              Wrap(
                spacing: Space.lg,
                children: [
                  Text('${translate('fastTimes.next.sehri')} ${hour(times.sehriEnds)}', style: look.small),
                  Text('${translate('fastTimes.next.iftar')} ${hour(times.iftar)}', style: look.small),
                ],
              ),
            for (final fast in fasts)
              Text(
                switch (fast.stance) {
                  FastStance.forbidden => '${fast.name} · ${translate('fastYear.notAllowed')}',
                  // a fast can be called after its day, and a second "Thursday" says nothing by itself
                  FastStance.sunnah => '${translate(kept.contains(fast.slug) ? 'fastYear.marks.kept' : 'fastYear.marks.open')} · ${fast.name}',
                  FastStance.obligatory || FastStance.unknown => fast.name,
                },
                style: look.small.copyWith(
                  color: fast.stance == FastStance.forbidden
                      ? palette.avoidInk
                      : kept.contains(fast.slug)
                      ? palette.recommendedInk
                      : palette.mutedForeground,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
