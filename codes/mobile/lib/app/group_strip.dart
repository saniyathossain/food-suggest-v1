import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/strip.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/preferences.dart';

/// The food groups side by side, each with its sign; first the condition the list is narrowed to, which a press takes off.
class GroupStrip extends ConsumerWidget {
  const GroupStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final filter = ref.watch(foodFilterProvider);
    final keeper = ref.read(foodFilterProvider.notifier);
    final condition = ref.watch(conditionNamesProvider)[filter.condition];
    final groups = ref.watch(groupNamesProvider);
    return Strip(
      children: [
        if (condition != null)
          StripPick(glyph: Glyphs.close, words: condition, isOn: true, label: '$condition, ${translate('list.remove')}', onPressed: keeper.dropCondition),
        StripPick(glyph: Glyphs.more, words: translate('foods.all'), isOn: filter.group.isEmpty, onPressed: () => keeper.pickGroup('')),
        for (final group in groups.entries)
          StripPick(
            glyph: groupGlyphs[group.key] ?? groupGlyphs['']!,
            words: group.value,
            isOn: filter.group == group.key,
            onPressed: () => keeper.pickGroup(filter.group == group.key ? '' : group.key),
          ),
      ],
    );
  }
}
