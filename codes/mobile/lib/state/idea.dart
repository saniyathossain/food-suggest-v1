import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/domain/idea.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/state/counter.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/server.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/shelf.dart';

/// "What shall I cook?": the moods, the wish, and the dish that came of it.
final moodsProvider = FutureProvider<MoodsDto>((ref) => kept(ref, '/kitchen/moods', read: MoodsDto.read), retry: (count, error) => null);

final _chance = Random();

/// The wish as long as the app runs. Whoever is signed in starts with their own conditions and allergens; each of it can be taken away.
class IdeaWisher extends Notifier<IdeaWish> {
  bool _isTouched = false;

  @override
  IdeaWish build() {
    _isTouched = false;
    // another person, another wish
    ref.watch(sessionProvider.select((session) => session?.token));
    final isIn = ref.read(sessionProvider) != null;
    if (!isIn) return const IdeaWish();
    // the profile may come after the page: it is taken over only while nothing was chosen
    ref.listen(peopleProvider, (_, people) {
      final self = people.value?.firstOrNull;
      if (self != null && !_isTouched) state = _wishOf(self);
    });
    final self = ref.read(peopleProvider).value?.firstOrNull;
    return self == null ? const IdeaWish() : _wishOf(self);
  }

  static IdeaWish _wishOf(PersonDto self) =>
      IdeaWish(conditions: {for (final row in self.conditions) row.condition.slug}, allergens: self.allergens.toSet(), isCheap: self.budget == Budget.low);

  void change(IdeaWish wish) {
    _isTouched = true;
    state = wish;
  }

  /// A new dish; [last] is the pattern of the one shown now.
  void roll({String? Function()? mood, String? last}) {
    ref.read(counterProvider).note(AppEventKind.ideaMade);
    change(state.changed(mood: mood).rolled(_chance.nextInt(1 << 32), last: last));
  }
}

final ideaWishProvider = NotifierProvider<IdeaWisher, IdeaWish>(IdeaWisher.new);

/// null while nothing is asked for, and an answer without a dish when nothing fits.
final ideaProvider = FutureProvider.autoDispose<IdeaAnswerDto?>((ref) {
  final wish = ref.watch(ideaWishProvider);
  if (!wish.isAsked) return null;
  final language = ref.watch(languageProvider);
  return ref.watch(apiProvider).send('POST', '/kitchen/idea', language: language.name, body: wish.ask.toJson(), read: IdeaAnswerDto.read);
}, retry: (count, error) => null);
