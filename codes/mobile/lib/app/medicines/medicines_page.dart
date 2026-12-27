import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/fineprint.dart';
import 'package:pathya/app/medicines/check_part.dart';
import 'package:pathya/app/medicines/library_part.dart';
import 'package:pathya/app/medicines/mine_part.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/kit/choices.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/medicines.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/shelf.dart';

/// The three parts of the medicines page.
enum MedicinePlace {
  mine('library.parts.mine'),
  check('library.parts.check'),
  all('library.parts.all');

  const MedicinePlace(this.word);

  final String word;
}

/// Medicines, a place of their own: what one takes over the day, whether some go together, and every medicine of the library. A visitor starts at
/// the library, a member at their own.
class MedicinesPage extends ConsumerStatefulWidget {
  const MedicinesPage({this.start, this.preset, super.key});

  final MedicinePlace? start;

  /// a medicine that is about to be written down
  final GenericBriefDto? preset;

  @override
  ConsumerState<MedicinesPage> createState() => _MedicinesPageState();
}

class _MedicinesPageState extends ConsumerState<MedicinesPage> {
  late MedicinePlace _place = widget.start ?? (ref.read(sessionProvider) == null ? MedicinePlace.all : MedicinePlace.mine);

  Future<void> _refresh() => ref.read(shelfProvider).afresh(() async {
    if (_place != MedicinePlace.mine || !ref.read(mayKeepMedicinesProvider)) return;
    final people = await ref.refresh(peopleProvider.future);
    await Future.wait([for (final person in people) ref.refresh(myMedicinesProvider(person.id.toInt()).future)]);
  });

  @override
  Widget build(BuildContext context) {
    final translate = ref.watch(translateProvider);
    return SubPage(
      screen: AppScreen.medicines,
      title: translate('library.title'),
      note: translate('library.pageLead'),
      onRefresh: _place == MedicinePlace.mine ? _refresh : null,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(Space.lg, Space.xs, Space.lg, Space.lg),
          sliver: SliverToBoxAdapter(
            child: Semantics(
              container: true,
              explicitChildNodes: true,
              label: translate('library.part'),
              child: Choices(
                options: {for (final place in MedicinePlace.values) place: translate(place.word)},
                chosen: _place,
                onChosen: (place) => setState(() => _place = place),
              ),
            ),
          ),
        ),
        switch (_place) {
          MedicinePlace.mine => MinePart(preset: widget.preset),
          MedicinePlace.check => const CheckPart(),
          MedicinePlace.all => const LibraryPart(),
        },
        const SliverToBoxAdapter(child: Fineprint()),
      ],
    );
  }
}
