class Note {
  final String id;
  final String title;
  final String body;
  final List<String> tags;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? summary;
  final String? translation;
  final String? translationLanguage;

  Note({
    required this.id,
    required this.title,
    required this.body,
    required this.tags,
    required this.createdAt,
    this.updatedAt,
    this.summary,
    this.translation,
    this.translationLanguage,
  });

  Note copyWith({
    String? id,
    String? title,
    String? body,
    List<String>? tags,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? summary,
    String? translation,
    String? translationLanguage,
  }) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      tags: tags ?? this.tags,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      summary: summary ?? this.summary,
      translation: translation ?? this.translation,
      translationLanguage: translationLanguage ?? this.translationLanguage,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'tags': tags.join(','),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'summary': summary,
      'translation': translation,
      'translationLanguage': translationLanguage,
    };
  }

  factory Note.fromMap(Map<String, dynamic> map) {
    return Note(
      id: map['id'] as String,
      title: map['title'] as String,
      body: map['body'] as String,
      tags: (map['tags'] as String?)?.split(',').where((t) => t.isNotEmpty).toList() ?? [],
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: map['updatedAt'] != null ? DateTime.parse(map['updatedAt'] as String) : null,
      summary: map['summary'] as String?,
      translation: map['translation'] as String?,
      translationLanguage: map['translationLanguage'] as String?,
    );
  }
}
