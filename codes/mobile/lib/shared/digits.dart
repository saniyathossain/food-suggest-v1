/// The digits and the parts of the day in both languages. The only Dart file with Bangla letters: these are rules, not words of a page.
const _banglaDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
final _digit = RegExp('[0-9]');

String digits(String value, {required bool isBangla}) => isBangla ? value.replaceAllMapped(_digit, (found) => _banglaDigits[int.parse(found[0]!)]) : value;

/// The part of the day a Bangla speaker names before the hour.
String _banglaPart(int hour) => switch (hour) {
  < 4 || >= 20 => 'রাত',
  < 6 => 'ভোর',
  < 12 => 'সকাল',
  < 15 => 'দুপুর',
  < 18 => 'বিকেল',
  _ => 'সন্ধ্যা',
};

/// "13:30" as "1:30 pm", or with the part of the day first and Bangla digits.
String clock(String time, {required bool isBangla}) {
  final [hourText, ...rest] = time.split(':');
  final hour = int.parse(hourText);
  final twelve = hour % 12 == 0 ? 12 : hour % 12;
  final minute = rest.isEmpty ? '00' : rest.first;
  if (isBangla) return digits('${_banglaPart(hour)} $twelve:$minute', isBangla: true);
  return '$twelve:$minute ${hour < 12 ? 'am' : 'pm'}';
}

/// Minutes since midnight as "08:05", the way [clock] reads it.
String timeOf(int minutes) => '${'${minutes ~/ 60}'.padLeft(2, '0')}:${'${minutes % 60}'.padLeft(2, '0')}';

/// An hour by itself: "8 am".
String hourName(int hour, {required bool isBangla}) {
  final twelve = hour % 12 == 0 ? 12 : hour % 12;
  return isBangla ? digits('${_banglaPart(hour)} $twelve', isBangla: true) : '$twelve ${hour < 12 ? 'am' : 'pm'}';
}
