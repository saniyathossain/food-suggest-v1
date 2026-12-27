import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/plan/treat_choice.dart';
import 'package:pathya/app/plan/treat_plate.dart';
import 'package:pathya/app/plan/treat_start.dart';
import 'package:pathya/domain/treat.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/family.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/settings.dart';

/// One meal a week for something loved. The server decides who is asked to see a doctor first and what may be offered; this only shows it and
/// passes the choices on.
class TreatPane extends ConsumerStatefulWidget {
  const TreatPane({required this.person, required this.treat, super.key});

  final int person;
  final TreatDayDto treat;

  @override
  ConsumerState<TreatPane> createState() => _TreatPaneState();
}

class _TreatPaneState extends ConsumerState<TreatPane> {
  bool _isBusy = false;
  bool _hasFailed = false;

  Future<void> _do(Future<void> Function() act) async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _hasFailed = false;
    });
    try {
      await act();
    } on Exception {
      _hasFailed = true;
    }
    if (mounted) setState(() => _isBusy = false);
  }

  void _choose(TreatDayInputDto choice) => _do(() => ref.read(chooseTreatProvider)(widget.person, choice));

  void _move(String day) => _do(() => ref.read(moveTreatProvider)(widget.person, day));

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(settingsProvider.select((settings) => settings.hasTreatDay))) return const SizedBox.shrink();
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final treat = widget.treat;
    return Pane(
      title: translate('treat.title'),
      glyph: Glyphs.treat,
      lead: translate('treat.lead'),
      child: IgnorePointer(
        ignoring: _isBusy,
        child: AnimatedOpacity(
          opacity: _isBusy ? 0.55 : 1,
          duration: paceOf(context, Pace.quick),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Space.lg,
            children: [
              if (isTreatOpen(treat)) ...[
                TreatPlate(treat: treat),
                const Hairline(),
                TreatChoice(treat: treat, onChosen: _choose, onMoved: _move),
                TreatRest(treat: treat),
              ] else
                TreatStart(
                  treat: treat,
                  onStart: ({required asked}) => _choose(treatChoice(treat, asked: asked)),
                ),
              if (_hasFailed)
                Semantics(
                  liveRegion: true,
                  child: Text(translate('treat.saveFailed'), style: look.small.copyWith(color: look.palette.avoidInk)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
