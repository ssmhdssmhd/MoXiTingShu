import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/book.dart';

/// 书架、正文与进度的本地持久化。
class BookRepository {
  BookRepository._(this._prefs);

  final SharedPreferences _prefs;

  static const _booksKey = 'library.books.v1';
  static const _progressKey = 'library.progress.v1';
  static const _bootstrapKey = 'library.bootstrapped.v1';

  static Future<BookRepository> create() async {
    final prefs = await SharedPreferences.getInstance();
    return BookRepository._(prefs);
  }

  Directory? _contentDir;

  Future<Directory> _bookDir() async {
    final cached = _contentDir;
    if (cached != null) return cached;
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/moxi_books');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _contentDir = dir;
    return dir;
  }

  bool get bootstrapped => _prefs.getBool(_bootstrapKey) ?? false;

  Future<void> markBootstrapped() => _prefs.setBool(_bootstrapKey, true);

  List<Book> loadBooks() {
    final raw = _prefs.getString(_booksKey);
    if (raw == null || raw.isEmpty) return <Book>[];
    try {
      final data = jsonDecode(raw);
      if (data is! List) return <Book>[];
      return data
          .whereType<Map>()
          .map((e) => Book.fromJson(Map<String, dynamic>.from(e)))
          .where((b) => b.id.isNotEmpty)
          .toList();
    } catch (_) {
      return <Book>[];
    }
  }

  Future<void> saveBooks(List<Book> books) async {
    await _prefs.setString(
      _booksKey,
      jsonEncode(books.map((b) => b.toJson()).toList()),
    );
  }

  Map<String, ReadingProgress> loadProgress() {
    final raw = _prefs.getString(_progressKey);
    if (raw == null || raw.isEmpty) return <String, ReadingProgress>{};
    try {
      final data = jsonDecode(raw);
      if (data is! Map) return <String, ReadingProgress>{};
      return data.map(
        (key, value) => MapEntry(
          key.toString(),
          ReadingProgress.fromJson(Map<String, dynamic>.from(value as Map)),
        ),
      );
    } catch (_) {
      return <String, ReadingProgress>{};
    }
  }

  Future<void> saveProgress(Map<String, ReadingProgress> progress) async {
    await _prefs.setString(
      _progressKey,
      jsonEncode(progress.map((key, value) => MapEntry(key, value.toJson()))),
    );
  }

  Future<void> saveContent(String id, BookContent content) async {
    final dir = await _bookDir();
    final file = File('${dir.path}/$id.json');
    await file.writeAsString(content.encode(), flush: true);
  }

  Future<BookContent> loadContent(String id) async {
    final dir = await _bookDir();
    final file = File('${dir.path}/$id.json');
    if (!await file.exists()) {
      throw StateError('正文文件不存在');
    }
    final source = await file.readAsString();
    return BookContent.decode(source);
  }

  Future<void> deleteContent(String id) async {
    final dir = await _bookDir();
    final file = File('${dir.path}/$id.json');
    if (await file.exists()) {
      await file.delete();
    }
  }
}
