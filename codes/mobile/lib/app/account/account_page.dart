import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/account/delete_page.dart';
import 'package:pathya/app/account/devices_pane.dart';
import 'package:pathya/app/account/lock_pane.dart';
import 'package:pathya/app/account/person_page.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/app/way_row.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/line.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/devices.dart';
import 'package:pathya/state/mine.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/session.dart';
import 'package:pathya/state/shelf.dart';

/// The account: whose details are in it, the lock before it, where it is open, and the way to delete it.
class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final me = ref.watch(sessionProvider.select((session) => session?.me));
    final look = Look.of(context);
    final most = ref.watch(sessionProvider.select((session) => session?.most(FeatureKey.profiles)));
    final people = ref.watch(peopleProvider).shown ?? const <PersonDto>[];
    return SubPage(
      screen: AppScreen.account,
      title: translate('auth.account'),
      note: me?.email ?? '',
      onRefresh: () => Future.wait([ref.read(shelfProvider).afresh(() => ref.refresh(peopleProvider.future)), ref.refresh(devicesProvider.future)]),
      slivers: [
        SliverList.list(
          children: [
            if (people.isNotEmpty)
              Pane(
                title: translate('account.family'),
                glyph: Glyphs.family,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (at, person) in people.indexed) ...[
                      if (at > 0) const Hairline(),
                      WayRow(
                        glyph: Glyphs.person,
                        name: person.name,
                        note: [translate('account.relation.${person.relation.wire}'), for (final row in person.conditions) row.condition.name].join(' · '),
                        onPressed: () => openPage(context, PersonPage(person: person)),
                      ),
                    ],
                    const Hairline(),
                    if (most == null || people.length < most)
                      WayRow(glyph: Glyphs.add, name: translate('account.addPerson'), onPressed: () => openPage(context, const PersonPage()))
                    else
                      Padding(
                        padding: const EdgeInsets.only(top: Space.md),
                        child: Text(translate('app.account.full', {'n': most}), style: look.small.copyWith(color: look.palette.mutedForeground)),
                      ),
                  ],
                ),
              ),
            const LockPane(),
            const DevicesPane(),
            Pane(
              child: WayRow(glyph: Glyphs.remove, name: translate('app.account.delete'), onPressed: () => openPage(context, const DeletePage())),
            ),
          ],
        ),
      ],
    );
  }
}
