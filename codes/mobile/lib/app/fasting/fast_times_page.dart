import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/fasting/coming_days.dart';
import 'package:pathya/app/fasting/kept_fasts.dart';
import 'package:pathya/app/fasting/place_page.dart';
import 'package:pathya/app/fasting/reminder_pane.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/day_words.dart';
import 'package:pathya/domain/days.dart';
import 'package:pathya/domain/fasting.dart';
import 'package:pathya/domain/words.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/fasting.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/settings.dart';
import 'package:pathya/state/shelf.dart';

/// Suhoor and iftar for the chosen place, the days ahead, the fasts somebody keeps, and the reminders of them. It gives times, never a ruling.
class FastTimesPage extends ConsumerWidget {
  const FastTimesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final calendar = ref.watch(calendarProvider);
    final choice = ref.watch(fastingChoiceProvider);
    return SubPage(
      screen: AppScreen.fasting,
      title: translate('fastTimes.title'),
      onRefresh: () => ref.read(shelfProvider).afresh(() => ref.refresh(calendarProvider.future)),
      slivers: [
        switch ((calendar.shown, choice.shown)) {
          (final FastCalendarDto known, final FastingChoiceDto chosen) => SliverList.list(children: _panes(ref, known, chosen)),
          _ when calendar.isLoading || choice.isLoading => SliverToBoxAdapter(
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height,
              child: Bones(shapes: _shapes, label: translate('common.loading')),
            ),
          ),
          _ => SliverFillRemaining(
            hasScrollBody: false,
            child: Failed(
              error: choice.error ?? calendar.error,
              onRetry: () => ref
                ..invalidate(fastingChoiceProvider)
                ..invalidate(calendarProvider),
            ),
          ),
        },
      ],
    );
  }

  List<Widget> _panes(WidgetRef ref, FastCalendarDto calendar, FastingChoiceDto choice) {
    final now = instantOf(ref.watch(minuteProvider));
    final days = daysAhead(calendar.days, now, ref.watch(todayProvider));
    final fasts = fastsOf(calendar, choice.fasts);
    final hasReminders = ref.watch(settingsProvider.select((settings) => settings.hasReminders));
    return [
      _NextPane(calendar: calendar, days: days, now: now),
      if (calendar.place != null && hasReminders) const ReminderPane(),
      if (days.isNotEmpty) ComingDays(days: days, calendar: calendar, fasts: fasts),
      KeptFasts(calendar: calendar, choice: choice),
      _AskDoctor(reasons: choice.doctorFirst),
    ];
  }

  static Iterable<RRect> _shapes(Size size) sync* {
    final width = size.width - Space.lg * 2;
    yield bone(Space.lg, 0, width, 236, Corner.pane);
    yield bone(Space.lg, 248, width, 190, Corner.pane);
    yield bone(Space.lg, 450, width, 420, Corner.pane);
  }
}

/// The place, what comes next there, and where the times are from.
class _NextPane extends ConsumerWidget {
  const _NextPane({required this.calendar, required this.days, required this.now});

  final FastCalendarDto calendar;
  final List<CalendarDayDto> days;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final quiet = look.small.copyWith(color: look.palette.mutedForeground);
    final translate = ref.watch(translateProvider);
    final place = calendar.place;
    if (place == null) {
      return Pane(
        title: translate('fastTimes.pick'),
        glyph: Glyphs.place,
        lead: translate('fastTimes.pickLead'),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: WordKey(words: translate('fastTimes.pick'), glyph: Glyphs.place, onPressed: () => openPage(context, const PlacePage())),
        ),
      );
    }
    final next = nextTime(days, now);
    final first = days.where((day) => day.times != null).firstOrNull;
    return Pane(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.md,
        children: [
          SignedWords(glyph: Glyphs.place, words: place.name),
          if (next == null)
            Text(translate('fastTimes.noNext'), style: look.body)
          else
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${translate(next.isSuhoor ? 'fastTimes.next.sehri' : 'fastTimes.next.iftar')} ${clock(next.time, isBangla: look.language.isBangla)}',
                    style: look.title,
                  ),
                  Text(
                    translate('fastTimes.left', {'time': waitWords(translate, minutesUntil(next.at, now), isBangla: look.language.isBangla)}),
                    style: look.body.copyWith(color: look.palette.primary),
                  ),
                ],
              ),
            ),
          if (first != null) Text(_source(translate, first.times!), style: quiet),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: WordKey(words: translate('places.label'), glyph: Glyphs.place, kind: KeyKind.soft, onPressed: () => openPage(context, const PlacePage())),
          ),
        ],
      ),
    );
  }

  String _source(Translate translate, DayTimesDto times) {
    final method = calendar.method;
    if (times.official || method == null) return translate('fastYear.official');
    final care = {'angle': method.fajrAngle, 'sehri': method.sehriCare, 'iftar': method.iftarCare};
    return calendar.place!.hasTable ? translate('fastYear.calculated', care) : translate('places.calculated', {...care, 'name': method.name});
  }
}

/// Why this person should see a doctor before fasting, or the general word for everybody. Never whether they may fast.
class _AskDoctor extends ConsumerWidget {
  const _AskDoctor({required this.reasons});

  final List<FastingReasonDto> reasons;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    return Pane(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Space.md,
        children: [
          Glyph(Glyphs.doctor, size: 24, color: look.palette.limitInk),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Space.xs,
              children: [
                Semantics(header: true, child: Text(translate('fastYear.doctorTitle'), style: look.strong)),
                if (reasons.isEmpty) Text(translate('fastYear.doctorGeneral'), style: look.small),
                for (final reason in reasons) ...[Text(reason.title, style: look.strong), Text(reason.reason, style: look.small)],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
