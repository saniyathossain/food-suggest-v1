import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// The server no longer speaks to this version: all that is left is to say so, and where the new one is.
class TooOldPage extends ConsumerWidget {
  const TooOldPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.xxl),
            child: Column(
              spacing: Space.md,
              children: [
                Glyph(Glyphs.phone, size: 44, color: look.palette.primary),
                Semantics(
                  header: true,
                  child: Text(translate('app.tooOld.title'), style: look.title, textAlign: TextAlign.center),
                ),
                Text(translate('app.tooOld.body'), style: look.body, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
