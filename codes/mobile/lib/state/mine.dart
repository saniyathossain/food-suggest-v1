import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/domain/days.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/shelf.dart';

/// What belongs to the person signed in. Every answer here is personal: kept in the phone's vault only, and gone at sign-out.
final peopleProvider = FutureProvider.autoDispose<List<PersonDto>>((ref) {
  stayWhileSignedIn(ref);
  return kept(ref, '/me/profiles', read: _readPeople, isPersonal: true);
}, retry: (count, error) => null);

/// The answer stays when nobody looks at it, but not in the memory of a phone whose person has gone.
void stayWhileSignedIn(Ref ref) {
  if (ref.watch(sessionProvider.select((session) => session != null))) ref.keepAlive();
}

List<PersonDto> _readPeople(Object? json, String at) => readList(json, at, PersonDto.read);

/// Whose plan is looked at: one of the family, or 0 for the first.
class ChosenPerson extends Notifier<int> {
  @override
  int build() {
    ref.watch(sessionProvider.select((session) => session?.token));
    return 0;
  }

  void choose(int person) => state = person;
}

final chosenPersonProvider = NotifierProvider<ChosenPerson, int>(ChosenPerson.new);

final planOfProvider = FutureProvider.autoDispose.family<PersonalPlanDto, int>((ref, person) {
  stayWhileSignedIn(ref);
  return kept(ref, '/me/plan', query: {if (person != 0) 'profile': '$person'}, read: PersonalPlanDto.read, isPersonal: true);
}, retry: (count, error) => null);

/// The first person's plan: Today is about whoever holds the phone.
final ownPlanProvider = planOfProvider(0);

/// The account has nobody in it yet, so there is no plan to make.
bool isNobodyYet(Object? error) => error is ApiError && error.status == 404;

/// The meal log of the last two weeks, for a tier that holds it.
final weeksProvider = FutureProvider.autoDispose.family<MealRangeDto, int>((ref, person) {
  stayWhileSignedIn(ref);
  final today = ref.watch(todayProvider);
  return kept(
    ref,
    '/me/profiles/$person/meals/range',
    query: {'from': shifted(today, 1 - loggedDays), 'to': today},
    read: MealRangeDto.read,
    isPersonal: true,
    hasOneCopy: true,
  );
}, retry: (count, error) => null);
