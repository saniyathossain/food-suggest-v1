import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/domain/timers.dart';
import 'package:pathya/domain/words.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/timers.dart';

/// "20 min" in the reader's language.
String spell(Duration time, Translate translate) {
  final (:word, :count) = spelled(time.inSeconds);
  return translate(word, {'n': count});
}

/// The times a step names, each as a key that starts its timer. One that runs already says so instead of starting twice.
class StartKeys extends ConsumerWidget {
  const StartKeys({required this.recipe, required this.step, this.isLarge = false, super.key});

  final RecipeDto recipe;
  final int step;
  final bool isLarge;

  static Duration _total(StepTimerDto timer) => Duration(seconds: timer.seconds.toInt());

  static Duration _more(StepTimerDto timer) => Duration(seconds: (timer.mostSeconds ?? timer.seconds).toInt()) - _total(timer);

  bool _runs(StepTimerDto timer, List<CookTimer> running) => running.any(
    (one) => one.recipe?.slug == recipe.slug && one.step == step && one.total >= _total(timer) && one.more == _more(timer) && !one.isUpAt(DateTime.now()),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = recipe.timers.where((timer) => timer.step == step).toList();
    if (mine.isEmpty) return const SizedBox.shrink();
    final translate = ref.watch(translateProvider);
    final running = ref.watch(timersProvider);
    return Wrap(
      spacing: Space.sm,
      children: [
        for (final timer in mine)
          _runs(timer, running)
              ? _Key(words: translate('cook.running'), isLarge: isLarge)
              : _Key(
                  words: translate('cook.start', {'time': spell(_total(timer), translate)}),
                  isLarge: isLarge,
                  onPressed: () => unawaited(
                    ref
                        .read(timersProvider.notifier)
                        .start(recipe: (slug: recipe.slug, title: recipe.title), step: step, total: _total(timer), more: _more(timer)),
                  ),
                ),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.words, required this.isLarge, this.onPressed});

  final String words;
  final bool isLarge;

  /// null while its timer runs
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final palette = look.palette;
    final chip = Center(
      widthFactor: 1,
      heightFactor: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(color: onPressed == null ? palette.primarySoft : palette.secondary, borderRadius: BorderRadius.circular(Corner.full)),
        child: Padding(
          padding: isLarge ? const EdgeInsets.symmetric(horizontal: 20, vertical: Space.md) : const EdgeInsets.fromLTRB(11, 7, 14, 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 7,
            children: [
              Glyph(Glyphs.timer, size: isLarge ? 21 : 18, color: palette.primary, growsWithText: true),
              Flexible(
                child: Text(words, style: isLarge ? look.strong : look.small.copyWith(color: palette.foreground)),
              ),
            ],
          ),
        ),
      ),
    );
    return switch (onPressed) {
      null => ConstrainedBox(
        constraints: BoxConstraints(minHeight: fingerOf(context)),
        child: chip,
      ),
      final onPressed => Press(onPressed: onPressed, child: chip),
    };
  }
}
