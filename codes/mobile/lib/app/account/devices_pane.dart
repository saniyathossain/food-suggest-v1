import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/domain/day_words.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/ask_sheet.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/devices.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/shelf.dart';

/// Every phone and browser this account is open on, each to be signed out from here.
class DevicesPane extends ConsumerStatefulWidget {
  const DevicesPane({super.key});

  @override
  ConsumerState<DevicesPane> createState() => _DevicesPaneState();
}

class _DevicesPaneState extends ConsumerState<DevicesPane> {
  bool _isBusy = false;
  bool _hasFailed = false;

  /// null for all the others
  Future<void> _end(DeviceDto? device) async {
    if (_isBusy) return;
    final translate = ref.read(translateProvider);
    final isSure = await askFirst(
      context,
      title: device == null ? '${translate('app.account.endOthers')}?' : translate('app.account.endOne', {'name': device.name}),
      body: translate(device == null ? 'app.account.endOthersBody' : 'app.account.endOneBody'),
      yes: translate('auth.signOut'),
      no: translate('ask.cancel'),
    );
    if (!isSure || !mounted) return;
    setState(() {
      _isBusy = true;
      _hasFailed = false;
    });
    try {
      await ref.read(endDeviceProvider)(device?.id);
    } on Exception {
      _hasFailed = true;
    }
    if (mounted) setState(() => _isBusy = false);
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final found = ref.watch(devicesProvider);
    final devices = found.shown;
    return Pane(
      title: translate('app.account.devices'),
      glyph: Glyphs.devices,
      lead: translate('app.account.devicesLead'),
      child: devices == null
          ? found.isLoading
                ? SizedBox(
                    height: 120,
                    child: Bones(shapes: _rows, label: translate('common.loading')),
                  )
                : Failed(isInPane: true, error: found.error, onRetry: () => ref.invalidate(devicesProvider))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Space.sm,
              children: [
                for (final device in devices) _Device(device: device, onEnd: () => _end(device)),
                if (_hasFailed)
                  Semantics(
                    liveRegion: true,
                    child: Text(translate('auth.signOutFailed'), style: look.small.copyWith(color: look.palette.avoidInk)),
                  ),
                if (devices.where((device) => !device.isThis).length > 1)
                  WordKey(words: translate('app.account.endOthers'), glyph: Glyphs.devices, kind: KeyKind.soft, isBusy: _isBusy, onPressed: () => _end(null)),
              ],
            ),
    );
  }

  static Iterable<RRect> _rows(Size size) sync* {
    for (var top = 6.0; top < size.height; top += 60) {
      yield bone(0, top, size.width * 0.5, 15, Corner.sm);
      yield bone(0, top + 24, size.width * 0.35, 11, Corner.sm);
    }
  }
}

class _Device extends ConsumerWidget {
  const _Device({required this.device, required this.onEnd});

  final DeviceDto device;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final about = device.isThis
        ? translate('app.account.thisPhone')
        : device.lastSeenOn.isEmpty
        ? ''
        : translate('app.account.lastUsed', {'day': dayAndMonth(translate, device.lastSeenOn)});
    return Row(
      spacing: Space.md,
      children: [
        Glyph(device.kind == ClientKind.app ? Glyphs.phone : Glyphs.screen, size: 22, color: look.palette.foreground, growsWithText: true),
        Expanded(
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(device.name, style: look.strong),
                if (about.isNotEmpty) Text(about, style: look.small.copyWith(color: look.palette.mutedForeground)),
              ],
            ),
          ),
        ),
        if (!device.isThis)
          Press(
            label: '${device.name}: ${translate('auth.signOut')}',
            onPressed: onEnd,
            child: Center(widthFactor: 1, heightFactor: 1, child: Glyph(Glyphs.leave, size: 20, color: look.palette.mutedForeground)),
          ),
      ],
    );
  }
}
