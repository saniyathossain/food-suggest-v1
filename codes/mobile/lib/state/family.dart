import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/counter.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/server.dart';
import 'package:pathya/state/shelf.dart';

/// Writes a person of the account: a new one, or the one with that [id]. The server puts the whole person in place of the old one, so what is
/// left out here is lost there. Throws only when it was not saved.
final savePersonProvider = Provider<Future<void> Function(ProfileInputDto person, {int? id})>(
  (ref) => (person, {id}) async {
    final written = {...person.toJson()}..removeWhere((name, value) => value == null);
    await ref
        .read(apiProvider)
        .send(
          id == null ? 'POST' : 'PUT',
          id == null ? '/me/profiles' : '/me/profiles/$id',
          language: ref.read(languageProvider).name,
          read: SavedDto.read,
          body: written,
          isPersonal: true,
        );
    ref.read(counterProvider).note(AppEventKind.planMade);
    await _again(ref);
  },
);

/// Removes a person with all that is kept about them, here too.
final deletePersonProvider = Provider<Future<void> Function(int id)>(
  (ref) => (id) async {
    await ref.read(apiProvider).send('DELETE', '/me/profiles/$id', language: ref.read(languageProvider).name, read: readNothing, isPersonal: true);
    if (ref.read(chosenPersonProvider) == id) ref.read(chosenPersonProvider.notifier).choose(0);
    await forget(ref, '/me/plan', query: {'profile': '$id'});
    await _again(ref);
  },
);

/// Changes the treat day of a person; with null as its weekday it is off.
final chooseTreatProvider = Provider<Future<void> Function(int person, TreatDayInputDto choice)>(
  (ref) =>
      (person, choice) => _treat(ref, 'PUT', '/me/profiles/$person/treat-day', choice.toJson()),
);

/// Takes this week's treat to another day; the week after is as usual.
final moveTreatProvider = Provider<Future<void> Function(int person, String day)>(
  (ref) =>
      (person, day) => _treat(ref, 'POST', '/me/profiles/$person/treat-day/move', TreatMoveDto(day: day).toJson()),
);

Future<void> _treat(Ref ref, String method, String path, Map<String, Object?> body) async {
  await ref.read(apiProvider).send(method, path, language: ref.read(languageProvider).name, read: readNothing, body: body, isPersonal: true);
  await planAgain(ref);
}

Future<void> _again(Ref ref) async {
  await quietly(() => ref.read(shelfProvider).afresh(() => ref.refresh(peopleProvider.future)));
  await planAgain(ref);
}

/// The plan somebody looks at is read again before the page goes on; the others when they are opened.
Future<void> planAgain(Ref ref) async {
  ref.invalidate(planOfProvider);
  await quietly(() => ref.read(shelfProvider).afresh(() => ref.refresh(planOfProvider(ref.read(chosenPersonProvider)).future)));
}

/// It is saved. A page that cannot be read again says so itself; told as a failure here, somebody would save a second time.
Future<void> quietly(Future<Object?> Function() read) async {
  try {
    await read();
  } on ApiError {
    return;
  } on ShapeError {
    return;
  }
}
