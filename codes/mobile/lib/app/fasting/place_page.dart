import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/fasting.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/kit/field.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/ink.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/fasting.dart';
import 'package:pathya/state/places.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/shelf.dart';

/// Every district of Bangladesh and the cities of the world, found by typing. The phone is never asked where it is.
class PlacePage extends ConsumerStatefulWidget {
  const PlacePage({this.chosen, this.onChosen, super.key});

  /// given together by a form: the place it holds, and what it does with another one; without them the place is the one of the fasting times
  final String? chosen;
  final Future<void> Function(String place)? onChosen;

  @override
  ConsumerState<PlacePage> createState() => _PlacePageState();
}

class _PlacePageState extends ConsumerState<PlacePage> {
  final _typed = TextEditingController();
  String _words = '';
  int _pages = 1;
  Timer? _pause;
  bool _isSaving = false;
  bool _hasFailed = false;

  @override
  void dispose() {
    _pause?.cancel();
    _typed.dispose();
    super.dispose();
  }

  void _onTyped(String words) {
    _pause?.cancel();
    void search() => setState(() {
      _words = words.trim();
      _pages = 1;
    });
    if (words.isEmpty) return search();
    _pause = Timer(const Duration(milliseconds: 280), search);
  }

  Future<void> _choose(String place) async {
    if (_isSaving) return;
    setState(() {
      _isSaving = true;
      _hasFailed = false;
    });
    try {
      await (widget.onChosen ?? _saveFasting)(place);
      if (mounted) Navigator.of(context).pop();
    } on Exception {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _hasFailed = true;
        });
      }
    }
  }

  Future<void> _saveFasting(String place) async => ref.read(saveFastingProvider)(withPlace(await ref.read(fastingChoiceProvider.future), place));

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final chosen = widget.onChosen == null ? ref.watch(fastingChoiceProvider).shown?.place : widget.chosen;
    final asked = placesProvider((words: _words, pages: _pages));
    final found = ref.watch(asked);
    final places = found.shown;
    return SubPage(
      title: translate('places.label'),
      note: translate('places.hint'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.sm),
          sliver: SliverToBoxAdapter(
            child: Field(
              controller: _typed,
              hint: translate('fastTimes.pick'),
              glyph: Glyphs.search,
              error: _hasFailed ? translate('fastYear.saveFailed') : '',
              clearLabel: translate('list.clearSearch'),
              onChanged: _onTyped,
            ),
          ),
        ),
        if (places == null && found.isLoading)
          SliverToBoxAdapter(
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height,
              child: Bones(shapes: _rows, label: translate('common.loading')),
            ),
          )
        else if (places == null)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Failed(error: found.error, onRetry: () => ref.invalidate(asked)),
          )
        else if (places.items.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Said(glyph: Glyphs.nothing, words: translate('spotlight.none')),
          )
        else
          SliverList.separated(
            itemCount: places.items.length,
            separatorBuilder: (_, _) => const Hairline(indent: Space.lg),
            itemBuilder: (_, index) =>
                _PlaceRow(place: places.items[index], isChosen: places.items[index].value == chosen, onPressed: () => _choose(places.items[index].value)),
          ),
        if (places != null && places.nextCursor != null)
          SliverPadding(
            padding: const EdgeInsets.all(Space.lg),
            sliver: SliverToBoxAdapter(
              child: WordKey(
                words: translate('common.more', {'n': places.total - places.items.length}),
                kind: KeyKind.soft,
                isBusy: found.isLoading,
                onPressed: () => setState(() => _pages += 1),
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.all(Space.lg),
          sliver: SliverToBoxAdapter(
            child: Text(translate('places.credit'), style: look.small.copyWith(color: look.palette.mutedForeground)),
          ),
        ),
      ],
    );
  }

  static Iterable<RRect> _rows(Size size) sync* {
    for (var top = 12.0; top < size.height; top += 62) {
      yield bone(Space.lg, top, size.width * 0.36, 15, Corner.sm);
      yield bone(Space.lg, top + 24, size.width * 0.24, 11, Corner.sm);
    }
  }
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({required this.place, required this.isChosen, required this.onPressed});

  final OptionDto place;
  final bool isChosen;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Press(
      ink: InkRoom.row,
      onPressed: onPressed,
      isSelected: isChosen,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(place.label, style: look.strong),
                  if (place.hint case final String hint) Text(hint, style: look.small.copyWith(color: look.palette.mutedForeground)),
                ],
              ),
            ),
            if (isChosen) Glyph(Glyphs.tick, size: 20, color: look.palette.primary),
          ],
        ),
      ),
    );
  }
}
