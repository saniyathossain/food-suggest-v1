import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/kit/ask_sheet.dart';
import 'package:pathya/state/dishes.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/waiting.dart';

/// Signs out once somebody is sure of it, and says before that what would be lost.
Future<void> askToLeave(BuildContext context, WidgetRef ref) async {
  final translate = ref.read(translateProvider);
  final unsent = ref.read(unsentProvider) + ref.read(dishesProvider).unsent;
  final isSure = await askFirst(
    context,
    title: '${translate('auth.signOut')}?',
    body: [
      translate('app.signOutBody'),
      if (unsent > 0) translate('app.signOutWaiting', {'n': unsent}),
    ].join(' '),
    yes: translate('auth.signOut'),
    no: translate('ask.cancel'),
  );
  if (isSure && context.mounted) await ref.read(sessionProvider.notifier).signOut();
}
