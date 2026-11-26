import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:moxi_tingshu/services/book_parser.dart';
import 'package:moxi_tingshu/services/tts_controller.dart';

void main() {
  test('TXT 自动识别书名与章节', () async {
    final text = File('assets/sample/demo.txt').readAsStringSync();
    final book = await BookParser.parseText(text, title: '听书指南');
    expect(book.title, '听书指南');
    expect(book.chapters.length, greaterThanOrEqualTo(3));
    expect(book.charCount, greaterThan(100));
  });

  test('长句会被切成适合朗读的短句', () {
    final sentences = splitSentences('第一句。第二句！第三句？');
    expect(sentences, ['第一句。', '第二句！', '第三句？']);
  });
}
