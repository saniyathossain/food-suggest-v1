import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/food_tile.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/choices.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// Foods by verdict, one verdict at a time with its number of foods. The rows are built one by one as the page is scrolled.
class VerdictFoods extends ConsumerStatefulWidget {
  const VerdictFoods({required this.title, required this.counts, required this.rowOf, super.key});

  final String title;

  /// the verdicts in the order they are offered, the first one open
  final Map<Verdict, int> counts;
  final Widget Function(Verdict verdict, int at) rowOf;

  @override
  ConsumerState<VerdictFoods> createState() => _VerdictFoodsState();
}

class _VerdictFoodsState extends ConsumerState<VerdictFoods> {
  late Verdict _verdict = widget.counts.keys.first;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final counts = widget.counts;
    final verdict = counts.containsKey(_verdict) ? _verdict : counts.keys.first;
    final count = counts[verdict]!;
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: Space.lg),
      sliver: SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Space.md,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: Space.md),
                  child: SignedTitle(glyph: Glyphs.foods, words: widget.title),
                ),
                Choices(
                  options: {
                    for (final MapEntry(:key, :value) in counts.entries)
                      key: '${translate('verdict.${key.wire}')} ${digits('$value', isBangla: look.language.isBangla)}',
                  },
                  chosen: verdict,
                  onChosen: (verdict) => setState(() => _verdict = verdict),
                ),
                Text(
                  count == 0 ? translate('plan.empty') : translate('verdictLead.${verdict.wire}'),
                  style: look.small.copyWith(color: look.palette.mutedForeground),
                ),
              ],
            ),
          ),
          SliverList.separated(
            key: ValueKey(verdict),
            itemCount: count,
            itemBuilder: (context, at) => widget.rowOf(verdict, at),
            separatorBuilder: (context, at) => const Hairline(indent: FoodFacts.thumb + Space.md),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
        ],
      ),
    );
  }
}
