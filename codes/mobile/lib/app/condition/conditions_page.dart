import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/condition_rows.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/catalog.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/shelf.dart';

/// Every condition the app has advice on.
class ConditionsPage extends ConsumerWidget {
  const ConditionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final found = ref.watch(startProvider);
    return SubPage(
      title: translate('nav.conditions'),
      onRefresh: () => ref.read(shelfProvider).afresh(() => ref.refresh(startProvider.future)),
      slivers: [
        switch (found) {
          AsyncValue(shown: final BootstrapDto start) => ConditionRows(conditions: start.conditions),
          AsyncValue(isLoading: true) => SliverToBoxAdapter(
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height,
              child: Bones(shapes: _rows, label: translate('common.loading')),
            ),
          ),
          AsyncValue(:final error) => SliverFillRemaining(
            hasScrollBody: false,
            child: Failed(error: error, onRetry: () => ref.invalidate(startProvider)),
          ),
        },
      ],
    );
  }

  static Iterable<RRect> _rows(Size size) sync* {
    for (var top = 12.0; top < size.height; top += 70) {
      yield bone(Space.lg, top, 40, 40, Corner.md);
      yield bone(Space.lg + 52, top + 2, size.width * 0.4, 15, Corner.sm);
      yield bone(Space.lg + 52, top + 26, size.width * 0.3, 11, Corner.sm);
    }
  }
}
