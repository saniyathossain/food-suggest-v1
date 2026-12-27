/// What is checked before anything is sent, by the same rules as the server and the web. Each answers with the name of the word that says what is
/// wrong, or null.
library;

const shortestPassword = 8;
final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

String? emailFault(String email) => _email.hasMatch(email.trim()) ? null : 'auth.emailNeeded';

/// An old password is only asked to be there: the rule for new ones may have been another when it was made.
String? passwordFault(String password, {required bool isNew}) {
  if (password.isEmpty) return 'auth.passwordNeeded';
  return isNew && password.length < shortestPassword ? 'auth.passwordShort' : null;
}

String? nameFault(String name) => name.trim().isEmpty ? 'auth.nameNeeded' : null;

const _oldest = 120;

/// Empty is allowed: the plan then reads the general advice for adults.
String? birthYearFault(String year, {required int thisYear}) {
  if (year.trim().isEmpty) return null;
  final value = int.tryParse(latinDigits(year.trim()));
  return value != null && value <= thisYear && value >= thisYear - _oldest ? null : 'account.wrong.birth_year';
}

/// A number may be typed with Bangla digits.
String latinDigits(String text) => String.fromCharCodes([for (final code in text.runes) code >= 0x09E6 && code <= 0x09EF ? code - 0x09E6 + 0x30 : code]);
