import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/account/account_page.dart';
import 'package:pathya/app/account/sign_in_page.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/kit/glyph.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/press.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/session.dart';

/// The way to one's account from every tab: the first letter of the name on a round sign at the end of the top bar, or a person for a visitor.
class MeDrop extends ConsumerWidget {
  const MeDrop({super.key});

  static const double _side = 34;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = Look.of(context);
    final name = ref.watch(sessionProvider.select((session) => session?.me.name.trim()));
    final isIn = name != null;
    return Press(
      label: ref.watch(translateProvider)(isIn ? 'auth.account' : 'auth.signIn'),
      onPressed: () => openPage(context, isIn ? const AccountPage() : const SignInPage()),
      child: SizedBox.square(
        dimension: fingerOf(context),
        child: Center(
          child: SizedBox.square(
            dimension: _side,
            child: DecoratedBox(
              decoration: BoxDecoration(color: look.palette.primarySoft, shape: BoxShape.circle),
              child: Center(
                child: name == null || name.isEmpty
                    ? Glyph(Glyphs.person, size: 19, color: look.palette.primary)
                    : ExcludeSemantics(
                        child: Text(
                          name.characters.first.toUpperCase(),
                          textScaler: TextScaler.noScaling,
                          style: look.strong.copyWith(color: look.palette.primary),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
