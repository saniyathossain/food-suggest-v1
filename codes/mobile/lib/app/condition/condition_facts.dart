import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/points.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

String _signOf(DetailKind kind) => switch (kind) {
  DetailKind.symptoms => Glyphs.health,
  DetailKind.causes => Glyphs.idea,
  DetailKind.seeDoctor => Glyphs.doctor,
  DetailKind.urgent => Glyphs.warning,
  DetailKind.about || DetailKind.unknown => Glyphs.info,
};

/// What a condition is, how it shows, where it comes from, and when to see a doctor. What cannot wait stands first and on a pane of its own.
class ConditionFacts extends ConsumerWidget {
  const ConditionFacts({required this.details, super.key});

  final List<DetailGroupDto> details;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final palette = look.palette;
    final translate = ref.watch(translateProvider);
    final urgent = [
      for (final group in details)
        if (group.kind == DetailKind.urgent) ...group.items,
    ];
    final calm = [
      for (final group in details)
        if (group.kind != DetailKind.urgent && group.kind != DetailKind.unknown && group.items.isNotEmpty) group,
    ];
    if (urgent.isEmpty && calm.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        if (urgent.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.md),
            child: DecoratedBox(
              decoration: BoxDecoration(color: palette.avoid.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(Corner.pane)),
              child: Padding(
                padding: const EdgeInsets.all(Space.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: Space.md,
                  children: [
                    Row(
                      spacing: Space.sm,
                      children: [
                        Glyph(Glyphs.warning, size: 22, color: palette.avoidInk, growsWithText: true),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(translate('conditionDetails.kinds.urgent'), style: look.title.copyWith(color: palette.avoidInk)),
                          ),
                        ),
                      ],
                    ),
                    Points(urgent),
                  ],
                ),
              ),
            ),
          ),
        if (calm.isNotEmpty)
          Pane(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (at, group) in calm.indexed) ...[
                  if (at > 0) const SizedBox(height: Space.xl),
                  SignedTitle(glyph: _signOf(group.kind), words: translate('conditionDetails.kinds.${group.kind.wire}'), style: look.strong),
                  const SizedBox(height: Space.sm),
                  if (group.kind == DetailKind.about)
                    for (final item in group.items) Text(item, style: look.body)
                  else
                    Points(group.items),
                ],
                const SizedBox(height: Space.lg),
                Text(translate('conditionDetails.note'), style: look.small.copyWith(color: palette.mutedForeground)),
              ],
            ),
          ),
      ],
    );
  }
}
