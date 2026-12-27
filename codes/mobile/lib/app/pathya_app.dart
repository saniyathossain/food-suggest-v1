import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/coming_back.dart';
import 'package:pathya/app/lock_gate.dart';
import 'package:pathya/app/shell.dart';
import 'package:pathya/app/too_old_page.dart';
import 'package:pathya/generated/palette.dart';
import 'package:pathya/kit/glass_gauge.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/settings.dart';

class PathyaApp extends ConsumerWidget {
  const PathyaApp({this.over, this.platform, super.key});

  /// what the debug build lays over every page
  final TransitionBuilder? over;

  /// the phone the app dresses for; the one it runs on when nothing is said
  final TargetPlatform? platform;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chosen = ref.watch(preferencesProvider);
    return ComingBack(
      child: MaterialApp(
        title: 'Pathya',
        debugShowCheckedModeBanner: false,
        theme: themeOf(lightPalette, Brightness.light, chosen.language, platform: platform),
        darkTheme: themeOf(darkPalette, Brightness.dark, chosen.language, platform: platform),
        themeMode: chosen.theme,
        builder: (context, pages) {
          final gate = GlassGauge(child: LockGate(child: pages!));
          return AnnotatedRegion(value: _barsOf(Theme.of(context).brightness), child: over?.call(context, gate) ?? gate);
        },
        home: ref.watch(isTooOldProvider) ? const TooOldPage() : const Shell(),
      ),
    );
  }

  /// The phone's own signs stand on our pages, in the ink of the theme that was chosen here and not of the phone's.
  static SystemUiOverlayStyle _barsOf(Brightness page) {
    final ink = page == Brightness.dark ? Brightness.light : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarBrightness: page,
      statusBarIconBrightness: ink,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: ink,
      systemNavigationBarContrastEnforced: false,
    );
  }
}
