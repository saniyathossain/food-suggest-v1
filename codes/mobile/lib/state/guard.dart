import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/guard.dart';
import 'package:pathya/state/server.dart';
import 'package:pathya/state/settings.dart';

/// Tests put a phone of their own here.
final guardProvider = Provider<Guard>((ref) => const PhoneGuard());

/// Whether this phone's protection was taken off, looked at once in a start. Our own debug build lives on emulators, so there one is no news.
final isRootedProvider = FutureProvider<bool>((ref) async {
  final isDebug = ref.watch(buildProvider).isDebug;
  return switch (await ref.watch(guardProvider).look()) {
    PhoneState.sound => false,
    PhoneState.opened => true,
    PhoneState.emulator => !isDebug,
  };
});

/// On such a phone the server may ask for more than a warning: that nothing personal is kept there at all.
final isClosedProvider = Provider<bool>(
  (ref) => (ref.watch(isRootedProvider).value ?? false) && ref.watch(settingsProvider.select((settings) => settings.rooted)) == RootedPolicy.noPersonalData,
);
