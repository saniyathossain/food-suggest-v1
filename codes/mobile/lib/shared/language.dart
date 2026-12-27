/// The languages of the app. Each says its own name, the same whichever is chosen.
enum Language {
  bn('বাংলা'),
  en('English');

  const Language(this.ownName);

  final String ownName;

  bool get isBangla => this == bn;
}
