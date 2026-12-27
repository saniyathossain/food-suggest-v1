import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/sub_page.dart';
import 'package:pathya/domain/forms.dart';
import 'package:pathya/generated/icons.dart';
import 'package:pathya/infra/api.dart';
import 'package:pathya/kit/ask_sheet.dart';
import 'package:pathya/kit/field.dart';
import 'package:pathya/kit/look.dart';
import 'package:pathya/kit/word_key.dart';
import 'package:pathya/shared/tokens.dart';
import 'package:pathya/state/preferences.dart';
import 'package:pathya/state/session.dart';

/// Deletes the account for good: what goes, the password, and one more question before it.
class DeletePage extends ConsumerStatefulWidget {
  const DeletePage({super.key});

  @override
  ConsumerState<DeletePage> createState() => _DeletePageState();
}

class _DeletePageState extends ConsumerState<DeletePage> {
  final _password = TextEditingController();
  bool _isBusy = false;
  String _wrong = '';

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_isBusy) return;
    final translate = ref.read(translateProvider);
    final fault = passwordFault(_password.text, isNew: false);
    setState(() => _wrong = fault == null ? '' : translate(fault));
    if (fault != null) return;
    final isSure = await askFirst(
      context,
      title: translate('app.account.deleteAsk'),
      body: '${translate('app.account.deleteLead')} ${translate('ask.cannotUndo')}',
      yes: translate('app.account.delete'),
      no: translate('ask.cancel'),
    );
    if (!isSure || !mounted) return;
    setState(() => _isBusy = true);
    final pages = Navigator.of(context);
    try {
      await ref.read(sessionProvider.notifier).deleteAccount(_password.text);
      TextInput.finishAutofillContext(shouldSave: false);
      pages.popUntil((page) => page.isFirst);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _wrong = switch (error) {
          ApiError(status: 429) => translate('auth.tooMany'),
          ApiError(:final fields) when fields.isNotEmpty => fields.values.first,
          _ => translate('auth.failed'),
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final translate = ref.watch(translateProvider);
    return SubPage(
      title: translate('app.account.delete'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Space.lg,
              children: [
                Text(translate('app.account.deleteLead'), style: look.body),
                Text(translate('ask.cannotUndo'), style: look.strong),
                Field(
                  controller: _password,
                  label: translate('app.account.deletePassword'),
                  error: _wrong,
                  action: TextInputAction.done,
                  autofill: const [AutofillHints.password],
                  secret: (show: translate('app.showPassword'), hide: translate('app.hidePassword')),
                  onDone: (_) => _delete(),
                ),
                WordKey(words: translate('app.account.delete'), glyph: Glyphs.remove, kind: KeyKind.grave, isBusy: _isBusy, isWide: true, onPressed: _delete),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
