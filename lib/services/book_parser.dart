import 'dart:convert';
import 'dart:io';

import 'package:charset_converter/charset_converter.dart';
import 'package:flutter/foundation.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../models/book.dart';

/// 解析结果。
class ParsedBook {
  const ParsedBook({
    required this.title,
    required this.author,
    required this.chapters,
  });

  final String title;
  final String author;
  final List<Chapter> chapters;

  int get charCount => chapters.fold(0, (sum, c) => sum + c.charCount);

  factory ParsedBook.fromMap(Map<String, dynamic> map, String fallbackTitle) {
    final raw = map['chapters'];
    final chapters = raw is List
        ? raw
            .whereType<Map>()
            .map((e) => Chapter.fromJson(Map<String, dynamic>.from(e)))
            .where((c) => c.paragraphs.isNotEmpty)
            .toList()
        : <Chapter>[];
    return ParsedBook(
      title: (map['title'] as String?)?.trim().isNotEmpty == true
          ? (map['title'] as String).trim()
          : fallbackTitle,
      author: (map['author'] as String?)?.trim() ?? '',
      chapters: chapters,
    );
  }
}

/// TXT / PDF 解析器：编码识别、段落整理、自动分章。
class BookParser {
  const BookParser._();

  static Future<ParsedBook> parseFile(String path, String fileName) async {
    final bytes = await File(path).readAsBytes();
    return parseBytes(bytes, fileName);
  }

  static Future<ParsedBook> parseBytes(Uint8List bytes, String fileName) async {
    final lower = fileName.toLowerCase();
    final fallbackTitle = _titleFromFileName(fileName);
    if (lower.endsWith('.pdf')) {
      final map = await compute(_parsePdf, bytes);
      return ParsedBook.fromMap(map, fallbackTitle);
    }
    final text = await _decodeText(bytes);
    final map = await compute(_parsePlainText, <String, String>{
      'text': text,
      'fallbackTitle': fallbackTitle,
    });
    return ParsedBook.fromMap(map, fallbackTitle);
  }

  static Future<ParsedBook> parseText(String text, {String title = '示例书籍'}) async {
    final map = await compute(_parsePlainText, <String, String>{
      'text': text,
      'fallbackTitle': title,
    });
    return ParsedBook.fromMap(map, title);
  }

  static String _titleFromFileName(String fileName) {
    final name = fileName.split('/').last;
    final dot = name.lastIndexOf('.');
    final base = dot > 0 ? name.substring(0, dot) : name;
    return base.trim().isEmpty ? '未命名' : base.trim();
  }

  static Future<String> _decodeText(Uint8List bytes) async {
    if (bytes.length >= 3 &&
        bytes[0] == 0xEF &&
        bytes[1] == 0xBB &&
        bytes[2] == 0xBF) {
      return utf8.decode(bytes.sublist(3));
    }
    try {
      return utf8.decode(bytes);
    } on FormatException {
      // 继续尝试 GBK / GB18030。
    }
    try {
      return await CharsetConverter.decode('GBK', bytes);
    } catch (_) {
      // ignore
    }
    try {
      return await CharsetConverter.decode('GB18030', bytes);
    } catch (_) {
      // ignore
    }
    return utf8.decode(bytes, allowMalformed: true);
  }

  // ------------------------- Isolate 入口 -------------------------

  static Map<String, dynamic> _parsePdf(Uint8List bytes) {
    final buffer = StringBuffer();
    PdfDocument? document;
    try {
      document = PdfDocument(inputBytes: bytes);
      final extractor = PdfTextExtractor(document);
      final count = document.pages.count;
      for (var i = 0; i < count; i++) {
        try {
          final text = extractor.extractText(startPageIndex: i, endPageIndex: i);
          if (text.trim().isNotEmpty) {
            buffer.writeln(text);
          }
        } catch (_) {
          // 单页解析失败不影响整本书。
        }
      }
    } finally {
      document?.dispose();
    }
    return _buildMap(buffer.toString(), 'PDF 文档');
  }

  static Map<String, dynamic> _parsePlainText(Map<String, String> args) {
    return _buildMap(args['text'] ?? '', args['fallbackTitle'] ?? '未命名');
  }

  // ------------------------- 文本整理 -------------------------

  static final RegExp _headingPattern = RegExp(
    r'^(第[0-9零〇一二三四五六七八九十百千万两]{1,8}[章节回卷部篇集][^\n]{0,24}'
    r'|[§][ ]?\d{1,4}[^\n]{0,24}'
    r'|(序章|序言|前言|自序|楔子|引子|后记|尾声|终章|目录)[^\n]{0,16})$',
  );

  static final RegExp _authorPattern =
      RegExp(r'^(?:作\s*者|著\s*者)\s*[:：]\s*(.{1,20})$');

  static bool _looksLikeHeading(String text) {
    if (text.isEmpty || text.length > 34) return false;
    if (text.startsWith('“') ||
        text.startsWith('"') ||
        text.startsWith('「')) {
      return false;
    }
    if (text.endsWith('。') ||
        text.endsWith('，') ||
        text.endsWith('！') ||
        text.endsWith('？')) {
      return false;
    }
    return _headingPattern.hasMatch(text);
  }

  static bool _isPageNumber(String text) {
    return RegExp(r'^[-—–\s]*\d{1,4}[-—–\s]*$').hasMatch(text) ||
        RegExp(r'^第\s*\d{1,4}\s*页$').hasMatch(text);
  }

  static String _joinLine(String a, String b) {
    if (a.isEmpty) return b;
    final last = a.codeUnitAt(a.length - 1);
    final first = b.codeUnitAt(0);
    final asciiLast = last < 128;
    final asciiFirst = first < 128;
    if (asciiLast && asciiFirst && last != 0x20) return '$a $b';
    return '$a$b';
  }

  static List<String> _toParagraphs(String raw) {
    final text = raw
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAll('\u0000', '')
        .replaceAll('\ufeff', '');
    final lines = text.split('\n');
    final paragraphs = <String>[];
    final buffer = StringBuffer();

    void flush() {
      final value = buffer.toString().trim();
      if (value.isNotEmpty) paragraphs.add(value);
      buffer.clear();
    }

    for (final rawLine in lines) {
      final line = rawLine.replaceAll('\u00a0', ' ');
      final trimmed = line.trim();
      if (trimmed.isEmpty) {
        flush();
        continue;
      }
      if (_isPageNumber(trimmed)) continue;
      if (_looksLikeHeading(trimmed)) {
        flush();
        paragraphs.add(trimmed);
        continue;
      }
      final indented = line.startsWith('\u3000\u3000') ||
          line.startsWith('    ') ||
          line.startsWith('\t');
      if (indented) {
        flush();
        buffer.write(trimmed);
      } else if (buffer.isEmpty) {
        buffer.write(trimmed);
      } else {
        final joined = _joinLine(buffer.toString(), trimmed);
        buffer
          ..clear()
          ..write(joined);
      }
    }
    flush();

    final result = <String>[];
    for (final paragraph in paragraphs) {
      result.addAll(_splitLongParagraph(paragraph));
    }
    return result;
  }

  /// 过长的段落按句号切分，保证滚动与朗读的粒度。
  static List<String> _splitLongParagraph(String paragraph) {
    const maxLength = 620;
    if (paragraph.length <= maxLength) return [paragraph];
    final sentences = RegExp(r'[^。！？!?；;\n]+[。！？!?；;]*')
        .allMatches(paragraph)
        .map((m) => m.group(0)!.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (sentences.isEmpty) return [paragraph];

    final chunks = <String>[];
    final buffer = StringBuffer();
    for (final sentence in sentences) {
      if (buffer.length + sentence.length > maxLength && buffer.isNotEmpty) {
        chunks.add(buffer.toString());
        buffer.clear();
      }
      if (sentence.length > maxLength) {
        for (var i = 0; i < sentence.length; i += maxLength) {
          final end = i + maxLength > sentence.length
              ? sentence.length
              : i + maxLength;
          final part = sentence.substring(i, end);
          if (part.isNotEmpty) chunks.add(part);
        }
      } else {
        buffer.write(sentence);
      }
    }
    if (buffer.isNotEmpty) chunks.add(buffer.toString());
    return chunks.isEmpty ? [paragraph] : chunks;
  }

  // ------------------------- 分章 -------------------------

  static Map<String, dynamic> _buildMap(String raw, String fallbackTitle) {
    final paragraphs = _toParagraphs(raw);

    var title = fallbackTitle;
    var author = '';
    final body = <String>[];

    // 抽取书名与作者。
    for (var i = 0; i < paragraphs.length && i < 30; i++) {
      final p = paragraphs[i];
      final authorMatch = _authorPattern.firstMatch(p);
      if (authorMatch != null && author.isEmpty) {
        author = authorMatch.group(1)!.trim();
      }
    }
    if (paragraphs.isNotEmpty) {
      final first = paragraphs.first;
      final looksLikeTitle = first.length <= 20 &&
          !_looksLikeHeading(first) &&
          !first.endsWith('。') &&
          !first.endsWith('，') &&
          !_authorPattern.hasMatch(first);
      if (looksLikeTitle) {
        title = first;
      }
    }

    for (var i = 0; i < paragraphs.length; i++) {
      final p = paragraphs[i];
      final isTitleLine = i == 0 && p == title;
      final isAuthorLine = _authorPattern.hasMatch(p) ||
          (author.isNotEmpty && p.replaceAll(RegExp(r'\s'), '') == '作者：$author'.replaceAll(RegExp(r'\s'), ''));
      if (isTitleLine || isAuthorLine) continue;
      body.add(p);
    }

    final chapters = _splitChapters(body);
    return <String, dynamic>{
      'title': title,
      'author': author,
      'chapters': chapters,
    };
  }

  static List<Map<String, dynamic>> _splitChapters(List<String> paragraphs) {
    final drafts = <_ChapterDraft>[];
    final buffer = <String>[];
    var currentTitle = '正文';
    var hasHeading = false;

    void flush() {
      if (buffer.isNotEmpty) {
        drafts.add(_ChapterDraft(currentTitle, List<String>.of(buffer)));
        buffer.clear();
      }
    }

    for (final paragraph in paragraphs) {
      if (_looksLikeHeading(paragraph)) {
        flush();
        currentTitle = paragraph;
        hasHeading = true;
      } else {
        buffer.add(paragraph);
      }
    }
    flush();

    if (!hasHeading || drafts.isEmpty) {
      return _chunkChapters(paragraphs);
    }

    final result = <Map<String, dynamic>>[];
    for (final draft in drafts) {
      final charCount =
          draft.paragraphs.fold<int>(0, (sum, p) => sum + p.length);
      if (charCount <= 16000) {
        result.add(Chapter(title: draft.title, paragraphs: draft.paragraphs).toJson());
        continue;
      }
      // 超长章节按约 8000 字拆分。
      final parts = <List<String>>[];
      var part = <String>[];
      var size = 0;
      for (final p in draft.paragraphs) {
        part.add(p);
        size += p.length;
        if (size >= 8000) {
          parts.add(part);
          part = <String>[];
          size = 0;
        }
      }
      if (part.isNotEmpty) parts.add(part);
      for (var i = 0; i < parts.length; i++) {
        final partTitle =
            parts.length > 1 ? '${draft.title}（${i + 1}）' : draft.title;
        result.add(Chapter(title: partTitle, paragraphs: parts[i]).toJson());
      }
    }
    return result.isEmpty ? _chunkChapters(paragraphs) : result;
  }

  static List<Map<String, dynamic>> _chunkChapters(List<String> paragraphs) {
    final result = <Map<String, dynamic>>[];
    var part = <String>[];
    var size = 0;
    for (final p in paragraphs) {
      part.add(p);
      size += p.length;
      if (size >= 5000) {
        result.add(Chapter(
          title: '第 ${result.length + 1} 节',
          paragraphs: part,
        ).toJson());
        part = <String>[];
        size = 0;
      }
    }
    if (part.isNotEmpty) {
      result.add(Chapter(
        title: '第 ${result.length + 1} 节',
        paragraphs: part,
      ).toJson());
    }
    return result;
  }
}

class _ChapterDraft {
  _ChapterDraft(this.title, this.paragraphs);

  final String title;
  final List<String> paragraphs;
}
