import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/strip.dart';
import 'package:pathya/state/dishes.dart';
import 'package:pathya/state/preferences.dart';

/// The dishes kept on this phone, side by side: a key for a new one first, the open one on a wash of the accent.
class DishShelfStrip extends ConsumerWidget {
  const DishShelfStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final shelf = ref.watch(dishesProvider);
    final keeper = ref.read(dishesProvider.notifier);
    return Strip(
      children: [
        StripPick(glyph: Glyphs.add, words: translate('maker.fresh'), isOn: false, onPressed: keeper.startNew),
        for (final dish in shelf.filled)
          StripPick(
            glyph: Glyphs.pot,
            words: [
              dish.name.trim().isEmpty ? translate('maker.unnamed') : dish.name.trim(),
              if (dish.kcal case final int kcal) translate('maker.eachKcal', {'n': kcal}),
            ].join(' · '),
            isOn: dish.id == shelf.open.id,
            onPressed: () => keeper.open(dish),
          ),
      ],
    );
  }
}
