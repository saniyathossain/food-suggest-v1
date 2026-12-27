import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/state/phone.dart';
import 'package:pathya/state/session.dart';

/// Notices about a person's health that the person has put away. That somebody will not fast is itself about their health, so it is kept in the
/// vault with the plan, and gone at sign-out.
class PutAway extends AsyncNotifier<Set<String>> {
  static const _name = 'put away';

  @override
  Future<Set<String>> build() async {
    if (ref.watch(sessionProvider.select((session) => session?.token)) == null) return const {};
    final kept = await ref.watch(phoneProvider).vault.read(_name);
    return {...?kept?.split('\n')};
  }

  static String fastOf(num person, FastingNoticeDto notice) => 'fasting $person ${notice.hijriYear}';

  void add(String notice) {
    final all = {...?state.value, notice};
    final token = ref.read(sessionProvider)?.token;
    state = AsyncData(all);
    unawaited(ref.read(phoneProvider).vault.write(_name, all.join('\n'), isWanted: () => token != null && ref.read(sessionProvider)?.token == token));
  }
}

final putAwayProvider = AsyncNotifierProvider<PutAway, Set<String>>(PutAway.new);
