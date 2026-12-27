import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/domain/day_words.dart';
import 'package:pathya/domain/days.dart';
import 'package:pathya/domain/eaten.dart';
import 'package:pathya/domain/portions.dart';
import 'package:pathya/domain/waiting.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/choices.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/picks.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/made_up.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/shelf.dart';
import 'package:pathya/state/waiting.dart';

/// how many days back a dish is usually remembered
const _days = 3;

/// Who ate how much of a dish, at which meal and on which day. It goes the way of every meal: kept on the phone first, so it needs no connection.
class EatSheet extends ConsumerStatefulWidget {
  const EatSheet({required this.eaten, super.key});

  final Eaten eaten;

  @override
  ConsumerState<EatSheet> createState() => _EatSheetState();
}

class _EatSheetState extends ConsumerState<EatSheet> {
  int? _picked;
  num _share = 1;
  int _shift = 0;
  bool _isDone = false;
  late MealTime _meal = mealAt(ref.read(minuteProvider).hour, isFast: false);

  Future<void> _save(int person) async {
    unawaited(HapticFeedback.selectionClick());
    setState(() => _isDone = true);
    final day = shifted(ref.read(todayProvider), _shift);
    await ref.read(waitingProvider.notifier).add(WaitingDish(key: madeUpName(), person: person, day: day, meal: _meal, what: widget.eaten, share: _share));
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final found = ref.watch(peopleProvider);
    final people = found.shown ?? const <PersonDto>[];
    final person = _picked ?? people.firstOrNull?.id.toInt();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Space.xl, Space.xl, Space.xl, Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: Space.lg,
        children: [
          SignedTitle(glyph: Glyphs.cutlery, words: widget.eaten.title),
          if (_isDone) ...[
            Semantics(
              liveRegion: true,
              child: SignedWords(
                glyph: Glyphs.check,
                words: translate('eat.done', {'meal': translate('planner.meals.${_meal.wire}')}),
                color: look.palette.recommendedInk,
              ),
            ),
            WordKey(words: translate('kit.dialog.close'), kind: KeyKind.soft, onPressed: () => Navigator.pop(context)),
          ] else ...[
            if (people.length > 1)
              _Choice(
                title: translate('eat.who'),
                child: Picks(
                  options: {for (final one in people) one.id.toInt(): one.name},
                  chosen: {?person},
                  onPressed: (one) => setState(() => _picked = one),
                ),
              ),
            _Choice(
              title: translate('eat.share'),
              child: Picks(
                options: {
                  for (final share in shares) share: translate(shareWord(share), {'n': share}),
                },
                chosen: {_share},
                onPressed: (share) => setState(() => _share = share),
              ),
            ),
            _Choice(
              title: translate('eat.meal'),
              child: Picks(
                options: {
                  for (final meal in MealTime.values)
                    if (meal != MealTime.unknown) meal: translate('planner.meals.${meal.wire}'),
                },
                chosen: {_meal},
                onPressed: (meal) => setState(() => _meal = meal),
              ),
            ),
            _Choice(
              title: translate('eat.day'),
              child: Choices(
                options: {
                  for (var back = 0; back > -_days; back -= 1)
                    back: back == 0 ? translate('planner.today') : dayAndMonth(translate, shifted(ref.watch(todayProvider), back)),
                },
                chosen: _shift,
                onChosen: (back) => setState(() => _shift = back),
              ),
            ),
            Text(translate(widget.eaten.recipe == null ? 'eat.noteOwn' : 'eat.note'), style: look.small.copyWith(color: look.palette.mutedForeground)),
            if (person != null)
              WordKey(words: translate('eat.save'), glyph: Glyphs.add, onPressed: () => unawaited(_save(person)))
            else if (found.hasError)
              Failed(error: found.error, isInPane: true, onRetry: () => ref.invalidate(peopleProvider))
            else if (!found.isLoading)
              SignedWords(glyph: Glyphs.info, words: translate('planner.noProfile')),
          ],
        ],
      ),
    );
  }
}

/// A question with its answers right under it.
class _Choice extends StatelessWidget {
  const _Choice({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: Space.xs,
    children: [
      Semantics(header: true, child: Text(title, style: Look.of(context).strong)),
      child,
    ],
  );
}
