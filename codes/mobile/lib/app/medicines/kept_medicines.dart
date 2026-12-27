import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/medicines/medicine_row.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/domain/day_words.dart';
import 'package:pathya/domain/medicines.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/ask_sheet.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/medicines.dart';
import 'package:pathya/state/preferences.dart';

/// Every medicine that was written down, those that are taken and those that were stopped, each with what can be done about it.
class KeptMedicines extends ConsumerStatefulWidget {
  const KeptMedicines({required this.person, required this.mine, super.key});

  final int person;
  final MyMedicinesDto mine;

  @override
  ConsumerState<KeptMedicines> createState() => _KeptMedicinesState();
}

class _KeptMedicinesState extends ConsumerState<KeptMedicines> {
  /// the one that is being written, and the one that could not be
  num? _busy;
  num? _failed;

  Future<void> _write(ProfileMedicineDto medicine, {String? stoppedOn}) async {
    if (_busy != null) return;
    setState(() {
      _busy = medicine.id;
      _failed = null;
    });
    num? failed;
    try {
      await ref.read(stopMedicineProvider)(widget.person, medicine.id.toInt(), on: stoppedOn);
    } on Exception {
      failed = medicine.id;
    }
    if (!mounted) return;
    setState(() {
      _busy = null;
      _failed = failed;
    });
  }

  Future<void> _remove(ProfileMedicineDto medicine) async {
    final translate = ref.read(translateProvider);
    final isSure = await askFirst(
      context,
      title: translate('library.removeAsk', {'name': medicine.name}),
      body: translate('library.removeBody'),
      yes: translate('meds.remove'),
      no: translate('ask.cancel'),
    );
    if (isSure && mounted) await _write(medicine);
  }

  Widget _row(ProfileMedicineDto medicine) => _Kept(
    medicine: medicine,
    isBusy: _busy == medicine.id,
    hasFailed: _failed == medicine.id,
    onStopped: medicine.stoppedOn == null ? () => unawaited(_write(medicine, stoppedOn: ref.read(todayProvider))) : null,
    onRemoved: () => unawaited(_remove(medicine)),
  );

  @override
  Widget build(BuildContext context) {
    final translate = ref.watch(translateProvider);
    final taken = takenNow(widget.mine);
    final stopped = widget.mine.stopped;
    if (taken.isEmpty && stopped.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (word, medicines) in [('meds.title', taken), ('library.stopped', stopped)])
          if (medicines.isNotEmpty)
            Pane(
              title: translate(word),
              glyph: Glyphs.list,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (at, medicine) in medicines.indexed) ...[if (at > 0) const Hairline(), _row(medicine)],
                ],
              ),
            ),
      ],
    );
  }
}

class _Kept extends ConsumerWidget {
  const _Kept({required this.medicine, required this.isBusy, required this.hasFailed, required this.onStopped, required this.onRemoved});

  final ProfileMedicineDto medicine;
  final bool isBusy;
  final bool hasFailed;
  final VoidCallback? onStopped;
  final VoidCallback onRemoved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final quiet = look.small.copyWith(color: look.palette.mutedForeground);
    final translate = ref.watch(translateProvider);
    final ProfileMedicineDto(:name, :generic, :stoppedOn) = medicine;
    final about = aboutMedicine(medicine);
    final title = Text(name, style: look.strong);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.sm),
      child: AnimatedOpacity(
        opacity: isBusy ? 0.55 : 1,
        duration: paceOf(context, Pace.quick),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Space.md,
          children: [
            MedicineSign(group: generic?.groupSlug ?? name),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (generic == null)
                    title
                  else
                    Press(
                      onPressed: () => openMedicine(context, (slug: generic.slug, name: generic.name)),
                      child: Align(alignment: AlignmentDirectional.centerStart, heightFactor: 1, child: title),
                    ),
                  if (stoppedOn != null) Text('${translate('meds.stoppedOn')} ${dayAndMonth(translate, stoppedOn)}', style: quiet),
                  if (about.isNotEmpty) Text(about, style: quiet),
                  if (stoppedOn == null && generic != null && generic.howToTake.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: Space.xs),
                      child: Text(generic.howToTake, style: look.body),
                    ),
                  if (hasFailed)
                    Semantics(
                      liveRegion: true,
                      child: Text(translate('account.saveFailed'), style: look.small.copyWith(color: look.palette.avoidInk)),
                    ),
                  Wrap(
                    spacing: Space.xl,
                    children: [
                      if (onStopped != null) _Word(words: translate('meds.stop'), onPressed: onStopped!),
                      _Word(words: translate('meds.remove'), onPressed: onRemoved),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A quiet way to do something about a row: words in the accent, as tall as a finger.
class _Word extends StatelessWidget {
  const _Word({required this.words, required this.onPressed});

  final String words;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Press(
      onPressed: onPressed,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: 1,
        heightFactor: 1,
        child: Text(words, style: look.small.copyWith(color: look.palette.primary)),
      ),
    );
  }
}
