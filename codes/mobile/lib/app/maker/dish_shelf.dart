import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/strip.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/dishes.dart';
import 'package:pathya/state/preferences.dart';

/// The kept dishes side by side: a key for a new one first, the open one on a wash of the accent. Signed in, the account's stand here, and those
/// that are on this phone only are named, with a key that takes them along as far as the plan has room.
class DishShelfStrip extends ConsumerWidget {
  const DishShelfStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final open = ref.watch(dishesProvider.select((shelf) => shelf.open.id));
    final kitchen = ref.watch(kitchenProvider);
    final keeper = ref.read(dishesProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Strip(
          children: [
            StripPick(glyph: Glyphs.add, words: translate('maker.fresh'), isOn: false, onPressed: keeper.startNew),
            for (final dish in kitchen.filled)
              StripPick(
                glyph: Glyphs.pot,
                words: [
                  dish.name.trim().isEmpty ? translate('maker.unnamed') : dish.name.trim(),
                  if (dish.kcal case final int kcal) translate('maker.eachKcal', {'n': kcal}),
                ].join(' · '),
                isOn: dish.id == open,
                onPressed: () => keeper.open(dish),
              ),
          ],
        ),
        if (kitchen.hereOnly > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Space.sm,
              children: [
                SignedWords(
                  glyph: Glyphs.phone,
                  words: translate(kitchen.room > 0 ? 'maker.hereOnly' : 'maker.noRoom', {'n': kitchen.hereOnly, 'm': kitchen.most ?? kitchen.hereOnly}),
                ),
                if (kitchen.room > 0)
                  WordKey(words: translate('maker.takeAlong'), glyph: Glyphs.person, kind: KeyKind.soft, onPressed: () => keeper.takeAlong(kitchen.room)),
              ],
            ),
          ),
      ],
    );
  }
}
