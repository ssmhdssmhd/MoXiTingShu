import 'dart:async';
import 'dart:convert';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/book.dart';

/// 系统语音音色。
class TtsVoice {
  const TtsVoice({required this.name, required this.locale});

  final String name;
  final String locale;

  String get id => '$name|$locale';

  String get label {
    final shortName = name.split('.').last.replaceAll('_', ' ');
    final lang = locale.toLowerCase().startsWith('zh') ? '中文' : locale;
    return '$shortName · $lang';
  }
}

/// 朗读控制器：逐句朗读、跨段跨章推进、定时关闭与音色切换。
class TtsController extends ChangeNotifier {
  final FlutterTts _tts = FlutterTts();
  SharedPreferences? _prefs;

  Book? book;
  BookContent? content;

  int chapterIndex = 0;
  int paragraphIndex = 0;
  int sentenceIndex = 0;

  bool isPlaying = false;
  bool isPaused = false;
  bool ready = false;
  String? lastError;

  double rate = 0.55;
  double pitch = 1.0;

  List<TtsVoice> voices = <TtsVoice>[];
  TtsVoice? selectedVoice;

  int? sleepRemainingSeconds;
  Timer? _sleepTimer;
  List<String> _sentences = <String>[];

  /// 进度回调，由 LibraryController 注入。
  void Function(String bookId, int chapterIndex, int paragraphIndex, double fraction)?
      onProgress;

  Chapter? get currentChapter {
    final c = content;
    if (c == null || c.chapters.isEmpty) return null;
    final index = chapterIndex.clamp(0, c.chapters.length - 1).toInt();
    return c.chapters[index];
  }

  String get currentParagraphText {
    final chapter = currentChapter;
    if (chapter == null || chapter.paragraphs.isEmpty) return '';
    final index =
        paragraphIndex.clamp(0, chapter.paragraphs.length - 1).toInt();
    return chapter.paragraphs[index];
  }

  String get currentSentenceText {
    if (_sentences.isEmpty) return currentParagraphText;
    final index = sentenceIndex.clamp(0, _sentences.length - 1).toInt();
    return _sentences[index];
  }

  bool get hasBook => book != null && content != null;

  bool isActiveBook(String bookId) => book?.id == bookId;

  double get chapterProgress {
    final chapter = currentChapter;
    if (chapter == null || chapter.paragraphs.isEmpty) return 0;
    return (paragraphIndex / chapter.paragraphs.length).clamp(0.0, 1.0).toDouble();
  }

  double get bookProgress {
    final c = content;
    if (c == null || c.chapters.isEmpty) return 0;
    final total = c.chapters.fold<int>(0, (sum, ch) => sum + ch.paragraphs.length);
    if (total == 0) return 0;
    final end = chapterIndex.clamp(0, c.chapters.length).toInt();
    final before = c.chapters
        .take(end)
        .fold<int>(0, (sum, ch) => sum + ch.paragraphs.length);
    final value = before + paragraphIndex;
    return (value.clamp(0, total)) / total;
  }

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    rate = (_prefs?.getDouble('tts.rate') ?? 0.55).clamp(0.2, 1.0).toDouble();
    try {
      await _tts.awaitSpeakCompletion(false);
      await _tts.setLanguage('zh-CN');
      await _tts.setSpeechRate(rate);
      await _tts.setPitch(pitch);
      await _tts.setVolume(1.0);
      _tts.setCompletionHandler(_handleCompletion);
      _tts.setCancelHandler(() {});
      _tts.setErrorHandler((dynamic message) {
        lastError = message?.toString() ?? '语音播放失败';
        isPlaying = false;
        notifyListeners();
      });

      final dynamic raw = await _tts.getVoices;
      final loaded = <TtsVoice>[];
      if (raw is List) {
        for (final item in raw) {
          if (item is! Map) continue;
          final name = item['name']?.toString() ?? '';
          final locale = item['locale']?.toString() ?? '';
          if (name.isEmpty) continue;
          if (!locale.toLowerCase().startsWith('zh')) continue;
          loaded.add(TtsVoice(name: name, locale: locale));
        }
      }
      loaded.sort((a, b) => a.locale.compareTo(b.locale));
      voices = loaded;

      final savedVoice = _prefs?.getString('tts.voice');
      if (savedVoice != null && savedVoice.isNotEmpty) {
        try {
          final data = jsonDecode(savedVoice);
          if (data is Map) {
            final id = '${data['name']}|${data['locale']}';
            final match = voices.where((v) => v.id == id).toList();
            if (match.isNotEmpty) {
              selectedVoice = match.first;
              await _tts.setVoice({
                'name': match.first.name,
                'locale': match.first.locale,
              });
            }
          }
        } catch (_) {
          // 忽略失效的音色缓存。
        }
      }

      ready = true;
      lastError = null;
    } catch (error) {
      ready = false;
      lastError = '系统语音引擎不可用：$error';
    }
    notifyListeners();
  }

  void attach(
    Book book,
    BookContent content, {
    required int chapterIndex,
    required int paragraphIndex,
  }) {
    if (content.chapters.isEmpty) return;
    final sameBook = this.book?.id == book.id;
    if (!sameBook) {
      unawaited(_tts.stop());
      isPlaying = false;
      isPaused = false;
      sentenceIndex = 0;
    }
    this.book = book;
    this.content = content;
    if (!sameBook) {
      this.chapterIndex = chapterIndex.clamp(0, content.chapters.length - 1).toInt();
      final chapter = content.chapters[this.chapterIndex];
      this.paragraphIndex =
          paragraphIndex.clamp(0, chapter.paragraphs.length - 1).toInt();
    } else {
      this.chapterIndex =
          this.chapterIndex.clamp(0, content.chapters.length - 1).toInt();
      final chapter = content.chapters[this.chapterIndex];
      this.paragraphIndex =
          this.paragraphIndex.clamp(0, chapter.paragraphs.length - 1).toInt();
    }
    _refreshSentences();
    notifyListeners();
  }

  Future<void> play() async {
    if (book == null || content == null) return;
    if (isPlaying) return;
    if (!ready) {
      lastError ??= '未找到可用的系统语音引擎';
      notifyListeners();
      return;
    }
    isPlaying = true;
    isPaused = false;
    _refreshSentences();
    notifyListeners();
    _speakCurrent();
  }

  Future<void> pause() async {
    final wasPlaying = isPlaying;
    isPlaying = false;
    isPaused = wasPlaying;
    await _tts.stop();
    _saveProgress();
    notifyListeners();
  }

  Future<void> stop() async {
    isPlaying = false;
    isPaused = false;
    await _tts.stop();
    _saveProgress();
    notifyListeners();
  }

  Future<void> toggle() async {
    if (isPlaying) {
      await pause();
    } else {
      await play();
    }
  }

  void jumpToChapter(int index) {
    final c = content;
    if (c == null || c.chapters.isEmpty) return;
    chapterIndex = index.clamp(0, c.chapters.length - 1).toInt();
    paragraphIndex = 0;
    sentenceIndex = 0;
    _refreshSentences();
    _saveProgress();
    notifyListeners();
    if (isPlaying) {
      unawaited(_tts.stop());
      _speakCurrent();
    }
  }

  void jumpToParagraph(int index) {
    final chapter = currentChapter;
    if (chapter == null) return;
    paragraphIndex = index.clamp(0, chapter.paragraphs.length - 1).toInt();
    sentenceIndex = 0;
    _refreshSentences();
    _saveProgress();
    notifyListeners();
    if (isPlaying) {
      unawaited(_tts.stop());
      _speakCurrent();
    }
  }

  /// 手动滚动阅读时同步位置，不触发朗读。
  void syncPosition(int chapterIndex, int paragraphIndex) {
    final c = content;
    if (c == null || c.chapters.isEmpty || isPlaying) return;
    this.chapterIndex = chapterIndex.clamp(0, c.chapters.length - 1).toInt();
    final chapter = c.chapters[this.chapterIndex];
    this.paragraphIndex =
        paragraphIndex.clamp(0, chapter.paragraphs.length - 1).toInt();
    sentenceIndex = 0;
    _refreshSentences();
    notifyListeners();
  }

  void nextChapter() {
    final c = content;
    if (c == null) return;
    jumpToChapter(chapterIndex + 1);
  }

  void previousChapter() {
    if (chapterIndex <= 0) return;
    jumpToChapter(chapterIndex - 1);
  }

  void nextSentence() {
    if (!hasBook) return;
    if (_sentences.isEmpty) {
      _refreshSentences();
    }
    if (sentenceIndex < _sentences.length - 1) {
      sentenceIndex++;
    } else {
      sentenceIndex = 0;
      if (!_stepParagraphForward()) return;
    }
    _saveProgress();
    notifyListeners();
    if (isPlaying) {
      unawaited(_tts.stop());
      _speakCurrent();
    }
  }

  void previousSentence() {
    if (!hasBook) return;
    if (sentenceIndex > 0) {
      sentenceIndex--;
    } else {
      if (!_stepParagraphBackward()) return;
      sentenceIndex = _sentences.isEmpty ? 0 : _sentences.length - 1;
    }
    _saveProgress();
    notifyListeners();
    if (isPlaying) {
      unawaited(_tts.stop());
      _speakCurrent();
    }
  }

  Future<void> setRate(double value) async {
    rate = value.clamp(0.2, 1.0).toDouble();
    unawaited(_prefs?.setDouble('tts.rate', rate) ?? Future<void>.value());
    await _tts.setSpeechRate(rate);
    if (isPlaying) {
      unawaited(_tts.stop());
      _speakCurrent();
    }
    notifyListeners();
  }

  Future<void> selectVoice(TtsVoice voice) async {
    selectedVoice = voice;
    final prefs = _prefs;
    if (prefs != null) {
      unawaited(prefs.setString(
        'tts.voice',
        jsonEncode({'name': voice.name, 'locale': voice.locale}),
      ));
    }
    try {
      await _tts.setVoice({'name': voice.name, 'locale': voice.locale});
    } catch (error) {
      lastError = '切换音色失败：$error';
    }
    if (isPlaying) {
      unawaited(_tts.stop());
      _speakCurrent();
    }
    notifyListeners();
  }

  Future<void> useSystemVoice() async {
    selectedVoice = null;
    final prefs = _prefs;
    if (prefs != null) {
      await prefs.remove('tts.voice');
    }
    try {
      await _tts.setLanguage('zh-CN');
    } catch (_) {
      // 忽略系统默认音色恢复失败。
    }
    if (isPlaying) {
      unawaited(_tts.stop());
      _speakCurrent();
    }
    notifyListeners();
  }

  void setSleepMinutes(int? minutes) {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    if (minutes == null || minutes <= 0) {
      sleepRemainingSeconds = null;
      notifyListeners();
      return;
    }
    sleepRemainingSeconds = minutes * 60;
    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = sleepRemainingSeconds;
      if (remaining == null) {
        timer.cancel();
        return;
      }
      if (remaining <= 1) {
        timer.cancel();
        _sleepTimer = null;
        sleepRemainingSeconds = null;
        unawaited(pause());
      } else {
        sleepRemainingSeconds = remaining - 1;
        notifyListeners();
      }
    });
    notifyListeners();
  }

  // ------------------------- 内部逻辑 -------------------------

  void _refreshSentences() {
    _sentences = splitSentences(currentParagraphText);
    if (sentenceIndex >= _sentences.length) {
      sentenceIndex = 0;
    }
  }

  void _speakCurrent() {
    if (!isPlaying) return;
    final c = content;
    if (c == null || c.chapters.isEmpty) {
      _finishPlayback();
      return;
    }
    if (chapterIndex < 0 || chapterIndex >= c.chapters.length) {
      _finishPlayback();
      return;
    }
    final chapter = c.chapters[chapterIndex];
    if (chapter.paragraphs.isEmpty) {
      _finishPlayback();
      return;
    }
    if (paragraphIndex >= chapter.paragraphs.length) {
      if (!_stepParagraphForward()) {
        _finishPlayback();
        return;
      }
    }
    if (_sentences.isEmpty) {
      _refreshSentences();
    }
    if (_sentences.isEmpty) {
      if (!_stepParagraphForward()) {
        _finishPlayback();
      } else {
        _speakCurrent();
      }
      return;
    }
    if (sentenceIndex >= _sentences.length) {
      sentenceIndex = 0;
      if (!_stepParagraphForward()) {
        _finishPlayback();
        return;
      }
    }
    final sentence = _sentences[sentenceIndex];
    unawaited(_tts.setSpeechRate(rate));
    unawaited(_tts.setPitch(pitch));
    unawaited(_tts.speak(sentence));
    notifyListeners();
  }

  void _handleCompletion() {
    if (!isPlaying) return;
    sentenceIndex++;
    if (sentenceIndex >= _sentences.length) {
      sentenceIndex = 0;
      if (!_stepParagraphForward()) {
        _finishPlayback();
        return;
      }
      _saveProgress();
      notifyListeners();
    }
    _speakCurrent();
  }

  bool _stepParagraphForward() {
    final c = content;
    if (c == null) return false;
    final chapter = currentChapter;
    if (chapter == null) return false;
    paragraphIndex++;
    if (paragraphIndex >= chapter.paragraphs.length) {
      if (chapterIndex + 1 < c.chapters.length) {
        chapterIndex++;
        paragraphIndex = 0;
      } else {
        paragraphIndex = chapter.paragraphs.length - 1;
        return false;
      }
    }
    _refreshSentences();
    return true;
  }

  bool _stepParagraphBackward() {
    final c = content;
    if (c == null) return false;
    final chapter = currentChapter;
    if (chapter == null) return false;
    if (paragraphIndex > 0) {
      paragraphIndex--;
    } else if (chapterIndex > 0) {
      chapterIndex--;
      paragraphIndex = c.chapters[chapterIndex].paragraphs.length - 1;
    } else {
      return false;
    }
    _refreshSentences();
    return true;
  }

  void _finishPlayback() {
    isPlaying = false;
    isPaused = false;
    _saveProgress();
    notifyListeners();
  }

  void _saveProgress() {
    final current = book;
    if (current == null) return;
    onProgress?.call(
      current.id,
      chapterIndex,
      paragraphIndex,
      bookProgress,
    );
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    unawaited(_tts.stop());
    super.dispose();
  }
}

/// 把段落切成适合 TTS 的短句。
List<String> splitSentences(String text) {
  final result = <String>[];
  final matches = RegExp(r'[^。！？!?；;…\n]+[。！？!?；;…]*[”’」』）)]*')
      .allMatches(text);
  for (final match in matches) {
    var sentence = match.group(0)?.trim() ?? '';
    if (sentence.isEmpty) continue;
    while (sentence.length > 200) {
      var cut = sentence.lastIndexOf(RegExp('[，,、：:]'), 200);
      if (cut < 40) cut = 200;
      result.add(sentence.substring(0, cut + 1).trim());
      sentence = sentence.substring(cut + 1).trim();
    }
    if (sentence.isNotEmpty) {
      result.add(sentence);
    }
  }
  if (result.isEmpty && text.trim().isNotEmpty) {
    result.add(text.trim());
  }
  return result;
}
