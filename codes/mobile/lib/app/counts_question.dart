import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pathya/app/page_frame.dart';
import 'package:pathya/kit/ask_sheet.dart';
import 'package:pathya/kit/toggle.dart';
import 'package:pathya/state/counts_answer.dart';
import 'package:pathya/state/preferences.dart';

/// The question whether the counts may be passed on, on a sheet. Put away without an answer it is a no: nobody is asked twice.
Future<void> askAboutCounts(BuildContext context, WidgetRef ref) async {
  final translate = ref.read(translateProvider);
  final keeper = ref.read(countsAnswerProvider.notifier);
  final service = ref.read(countsAnswerProvider).service;
  final isYes = await askFirst(
    context,
    title: translate('counts.title'),
    body: translate('counts.ask', {'service': service}),
    yes: translate('counts.yes'),
    no: translate('counts.no'),
  );
  keeper.answer(isYes: isYes);
}

/// The answer among the settings, to be changed at any time. It takes no room while the server passes nothing on.
class CountsSwitch extends ConsumerWidget {
  const CountsSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final answer = ref.watch(countsAnswerProvider);
    if (answer.service.isEmpty) return const SizedBox.shrink();
    final translate = ref.watch(translateProvider);
    return Pane(
      child: Toggle(
        name: translate(answer.isPassedOn ? 'counts.isOn' : 'counts.isOff', {'service': answer.service}),
        note: translate('counts.ask', {'service': answer.service}),
        isOn: answer.isPassedOn,
        onChanged: (isYes) => ref.read(countsAnswerProvider.notifier).answer(isYes: isYes),
      ),
    );
  }
}
