import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';

/// Something that is on or off: its name, a quiet line, and a switch at the end. The whole row is pressed.
class Toggle extends StatelessWidget {
  const Toggle({required this.name, required this.isOn, required this.onChanged, this.note = '', super.key});

  final String name;
  final String note;
  final bool isOn;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final palette = look.palette;
    return Semantics(
      container: true,
      enabled: true,
      toggled: isOn,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!isOn),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: touchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.sm),
            child: Row(
              spacing: Space.md,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: look.strong),
                      if (note.isNotEmpty) Text(note, style: look.small.copyWith(color: palette.mutedForeground)),
                    ],
                  ),
                ),
                AnimatedContainer(
                  duration: paceOf(context, Pace.base),
                  width: 50,
                  height: 30,
                  padding: const EdgeInsets.all(3),
                  alignment: isOn ? Alignment.centerRight : Alignment.centerLeft,
                  decoration: BoxDecoration(color: isOn ? palette.primary : palette.track, borderRadius: BorderRadius.circular(Corner.full)),
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: isOn ? palette.primaryForeground : palette.boneHi, shape: BoxShape.circle),
                    child: const SizedBox.square(dimension: 24),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
