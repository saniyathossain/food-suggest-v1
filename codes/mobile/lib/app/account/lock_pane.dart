import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/toggle.dart';
import 'package:pathya/shared/digits.dart';
import 'package:pathya/state/lock.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/settings.dart';

/// The lock before the pages: off until somebody wants it.
class LockPane extends ConsumerStatefulWidget {
  const LockPane({super.key});

  @override
  ConsumerState<LockPane> createState() => _LockPaneState();
}

class _LockPaneState extends ConsumerState<LockPane> {
  bool _hasNone = false;

  Future<void> _choose(bool isOn) async {
    final keeper = ref.read(lockProvider.notifier);
    final canAsk = await keeper.canAsk();
    if (!mounted) return;
    setState(() => _hasNone = !canAsk);
    if (canAsk) await keeper.choose(isOn: isOn, reason: ref.read(translateProvider)('app.lock.setting'));
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final minutes = ref.watch(settingsProvider.select((settings) => settings.lockAfter.inMinutes));
    return Pane(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Toggle(
            name: translate('app.lock.setting'),
            note: minutes == 0 ? translate('app.lock.atOnce') : translate('app.lock.after', {'n': digits('$minutes', isBangla: look.language.isBangla)}),
            isOn: ref.watch(lockProvider.select((lock) => lock.isOn)),
            onChanged: _choose,
          ),
          if (_hasNone)
            Semantics(
              liveRegion: true,
              child: SignedWords(glyph: Glyphs.warning, words: translate('app.lock.none'), color: look.palette.limitInk),
            ),
        ],
      ),
    );
  }
}
