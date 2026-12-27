import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/domain/timers.dart';
import 'package:pathya/kit/ask_sheet.dart';
import 'package:pathya/state/phone.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/reminders.dart';
import 'package:pathya/state/timers.dart';

const _asked = 'asked for exact timers';

/// Starts a timer. The very first one on a phone that would ring late asks once, in our own words, whether it may ring on the minute; whatever the
/// answer, the timer runs from the press.
Future<void> startTimer(BuildContext context, WidgetRef ref, {required Duration total, TimedRecipe? recipe, int? step, Duration more = Duration.zero}) async {
  final (bell, notes, translate) = (ref.read(bellProvider), ref.read(phoneProvider).notes, ref.read(translateProvider));
  final timers = ref.read(timersProvider.notifier);
  await timers.start(total: total, recipe: recipe, step: step, more: more);
  if (notes[_asked] != null || !await bell.isLate() || !context.mounted) return;
  notes[_asked] = 'yes';
  final isWanted = await askFirst(
    context,
    title: translate('app.exact.title'),
    body: translate('app.exact.body'),
    yes: translate('app.exact.yes'),
    no: translate('app.exact.no'),
    isGrave: false,
  );
  if (!isWanted) return;
  await bell.askToBeExact();
  // those that run are laid out again, this time on the minute
  timers.layAgain();
}
