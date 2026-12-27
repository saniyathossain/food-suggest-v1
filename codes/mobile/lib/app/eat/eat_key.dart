import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/eat/eat_sheet.dart';
import 'package:pathya/domain/eaten.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/sheet.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/session.dart';

/// Whether what somebody eats can be written down: it takes an account whose plan holds the meal log.
final mayLogMealsProvider = Provider.autoDispose<bool>((ref) => ref.watch(sessionProvider.select((session) => session?.has(FeatureKey.mealLog) ?? false)));

/// the room under a pane
const underPane = EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg);

/// "I ate this", beside a dish. Not there for whoever keeps no meal log.
class EatKey extends ConsumerWidget {
  const EatKey(this.eaten, {this.padding = EdgeInsets.zero, super.key});

  final Eaten eaten;

  /// the room around it, which goes with it
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(mayLogMealsProvider)) return const SizedBox.shrink();
    final translate = ref.watch(translateProvider);
    return Padding(
      padding: padding,
      child: WordKey(
        words: translate('eat.add'),
        glyph: Glyphs.cutlery,
        kind: KeyKind.soft,
        onPressed: () => unawaited(
          openSheet<void>(
            context,
            away: translate('kit.dialog.close'),
            builder: (_) => EatSheet(eaten: eaten),
          ),
        ),
      ),
    );
  }
}
