import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/infra/phone.dart';
import 'package:pathya/state/guard.dart';
import 'package:pathya/state/phone.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/settings.dart';

/// [isOn]: the person wants the app locked. [isShut]: it is, right now.
typedef Lock = ({bool isOn, bool isShut});

/// The lock somebody may put on the app: shut at every start, and after they were away for a while. It belongs to the person who is signed in and
/// goes with them. It keeps the pages from whoever holds the open phone; what lies on the phone is kept by the Keychain or Keystore.
class LockKeeper extends Notifier<Lock> {
  DateTime? _left;

  /// the phone's own question stands over the app, which counts as being away on some phones
  bool _isAsking = false;

  Phone get _phone => ref.read(phoneProvider);

  @override
  Lock build() {
    final hasPerson = ref.watch(sessionProvider.select((session) => session != null));
    final isOn = hasPerson && ref.watch(phoneProvider).isLocked;
    return (isOn: isOn, isShut: isOn);
  }

  Future<bool> canAsk() => ref.read(guardProvider).canAsk();

  Future<bool> _ask(String reason) async {
    if (_isAsking) return false;
    _isAsking = true;
    try {
      return await ref.read(guardProvider).ask(reason);
    } finally {
      _isAsking = false;
    }
  }

  /// Turning it on or off asks for the owner first: somebody who only holds the phone can do neither.
  Future<void> choose({required bool isOn, required String reason}) async {
    if (isOn == state.isOn || !await _ask(reason) || !ref.mounted || ref.read(sessionProvider) == null) return;
    await _phone.lock(isOn: isOn);
    if (ref.mounted) state = (isOn: _phone.isLocked, isShut: false);
  }

  Future<void> open(String reason) async {
    if (!state.isShut || !await _ask(reason) || !ref.mounted) return;
    state = (isOn: state.isOn, isShut: false);
  }

  void leave(DateTime now) {
    if (!_isAsking) _left ??= now;
  }

  /// A clock that was turned back does not keep the app open.
  void comeBack(DateTime now) {
    final left = _left;
    _left = null;
    if (left == null || !state.isOn || state.isShut) return;
    final away = now.difference(left);
    if (away.isNegative || away >= ref.read(settingsProvider).lockAfter) state = (isOn: true, isShut: true);
  }
}

final lockProvider = NotifierProvider<LockKeeper, Lock>(LockKeeper.new);
