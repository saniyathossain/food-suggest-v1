import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/domain/medicines.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/family.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/server.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/shelf.dart';

/// Medicines: a person's own are personal; what somebody looks up in the library says something about them too, so it is asked for without a name
/// and kept in the phone's vault only.

final myMedicinesProvider = FutureProvider.autoDispose.family<MyMedicinesDto, int>((ref, person) {
  stayWhileSignedIn(ref);
  return kept(ref, '/me/profiles/$person/medicines', read: MyMedicinesDto.read, isPersonal: true);
}, retry: (count, error) => null);

/// Whether the plan of the account holds medicines.
final mayKeepMedicinesProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(sessionProvider.select((session) => session?.has(FeatureKey.medicines) ?? false)),
);

/// What the person who holds the phone takes, by the library's names; none for a visitor.
final myGenericsProvider = Provider.autoDispose<List<String>>((ref) {
  if (!ref.watch(mayKeepMedicinesProvider)) return const [];
  final self = ref.watch(peopleProvider).shown?.firstOrNull;
  final mine = self == null ? null : ref.watch(myMedicinesProvider(self.id.toInt())).shown;
  return mine == null ? const [] : genericsOf(mine);
});

final medicineProvider = FutureProvider.autoDispose.family<MedicineDetailDto, String>(
  (ref, slug) => kept(ref, '/library/medicines/${Uri.encodeComponent(slug)}', read: MedicineDetailDto.read, isTelling: true),
  retry: (count, error) => null,
);

/// What is recorded between some medicines, their names joined by commas. Only the last answer stays on the phone.
final togetherProvider = FutureProvider.autoDispose.family<MedicineCheckDto, String>(
  (ref, slugs) => _asked(ref, '/library/medicines/check', {'with': slugs}, MedicineCheckDto.read),
  retry: (count, error) => null,
);

/// Brands and medicines for typed words, for somebody signed in.
final medicineHitsProvider = FutureProvider.autoDispose.family<List<MedicineHitDto>, String>(
  (ref, words) => _asked(ref, '/medicines/search', {'q': words}, _readHits, isPersonal: true),
  retry: (count, error) => null,
);

List<MedicineHitDto> _readHits(Object? json, String at) => readList(json, at, MedicineHitDto.read);

/// Asked, and left on no shelf. When the page moves on the server need not finish the answer.
Future<Body> _asked<Body>(Ref ref, String path, Map<String, String> query, Reader<Body> read, {bool isPersonal = false}) {
  final over = Completer<void>();
  ref.onDispose(over.complete);
  return ref.watch(apiProvider).get(path, language: ref.watch(languageProvider).name, query: query, read: read, isPersonal: isPersonal, until: over.future);
}

const _aPage = 24;

/// The medicines of the library for a filter, as many pages as were asked for.
class MedicineShelf extends AsyncNotifier<MedicinePageDto> {
  MedicineShelf(this.filter);

  final MedicineFilter filter;
  bool _isAsking = false;

  @override
  Future<MedicinePageDto> build() => _page(ref.watch(apiProvider), ref.watch(languageProvider).name);

  Future<MedicinePageDto> _page(Api api, String language, {String cursor = ''}) => api.get(
    '/library/medicines',
    language: language,
    query: {
      if (filter.words.isNotEmpty) 'q': filter.words,
      if (filter.group.isNotEmpty) 'group': filter.group,
      if (filter.timing case final timing?) 'timing': timing.wire,
      'sort': filter.sort.wire,
      'limit': '$_aPage',
      if (cursor.isNotEmpty) 'cursor': cursor,
    },
    read: MedicinePageDto.read,
  );

  /// The next page under those that are there. One that does not come leaves the list as it is, to be asked for again.
  Future<void> more() async {
    final held = state.value;
    final cursor = held?.nextCursor;
    if (_isAsking || held == null || cursor == null) return;
    _isAsking = true;
    try {
      final next = await _page(ref.read(apiProvider), ref.read(languageProvider).name, cursor: cursor);
      if (!ref.mounted || state.value != held) return;
      state = AsyncData(
        MedicinePageDto(items: [...held.items, ...next.items], nextCursor: next.nextCursor, total: next.total, groups: next.groups, timings: next.timings),
      );
    } on ApiError {
      return;
    } on ShapeError {
      return;
    } finally {
      _isAsking = false;
    }
  }
}

final medicineShelfProvider = AsyncNotifierProvider.autoDispose.family<MedicineShelf, MedicinePageDto, MedicineFilter>(
  MedicineShelf.new,
  retry: (count, error) => null,
);

/// Which medicines are looked at together. It lives as long as the app is open and is kept nowhere.
class Together extends Notifier<List<String>> {
  @override
  List<String> build() {
    ref.watch(sessionProvider.select((session) => session?.token));
    return const [];
  }

  void add(Iterable<String> slugs) => state = {...state, ...slugs}.take(mostTogether).toList();

  void take(String slug) => state = [
    for (final one in state)
      if (one != slug) one,
  ];

  void clear() => state = const [];
}

final pickedMedicinesProvider = NotifierProvider<Together, List<String>>(Together.new);

/// Writes down a medicine as the doctor prescribed it.
final addMedicineProvider = Provider<Future<void> Function(int person, MedicineInputDto medicine)>(
  (ref) =>
      (person, medicine) => _write(ref, person, 'POST', '', {...medicine.toJson()}..removeWhere((name, value) => value == null)),
);

/// Stops a medicine on a day; without a day it leaves the list for good.
final stopMedicineProvider = Provider<Future<void> Function(int person, int medicine, {String? on})>(
  (ref) =>
      (person, medicine, {on}) => _write(ref, person, 'PATCH', '/$medicine', StopMedicineDto(stoppedOn: on).toJson()),
);

Future<void> _write(Ref ref, int person, String method, String path, Map<String, Object?> body) async {
  await ref
      .read(apiProvider)
      .send(method, '/me/profiles/$person/medicines$path', language: ref.read(languageProvider).name, read: readNothing, body: body, isPersonal: true);
  await quietly(() => ref.read(shelfProvider).afresh(() => ref.refresh(myMedicinesProvider(person).future)));
  // the plan checks its food against them
  await planAgain(ref);
}
