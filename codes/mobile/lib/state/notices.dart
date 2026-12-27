import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/domain/settings.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/state/connection.dart';
import 'package:pathya/state/counts_answer.dart';
import 'package:pathya/state/guard.dart';
import 'package:pathya/state/phone.dart';
import 'package:pathya/state/server.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/settings.dart';
import 'package:pathya/state/waiting.dart';

enum NoticeKind { offline, ended, deleted, refused, closed, rooted, fromServer, newer, counts }

/// [about] is what the words are about, when they are not whole by themselves.
typedef Notice = ({NoticeKind kind, String words, String about});

Notice _notice(NoticeKind kind, [String words = '', String about = '']) => (kind: kind, words: words, about: about);

/// The one line that floats over the pages, the most pressing first. The one about the connection goes by itself; the others when they are put away,
/// and then for good: a new version is told of once.
class NoticeKeeper extends Notifier<Notice?> {
  @override
  Notice? build() {
    final settings = ref.watch(settingsProvider);
    if (!ref.watch(connectionProvider)) return _notice(NoticeKind.offline);
    if (ref.watch(endedProvider)) return _notice(NoticeKind.ended);
    if (ref.watch(deletedProvider)) return _notice(NoticeKind.deleted);
    if (ref.watch(refusedProvider) case (:final name, :final why)) return _notice(NoticeKind.refused, why, name);
    if (_rooted(settings.rooted) case final NoticeKind kind when _isNew(kind, 'yes')) return _notice(kind, 'yes');
    if (_isNew(NoticeKind.fromServer, settings.notice)) return _notice(NoticeKind.fromServer, settings.notice);
    final isOld = isOlder(ref.watch(buildProvider).version, settings.newestVersion);
    if (isOld && _isNew(NoticeKind.newer, settings.newestVersion)) return _notice(NoticeKind.newer, settings.newestVersion);
    final counts = ref.watch(countsAnswerProvider);
    if (counts.service.isNotEmpty && counts.isYes == null) return _notice(NoticeKind.counts, counts.service);
    return null;
  }

  NoticeKind? _rooted(RootedPolicy policy) {
    if (!(ref.watch(isRootedProvider).value ?? false) || policy == RootedPolicy.nothing) return null;
    return policy == RootedPolicy.noPersonalData ? NoticeKind.closed : NoticeKind.rooted;
  }

  static String _name(NoticeKind kind) => 'seen ${kind.name}';

  bool _isNew(NoticeKind kind, String words) => words.isNotEmpty && ref.watch(phoneProvider).notes[_name(kind)] != words;

  void putAway() {
    final shown = state;
    if (shown == null) return;
    switch (shown.kind) {
      case NoticeKind.offline:
        return;
      case NoticeKind.ended:
        ref.read(endedProvider.notifier).clear();
      case NoticeKind.deleted:
        ref.read(deletedProvider.notifier).clear();
      case NoticeKind.refused:
        ref.read(refusedProvider.notifier).clear();
      // no answer is a no
      case NoticeKind.counts:
        ref.read(countsAnswerProvider.notifier).answer(isYes: false);
      case NoticeKind.closed || NoticeKind.rooted || NoticeKind.fromServer || NoticeKind.newer:
        ref.read(phoneProvider).notes[_name(shown.kind)] = shown.words;
        ref.invalidateSelf();
    }
  }
}

final noticeProvider = NotifierProvider<NoticeKeeper, Notice?>(NoticeKeeper.new);
