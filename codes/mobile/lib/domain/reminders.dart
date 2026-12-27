import 'package:pathya/domain/fasting.dart';
import 'package:pathya/generated/dtos.dart';
import 'package:pathya/shared/reading.dart';

/// What somebody wants to be reminded of: how many minutes before suhoor ends (0 = not), and iftar.
class ReminderChoice {
  const ReminderChoice({this.suhoorLead = 0, this.iftar = false});

  static ReminderChoice read(Object? json, String at) {
    final map = readObject(json, at);
    final lead = readWhole(map['suhoor'], '$at.suhoor');
    return ReminderChoice(suhoorLead: leads.contains(lead) ? lead : 0, iftar: readSwitch(map['iftar'], '$at.iftar'));
  }

  final int suhoorLead;
  final bool iftar;

  bool get isOn => suhoorLead > 0 || iftar;

  Map<String, Object?> toJson() => {'suhoor': suhoorLead, 'iftar': iftar};
}

const leads = [15, 30, 45, 60];
const usualLead = 45;

/// An iPhone keeps 64 at most and drops the rest without a word; the cooking timers and the daily reminders need a few of them.
const mostReminders = 50;

/// times a day somebody may set for themself
const mostDaily = 6;

/// What the phone rings for. Each has numbers of its own, so that one sort is set without a hair of the other being touched.
enum RingKind {
  meal(0),
  timer(1000),
  daily(2000);

  const RingKind(this.first);

  final int first;

  static const _room = 1000;

  bool owns(int id) => id >= first && id < first + _room;
}

/// One message at one moment, or from then on every day, by its number among those of its sort. It says that it is time for a meal, that a timer is
/// done or that somebody set it, and never why.
typedef Ring = ({int id, DateTime at, bool isDaily, String title, String body});

typedef Reminder = ({DateTime at, bool isSuhoor, String time, String day});

/// The reminders of the days ahead on which one of [fasts] falls, the next one first.
List<Reminder> remindersOf(List<CalendarDayDto> days, Set<String> fasts, ReminderChoice choice, DateTime now) {
  final all = <Reminder>[
    for (final day in days)
      if (day.times case final DayTimesDto times when isKept(day, fasts)) ...[
        if (choice.suhoorLead > 0)
          (at: DateTime.parse(times.sehriAt).subtract(Duration(minutes: choice.suhoorLead)), isSuhoor: true, time: times.sehriEnds, day: day.day),
        if (choice.iftar) (at: DateTime.parse(times.iftarAt), isSuhoor: false, time: times.iftar, day: day.day),
      ],
  ];
  return all.where((reminder) => reminder.at.isAfter(now)).take(mostReminders).toList();
}

/// The next moment it is so many minutes past midnight.
DateTime nextAt(int minutes, DateTime now) {
  final today = DateTime(now.year, now.month, now.day, minutes ~/ 60, minutes % 60);
  return today.isAfter(now) ? today : DateTime(now.year, now.month, now.day + 1, minutes ~/ 60, minutes % 60);
}

/// The times of a day as they were kept, in order and each once.
List<int> readDaily(Object? json, String at) {
  final times = {
    for (final time in readList(json, at, readWhole))
      if (time >= 0 && time < 24 * 60) time,
  }.toList()..sort();
  return times.take(mostDaily).toList();
}
