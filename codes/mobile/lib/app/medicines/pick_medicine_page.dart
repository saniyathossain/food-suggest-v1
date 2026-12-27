import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/medicines/library_part.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/state/preferences.dart';

/// The library to choose one medicine from.
class PickMedicinePage extends ConsumerWidget {
  const PickMedicinePage({required this.onPicked, this.taken = const {}, super.key});

  final Set<String> taken;
  final ValueChanged<String> onPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SubPage(
    title: ref.watch(translateProvider)('library.checkAdd'),
    slivers: [
      LibraryPart(
        taken: taken,
        onPicked: (slug) {
          onPicked(slug);
          Navigator.pop(context);
        },
      ),
    ],
  );
}
