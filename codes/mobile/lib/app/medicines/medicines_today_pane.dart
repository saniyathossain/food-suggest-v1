import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/medicines/day_parts.dart';
import 'package:pathya/app/medicines/medicines_page.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/medicines.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/shelf.dart';

/// The medicines of this part of the day, and the way to all of them.
class MedicinesTodayPane extends ConsumerWidget {
  const MedicinesTodayPane({required this.person, super.key});

  final int person;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final now = ref.watch(partNowProvider);
    final mine = ref.watch(myMedicinesProvider(person)).shown;
    final part = mine?.day.where((part) => part.partValue == now).firstOrNull;
    final due = part?.medicines ?? const <ProfileMedicineDto>[];
    return Pane(
      title: translate('library.title'),
      glyph: Glyphs.pill,
      lead: translate('meds.timeOptions.${now.wire}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.md,
        children: [
          for (final medicine in due) Taken(medicine),
          if (mine != null && due.isEmpty)
            Text(translate(mine.taking == 0 ? 'library.emptyMineLead' : 'library.nothing'), style: look.body.copyWith(color: look.palette.mutedForeground)),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: WordKey(
              words: translate('library.open'),
              glyph: Glyphs.pill,
              kind: KeyKind.soft,
              onPressed: () => openPage(context, const MedicinesPage(start: MedicinePlace.mine)),
            ),
          ),
        ],
      ),
    );
  }
}
