import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/domain/days.dart';
import 'package:pathya/domain/portions.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/shelf.dart';

typedef LogDay = ({int person, String day});

/// What the server knows of one day. The phone keeps a copy for each day that can be opened and no more: a new day takes the place of the one that
/// went out of reach.
final dayLogProvider = FutureProvider.autoDispose.family<DayLogDto, LogDay>((ref, asked) {
  stayWhileSignedIn(ref);
  return kept(
    ref,
    '/me/profiles/${asked.person}/meals',
    query: {'date': asked.day},
    read: DayLogDto.read,
    isPersonal: true,
    hasOneCopy: true,
    slot: '${numberOf(asked.day) % (loggedBack + 2)}',
    suits: (log) => log.date == asked.day,
  );
}, retry: (count, error) => null);
