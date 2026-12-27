import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/debug/parts.dart';
import 'package:pathya/debug/servers.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/field.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/connection.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/server.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/settings.dart';

/// What this app is, where it talks to, and how its frames did.
class AppPage extends ConsumerWidget {
  const AppPage({required this.showsHealth, required this.onShowsHealth, required this.onHide, super.key});

  final bool showsHealth;
  final ValueChanged<bool> onShowsHealth;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final build = ref.watch(buildProvider);
    final chosen = ref.watch(preferencesProvider);
    final media = MediaQuery.of(context);
    final facts = linesOf({
      'build': build.variant.name,
      'version': build.version,
      'server': ref.watch(serverProvider),
      'built for': build.server,
      'system': '${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
      'screen': '${media.size.width.round()} × ${media.size.height.round()} at ${media.devicePixelRatio}',
      'text size': media.textScaler.scale(1).toStringAsFixed(2),
      'less motion': media.disableAnimations,
      'high contrast': media.highContrast,
      'language': chosen.language.name,
      'theme': chosen.theme.name,
      'signed in': ref.watch(sessionProvider) != null,
      'server reached': ref.watch(connectionProvider),
      if (ref.watch(outageProvider) case final outage?) ...{
        'not reached since': outage.since.toIso8601String().substring(11, 19),
        'asked again': outage.tries,
        'next pause': '${outage.pause.inSeconds} s',
        'phone has a network': outage.hasNetwork,
      },
    });
    final said = ref.watch(settingsProvider);
    final settings = linesOf({
      'oldest version': said.leastVersion,
      'newest version': said.newestVersion,
      'waits': '${said.timeout.inSeconds} s',
      'graphs': said.hasGraphs,
      'treat day': said.hasTreatDay,
      'notice': said.notice.isEmpty ? 'none' : said.notice,
    });
    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.xxl),
      children: [
        for (final part in [
          const _ServerPart(),
          Press(
            onPressed: () => onShowsHealth(!showsHealth),
            isSelected: showsHealth,
            child: Row(
              spacing: Space.md,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Show health data in answers', style: look.strong),
                      Text(
                        'Conditions, medicines, lab values. Passwords and tokens stay masked.',
                        style: look.small.copyWith(color: look.palette.mutedForeground),
                      ),
                    ],
                  ),
                ),
                ExcludeSemantics(
                  child: Switch.adaptive(value: showsHealth, onChanged: onShowsHealth),
                ),
              ],
            ),
          ),
          Code(title: 'This app', text: facts),
          Code(title: 'Settings from the server', text: settings),
          CopyKey(label: 'Copy', text: () => '$facts\n\n$settings'),
          WideKey(glyph: Glyphs.hide, label: 'Hide the button until the next start', onPressed: onHide),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: Space.md),
            child: part,
          ),
      ],
    );
  }
}

class _ServerPart extends ConsumerStatefulWidget {
  const _ServerPart();

  @override
  ConsumerState<_ServerPart> createState() => _ServerPartState();
}

class _ServerPartState extends ConsumerState<_ServerPart> {
  late final _typed = TextEditingController(text: ref.read(serverProvider));
  String _said = '';

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  Future<void> _move(String address) async {
    _typed.text = address;
    setState(() => _said = 'Asking $address…');
    final wrong = await ref.read(debugServersProvider.notifier).move(address);
    if (mounted) setState(() => _said = wrong ?? 'Now on ${ref.read(serverProvider)}.');
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final [now, ...others] = ref.watch(debugServersProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Space.sm,
      children: [
        Text('Server', style: look.strong),
        Field(controller: _typed, hint: now, glyph: Glyphs.server, keyboard: TextInputType.url, onDone: _move),
        WideKey(glyph: Glyphs.check, label: 'Check it and move there', onPressed: () => _move(_typed.text)),
        if (_said.isNotEmpty) Semantics(liveRegion: true, child: Text(_said, style: look.small)),
        for (final address in others) WideKey(glyph: Glyphs.server, label: address, onPressed: () => _move(address)),
      ],
    );
  }
}
