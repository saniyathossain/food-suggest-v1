import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/account/leaving.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/lock.dart';
import 'package:pathya/state/preferences.dart';

/// Stands before every page while the app is locked. The pages stay as they were left, but are neither drawn nor read out nor pressed.
class LockGate extends ConsumerWidget {
  const LockGate({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isShut = ref.watch(lockProvider.select((lock) => lock.isShut));
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(
          excluding: isShut,
          child: Offstage(
            offstage: isShut,
            child: TickerMode(enabled: !isShut, child: child),
          ),
        ),
        // pages of its own, for the question before signing out
        if (isShut)
          HeroControllerScope.none(
            child: Navigator(onGenerateRoute: (_) => PageRouteBuilder<void>(pageBuilder: (_, _, _) => const LockPage())),
          ),
      ],
    );
  }
}

/// Asks for the owner of the phone as soon as it stands there, and again at a press. Whoever cannot answer may sign out: nothing is shown by that.
class LockPage extends ConsumerStatefulWidget {
  const LockPage({super.key});

  @override
  ConsumerState<LockPage> createState() => _LockPageState();
}

class _LockPageState extends ConsumerState<LockPage> {
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    // the phone's question does not come up over an app that is still on its way to the front
    _life = AppLifecycleListener(onResume: _askOnce);
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) WidgetsBinding.instance.addPostFrameCallback((_) => _askOnce());
  }

  bool _hasAsked = false;

  /// by itself only one time: whoever closed the question has the key
  void _askOnce() {
    if (_hasAsked || !mounted) return;
    _hasAsked = true;
    _open();
  }

  void _open() => unawaited(ref.read(lockProvider.notifier).open(ref.read(translateProvider)('app.lock.reason')));

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.xxl),
            child: Column(
              children: [
                Glyph(Glyphs.lock, size: 44, color: look.palette.primary),
                const SizedBox(height: Space.md),
                Semantics(
                  header: true,
                  child: Text(translate('app.lock.title'), style: look.title, textAlign: TextAlign.center),
                ),
                const SizedBox(height: Space.sm),
                Text(
                  translate('app.lock.lead'),
                  style: look.body.copyWith(color: look.palette.mutedForeground),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: Space.xl),
                WordKey(words: translate('app.lock.open'), glyph: Glyphs.lock, onPressed: _open),
                const SizedBox(height: Space.sm),
                WordKey(words: translate('auth.signOut'), glyph: Glyphs.leave, kind: KeyKind.soft, onPressed: () => askToLeave(context, ref)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
