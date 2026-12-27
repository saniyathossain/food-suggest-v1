import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/account/account_page.dart';
import 'package:pathya/app/account/leaving.dart';
import 'package:pathya/app/account/sign_in_page.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/session.dart';

/// Who is signed in on this phone, and the way in and out.
class AccountPane extends ConsumerWidget {
  const AccountPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translate = ref.watch(translateProvider);
    final me = ref.watch(sessionProvider.select((session) => session?.me));
    if (me == null) {
      return Pane(
        title: translate('auth.account'),
        glyph: Glyphs.person,
        lead: translate('auth.signInLead'),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: WordKey(words: translate('auth.signIn'), glyph: Glyphs.person, onPressed: () => openPage(context, const SignInPage())),
        ),
      );
    }
    return Pane(
      title: me.name,
      lead: me.email,
      child: Wrap(
        spacing: Space.sm,
        runSpacing: Space.sm,
        children: [
          WordKey(words: translate('auth.account'), glyph: Glyphs.person, kind: KeyKind.soft, onPressed: () => openPage(context, const AccountPage())),
          WordKey(words: translate('auth.signOut'), glyph: Glyphs.leave, kind: KeyKind.soft, onPressed: () => askToLeave(context, ref)),
        ],
      ),
    );
  }
}
