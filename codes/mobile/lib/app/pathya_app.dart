import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/coming_back.dart';
import 'package:pathya/app/lock_gate.dart';
import 'package:pathya/app/shell.dart';
import 'package:pathya/app/too_old_page.dart';
import 'package:pathya/generated/palette.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/settings.dart';

class PathyaApp extends ConsumerWidget {
  const PathyaApp({this.over, super.key});

  /// what the debug build lays over every page
  final TransitionBuilder? over;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chosen = ref.watch(preferencesProvider);
    return ComingBack(
      child: MaterialApp(
        title: 'Pathya',
        debugShowCheckedModeBanner: false,
        theme: themeOf(lightPalette, Brightness.light, chosen.language),
        darkTheme: themeOf(darkPalette, Brightness.dark, chosen.language),
        themeMode: chosen.theme,
        builder: (context, pages) {
          final gate = LockGate(child: pages!);
          return over?.call(context, gate) ?? gate;
        },
        home: ref.watch(isTooOldProvider) ? const TooOldPage() : const Shell(),
      ),
    );
  }
}
