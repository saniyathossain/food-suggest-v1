import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/account/about_you_page.dart';
import 'package:pathya/app/account/sign_in_page.dart';
import 'package:pathya/app/medicines/add_medicine_page.dart';
import 'package:pathya/app/medicines/daily_pane.dart';
import 'package:pathya/app/medicines/day_parts.dart';
import 'package:pathya/app/medicines/findings.dart';
import 'package:pathya/app/medicines/kept_medicines.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/said.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/bones.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/picks.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/medicines.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/shelf.dart';

/// A person's own medicines over the day. For a visitor, or on a plan without it, it says what it is for and how to get it.
class MinePart extends ConsumerWidget {
  const MinePart({this.preset, super.key});

  final GenericBriefDto? preset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    if (ref.watch(sessionProvider.select((session) => session == null))) {
      return _alone(_Invitation(lead: translate('library.outLead'), action: translate('auth.signIn'), onAction: () => openPage(context, const SignInPage())));
    }
    if (!ref.watch(mayKeepMedicinesProvider)) {
      return _alone(_Invitation(lead: '${translate('tiers.limitedMedicines')} ${translate('tiers.ask')}'));
    }
    final found = ref.watch(peopleProvider);
    final people = found.shown;
    if (people == null) {
      return SliverToBoxAdapter(
        child: found.isLoading ? const _Shape() : Failed(error: found.error, onRetry: () => ref.invalidate(peopleProvider)),
      );
    }
    if (people.isEmpty) {
      return _alone(
        _Invitation(lead: translate('library.outLead'), action: translate('dash.finishButton'), onAction: () => openPage(context, const AboutYouPage())),
      );
    }
    final chosen = ref.watch(chosenPersonProvider);
    final person = people.where((one) => one.id == chosen).firstOrNull ?? people.first;
    return SliverList.list(
      children: [
        if (people.length > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.md),
            child: Picks(
              options: {for (final one in people) one.id.toInt(): one.name},
              chosen: {person.id.toInt()},
              onPressed: ref.read(chosenPersonProvider.notifier).choose,
            ),
          ),
        if (preset case final GenericBriefDto medicine) _Preset(person: person.id.toInt(), medicine: medicine),
        _OfOne(key: ValueKey(person.id), person: person.id.toInt()),
      ],
    );
  }
}

/// Whoever keeps no medicines here can still be reminded: that needs no account.
Widget _alone(Widget invitation) => SliverList.list(children: [invitation, const DailyPane()]);

class _Invitation extends ConsumerWidget {
  const _Invitation({required this.lead, this.action = '', this.onAction});

  final String lead;
  final String action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Pane(
    title: ref.watch(translateProvider)('library.outTitle'),
    glyph: Glyphs.pill,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Space.lg,
      children: [
        Text(lead, style: Look.of(context).body),
        if (onAction != null) WordKey(words: action, onPressed: onAction!),
      ],
    ),
  );
}

/// The medicine somebody came with from its page, one press from being written down.
class _Preset extends ConsumerWidget {
  const _Preset({required this.person, required this.medicine});

  final int person;
  final GenericBriefDto medicine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isThere = ref.watch(myMedicinesProvider(person).select((mine) => mine.value?.day.any((part) => part.medicines.any(_isIt)) ?? false));
    if (isThere) return const SizedBox.shrink();
    return Pane(
      title: medicine.name,
      lead: medicine.group,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: WordKey(
          words: ref.watch(translateProvider)('meds.add'),
          glyph: Glyphs.add,
          kind: KeyKind.soft,
          onPressed: () => openPage(context, AddMedicinePage(person: person, preset: medicine)),
        ),
      ),
    );
  }

  bool _isIt(ProfileMedicineDto kept) => kept.generic?.slug == medicine.slug;
}

class _OfOne extends ConsumerWidget {
  const _OfOne({required this.person, super.key});

  final int person;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asked = myMedicinesProvider(person);
    final found = ref.watch(asked);
    final mine = found.shown;
    if (mine == null) return found.isLoading ? const _Shape() : Failed(error: found.error, onRetry: () => ref.invalidate(asked));
    void add() => openPage(context, AddMedicinePage(person: person));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (mine.taking == 0) _None(onAdd: add) else _Day(mine: mine, onAdd: add),
        // before the findings, which can be many
        const DailyPane(),
        if (mine.taking > 0) _Watch(report: mine.checks),
        KeptMedicines(person: person, mine: mine),
      ],
    );
  }
}

class _None extends ConsumerWidget {
  const _None({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    return Pane(
      title: translate('library.emptyMine'),
      glyph: Glyphs.pill,
      lead: translate('library.emptyMineLead'),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: WordKey(words: translate('meds.add'), glyph: Glyphs.add, onPressed: onAdd),
      ),
    );
  }
}

class _Day extends ConsumerWidget {
  const _Day({required this.mine, required this.onAdd});

  final MyMedicinesDto mine;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    return Pane(
      title: translate('library.mineTitle'),
      glyph: Glyphs.pill,
      lead: translate('library.taking', {'n': mine.taking}),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.md,
        children: [
          DayParts(day: mine.day),
          if (mine.noTime.isNotEmpty) ...[
            Text(translate('library.noTime'), style: look.small.copyWith(color: look.palette.mutedForeground)),
            for (final medicine in mine.noTime) Taken(medicine),
          ],
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: WordKey(words: translate('meds.add'), glyph: Glyphs.add, onPressed: onAdd),
          ),
        ],
      ),
    );
  }
}

/// What to watch between them and with food. Nothing recorded is told as just that.
class _Watch extends ConsumerWidget {
  const _Watch({required this.report});

  final MedicationReportDto report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final MedicationReportDto(:drugs, :foods) = report;
    final hasSome = drugs.isNotEmpty || foods.isNotEmpty;
    return Pane(
      title: translate('library.watch'),
      glyph: Glyphs.show,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.lg,
        children: [
          SignedWords(glyph: Glyphs.info, words: translate(hasSome ? 'meds.checksLead' : 'library.checkNoneLead')),
          if (hasSome) Findings(drugs: drugs, foods: foods),
        ],
      ),
    );
  }
}

class _Shape extends ConsumerWidget {
  const _Shape();

  @override
  Widget build(BuildContext context, WidgetRef ref) => SizedBox(
    height: 640,
    child: Bones(shapes: _shapes, label: ref.watch(translateProvider)('common.loading')),
  );

  static Iterable<RRect> _shapes(Size size) sync* {
    yield bone(Space.lg, 0, size.width - Space.lg * 2, 380, Corner.pane);
    yield bone(Space.lg, 392, size.width - Space.lg * 2, 230, Corner.pane);
  }
}
