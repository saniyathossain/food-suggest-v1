import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/sheet.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/shared/tokens.dart';

typedef DayWords = ({String title, String done, String clear, List<String> months});

/// What was chosen on the sheet: a day, or null for none.
typedef DayAnswer = ({DateTime? day});

/// A day up to [last], on three wheels: the day, the month and the year. Null when the sheet is put away.
Future<DayAnswer?> pickDay(BuildContext context, {required DayWords words, required DateTime? chosen, required DateTime last}) => openSheet<DayAnswer>(
  context,
  away: words.title,
  builder: (_) => _Days(words: words, start: chosen ?? last, last: last, hasClear: chosen != null),
);

class _Days extends StatefulWidget {
  const _Days({required this.words, required this.start, required this.last, required this.hasClear});

  final DayWords words;
  final DateTime start;
  final DateTime last;
  final bool hasClear;

  /// how many years back the wheel goes
  static const years = 60;

  @override
  State<_Days> createState() => _DaysState();
}

class _DaysState extends State<_Days> {
  late int _day = widget.start.day;
  late int _month = widget.start.month;
  late int _year = widget.start.year;

  int get _firstYear => widget.last.year - _Days.years;

  /// The 31st of a shorter month is its last day, and no day lies after the last one that can be chosen.
  DateTime get _chosen {
    final length = DateTime.utc(_year, _month + 1, 0).day;
    final day = DateTime.utc(_year, _month, _day > length ? length : _day);
    return day.isAfter(widget.last) ? widget.last : day;
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final isBangla = look.language.isBangla;
    final DayWords(:title, :done, :clear, :months) = widget.words;
    final chosen = _chosen;
    String number(int value) => digits('$value', isBangla: isBangla);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Space.xl, Space.xl, Space.xl, Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: Space.md,
        children: [
          Semantics(header: true, child: Text(title, style: look.title)),
          Semantics(
            liveRegion: true,
            child: Text(
              '${number(chosen.day)} ${months[chosen.month - 1]} ${number(chosen.year)}',
              style: look.body.copyWith(color: look.palette.mutedForeground),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _Wheel(names: [for (var day = 1; day <= 31; day += 1) number(day)], at: _day - 1, onTurned: (at) => setState(() => _day = at + 1)),
              ),
              Expanded(
                flex: 2,
                child: _Wheel(names: months, at: _month - 1, onTurned: (at) => setState(() => _month = at + 1)),
              ),
              Expanded(
                child: _Wheel(
                  names: [for (var year = _firstYear; year <= widget.last.year; year += 1) number(year)],
                  at: (_year - _firstYear).clamp(0, _Days.years),
                  onTurned: (at) => setState(() => _year = _firstYear + at),
                ),
              ),
            ],
          ),
          WordKey(words: done, onPressed: () => Navigator.pop<DayAnswer>(context, (day: _chosen))),
          if (widget.hasClear) WordKey(words: clear, kind: KeyKind.soft, onPressed: () => Navigator.pop<DayAnswer>(context, (day: null))),
        ],
      ),
    );
  }
}

class _Wheel extends StatefulWidget {
  const _Wheel({required this.names, required this.at, required this.onTurned});

  final List<String> names;
  final int at;
  final ValueChanged<int> onTurned;

  @override
  State<_Wheel> createState() => _WheelState();
}

class _WheelState extends State<_Wheel> {
  late final _turn = FixedExtentScrollController(initialItem: widget.at);

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  void _step(int by) => _turn.jumpToItem((widget.at + by).clamp(0, widget.names.length - 1));

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final row = MediaQuery.textScalerOf(context).scale(look.body.fontSize! * look.body.height!) + 14;
    // to a screen reader a wheel is one value that goes up and down
    return Semantics(
      container: true,
      slider: true,
      value: widget.names[widget.at],
      increasedValue: widget.at + 1 < widget.names.length ? widget.names[widget.at + 1] : widget.names[widget.at],
      decreasedValue: widget.at > 0 ? widget.names[widget.at - 1] : widget.names[widget.at],
      onIncrease: () => _step(1),
      onDecrease: () => _step(-1),
      child: ExcludeSemantics(
        child: SizedBox(
          height: row * 4,
          child: ListWheelScrollView(
            controller: _turn,
            itemExtent: row,
            physics: const FixedExtentScrollPhysics(),
            diameterRatio: 1.6,
            overAndUnderCenterOpacity: 0.4,
            onSelectedItemChanged: widget.onTurned,
            children: [
              for (final name in widget.names)
                Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(name, style: look.body),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
