import 'translations.dart';

/// Supported languages: code -> name in its own script.
const languages = <String, String>{
  'en': 'English',
  'hi': 'हिन्दी',
  'ta': 'தமிழ்',
  'te': 'తెలుగు',
  'ml': 'മലയാളം',
  'kn': 'ಕನ್ನಡ',
};

String currentLanguage = 'en';

/// Translates an English UI string into the current language.
/// Falls back to English when no translation exists.
String t(String en) {
  if (currentLanguage == 'en') return en;
  final table = translations[currentLanguage];
  return table?[en] ?? en;
}

/// Translates a template with {placeholders}, then fills them in.
/// Example: tf('{name}\'s medicines', {'name': 'Mom'})
String tf(String en, Map<String, Object?> values) {
  var s = t(en);
  values.forEach((k, v) => s = s.replaceAll('{$k}', '${v ?? ''}'));
  return s;
}
