import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/domain/day_words.dart';
import 'package:pathya/domain/fasting.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/toggle.dart';
import 'package:pathya/state/fasting.dart';
import 'package:pathya/state/preferences.dart';

/// The sunnah fasts, each to be turned on by whoever keeps it. The switch moves at once and goes back when it could not be saved.
class KeptFasts extends ConsumerStatefulWidget {
  const KeptFasts({required this.calendar, required this.choice, super.key});

  final FastCalendarDto calendar;
  final FastingChoiceDto choice;

  @override
  ConsumerState<KeptFasts> createState() => _KeptFastsState();
}

class _KeptFastsState extends ConsumerState<KeptFasts> {
  /// what was pressed and is not saved yet
  List<String>? _wanted;
  bool _isSaving = false;
  bool _hasFailed = false;

  Future<void> _turn(String fast, {required bool isOn}) async {
    setState(() {
      _wanted = [
        for (final kept in _wanted ?? widget.choice.fasts)
          if (kept != fast) kept,
        if (isOn) fast,
      ];
      _hasFailed = false;
    });
    if (_isSaving) return;
    _isSaving = true;
    try {
      // presses that came while one was being saved go together in the next
      for (List<String>? saved; mounted && _wanted != saved;) {
        saved = _wanted;
        await ref.read(saveFastingProvider)(withFasts(widget.choice, saved!));
      }
    } on Exception {
      if (mounted) setState(() => _hasFailed = true);
    } finally {
      _isSaving = false;
      if (mounted) setState(() => _wanted = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final kept = _wanted ?? widget.choice.fasts;
    final fasts = widget.calendar.fasts.where((fast) => fast.stance == FastStance.sunnah).toList();
    return Pane(
      title: translate('fastYear.keep'),
      glyph: Glyphs.moon,
      lead: translate('fastYear.keepLead'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_hasFailed)
            Semantics(
              liveRegion: true,
              child: Text(translate('fastYear.saveFailed'), style: look.small.copyWith(color: look.palette.avoidInk)),
            ),
          for (final (index, fast) in fasts.indexed) ...[
            if (index > 0) const Hairline(),
            Toggle(
              name: fast.name,
              note: [
                fast.reason,
                if (fast.nextDay case final String day) translate('fastYear.next', {'days': dayAndMonth(translate, day)}),
              ].join(' '),
              isOn: kept.contains(fast.slug),
              onChanged: (isOn) => _turn(fast.slug, isOn: isOn),
            ),
          ],
        ],
      ),
    );
  }
}
