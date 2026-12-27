import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/domain/timers.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/counter.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/sheet.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/timers.dart';

const _mostMinutes = 180;

/// A timer of the cook's own: how many minutes, and go.
Future<void> askOwnTimer(BuildContext context, {required String away, required TimedRecipe recipe}) => openSheet<void>(
  context,
  away: away,
  builder: (_) => _OwnTimer(recipe: recipe),
);

class _OwnTimer extends ConsumerStatefulWidget {
  const _OwnTimer({required this.recipe});

  final TimedRecipe recipe;

  @override
  ConsumerState<_OwnTimer> createState() => _OwnTimerState();
}

class _OwnTimerState extends ConsumerState<_OwnTimer> {
  int _minutes = 10;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(Space.xl, Space.xl, Space.xl, Space.lg + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: Space.lg,
        children: [
          SignedTitle(glyph: Glyphs.timer, words: translate('cook.own')),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Counter(
                  value: _minutes,
                  most: _mostMinutes,
                  unit: translate('recipes.minutes'),
                  label: translate('recipes.minutes'),
                  less: translate('kit.counter.less', {'0': translate('recipes.minutes')}),
                  more: translate('kit.counter.more', {'0': translate('recipes.minutes')}),
                  onChanged: (minutes) => setState(() => _minutes = minutes),
                ),
              ),
            ],
          ),
          WordKey(
            words: translate('cook.start', {
              'time': translate('cook.minutes', {'n': _minutes}),
            }),
            onPressed: () {
              unawaited(
                ref
                    .read(timersProvider.notifier)
                    .start(
                      recipe: widget.recipe,
                      total: Duration(minutes: _minutes),
                    ),
              );
              Navigator.pop(context);
            },
          ),
          if (ref.watch(timersProvider).length >= mostTimers) Text(translate('cook.full'), style: look.small),
        ],
      ),
    );
  }
}
