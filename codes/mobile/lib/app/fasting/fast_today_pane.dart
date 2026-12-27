import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/fasting/fast_times_page.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/app/way_row.dart';
import 'package:pathya/domain/day_words.dart';
import 'package:pathya/domain/days.dart';
import 'package:pathya/domain/fasting.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/fasting.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/shelf.dart';

/// The next suhoor or iftar in one row, for somebody who chose a place. For anybody else it takes no room.
class FastTodayPane extends ConsumerWidget {
  const FastTodayPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(fastingChoiceProvider).shown?.place == null) return const SizedBox.shrink();
    final now = instantOf(ref.watch(minuteProvider));
    final next = nextTime(ref.watch(calendarProvider).shown?.days ?? const [], now);
    if (next == null) return const SizedBox.shrink();
    final translate = ref.watch(translateProvider);
    final isBangla = Look.of(context).language.isBangla;
    return Pane(
      child: WayRow(
        glyph: next.isSuhoor ? Glyphs.moon : Glyphs.sun,
        name: '${translate(next.isSuhoor ? 'fastTimes.next.sehri' : 'fastTimes.next.iftar')} ${clock(next.time, isBangla: isBangla)}',
        note: translate('fastTimes.left', {'time': waitWords(translate, minutesUntil(next.at, now), isBangla: isBangla)}),
        onPressed: () => openPage(context, const FastTimesPage()),
      ),
    );
  }
}
