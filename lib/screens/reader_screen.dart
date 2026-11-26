import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/book.dart';
import '../services/tts_controller.dart';
import '../state/library_controller.dart';
import '../theme/app_theme.dart';
import '../theme/glass.dart';
import '../widgets/sheets.dart';

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.book, this.autoPlay = false});

  final Book book;
  final bool autoPlay;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late final TtsController _tts;
  late final LibraryController _library;

  BookContent? _content;
  String? _error;
  SharedPreferences? _prefs;

  int _chapterIndex = 0;
  double _fontSize = 18;
  ReadingTheme _theme = ReadingTheme.night;
  bool _barsVisible = true;

  final ScrollController _scroll = ScrollController();
  List<GlobalKey> _keys = <GlobalKey>[];
  int _lastAutoScroll = -1;
  Timer? _scrollSaveTimer;

  @override
  void initState() {
    super.initState();
    _tts = context.read<TtsController>();
    _library = context.read<LibraryController>();
    _tts.addListener(_onTtsChanged);
    _scroll.addListener(_onScroll);
    unawaited(_load());
  }

  @override
  void dispose() {
    _scrollSaveTimer?.cancel();
    _tts.removeListener(_onTtsChanged);
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      _fontSize = _prefs?.getDouble('reader.fontSize') ?? 18;
      _theme = ReadingTheme.byKey(_prefs?.getString('reader.theme'));

      final content = await _library.openBook(widget.book);
      if (!mounted) return;

      final stored = _library.progressOf(widget.book.id);
      final active = _tts.isActiveBook(widget.book.id);
      final chapter = active ? _tts.chapterIndex : stored.chapterIndex;
      final paragraph = active ? _tts.paragraphIndex : stored.paragraphIndex;
      final safeChapter = chapter.clamp(0, content.chapters.length - 1).toInt();

      setState(() {
        _content = content;
        _chapterIndex = safeChapter;
        _buildKeys();
      });

      if (!active) {
        _tts.attach(
          widget.book,
          content,
          chapterIndex: safeChapter,
          paragraphIndex: paragraph,
        );
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _restoreChapterPosition(paragraph);
        if (widget.autoPlay) {
          unawaited(_tts.play());
        }
      });
    } catch (error) {
      if (mounted) {
        setState(() => _error = '$error');
      }
    }
  }

  void _buildKeys() {
    final content = _content;
    if (content == null || content.chapters.isEmpty) {
      _keys = <GlobalKey>[];
      return;
    }
    final chapter = content.chapters[_chapterIndex];
    _keys = List<GlobalKey>.generate(
      chapter.paragraphs.length,
      (_) => GlobalKey(),
    );
  }

  void _onTtsChanged() {
    if (!mounted) return;
    final content = _content;
    if (content == null) {
      setState(() {});
      return;
    }
    if (!_tts.isActiveBook(widget.book.id)) {
      setState(() {});
      return;
    }
    if (_tts.chapterIndex != _chapterIndex) {
      setState(() {
        _chapterIndex =
            _tts.chapterIndex.clamp(0, content.chapters.length - 1).toInt();
        _buildKeys();
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_tts.paragraphIndex == 0) {
          if (_scroll.hasClients) _scroll.jumpTo(0);
        } else {
          _restoreChapterPosition(_tts.paragraphIndex);
        }
      });
    } else if (_tts.isPlaying && _lastAutoScroll != _tts.paragraphIndex) {
      _scrollToParagraph(_tts.paragraphIndex, animate: true);
    }
    setState(() {});
  }

  void _onScroll() {
    if (_tts.isPlaying) return;
    _scrollSaveTimer?.cancel();
    _scrollSaveTimer = Timer(
      const Duration(milliseconds: 900),
      _saveVisiblePosition,
    );
  }

  void _saveVisiblePosition() {
    if (!mounted) return;
    final content = _content;
    if (content == null || content.chapters.isEmpty) return;
    final chapter = content.chapters[_chapterIndex];
    if (chapter.paragraphs.isEmpty) return;

    var index = 0;
    final screenHeight = MediaQuery.of(context).size.height;
    for (var i = 0; i < _keys.length; i++) {
      final itemContext = _keys[i].currentContext;
      if (itemContext == null) continue;
      final box = itemContext.findRenderObject();
      if (box is! RenderBox || !box.hasSize) continue;
      final top = box.localToGlobal(Offset.zero).dy;
      if (top <= screenHeight * 0.34) {
        index = i;
      } else {
        break;
      }
    }
    final part = index / chapter.paragraphs.length;
    final fraction = ((_chapterIndex + part) / content.chapters.length)
        .clamp(0.0, 1.0)
        .toDouble();
    _library.saveReadingProgress(widget.book.id, _chapterIndex, index, fraction);
    _tts.syncPosition(_chapterIndex, index);
  }

  void _restoreChapterPosition(int paragraphIndex) {
    final content = _content;
    if (content == null) return;
    final chapter = content.chapters[_chapterIndex];
    if (!_scroll.hasClients || chapter.paragraphs.isEmpty) return;
    final total = chapter.paragraphs.length;
    final ratio = total <= 1 ? 0.0 : paragraphIndex / total;
    final max = _scroll.position.maxScrollExtent;
    if (max > 0 && ratio > 0) {
      _scroll.jumpTo((max * ratio).clamp(0.0, max).toDouble());
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scrollToParagraph(paragraphIndex, animate: false);
    });
  }

  void _scrollToParagraph(int index, {required bool animate}) {
    if (index < 0 || index >= _keys.length) return;
    final itemContext = _keys[index].currentContext;
    if (itemContext == null) return;
    _lastAutoScroll = index;
    Scrollable.ensureVisible(
      itemContext,
      alignment: 0.22,
      duration: animate ? const Duration(milliseconds: 420) : Duration.zero,
      curve: Curves.easeOutCubic,
    );
  }

  void _toggleBars() {
    setState(() => _barsVisible = !_barsVisible);
  }

  void _setFontSize(double value) {
    setState(() => _fontSize = value);
    final prefs = _prefs;
    if (prefs != null) {
      unawaited(prefs.setDouble('reader.fontSize', value));
    }
  }

  void _setTheme(ReadingTheme theme) {
    setState(() => _theme = theme);
    final prefs = _prefs;
    if (prefs != null) {
      unawaited(prefs.setString('reader.theme', theme.key));
    }
  }

  void _openChapters() {
    final content = _content;
    if (content == null) return;
    unawaited(
      showChapterSheet(
        context,
        content: content,
        currentIndex: _chapterIndex,
        onSelect: (index) => _tts.jumpToChapter(index),
      ),
    );
  }

  void _openSettings() {
    unawaited(
      showReaderSettingsSheet(
        context,
        fontSize: _fontSize,
        readingTheme: _theme,
        onFontSize: _setFontSize,
        onTheme: _setTheme,
      ),
    );
  }

  Color get _iconColor =>
      _theme.isDark ? Colors.white.withValues(alpha: 0.92) : _theme.foreground;
  Color get _glassTint => _theme.isDark
      ? Colors.white.withValues(alpha: 0.07)
      : Colors.white.withValues(alpha: 0.55);
  Color get _glassBorder => _theme.isDark
      ? Colors.white.withValues(alpha: 0.15)
      : Colors.black.withValues(alpha: 0.08);

  @override
  Widget build(BuildContext context) {
    final content = _content;
    final progress = _tts.isActiveBook(widget.book.id)
        ? _tts.bookProgress
        : _library.fractionOf(widget.book.id);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _theme.isDark
          ? const SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: Brightness.light,
              systemNavigationBarColor: Colors.transparent,
              systemNavigationBarIconBrightness: Brightness.light,
            )
          : const SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: Brightness.dark,
              systemNavigationBarColor: Colors.transparent,
              systemNavigationBarIconBrightness: Brightness.dark,
            ),
      child: PopScope(
        canPop: true,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) _saveVisiblePosition();
        },
        child: Scaffold(
          backgroundColor: _theme.background,
          body: Stack(
            fit: StackFit.expand,
            children: [
              AuroraBackground(
                light: !_theme.isDark,
                child: ColoredBox(
                  color: _theme.background.withValues(alpha: 0.86),
                ),
              ),
              if (content == null)
                _buildLoading()
              else
                _buildReader(content),
              _buildTopBar(content),
              _buildBottomBar(content, progress),
              if (!_barsVisible &&
                  _tts.isActiveBook(widget.book.id) &&
                  _tts.hasBook)
                _buildMiniPlayer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: GlassPanel(
            radius: 26,
            padding: const EdgeInsets.all(24),
            tint: _glassTint,
            borderColor: _glassBorder,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.menu_book_rounded, size: 34, color: _theme.secondary),
                const SizedBox(height: 14),
                const Text(
                  '这本书暂时打不开',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: _theme.secondary),
                ),
                const SizedBox(height: 20),
                GradientButton(
                  label: '返回书架',
                  icon: Icons.arrow_back_rounded,
                  onTap: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 34,
            height: 34,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              valueColor: AlwaysStoppedAnimation(AppColors.violet),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '正在翻开书页…',
            style: TextStyle(fontSize: 13, color: _theme.secondary),
          ),
        ],
      ),
    );
  }

  Widget _buildReader(BookContent content) {
    final chapter = content.chapters[_chapterIndex];
    return SafeArea(
      bottom: false,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggleBars,
        child: ListView.builder(
          controller: _scroll,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(24, 108, 24, 200),
          itemCount: chapter.paragraphs.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return _chapterHeader(content, chapter);
            }
            final paragraphIndex = index - 1;
            final active = _tts.isActiveBook(widget.book.id) &&
                _tts.chapterIndex == _chapterIndex &&
                _tts.paragraphIndex == paragraphIndex &&
                (_tts.isPlaying || _tts.isPaused);
            return _paragraph(
              chapter.paragraphs[paragraphIndex],
              paragraphIndex,
              active,
            );
          },
        ),
      ),
    );
  }

  Widget _chapterHeader(BookContent content, Chapter chapter) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 28, top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            chapter.title,
            style: TextStyle(
              fontSize: 24,
              height: 1.35,
              fontWeight: FontWeight.w700,
              color: _theme.foreground,
              fontFamilyFallback: const [
                'Noto Serif CJK SC',
                'Noto Serif SC',
                'serif',
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 30,
                height: 3,
                decoration: BoxDecoration(
                  gradient: AppGradients.brandSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '第 ${_chapterIndex + 1} / ${content.chapters.length} 章',
                style: TextStyle(fontSize: 11, color: _theme.secondary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _paragraph(String text, int index, bool active) {
    return Padding(
      key: _keys.length > index ? _keys[index] : null,
      padding: const EdgeInsets.only(bottom: 20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        padding: active
            ? const EdgeInsets.symmetric(horizontal: 12, vertical: 9)
            : EdgeInsets.zero,
        decoration: active
            ? BoxDecoration(
                color: _theme.highlight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.violet.withValues(alpha: 0.35),
                ),
              )
            : null,
        child: Text(
          text,
          style: TextStyle(
            fontSize: _fontSize,
            height: 1.9,
            letterSpacing: 0.3,
            color: _theme.foreground,
            fontFamilyFallback: const [
              'Noto Serif CJK SC',
              'Noto Serif SC',
              'Source Han Serif SC',
              'serif',
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BookContent? content) {
    final chapterTitle = content != null && content.chapters.length > _chapterIndex
        ? content.chapters[_chapterIndex].title
        : '';
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: IgnorePointer(
        ignoring: !_barsVisible,
        child: AnimatedOpacity(
          opacity: _barsVisible ? 1 : 0,
          duration: const Duration(milliseconds: 240),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
              child: GlassPanel(
                radius: 22,
                tint: _glassTint,
                borderColor: _glassBorder,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                child: Row(
                  children: [
                    GlassIconButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      size: 38,
                      iconSize: 17,
                      color: _iconColor,
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.book.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: _theme.foreground,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            chapterTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: _theme.secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GlassIconButton(
                      icon: _tts.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      size: 38,
                      iconSize: 20,
                      color: _tts.isPlaying ? AppColors.amber : _iconColor,
                      onTap: _tts.toggle,
                    ),
                    const SizedBox(width: 2),
                    GlassIconButton(
                      icon: Icons.menu_book_rounded,
                      size: 38,
                      iconSize: 18,
                      color: _iconColor,
                      onTap: _openChapters,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar(BookContent? content, double progress) {
    final totalChapters = content?.chapters.length ?? 0;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: IgnorePointer(
        ignoring: !_barsVisible,
        child: AnimatedOpacity(
          opacity: _barsVisible ? 1 : 0,
          duration: const Duration(milliseconds: 240),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: GlassPanel(
                radius: 26,
                tint: _glassTint,
                borderColor: _glassBorder,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(
                          '第 ${_chapterIndex + 1} / $totalChapters 章',
                          style: TextStyle(
                            fontSize: 11,
                            color: _theme.secondary,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${(progress * 100).toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 11,
                            color: _theme.secondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress.clamp(0.0, 1.0).toDouble(),
                        minHeight: 3,
                        backgroundColor: _theme.isDark
                            ? Colors.white.withValues(alpha: 0.12)
                            : Colors.black.withValues(alpha: 0.08),
                        valueColor: const AlwaysStoppedAnimation(
                          AppColors.violet,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GlassIconButton(
                          icon: Icons.format_list_bulleted_rounded,
                          size: 38,
                          iconSize: 18,
                          color: _iconColor,
                          onTap: _openChapters,
                        ),
                        GlassIconButton(
                          icon: Icons.skip_previous_rounded,
                          size: 40,
                          iconSize: 22,
                          color: _iconColor,
                          onTap: _tts.previousChapter,
                        ),
                        _PlayOrb(playing: _tts.isPlaying, onTap: _tts.toggle),
                        GlassIconButton(
                          icon: Icons.skip_next_rounded,
                          size: 40,
                          iconSize: 22,
                          color: _iconColor,
                          onTap: _tts.nextChapter,
                        ),
                        GlassIconButton(
                          icon: Icons.tune_rounded,
                          size: 38,
                          iconSize: 18,
                          color: _iconColor,
                          onTap: _openSettings,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMiniPlayer() {
    return Positioned(
      left: 16,
      right: 16,
      bottom: 0,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: GlassPanel(
            radius: 22,
            tint: _theme.isDark
                ? const Color(0xCC1A1130)
                : Colors.white.withValues(alpha: 0.82),
            borderColor: _glassBorder,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            onTap: () => showPlayerSheet(context),
            child: Row(
              children: [
                const Icon(
                  Icons.graphic_eq_rounded,
                  size: 20,
                  color: AppColors.violet,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _tts.currentSentenceText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, color: _theme.foreground),
                  ),
                ),
                GlassIconButton(
                  icon: _tts.isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  size: 34,
                  iconSize: 18,
                  color: _iconColor,
                  onTap: _tts.toggle,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayOrb extends StatelessWidget {
  const _PlayOrb({required this.playing, required this.onTap});

  final bool playing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppGradients.brand,
          boxShadow: [
            BoxShadow(
              color: AppColors.pinkDeep.withValues(alpha: 0.4),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Icon(
          playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
          size: 30,
          color: Colors.white,
        ),
      ),
    );
  }
}
