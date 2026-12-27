import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where somebody stands with a dish: the step, and which ingredients are in the pot.
typedef CookPlace = ({int step, Set<int> ready});

/// Kept as long as the app runs, by the recipe's slug: a look at another page in the middle of a dish does not lead back to the start.
class Cooking extends Notifier<CookPlace> {
  Cooking(this.slug);

  final String slug;

  @override
  CookPlace build() => (step: 0, ready: const {});

  void turnTo(int step) => state = (step: step, ready: state.ready);

  void tick(int ingredient) {
    final ready = state.ready;
    state = (step: state.step, ready: ready.contains(ingredient) ? ready.difference({ingredient}) : {...ready, ingredient});
  }
}

final cookingProvider = NotifierProvider.family<Cooking, CookPlace, String>(Cooking.new);

/// For how many a dish is cooked, by the recipe's slug; null as the recipe says. The server counts the amounts.
class PeopleAtTable extends Notifier<int?> {
  PeopleAtTable(this.slug);

  final String slug;

  @override
  int? build() => null;

  void set(int? people) => state = people;
}

final peopleAtTableProvider = NotifierProvider.family<PeopleAtTable, int?, String>(PeopleAtTable.new);
