import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/look.dart';

/// One of a row of names, turned to with a finger.
class Wheel extends StatefulWidget {
  const Wheel({required this.names, required this.at, required this.onTurned, super.key});

  final List<String> names;
  final int at;
  final ValueChanged<int> onTurned;

  @override
  State<Wheel> createState() => _WheelState();
}

class _WheelState extends State<Wheel> {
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
