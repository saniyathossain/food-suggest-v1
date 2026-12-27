import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// The end of every page with advice: this is general guidance, and the doctor comes first.
class Fineprint extends ConsumerWidget {
  const Fineprint({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, 0),
      child: Text(ref.watch(translateProvider)('disclaimer'), style: look.small.copyWith(color: look.palette.mutedForeground)),
    );
  }
}
