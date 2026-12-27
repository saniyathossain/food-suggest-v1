import 'package:pathya/domain/days.dart';
import 'package:pathya/domain/words.dart';

/// Days as people say them, from the names in the language files.

String monthName(Translate translate, int month) => translate('date.months').split('|')[month - 1];

/// "Dec"
String shortMonth(Translate translate, int month) => translate('season.months').split('|')[month - 1];

/// "Saturday 26 December"
String fullDay(Translate translate, String day) {
  final date = dateOf(day);
  final weekday = translate('date.weekdays').split('|')[date.weekday % 7];
  return translate('date.full', {'weekday': weekday, 'day': date.day, 'month': monthName(translate, date.month)});
}

/// "26 December"
String dayAndMonth(Translate translate, String day) {
  final date = dateOf(day);
  return translate('date.brief', {'day': date.day, 'month': monthName(translate, date.month)});
}

/// "26 Dec"
String briefDay(Translate translate, String day) {
  final date = dateOf(day);
  return translate('date.brief', {'day': date.day, 'month': shortMonth(translate, date.month)});
}

/// "now", "25 min" or "2h 5m"
String waitWords(Translate translate, int minutes, {required bool isBangla}) => switch (minutes) {
  0 => translate('widget.now'),
  < 60 => fill('{0} ${translate('common.min')}', [minutes], isBangla: isBangla),
  _ => translate('kit.time.hm', [minutes ~/ 60, minutes % 60]),
};
