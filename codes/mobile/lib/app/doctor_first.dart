import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/source_line.dart';
import 'package:pathya/domain/day_words.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/put_away.dart';

/// A fast is near and this person should see a doctor before it: the server decides who and why, and it never says whether somebody may fast. In
/// short on Today, whole on the plan. Whoever will not fast can put it away; while the person eats by the fast it always stands.
class DoctorFirst extends ConsumerWidget {
  const DoctorFirst({required this.plan, this.onOpen, super.key});

  final PersonalPlanDto plan;

  /// given on Today, where only the reasons are named
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notice = plan.fasting;
    final putAway = ref.watch(putAwayProvider).value;
    if (notice == null || putAway == null) return const SizedBox.shrink();
    final isFasting = plan.plan.mode?.slug == notice.mode;
    final name = PutAway.fastOf(plan.profileId, notice);
    if (putAway.contains(name) && !isFasting) return const SizedBox.shrink();
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final when = [
      translate(notice.confirmed ? 'fasting.starts' : 'fasting.expected', {'day': dayAndMonth(translate, notice.firstDay)}),
      translate('fasting.left', {'n': notice.daysLeft}),
    ].join(' ');
    final what = onOpen == null ? translate('fasting.lead') : translate('fasting.because', {'list': notice.reasons.map((reason) => reason.title).join(', ')});
    return Pane(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.lg,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Space.md,
            children: [
              Glyph(Glyphs.doctor, size: 26, color: look.palette.limitInk),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: Space.xs,
                  children: [
                    Semantics(header: true, child: Text(translate('fasting.title'), style: look.strong)),
                    Text('$when $what', style: look.small),
                  ],
                ),
              ),
            ],
          ),
          if (onOpen == null)
            for (final reason in notice.reasons)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Space.xs,
                children: [
                  Text(reason.title, style: look.strong),
                  Text(reason.reason, style: look.small),
                  SourceLine(reason.source),
                ],
              ),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              if (onOpen case final VoidCallback open) WordKey(words: translate('fasting.open'), glyph: Glyphs.doctor, kind: KeyKind.soft, onPressed: open),
              if (!isFasting)
                WordKey(
                  words: translate('fasting.hide'),
                  glyph: Glyphs.hide,
                  kind: KeyKind.soft,
                  onPressed: () => ref.read(putAwayProvider.notifier).add(name),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
