import 'dart:async';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../models/book.dart';
import '../services/book_parser.dart';
import '../services/book_repository.dart';

/// 书架状态：导入、删除、正文读取与阅读进度。
class LibraryController extends ChangeNotifier {
  LibraryController(this._repo);

  final BookRepository _repo;

  final List<Book> _books = <Book>[];
  final Map<String, ReadingProgress> _progress = <String, ReadingProgress>{};
  bool _loading = true;
  Timer? _saveDebounce;

  bool get loading => _loading;
  List<Book> get books => List<Book>.unmodifiable(_books);
  bool get isEmpty => _books.isEmpty;

  int get totalChars =>
      _books.fold<int>(0, (sum, book) => sum + book.charCount);

  Future<void> init() async {
    _books
      ..clear()
      ..addAll(_repo.loadBooks());
    _progress.addAll(_repo.loadProgress());
    _sortBooks();

    if (!_repo.bootstrapped) {
      try {
        if (_books.isEmpty) {
          await _importDemo();
        }
      } catch (_) {
        // 示例书籍失败不影响正常使用。
      }
      await _repo.markBootstrapped();
    }

    _loading = false;
    notifyListeners();
  }

  Future<void> _importDemo() async {
    final text = await rootBundle.loadString('assets/sample/demo.txt');
    final parsed = await BookParser.parseText(text, title: '听书指南');
    await _addParsed(
      parsed,
      fileName: '听书指南.txt',
      fileType: 'txt',
      builtIn: true,
    );
  }

  Future<Book> importFile(String path, String fileName) async {
    final dot = fileName.lastIndexOf('.');
    final ext = dot >= 0 ? fileName.substring(dot + 1).toLowerCase() : 'txt';
    final parsed = await BookParser.parseFile(path, fileName);
    return _addParsed(parsed, fileName: fileName, fileType: ext);
  }

  Future<Book> _addParsed(
    ParsedBook parsed, {
    required String fileName,
    required String fileType,
    bool builtIn = false,
  }) async {
    final chapters = parsed.chapters
        .where((chapter) => chapter.paragraphs.isNotEmpty)
        .toList(growable: false);
    if (chapters.isEmpty) {
      throw const FormatException('没有识别到可朗读的文字，请检查文件内容');
    }

    final content = BookContent(title: parsed.title, chapters: chapters);
    final now = DateTime.now();
    final id = '${now.microsecondsSinceEpoch}';
    final title = parsed.title.trim().isEmpty ? '未命名' : parsed.title.trim();
    final book = Book(
      id: id,
      title: title,
      author: parsed.author,
      fileType: fileType,
      fileName: fileName,
      charCount: content.charCount,
      chapterCount: chapters.length,
      coverSeed: title.hashCode,
      createdAt: now,
      lastOpenedAt: now,
      builtIn: builtIn,
    );

    await _repo.saveContent(id, content);
    _books.insert(0, book);
    await _repo.saveBooks(_books);
    notifyListeners();
    return book;
  }

  Future<BookContent> openBook(Book book) async {
    final content = await _repo.loadContent(book.id);
    if (content.chapters.isEmpty) {
      throw const FormatException('正文内容为空');
    }
    final index = _books.indexWhere((item) => item.id == book.id);
    if (index >= 0) {
      _books[index] = book.copyWith(lastOpenedAt: DateTime.now());
      _sortBooks();
      unawaited(_repo.saveBooks(_books));
      notifyListeners();
    }
    return content;
  }

  ReadingProgress progressOf(String bookId) {
    return _progress[bookId] ??
        ReadingProgress(
          chapterIndex: 0,
          paragraphIndex: 0,
          updatedAt: DateTime.fromMillisecondsSinceEpoch(0),
        );
  }

  double fractionOf(String bookId) =>
      progressOf(bookId).fraction.clamp(0.0, 1.0).toDouble();

  void saveReadingProgress(
    String bookId,
    int chapterIndex,
    int paragraphIndex,
    double fraction,
  ) {
    _progress[bookId] = ReadingProgress(
      chapterIndex: chapterIndex,
      paragraphIndex: paragraphIndex,
      updatedAt: DateTime.now(),
      fraction: fraction.clamp(0.0, 1.0).toDouble(),
    );
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 600), () {
      unawaited(_repo.saveProgress(_progress));
    });
  }

  Future<void> deleteBook(Book book) async {
    _books.removeWhere((item) => item.id == book.id);
    _progress.remove(book.id);
    await _repo.deleteContent(book.id);
    await _repo.saveBooks(_books);
    await _repo.saveProgress(_progress);
    notifyListeners();
  }

  void _sortBooks() {
    _books.sort((a, b) => b.lastOpenedAt.compareTo(a.lastOpenedAt));
  }

  @override
  void dispose() {
    _saveDebounce?.cancel();
    super.dispose();
  }
}
