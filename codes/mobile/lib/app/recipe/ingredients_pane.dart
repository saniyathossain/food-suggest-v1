import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/food_tile.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// What goes in, to be ticked off while cooking, with the way to the page of each food. The ticks last as long as the page is open.
class IngredientsPane extends ConsumerStatefulWidget {
  const IngredientsPane({required this.ingredients, super.key});

  final List<IngredientDto> ingredients;

  @override
  ConsumerState<IngredientsPane> createState() => _IngredientsPaneState();
}

class _IngredientsPaneState extends ConsumerState<IngredientsPane> {
  final Set<int> _ready = {};

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final all = widget.ingredients;
    return Pane(
      title: translate('recipes.ingredients'),
      lead: _ready.isEmpty ? translate('recipes.ingredientsLead') : translate('recipes.ticked', {'n': _ready.length, 'm': all.length}),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (at, ingredient) in all.indexed) ...[
            if (at > 0) const Hairline(indent: _Tick.size + Space.md),
            Row(
              children: [
                Expanded(
                  child: Press(
                    isSelected: _ready.contains(at),
                    onPressed: () => setState(() => _ready.contains(at) ? _ready.remove(at) : _ready.add(at)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        spacing: Space.md,
                        children: [
                          _Tick(isOn: _ready.contains(at)),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(ingredient.item, style: look.body),
                                if (ingredient.amount.isNotEmpty) Text(ingredient.amount, style: look.small.copyWith(color: look.palette.mutedForeground)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (ingredient.food case final String slug)
                  Press(
                    label: '${ingredient.foodName ?? ingredient.item}, ${translate('spotlight.open')}',
                    onPressed: () => openFood(context, (slug: slug, name: ingredient.foodName ?? ingredient.item, image: null, cutout: null, group: '')),
                    child: Center(widthFactor: 1, heightFactor: 1, child: Glyph(Glyphs.next, size: 18, color: look.palette.mutedForeground)),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Tick extends StatelessWidget {
  const _Tick({required this.isOn});

  final bool isOn;

  static const double size = 24;

  @override
  Widget build(BuildContext context) {
    final palette = Look.of(context).palette;
    return AnimatedContainer(
      duration: paceOf(context, Pace.quick),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isOn ? palette.mainKey : palette.pane,
        shape: BoxShape.circle,
        border: Border.all(color: isOn ? palette.mainKey : palette.faintForeground, width: 1.5),
      ),
      child: isOn ? Center(child: Glyph(Glyphs.tick, size: 15, color: palette.mainKeyInk)) : null,
    );
  }
}
