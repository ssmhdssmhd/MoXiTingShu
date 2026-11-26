import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../services/tts_controller.dart';
import '../state/library_controller.dart';
import '../theme/app_theme.dart';
import '../theme/glass.dart';
import '../widgets/book_cover.dart';
import '../widgets/sheets.dart';
import 'reader_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  bool _searching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Book> _filtered(List<Book> books) {
    final query = _query.trim();
    if (query.isEmpty) return books;
    return books
        .where((book) =>
            book.title.contains(query) ||
            book.author.contains(query) ||
            book.fileName.contains(query))
        .toList();
  }

  Future<void> _importFile() async {
    final library = context.read<LibraryController>();
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: '选择 TXT 或 PDF 文件',
        type: FileType.custom,
        allowedExtensions: const ['txt', 'pdf'],
      );
      if (picked == null) return;
      final path = picked.path;
      if (path == null) {
        if (mounted) {
          showGlassSnack(
            context,
            '无法读取所选文件',
            icon: Icons.error_outline_rounded,
          );
        }
        return;
      }
      final name = picked.name.isNotEmpty
          ? picked.name
          : path.split('/').last;
      if (!mounted) return;
      final book = await runWithGlassLoading(
        context,
        message: '正在解析《$name》…\n大文件需要一点时间',
        task: () => library.importFile(path, name),
      );
      if (!mounted) return;
      showGlassSnack(
        context,
        '《${book.title}》已加入书架',
        icon: Icons.check_circle_rounded,
      );
    } catch (error) {
      if (mounted) {
        showGlassSnack(
          context,
          '导入失败：$error',
          icon: Icons.error_outline_rounded,
        );
      }
    }
  }

  void _openBook(Book book, {bool autoPlay = false}) {
    unawaited(
      Navigator.of(context).push(
        glassPageRoute(
          ReaderScreen(book: book, autoPlay: autoPlay),
        ),
      ),
    );
  }

  Future<void> _bookActions(Book book) async {
    final action = await showBookActionsSheet(context, book: book);
    if (!mounted || action == null) return;
    final library = context.read<LibraryController>();
    if (action == BookAction.read) {
      _openBook(book);
      return;
    }
    if (action == BookAction.restart) {
      library.saveReadingProgress(book.id, 0, 0, 0);
      _openBook(book);
      return;
    }
    final confirmed = await confirmDeleteBook(context, book);
    if (!confirmed || !mounted) return;
    await library.deleteBook(book);
    if (mounted) {
      showGlassSnack(
        context,
        '已删除《${book.title}》',
        icon: Icons.delete_outline_rounded,
      );
    }
  }

  void _toggleSearch() {
    setState(() {
      _searching = !_searching;
      if (!_searching) {
        _query = '';
        _searchController.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryController>();
    final tts = context.watch<TtsController>();
    final books = _filtered(library.books);

    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              CustomScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(child: _buildHeader()),
                  if (_searching)
                    SliverToBoxAdapter(child: _buildSearchField()),
                  if (library.books.isNotEmpty)
                    SliverToBoxAdapter(
                      child: _buildContinueCard(library, tts),
                    ),
                  SliverToBoxAdapter(child: _buildSectionHeader(library)),
                  if (library.loading)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.only(top: 40),
                        child: Center(
                          child: SizedBox(
                            width: 30,
                            height: 30,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              valueColor: AlwaysStoppedAnimation(
                                AppColors.violet,
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  else if (books.isEmpty)
                    SliverToBoxAdapter(
                      child: _buildEmptyState(library.isEmpty),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 18,
                          crossAxisSpacing: 14,
                          childAspectRatio: 0.64,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final book = books[index];
                            return _BookTile(
                              book: book,
                              progress: library.fractionOf(book.id),
                              onTap: () => _openBook(book),
                              onLongPress: () => _bookActions(book),
                            );
                          },
                          childCount: books.length,
                        ),
                      ),
                    ),
                  const SliverToBoxAdapter(child: SizedBox(height: 132)),
                ],
              ),
              Positioned(
                right: 20,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 26),
                    child: GradientButton(
                      label: '导入文件',
                      icon: Icons.add_rounded,
                      onTap: _importFile,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.asset(
              'assets/images/app_icon.png',
              width: 44,
              height: 44,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GradientText(
                  '沫兮听书',
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '让文字开口说话 · 本地真人朗读',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.muted.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
          GlassIconButton(
            icon: _searching ? Icons.close_rounded : Icons.search_rounded,
            size: 40,
            iconSize: 19,
            onTap: _toggleSearch,
          ),
          const SizedBox(width: 8),
          GlassIconButton(
            icon: Icons.tune_rounded,
            size: 40,
            iconSize: 18,
            onTap: () => showReaderSettingsSheet(context),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
      child: GlassPanel(
        radius: 18,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        child: TextField(
          controller: _searchController,
          autofocus: true,
          onChanged: (value) => setState(() => _query = value),
          cursorColor: AppColors.violet,
          style: const TextStyle(fontSize: 14, color: AppColors.text),
          decoration: InputDecoration(
            border: InputBorder.none,
            icon: Icon(
              Icons.search_rounded,
              size: 18,
              color: Colors.white.withValues(alpha: 0.5),
            ),
            hintText: '搜索书名、作者或文件名',
            hintStyle: TextStyle(
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.4),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContinueCard(LibraryController library, TtsController tts) {
    final book = library.books.first;
    final progress = library.fractionOf(book.id);
    final playing = tts.isActiveBook(book.id) && tts.isPlaying;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 2),
      child: GlassPanel(
        radius: 26,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            SizedBox(
              width: 64,
              height: 86,
              child: BookCover(
                book: book,
                progress: progress,
                radius: 16,
                showProgress: false,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppColors.violet,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        playing ? '正在朗读' : '继续收听',
                        style: TextStyle(
                          fontSize: 10.5,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w600,
                          color: AppColors.violet,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    book.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    progress <= 0
                        ? '共 ${book.chapterCount} 章 · ${book.sizeLabel}'
                        : '已读 ${(progress * 100).toStringAsFixed(0)}% · 共 ${book.chapterCount} 章',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: Stack(
                      children: [
                        Container(
                          height: 3,
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                        FractionallySizedBox(
                          widthFactor: progress.clamp(0.0, 1.0).toDouble(),
                          child: Container(
                            height: 3,
                            decoration: const BoxDecoration(
                              gradient: AppGradients.brand,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: playing ? tts.pause : () => _openBook(book, autoPlay: true),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppGradients.brand,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.pinkDeep.withValues(alpha: 0.4),
                      blurRadius: 18,
                      offset: const Offset(0, 7),
                    ),
                  ],
                ),
                child: Icon(
                  playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(LibraryController library) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 14),
      child: Row(
        children: [
          const Text(
            '我的书架',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.1),
              ),
            ),
            child: Text(
              '${library.books.length}',
              style: const TextStyle(
                fontSize: 10.5,
                color: AppColors.muted,
              ),
            ),
          ),
          const Spacer(),
          Text(
            library.totalChars >= 10000
                ? '${(library.totalChars / 10000).toStringAsFixed(1)} 万字'
                : '${library.totalChars} 字',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.muted.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool emptyLibrary) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: GlassPanel(
        radius: 26,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppGradients.brandSoft,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.violetDeep.withValues(alpha: 0.45),
                    blurRadius: 26,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(
                Icons.auto_stories_rounded,
                size: 30,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              emptyLibrary ? '书架还空着' : '没有找到匹配的书',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              emptyLibrary
                  ? '导入 TXT 或 PDF，让沫兮读给你听。\n所有文件都只保存在本机。'
                  : '试试其他书名或作者关键词。',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.6,
                color: AppColors.muted,
              ),
            ),
            if (emptyLibrary) ...[
              const SizedBox(height: 22),
              GradientButton(
                label: '导入第一本书',
                icon: Icons.file_open_rounded,
                onTap: _importFile,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BookTile extends StatelessWidget {
  const _BookTile({
    required this.book,
    required this.progress,
    required this.onTap,
    required this.onLongPress,
  });

  final Book book;
  final double progress;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: BookCover(book: book, progress: progress),
          ),
          const SizedBox(height: 10),
          Text(
            book.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${book.chapterCount} 章 · ${book.sizeLabel}',
            style: const TextStyle(fontSize: 10.5, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
