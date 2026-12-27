import 'package:pathya/generated/dtos.dart';

/// The settings the server may change without a new build, checked: a value outside its bounds is dropped and the built-in one stays. Nothing here
/// can loosen a rule of the build.
class Settings {
  const Settings({
    this.leastVersion = '',
    this.newestVersion = '',
    this.timeout = const Duration(seconds: 15),
    this.hasGraphs = true,
    this.hasTreatDay = true,
    this.hasReminders = true,
    this.notice = '',
    this.lockAfter = const Duration(minutes: 5),
    this.rooted = RootedPolicy.warn,
    this.counting = const Counting(),
    this.passesTo = '',
  });

  factory Settings.from(AppConfigDto said) {
    const usual = Settings();
    final wait = said.requestTimeoutMs;
    return Settings(
      leastVersion: _version.hasMatch(said.minVersion) ? said.minVersion : '',
      newestVersion: _version.hasMatch(said.latestVersion) ? said.latestVersion : '',
      timeout: wait >= 3000 && wait <= 60000 ? Duration(milliseconds: wait.round()) : usual.timeout,
      hasGraphs: said.features.graphs,
      hasTreatDay: said.features.treatDay,
      hasReminders: said.features.fastingReminders,
      notice: said.notice?.trim() ?? '',
      // sooner than what is built in, never later
      lockAfter: Duration(minutes: _within(said.security.lockAfterMinutes, 0, usual.lockAfter.inMinutes) ?? usual.lockAfter.inMinutes),
      rooted: said.security.rooted == RootedPolicy.unknown ? usual.rooted : said.security.rooted,
      counting: Counting.from(said.counting),
      passesTo: said.passesTo?.trim() ?? '',
    );
  }

  /// an app older than this only says that it must be updated
  final String leastVersion;
  final String newestVersion;
  final Duration timeout;
  final bool hasGraphs;
  final bool hasTreatDay;

  /// reminders of suhoor and iftar may be set
  final bool hasReminders;

  /// one line for everybody, or empty
  final String notice;

  /// how long somebody who locked the app may be away before it asks for them again
  final Duration lockAfter;

  /// what the app does on a phone whose protection was taken off
  final RootedPolicy rooted;
  final Counting counting;

  /// the service the server passes counts on to, or empty; nothing is passed on without a yes
  final String passesTo;
}

int? _within(num number, int least, int most) => number >= least && number <= most ? number.round() : null;

/// Whether the server counts what the app does, and how the app hands it over.
class Counting {
  const Counting({this.isOn = false, this.hasScreens = false, this.batch = 20, this.every = const Duration(minutes: 2), this.keep = 300});

  factory Counting.from(AppCountingDto said) {
    const usual = Counting();
    return Counting(
      isOn: said.isOn,
      hasScreens: said.screens,
      batch: _within(said.batch, 1, 50) ?? usual.batch,
      every: Duration(seconds: _within(said.everySeconds, 10, 3600) ?? usual.every.inSeconds),
      keep: _within(said.keep, 1, 1000) ?? usual.keep,
    );
  }

  final bool isOn;

  /// which kind of page is opened counts too
  final bool hasScreens;
  final int batch;
  final Duration every;

  /// so much is held while it cannot be sent, and no more
  final int keep;
}

final _version = RegExp(r'^\d{1,4}\.\d{1,4}\.\d{1,4}$');

/// Whether version [one] came before [other]. Anything that is no version is never older.
bool isOlder(String one, String other) {
  if (!_version.hasMatch(one) || !_version.hasMatch(other)) return false;
  final [ones, others] = [
    for (final version in [one, other]) version.split('.').map(int.parse).toList(),
  ];
  for (var at = 0; at < 3; at += 1) {
    if (ones[at] != others[at]) return ones[at] < others[at];
  }
  return false;
}
