import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/account/about_you_page.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/forms.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/kit/choices.dart';
import 'package:pathya/kit/field.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/guard.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/session.dart';

/// Sign in, or make an account. What is wrong stands under its own field.
class SignInPage extends ConsumerStatefulWidget {
  const SignInPage({super.key});

  @override
  ConsumerState<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends ConsumerState<SignInPage> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isNew = false;
  bool _isBusy = false;

  /// what is wrong, by field; under '' what belongs to none
  Map<String, String> _wrong = const {};

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Map<String, String> _faults() {
    final translate = ref.read(translateProvider);
    final found = {if (_isNew) 'name': nameFault(_name.text), 'email': emailFault(_email.text), 'password': passwordFault(_password.text, isNew: _isNew)};
    return {
      for (final MapEntry(key: field, value: word) in found.entries)
        if (word != null) field: translate(word),
    };
  }

  Future<void> _send() async {
    if (_isBusy) return;
    final faults = _faults();
    setState(() {
      _wrong = faults;
      _isBusy = faults.isEmpty;
    });
    if (faults.isNotEmpty) return;
    final keeper = ref.read(sessionProvider.notifier);
    final email = _email.text.trim();
    try {
      await (_isNew ? keeper.register(name: _name.text.trim(), email: email, password: _password.text) : keeper.signIn(email: email, password: _password.text));
      if (!mounted) return;
      TextInput.finishAutofillContext();
      final pages = Navigator.of(context);
      if (!_isNew) return pages.pop();
      await pages.pushReplacement(MaterialPageRoute<void>(builder: (_) => const AboutYouPage()));
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _wrong = _refused(error);
        _isBusy = false;
      });
    }
  }

  Map<String, String> _refused(Exception error) {
    final translate = ref.read(translateProvider);
    if (error is! ApiError) return {'': translate('auth.failed')};
    // the server names the field and says why, in the reader's language
    if (error.fields.isNotEmpty) return error.fields;
    return {'': translate(error.status == 429 ? 'auth.tooMany' : 'auth.failed')};
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    final general = _wrong[''] ?? '';
    final isClosed = ref.watch(isClosedProvider);
    return SubPage(
      screen: AppScreen.signIn,
      title: translate(_isNew ? 'auth.signUp' : 'auth.signIn'),
      note: isClosed ? translate('app.rooted.closed') : translate(_isNew ? 'auth.signUpLead' : 'auth.signInLead'),
      slivers: [
        if (!isClosed)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Space.lg),
            sliver: SliverToBoxAdapter(
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: Space.lg,
                  children: [
                    Choices(
                      options: {false: translate('auth.signIn'), true: translate('auth.signUp')},
                      chosen: _isNew,
                      onChosen: (isNew) => setState(() {
                        _isNew = isNew;
                        _wrong = const {};
                      }),
                    ),
                    if (_isNew)
                      Field(
                        controller: _name,
                        label: translate('auth.name'),
                        error: _wrong['name'] ?? '',
                        action: TextInputAction.next,
                        autofill: const [AutofillHints.name],
                      ),
                    Field(
                      controller: _email,
                      label: translate('auth.email'),
                      error: _wrong['email'] ?? '',
                      keyboard: TextInputType.emailAddress,
                      action: TextInputAction.next,
                      autofill: const [AutofillHints.username, AutofillHints.email],
                    ),
                    Field(
                      controller: _password,
                      label: _isNew ? '${translate('auth.password')} · ${translate('auth.passwordHint')}' : translate('auth.password'),
                      error: _wrong['password'] ?? '',
                      action: TextInputAction.done,
                      autofill: [if (_isNew) AutofillHints.newPassword else AutofillHints.password],
                      secret: (show: translate('app.showPassword'), hide: translate('app.hidePassword')),
                      onDone: (_) => _send(),
                    ),
                    if (general.isNotEmpty)
                      Semantics(
                        liveRegion: true,
                        child: Text(general, style: look.small.copyWith(color: look.palette.avoidInk)),
                      ),
                    WordKey(words: translate(_isNew ? 'auth.signUp' : 'auth.signIn'), isBusy: _isBusy, isWide: true, onPressed: _send),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
