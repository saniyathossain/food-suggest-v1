import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/spotlight/spotlight.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/ink.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';

/// The way to the search, in the shape of the field that waits there.
class SearchPill extends ConsumerWidget {
  const SearchPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    return Press(
      ink: InkRoom.pill,
      onPressed: () => openSpotlight(context),
      child: DecoratedBox(
        decoration: BoxDecoration(color: look.palette.secondary, borderRadius: BorderRadius.circular(Corner.full)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 13),
          child: Row(
            spacing: 10,
            children: [
              Glyph(Glyphs.search, size: 20, color: look.palette.mutedForeground, growsWithText: true),
              Expanded(
                child: Text(ref.watch(translateProvider)('app.find.hint'), style: look.body.copyWith(color: look.palette.mutedForeground)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The way to the search from anywhere in the tabs: a sign at the end of the top bar, which is glass once something lies under it.
class SearchDrop extends ConsumerWidget {
  const SearchDrop({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Press(
    label: ref.watch(translateProvider)('spotlight.button'),
    ink: InkRoom.pill,
    onPressed: () {
      unawaited(HapticFeedback.selectionClick());
      openSpotlight(context);
    },
    child: SizedBox.square(
      dimension: fingerOf(context),
      child: Center(child: Glyph(Glyphs.search, size: 22, color: Look.of(context).palette.foreground)),
    ),
  );
}
