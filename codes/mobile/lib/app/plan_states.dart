import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/account/about_you_page.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/preferences.dart';

/// What stands in place of a plan that is not here: its shape while it comes, the way to make one, or what went wrong.
class NoPlan extends ConsumerWidget {
  const NoPlan({required this.error, required this.onRetry, super.key});

  /// null while the plan is on its way
  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    if (error == null) {
      return SliverToBoxAdapter(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height,
          child: Bones(shapes: _panes, label: translate('common.loading')),
        ),
      );
    }
    return SliverFillRemaining(
      hasScrollBody: false,
      child: isNobodyYet(error)
          ? Said(
              glyph: Glyphs.plan,
              words: translate('dash.finishLead'),
              action: translate('dash.finishButton'),
              onAction: () => openPage(context, const AboutYouPage()),
            )
          : Failed(error: error, onRetry: onRetry),
    );
  }

  /// the day with its arc and its meals, then the plate with its bars
  static Iterable<RRect> _panes(Size size) sync* {
    final width = size.width - Space.lg * 2;
    yield bone(Space.lg, 0, width * 0.45, 20, Corner.sm);
    yield bone(Space.lg, 36, width, width * 116 / 320, Corner.pane);
    var top = 36 + width * 116 / 320 + Space.lg;
    for (var row = 0; row < 5; row += 1) {
      yield bone(Space.lg, top, width * (row.isEven ? 0.5 : 0.42), 14, Corner.sm);
      yield bone(Space.lg + width * 0.8, top, width * 0.2, 14, Corner.sm);
      top += 34;
    }
    yield bone(Space.lg, top + Space.lg, width, 220, Corner.pane);
  }
}
