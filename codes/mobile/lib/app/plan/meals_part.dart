import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/plate_chips.dart';
import 'package:pathya/domain/words.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// The everyday meals: each with its hour, what stands on its plate, and other plates behind a press.
class MealsPart extends ConsumerWidget {
  const MealsPart({required this.plan, super.key});

  final PersonalPlanDto plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    return Pane(
      title: translate('plan.day'),
      glyph: Glyphs.clock,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (at, meal) in plan.plan.meals.indexed) ...[
            if (at > 0)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: Space.md),
                child: Hairline(),
              ),
            _Meal(key: ValueKey(meal.slug), meal: meal, others: plan.alternatives.where((row) => row.slot == meal.slug).firstOrNull?.options ?? const []),
          ],
        ],
      ),
    );
  }
}

class _Meal extends ConsumerStatefulWidget {
  const _Meal({required this.meal, required this.others, super.key});

  final MealDto meal;
  final List<List<MealItemDto>> others;

  @override
  ConsumerState<_Meal> createState() => _MealState();
}

class _MealState extends ConsumerState<_Meal> {
  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final meal = widget.meal;
    final others = widget.others;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MealHead(
          slug: meal.slug,
          name: meal.name,
          aside: clock(meal.time, isBangla: look.language.isBangla),
        ),
        const SizedBox(height: Space.xs),
        PlateChips(items: meal.items),
        PairLines(pairs: meal.pairNotes),
        if (others.isNotEmpty)
          Press(
            onPressed: () => setState(() => _isOpen = !_isOpen),
            isSelected: _isOpen,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              heightFactor: 1,
              child: SignedWords(glyph: Glyphs.swap, words: translate('alternatives.title'), color: look.palette.primary),
            ),
          ),
        if (_isOpen)
          for (final (at, plate) in others.indexed) ...[
            Text(
              '${translate('alternatives.option')} ${digits('${at + 1}', isBangla: look.language.isBangla)}',
              style: look.small.copyWith(color: look.palette.mutedForeground),
            ),
            PlateChips(items: plate),
          ],
      ],
    );
  }
}

/// A meal's sign and name, and its hour at the end.
class MealHead extends StatelessWidget {
  const MealHead({required this.slug, required this.name, this.aside = '', super.key});

  final String slug;
  final String name;
  final String aside;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return MergeSemantics(
      child: Row(
        spacing: 10,
        children: [
          Glyph(mealGlyphs[slug] ?? mealGlyphs['']!, size: 19, color: look.palette.primary, growsWithText: true),
          Expanded(
            child: Ends(
              start: Text(name, style: look.strong),
              end: Text(aside, style: look.small),
            ),
          ),
        ],
      ),
    );
  }
}

/// What on one plate goes well together, or better not.
class PairLines extends StatelessWidget {
  const PairLines({required this.pairs, super.key});

  final List<MealPairDto> pairs;

  @override
  Widget build(BuildContext context) {
    final palette = Look.of(context).palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final pair in pairs)
          Padding(
            padding: const EdgeInsets.only(top: Space.xs),
            child: SignedWords(
              glyph: _isGood(pair) ? Glyphs.check : Glyphs.warning,
              words: '${pair.first} + ${pair.second}: ${pair.reason}',
              color: _isGood(pair) ? palette.recommendedInk : palette.limitInk,
            ),
          ),
      ],
    );
  }

  static bool _isGood(MealPairDto pair) => pair.relation == PairKind.pairsWell || pair.relation == PairKind.boostsAbsorption;
}

/// "Beef (Avoid: Gout); Shrimp (Avoid: allergy to shellfish)": what was left out for this person and why, one reason named once.
String leftOutWords(Translate translate, List<LeftOutDto> items) {
  final foods = <String, List<String>>{};
  for (final item in items) {
    final reason = item.allergen == null ? item.condition ?? '' : translate('fastMenu.allergy', {'name': translate('account.allergen.${item.allergen!.wire}')});
    final why = translate('fastMenu.because', {'verdict': translate('verdict.${item.verdict.wire}'), 'reason': reason});
    foods.putIfAbsent(why, () => []).add(item.name);
  }
  return [for (final MapEntry(key: why, value: names) in foods.entries) why.replaceFirst('{name}', names.join(', '))].join('; ');
}
