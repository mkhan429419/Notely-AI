/// Language supported by Google Translate (from GET /api/translate/languages).
class TranslateLanguage {
  const TranslateLanguage({required this.code, required this.name});

  final String code;
  final String name;

  factory TranslateLanguage.fromJson(Map<String, dynamic> json) {
    return TranslateLanguage(
      code: json['code'] as String,
      name: json['name'] as String? ?? json['code'] as String,
    );
  }
}
