import 'dart:convert';

/// 章节：标题 + 段落列表，便于阅读与逐段朗读。
class Chapter {
  const Chapter({required this.title, required this.paragraphs});

  final String title;
  final List<String> paragraphs;

  int get charCount => paragraphs.fold(0, (sum, p) => sum + p.length);

  Map<String, dynamic> toJson() => {
        'title': title,
        'paragraphs': paragraphs,
      };

  factory Chapter.fromJson(Map<String, dynamic> json) {
    final raw = json['paragraphs'];
    return Chapter(
      title: (json['title'] as String?)?.trim().isNotEmpty == true
          ? json['title'] as String
          : '正文',
      paragraphs: raw is List
          ? raw.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).toList()
          : const <String>[],
    );
  }
}

/// 一本书的完整正文，单独存盘，避免占用首选项体积。
class BookContent {
  const BookContent({required this.title, required this.chapters});

  final String title;
  final List<Chapter> chapters;

  int get charCount => chapters.fold(0, (sum, c) => sum + c.charCount);

  Map<String, dynamic> toJson() => {
        'title': title,
        'chapters': chapters.map((c) => c.toJson()).toList(),
      };

  factory BookContent.fromJson(Map<String, dynamic> json) {
    final raw = json['chapters'];
    return BookContent(
      title: json['title'] as String? ?? '',
      chapters: raw is List
          ? raw
              .whereType<Map>()
              .map((e) => Chapter.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const <Chapter>[],
    );
  }

  String encode() => jsonEncode(toJson());

  factory BookContent.decode(String source) =>
      BookContent.fromJson(Map<String, dynamic>.from(jsonDecode(source) as Map));
}

/// 书架中的书籍元信息。
class Book {
  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.fileType,
    required this.fileName,
    required this.charCount,
    required this.chapterCount,
    required this.coverSeed,
    required this.createdAt,
    required this.lastOpenedAt,
    this.builtIn = false,
  });

  final String id;
  final String title;
  final String author;
  final String fileType;
  final String fileName;
  final int charCount;
  final int chapterCount;
  final int coverSeed;
  final DateTime createdAt;
  final DateTime lastOpenedAt;
  final bool builtIn;

  String get sizeLabel => charCount >= 10000
      ? '${(charCount / 10000).toStringAsFixed(1)} 万字'
      : '$charCount 字';

  String get typeLabel => fileType.toUpperCase();

  Book copyWith({
    String? title,
    String? author,
    int? chapterCount,
    int? charCount,
    DateTime? lastOpenedAt,
  }) {
    return Book(
      id: id,
      title: title ?? this.title,
      author: author ?? this.author,
      fileType: fileType,
      fileName: fileName,
      charCount: charCount ?? this.charCount,
      chapterCount: chapterCount ?? this.chapterCount,
      coverSeed: coverSeed,
      createdAt: createdAt,
      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
      builtIn: builtIn,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'author': author,
        'fileType': fileType,
        'fileName': fileName,
        'charCount': charCount,
        'chapterCount': chapterCount,
        'coverSeed': coverSeed,
        'createdAt': createdAt.toIso8601String(),
        'lastOpenedAt': lastOpenedAt.toIso8601String(),
        'builtIn': builtIn,
      };

  factory Book.fromJson(Map<String, dynamic> json) {
    return Book(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '未命名',
      author: json['author'] as String? ?? '',
      fileType: json['fileType'] as String? ?? 'txt',
      fileName: json['fileName'] as String? ?? '',
      charCount: (json['charCount'] as num?)?.toInt() ?? 0,
      chapterCount: (json['chapterCount'] as num?)?.toInt() ?? 0,
      coverSeed: (json['coverSeed'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      lastOpenedAt:
          DateTime.tryParse(json['lastOpenedAt'] as String? ?? '') ?? DateTime.now(),
      builtIn: json['builtIn'] as bool? ?? false,
    );
  }
}

/// 阅读 / 朗读进度，按段落记录。
class ReadingProgress {
  const ReadingProgress({
    required this.chapterIndex,
    required this.paragraphIndex,
    required this.updatedAt,
    this.fraction = 0,
  });

  final int chapterIndex;
  final int paragraphIndex;
  final DateTime updatedAt;

  /// 全书阅读进度 0~1。
  final double fraction;

  Map<String, dynamic> toJson() => {
        'chapterIndex': chapterIndex,
        'paragraphIndex': paragraphIndex,
        'updatedAt': updatedAt.toIso8601String(),
        'fraction': fraction,
      };

  factory ReadingProgress.fromJson(Map<String, dynamic> json) {
    return ReadingProgress(
      chapterIndex: (json['chapterIndex'] as num?)?.toInt() ?? 0,
      paragraphIndex: (json['paragraphIndex'] as num?)?.toInt() ?? 0,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
      fraction: (json['fraction'] as num?)?.toDouble() ?? 0,
    );
  }
}
