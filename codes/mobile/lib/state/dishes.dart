import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/domain/dish.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/shared/made_up.dart';
import 'package:pathya/shared/reading.dart';
import 'package:pathya/state/counter.dart';
import 'package:pathya/state/phone.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/server.dart';

/// The dishes somebody puts together, on this phone only. What is changed is kept at once.
class DishKeeper extends Notifier<DishShelf> {
  static const _name = 'dishes';

  static Dish _blank() => Dish(id: madeUpName());

  @override
  DishShelf build() {
    final kept = ref.watch(phoneProvider).notes[_name];
    try {
      return kept == null ? DishShelf(open: _blank()) : DishShelf.read(jsonDecode(kept), _name);
    } on ShapeError {
      return DishShelf(open: _blank());
    }
  }

  void _keep(DishShelf shelf) {
    state = shelf;
    ref.read(phoneProvider).notes[_name] = jsonEncode(shelf);
  }

  void change(Dish Function(Dish open) change) => _keep(state.changed(change(state.open)));

  void open(Dish dish) => _keep(state.opened(dish));

  /// A dish made elsewhere goes on the shelf and is the open one.
  void add(Dish Function(String id) made) => _keep(state.opened(made(madeUpName())));

  void startNew() => _keep(state.opened(_blank()));

  /// Takes the open one away; the last one before it opens.
  void remove() {
    final others = state.others;
    _keep(DishShelf(open: others.firstOrNull ?? _blank(), others: others.skip(1).toList()));
  }
}

final dishesProvider = NotifierProvider<DishKeeper, DishShelf>(DishKeeper.new);

const _rest = Duration(milliseconds: 220);

/// What the open dish comes to, counted by the server when the finger rests. The last figures of the same dish stay on show meanwhile.
final dishFiguresProvider = FutureProvider.autoDispose.family<DishFiguresDto?, String>((ref, id) async {
  final asked = ref.watch(dishesProvider.select((shelf) => shelf.open.id == id && shelf.open.parts.isNotEmpty ? jsonEncode(shelf.open.ask) : null));
  if (asked == null) return null;
  final language = ref.watch(languageProvider);
  final api = ref.watch(apiProvider);
  await Future<void>.delayed(_rest);
  // overtaken by a newer question: nobody waits for this one
  if (!ref.mounted) return null;
  final figures = await api.send(
    'POST',
    '/recipes/figures',
    language: language.name,
    body: jsonDecode(asked) as Map<String, Object?>,
    read: DishFiguresDto.read,
  );
  if (ref.mounted) ref.read(counterProvider).noteOnce(AppEventKind.dishCounted, id);
  return figures;
}, retry: (count, error) => null);
