import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathya/state/phone.dart';
import 'package:pathya/state/settings.dart';

/// May the counts be passed on? [service] is empty while there is nothing to ask; no answer means no.
class CountsAnswer {
  const CountsAnswer({this.service = '', this.isYes});

  final String service;

  /// null until somebody answered
  final bool? isYes;

  bool get isPassedOn => service.isNotEmpty && (isYes ?? false);
}

/// The answer stays on this phone and holds for the service it was given for: another one is asked about anew.
class CountsAnswerKeeper extends Notifier<CountsAnswer> {
  static const _name = 'counts';

  static String _kept(String service, {required bool isYes}) => '${isYes ? 'yes' : 'no'} $service';

  @override
  CountsAnswer build() {
    final service = ref.watch(settingsProvider.select((settings) => settings.passesTo));
    if (service.isEmpty) return const CountsAnswer();
    final kept = ref.watch(phoneProvider).notes[_name];
    return CountsAnswer(
      service: service,
      isYes: switch (kept) {
        _ when kept == _kept(service, isYes: true) => true,
        _ when kept == _kept(service, isYes: false) => false,
        _ => null,
      },
    );
  }

  void answer({required bool isYes}) {
    ref.read(phoneProvider).notes[_name] = _kept(state.service, isYes: isYes);
    state = CountsAnswer(service: state.service, isYes: isYes);
  }
}

final countsAnswerProvider = NotifierProvider<CountsAnswerKeeper, CountsAnswer>(CountsAnswerKeeper.new);
