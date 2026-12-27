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
          constraints: BoxConstraints(minHeight: fingerOf(context)),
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
                context.isAndroid ? _AndroidSwitch(isOn: isOn) : _Switch(isOn: isOn),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch({required this.isOn});

  final bool isOn;

  @override
  Widget build(BuildContext context) {
    final palette = Look.of(context).palette;
    return AnimatedContainer(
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
    );
  }
}

/// As Android draws it: an empty track with a small thumb that grows once it is on.
class _AndroidSwitch extends StatelessWidget {
  const _AndroidSwitch({required this.isOn});

  final bool isOn;

  @override
  Widget build(BuildContext context) {
    final palette = Look.of(context).palette;
    final pace = paceOf(context, Pace.base);
    return AnimatedContainer(
      duration: pace,
      width: 52,
      height: 32,
      padding: EdgeInsets.symmetric(horizontal: isOn ? 2 : 6),
      alignment: isOn ? Alignment.centerRight : Alignment.centerLeft,
      decoration: BoxDecoration(
        color: isOn ? palette.primary : palette.track,
        border: Border.all(color: isOn ? palette.primary : palette.mutedForeground, width: 2),
        borderRadius: BorderRadius.circular(Corner.full),
      ),
      child: AnimatedContainer(
        duration: pace,
        width: isOn ? 24 : 16,
        height: isOn ? 24 : 16,
        decoration: BoxDecoration(color: isOn ? palette.primaryForeground : palette.mutedForeground, shape: BoxShape.circle),
      ),
    );
  }
}
