import 'package:pathya/generated/dtos.dart';

/// What the page of suhoor and iftar shows of the calendar. Every moment comes from the server with its own offset, so it stays right on a phone set
/// to another part of the world.

typedef FastTime = ({bool isSuhoor, DateTime at, String time});

DateTime? _at(String? written) => written == null ? null : DateTime.tryParse(written);

/// The end of suhoor or the iftar that comes next.
FastTime? nextTime(List<CalendarDayDto> days, DateTime now) {
  for (final day in days) {
    final times = day.times;
    if (times == null) continue;
    if (_at(times.sehriAt) case final DateTime at when at.isAfter(now)) return (isSuhoor: true, at: at, time: times.sehriEnds);
    if (_at(times.iftarAt) case final DateTime at when at.isAfter(now)) return (isSuhoor: false, at: at, time: times.iftar);
  }
  return null;
}

/// The days that are not over: an answer kept from earlier begins in the past.
List<CalendarDayDto> daysAhead(List<CalendarDayDto> days, DateTime now, String today) => [
  for (final day in days)
    if (_at(day.times?.iftarAt)?.isAfter(now) ?? day.day.compareTo(today) >= 0) day,
];

/// The fasts of Ramadan and the ones this person keeps.
Set<String> fastsOf(FastCalendarDto calendar, Iterable<String> kept) => {
  for (final fast in calendar.fasts)
    if (fast.stance == FastStance.obligatory) fast.slug,
  ...kept,
};

bool isKept(CalendarDayDto day, Set<String> fasts) => day.fasts.any(fasts.contains);

/// The same place and rules, with other fasts.
FastingChoiceInputDto withFasts(FastingChoiceDto choice, List<String> fasts) =>
    FastingChoiceInputDto(place: choice.place, method: choice.method, night: choice.night, madhab: choice.madhab, fasts: fasts);

/// Another place follows the rules of its own country, until somebody says otherwise.
FastingChoiceInputDto withPlace(FastingChoiceDto choice, String place) => FastingChoiceInputDto(place: place, madhab: choice.madhab, fasts: choice.fasts);
