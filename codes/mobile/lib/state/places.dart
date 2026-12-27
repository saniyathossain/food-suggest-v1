import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/server.dart';

const _onePage = 40;

typedef PlacesAsked = ({String words, int pages});

/// The places whose name begins like the typed words, as many pages of them as were asked for. Not kept: what somebody looks for is not written down.
final FutureProviderFamily<OptionsPageDto, PlacesAsked> placesProvider = FutureProvider.autoDispose.family<OptionsPageDto, PlacesAsked>((ref, asked) async {
  final language = ref.watch(languageProvider).name;
  final api = ref.watch(apiProvider);
  final over = Completer<void>();
  ref.onDispose(over.complete);
  // the pages before this one are still here: they are looked at until this one has come
  final before = asked.pages > 1 ? await ref.watch(placesProvider((words: asked.words, pages: asked.pages - 1)).future) : null;
  final page = await api.get(
    '/places',
    language: language,
    query: {'limit': '$_onePage', if (asked.words.isNotEmpty) 'q': asked.words, 'cursor': ?before?.nextCursor},
    read: OptionsPageDto.read,
    until: over.future,
  );
  return OptionsPageDto(items: [...?before?.items, ...page.items], nextCursor: page.nextCursor, total: page.total);
}, retry: (count, error) => null);

/// The name of a place by its code, in the reader's language; empty when the list has it no longer.
final FutureProviderFamily<String, String> placeNameProvider = FutureProvider.autoDispose.family<String, String>((ref, code) async {
  final page = await ref.watch(apiProvider).get('/places', language: ref.watch(languageProvider).name, query: {'value': code}, read: OptionsPageDto.read);
  return page.items.firstOrNull?.label ?? '';
}, retry: (count, error) => null);
