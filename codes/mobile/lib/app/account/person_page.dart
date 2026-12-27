import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/account/person_parts.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/person_draft.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/kit/ask_sheet.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/clock.dart';
import 'package:pathya/state/family.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/session.dart';

/// All a plan is made from, for one of the family: a new one, or [person] to be changed. Nothing is saved before the key at the end is pressed,
/// and whoever leaves with something changed is asked first.
class PersonPage extends ConsumerStatefulWidget {
  const PersonPage({this.person, super.key});

  final PersonDto? person;

  @override
  ConsumerState<PersonPage> createState() => _PersonPageState();
}

class _PersonPageState extends ConsumerState<PersonPage> {
  late final _draft = PersonDraft.of(widget.person, isBangla: ref.read(languageProvider).isBangla);
  late final String _saved = _draft.mark;
  Map<String, String> _wrong = const {};
  bool _isBusy = false;

  bool get _isChanged => _draft.mark != _saved;

  Future<void> _save() async {
    if (_isBusy) return;
    final translate = ref.read(translateProvider);
    final faults = _draft.faults(thisYear: ref.read(minuteProvider).year);
    setState(() {
      _wrong = faults.map((field, word) => MapEntry(field, translate(word)));
      _isBusy = faults.isEmpty;
    });
    if (faults.isEmpty) await _do(() => ref.read(savePersonProvider)(_draft.body, id: widget.person?.id.toInt()));
  }

  Future<void> _delete(PersonDto person) async {
    if (_isBusy) return;
    final translate = ref.read(translateProvider);
    final isSure = await askFirst(
      context,
      title: translate('app.account.deleteOne', {'name': person.name}),
      body: translate('app.account.deleteOneBody'),
      yes: translate('account.delete'),
      no: translate('ask.cancel'),
    );
    if (!isSure || !mounted) return;
    setState(() => _isBusy = true);
    await _do(() => ref.read(deletePersonProvider)(person.id.toInt()));
  }

  Future<void> _do(Future<void> Function() act) async {
    try {
      await act();
      if (mounted) Navigator.of(context).pop();
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _wrong = _said(error);
        _isBusy = false;
      });
    }
  }

  Map<String, String> _said(Exception error) {
    final translate = ref.read(translateProvider);
    return switch (error) {
      ApiError(:final fields) when fields.isNotEmpty => fields,
      ApiError(status: 402) => {
        '': translate('app.account.full', {'n': ref.read(sessionProvider)?.most(FeatureKey.profiles) ?? 1}),
      },
      _ => {'': translate('account.saveFailed')},
    };
  }

  Future<void> _leave() async {
    if (_isBusy) return;
    final translate = ref.read(translateProvider);
    final isSure = await askFirst(
      context,
      title: translate('account.leaveTitle'),
      body: translate('account.leaveBody'),
      yes: translate('account.leaveAction'),
      no: translate('ask.cancel'),
    );
    if (isSure && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final translate = ref.watch(translateProvider);
    final person = widget.person;
    return PopScope(
      canPop: !_isChanged && !_isBusy,
      onPopInvokedWithResult: (hasLeft, _) {
        if (!hasLeft) unawaited(_leave());
      },
      child: SubPage(
        title: person?.name ?? translate('account.addPerson'),
        slivers: [
          if (_draft.isBeyondUs)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Said(glyph: Glyphs.news, words: translate('app.tooOld.title')),
            )
          else
            SliverList.list(
              children: [
                PersonParts(draft: _draft, wrong: _wrong, onChanged: () => setState(() {})),
                _end(person),
              ],
            ),
        ],
      ),
    );
  }

  Widget _end(PersonDto? person) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.md,
        children: [
          // said here as well: the field itself may be far up the page
          if (_wrong.isNotEmpty)
            Semantics(
              liveRegion: true,
              child: Text(_wrong.values.toSet().join(' '), style: look.small.copyWith(color: look.palette.avoidInk)),
            ),
          WordKey(words: translate('account.save'), glyph: Glyphs.tick, isBusy: _isBusy, isWide: true, onPressed: _save),
          if (person != null && person.relation != Kinship.me)
            WordKey(
              words: translate('account.delete'),
              glyph: Glyphs.remove,
              kind: KeyKind.grave,
              isBusy: _isBusy,
              isWide: true,
              onPressed: () => _delete(person),
            ),
          Text(translate('disclaimer'), style: look.small.copyWith(color: look.palette.mutedForeground)),
        ],
      ),
    );
  }
}
