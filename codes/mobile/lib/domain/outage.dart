import 'package:pathya/domain/words.dart';

/// No answer from the server: since when, how often it was asked again, and when the next try is due.
class Outage {
  const Outage({required this.since, required this.until, required this.pause, this.tries = 0, this.isAsking = false, this.hasNetwork = true});

  final DateTime since;

  /// the moment of the next try, [pause] after the last one
  final DateTime until;
  final Duration pause;
  final int tries;
  final bool isAsking;

  /// this phone has a network; without one the server cannot be blamed
  final bool hasNetwork;

  Outage copyWith({DateTime? until, Duration? pause, int? tries, bool? isAsking, bool? hasNetwork}) => Outage(
    since: since,
    until: until ?? this.until,
    pause: pause ?? this.pause,
    tries: tries ?? this.tries,
    isAsking: isAsking ?? this.isAsking,
    hasNetwork: hasNetwork ?? this.hasNetwork,
  );
}

/// The wait before the next try: twice as long each time, up to 40 seconds.
Duration pauseAfter(int tries) => Duration(seconds: 5 << tries.clamp(0, 3));

/// How long something has lasted, in the reader's words: "12s", "3m 5s", "1h 20m".
String lasted(Duration time, Translate translate) {
  final seconds = time.isNegative ? 0 : time.inSeconds;
  if (seconds < 60) return translate('kit.time.s', {'0': seconds});
  if (seconds < 3600) return translate('kit.time.ms', {'0': seconds ~/ 60, '1': seconds % 60});
  return translate('kit.time.hm', {'0': seconds ~/ 3600, '1': seconds % 3600 ~/ 60});
}
