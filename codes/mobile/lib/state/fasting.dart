import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/phone.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/server.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/shelf.dart';

const _name = 'fasting';
const _nothing = FastingChoiceDto(fasts: [], doctorFirst: []);

/// The person the phone's holder is in their own account; null for a visitor, or an account with nobody in it yet.
final _selfProvider = FutureProvider.autoDispose<int?>((ref) async {
  if (ref.watch(sessionProvider.select((session) => session == null))) return null;
  return (await ref.watch(peopleProvider.future)).firstOrNull?.id.toInt();
}, retry: (count, error) => null);

/// Where somebody fasts and which fasts they keep: in their account, or for a visitor only on this phone, in the vault.
final fastingChoiceProvider = FutureProvider.autoDispose<FastingChoiceDto>((ref) async {
  stayWhileSignedIn(ref);
  final person = await ref.watch(_selfProvider.future);
  if (person != null) return kept(ref, '/me/profiles/$person/fasting', read: FastingChoiceDto.read, isPersonal: true, hasOneCopy: true);
  final written = await ref.watch(phoneProvider).vault.read(_name);
  if (written == null) return _nothing;
  try {
    return FastingChoiceDto.read(jsonDecode(written), _name);
  } on ShapeError {
    return _nothing;
  }
}, retry: (count, error) => null);

final saveFastingProvider = Provider<Future<void> Function(FastingChoiceInputDto choice)>(
  (ref) => (choice) async {
    final person = await ref.read(_selfProvider.future);
    if (person == null) {
      await ref.read(phoneProvider).vault.write(_name, jsonEncode({...choice.toJson(), 'doctor_first': const <Object>[]}));
      ref.invalidate(fastingChoiceProvider);
      await ref.read(fastingChoiceProvider.future);
      return;
    }
    final language = ref.read(languageProvider).name;
    await ref.read(apiProvider).send('PUT', '/me/profiles/$person/fasting', language: language, read: readNothing, body: choice.toJson(), isPersonal: true);
    await ref.read(shelfProvider).afresh(() => ref.refresh(fastingChoiceProvider.future));
    // the plan has the hours of its own place
    ref.invalidate(planOfProvider);
  },
);

/// so far reminders reach, and the calendar with them
const calendarDays = 62;

Map<String, String> _rules({required String? place, required String? method, required NightRule? night}) => {
  'place': ?place,
  'method': ?method,
  'night': ?night?.wire,
};

/// The lunar dates, the times of the chosen place, and the fasts of the coming two months.
final calendarProvider = FutureProvider.autoDispose<FastCalendarDto>((ref) async {
  stayWhileSignedIn(ref);
  ref.watch(todayProvider);
  final choice = await ref.watch(fastingChoiceProvider.future);
  final query = {'days': '$calendarDays', ..._rules(place: choice.place, method: choice.method, night: choice.night), 'madhab': ?choice.madhab?.wire};
  // where a visitor is stays off the disk
  if (ref.watch(sessionProvider.select((session) => session == null))) {
    return ref.watch(apiProvider).get('/fasting/calendar', language: ref.watch(languageProvider).name, query: query, read: FastCalendarDto.read);
  }
  return kept(
    ref,
    '/fasting/calendar',
    query: query,
    read: FastCalendarDto.read,
    isPersonal: true,
    hasOneCopy: true,
    suits: (calendar) => calendar.place?.code == choice.place && (choice.method == null || calendar.method == null || calendar.method?.slug == choice.method),
  );
}, retry: (count, error) => null);

/// The fast the plan follows, which says until when a night's water is counted; null while it follows none.
final planFastingProvider = FutureProvider.autoDispose<FastingDto?>((ref) async {
  stayWhileSignedIn(ref);
  final plan = await ref.watch(ownPlanProvider.future);
  if (plan.plan.mode?.kind != DietModeKind.religiousFast) return null;
  return kept(
    ref,
    '/fasting',
    query: _rules(place: plan.place, method: plan.timeMethod, night: plan.night),
    read: FastingDto.read,
    isPersonal: true,
    hasOneCopy: true,
  );
}, retry: (count, error) => null);
