import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/sheet.dart';
import 'package:pathya/kit/wheel.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';

/// minutes between two names on the wheel
const _step = 5;

/// A time of the day in minutes since midnight, on two wheels. Null when the sheet is put away.
Future<int?> pickTime(BuildContext context, {required String title, required String done, required int start}) => openSheet<int>(
  context,
  away: title,
  builder: (_) => _Time(title: title, done: done, start: start),
);

class _Time extends StatefulWidget {
  const _Time({required this.title, required this.done, required this.start});

  final String title;
  final String done;
  final int start;

  @override
  State<_Time> createState() => _TimeState();
}

class _TimeState extends State<_Time> {
  late int _hour = widget.start ~/ 60;
  late int _place = widget.start % 60 ~/ _step;

  int get _chosen => _hour * 60 + _place * _step;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final isBangla = look.language.isBangla;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Space.xl, Space.xl, Space.xl, Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: Space.md,
        children: [
          Semantics(header: true, child: Text(widget.title, style: look.title)),
          Semantics(
            liveRegion: true,
            child: Text(
              clock(timeOf(_chosen), isBangla: isBangla),
              style: look.body.copyWith(color: look.palette.mutedForeground),
            ),
          ),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: Wheel(
                  names: [for (var hour = 0; hour < 24; hour += 1) hourName(hour, isBangla: isBangla)],
                  at: _hour,
                  onTurned: (at) => setState(() => _hour = at),
                ),
              ),
              Expanded(
                child: Wheel(
                  names: [for (var minute = 0; minute < 60; minute += _step) digits('$minute'.padLeft(2, '0'), isBangla: isBangla)],
                  at: _place,
                  onTurned: (at) => setState(() => _place = at),
                ),
              ),
            ],
          ),
          WordKey(words: widget.done, onPressed: () => Navigator.pop(context, _chosen)),
        ],
      ),
    );
  }
}
