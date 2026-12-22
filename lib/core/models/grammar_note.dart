import 'package:flutter/foundation.dart';

/// یک پرسش و پاسخِ پیگیری درباره‌ی یک یادداشت گرامر
@immutable
class GrammarThreadItem {
  final String question;
  final String answer;

  const GrammarThreadItem({required this.question, required this.answer});

  Map<String, dynamic> toJson() => {'question': question, 'answer': answer};

  factory GrammarThreadItem.fromJson(Map<String, dynamic> json) =>
      GrammarThreadItem(
        question: (json['question'] ?? '').toString(),
        answer: (json['answer'] ?? '').toString(),
      );
}

@immutable
class GrammarNote {
  final String id;
  final String word;
  final String sentence;
  final String markdown;
  final String langCode;
  final DateTime savedAt;

  /// پرسش‌وپاسخ‌های همین یادداشت (مثل `thread` در Hope)
  final List<GrammarThreadItem> thread;

  /// موضوعی که کاربر خودش برای کارتِ موضوعی انتخاب کرده (خالی = خودکار)
  final String topic;

  /// آخرین ویرایش (پرسشِ تازه، تغییرِ موضوع…)؛ null = فقط ذخیره شده
  final DateTime? updatedAt;

  /// سطحِ CEFR (فقط برای نکته‌هایی که از «گرامرهای جامعه» ذخیره شده‌اند؛ خالی = نامشخص)
  final String level;

  /// عنوانِ دلخواه (خالی = از روی لغت/جمله)
  final String title;

  /// منبع: خالی = تولیدشده با اپ، 'user' = واردشده توسط کاربر
  final String source;

  bool get fromUser => source == 'user';

  /// آخرین زمانِ افزوده/ویرایش — برای چیدنِ جدیدترین‌ها بالا
  DateTime get lastChange =>
      (updatedAt != null && updatedAt!.isAfter(savedAt)) ? updatedAt! : savedAt;

  const GrammarNote({
    required this.id,
    required this.word,
    required this.sentence,
    required this.markdown,
    required this.langCode,
    required this.savedAt,
    this.thread = const <GrammarThreadItem>[],
    this.topic = '',
    this.updatedAt,
    this.level = '',
    this.title = '',
    this.source = '',
  });

  GrammarNote copyWith({
    List<GrammarThreadItem>? thread,
    String? topic,
    DateTime? updatedAt,
    String? title,
    String? markdown,
  }) =>
      GrammarNote(
        id: id,
        word: word,
        sentence: sentence,
        markdown: markdown ?? this.markdown,
        langCode: langCode,
        savedAt: savedAt,
        thread: thread ?? this.thread,
        topic: topic ?? this.topic,
        updatedAt: updatedAt ?? this.updatedAt,
        level: level,
        title: title ?? this.title,
        source: source,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'word': word,
        'sentence': sentence,
        'markdown': markdown,
        'langCode': langCode,
        'savedAt': savedAt.toIso8601String(),
        'thread': thread.map((t) => t.toJson()).toList(),
        if (topic.isNotEmpty) 'topic': topic,
        if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
        if (level.isNotEmpty) 'level': level,
        if (title.isNotEmpty) 'title': title,
        if (source.isNotEmpty) 'source': source,
      };

  factory GrammarNote.fromJson(Map<String, dynamic> json) => GrammarNote(
        id: json['id'],
        word: json['word'],
        sentence: json['sentence'],
        markdown: json['markdown'],
        langCode: json['langCode'],
        savedAt: DateTime.parse(json['savedAt']),
        topic: (json['topic'] ?? '').toString(),
        updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()),
        level: (json['level'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        source: (json['source'] ?? '').toString(),
        thread: (json['thread'] is List)
            ? (json['thread'] as List)
                .whereType<Map>()
                .map((m) =>
                    GrammarThreadItem.fromJson(Map<String, dynamic>.from(m)))
                .toList()
            : const <GrammarThreadItem>[],
      );
}
