import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../services/tts_controller.dart';
import '../theme/app_theme.dart';
import '../theme/glass.dart';
import 'book_cover.dart';

const String appVersion = 'v.0.0.1';

Future<void> showChapterSheet(
  BuildContext context, {
  required BookContent content,
  required int currentIndex,
  required ValueChanged<int> onSelect,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.5),
    builder: (sheetContext) {
      return GlassSheet(
        title: '目录',
        subtitle: '共 ${content.chapters.length} 章 · 点击跳转',
        child: Column(
          children: [
            for (var i = 0; i < content.chapters.length; i++)
              _ChapterTile(
                index: i,
                title: content.chapters[i].title,
                selected: i == currentIndex,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  onSelect(i);
                },
              ),
          ],
        ),
      );
    },
  );
}

class _ChapterTile extends StatelessWidget {
  const _ChapterTile({
    required this.index,
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final int index;
  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.violet.withValues(alpha: 0.16)
              : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? AppColors.violet.withValues(alpha: 0.45)
                : Colors.white.withValues(alpha: 0.06),
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 30,
              child: Text(
                '${index + 1}'.padLeft(2, '0'),
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 0.6,
                  color: selected ? AppColors.violet : AppColors.muted,
                ),
              ),
            ),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? AppColors.text : AppColors.muted,
                ),
              ),
            ),
            if (selected)
              const Icon(
                Icons.graphic_eq_rounded,
                size: 16,
                color: AppColors.violet,
              ),
          ],
        ),
      ),
    );
  }
}

/// 阅读 + 朗读设置。
Future<void> showReaderSettingsSheet(
  BuildContext context, {
  double? fontSize,
  ReadingTheme? readingTheme,
  ValueChanged<double>? onFontSize,
  ValueChanged<ReadingTheme>? onTheme,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.5),
    builder: (_) => _SettingsSheet(
      fontSize: fontSize,
      readingTheme: readingTheme,
      onFontSize: onFontSize,
      onTheme: onTheme,
    ),
  );
}

class _SettingsSheet extends StatefulWidget {
  const _SettingsSheet({
    required this.fontSize,
    required this.readingTheme,
    required this.onFontSize,
    required this.onTheme,
  });

  final double? fontSize;
  final ReadingTheme? readingTheme;
  final ValueChanged<double>? onFontSize;
  final ValueChanged<ReadingTheme>? onTheme;

  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<_SettingsSheet> {
  late double _fontSize;
  late double _rate;
  late ReadingTheme _theme;

  @override
  void initState() {
    super.initState();
    _fontSize = widget.fontSize ?? 18;
    _theme = widget.readingTheme ?? ReadingTheme.night;
    _rate = context.read<TtsController>().rate;
  }

  Widget _section(String title, Widget child) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tts = context.watch<TtsController>();
    return GlassSheet(
      title: '阅读与朗读',
      subtitle: '所有设置只保存在本机',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.fontSize != null)
          _section(
            '字号',
            Row(
              children: [
                const Icon(Icons.text_fields_rounded,
                    size: 18, color: AppColors.muted),
                Expanded(
                  child: Slider(
                    value: _fontSize,
                    min: 15,
                    max: 30,
                    divisions: 15,
                    onChanged: (value) {
                      setState(() => _fontSize = value);
                      widget.onFontSize?.call(value);
                    },
                  ),
                ),
                Text(
                  _fontSize.toStringAsFixed(0),
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          if (widget.readingTheme != null)
          _section(
            '阅读主题',
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final theme in ReadingTheme.all)
                  GlassChip(
                    label: theme.label,
                    selected: theme.key == _theme.key,
                    onTap: () {
                      setState(() => _theme = theme);
                      widget.onTheme?.call(theme);
                    },
                  ),
              ],
            ),
          ),
          _section(
            '朗读语速',
            Row(
              children: [
                Expanded(
                  child: Slider(
                    value: _rate,
                    min: 0.2,
                    max: 1.0,
                    divisions: 16,
                    onChanged: (value) => setState(() => _rate = value),
                    onChangeEnd: (value) => tts.setRate(value),
                  ),
                ),
                SizedBox(
                  width: 46,
                  child: Text(
                    '${(_rate * 2).toStringAsFixed(1)}x',
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ),
              ],
            ),
          ),
          _section(
            '朗读音色',
            tts.voices.isEmpty
                ? const Text(
                    '未检测到中文语音包，可在系统设置中安装「语音合成」引擎与中文语音数据。',
                    style: TextStyle(fontSize: 12.5, color: AppColors.muted, height: 1.5),
                  )
                : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      GlassChip(
                        label: '系统默认',
                        selected: tts.selectedVoice == null,
                        onTap: () => tts.useSystemVoice(),
                      ),
                      for (final voice in tts.voices)
                        GlassChip(
                          label: voice.label,
                          selected: tts.selectedVoice?.id == voice.id,
                          onTap: () => tts.selectVoice(voice),
                        ),
                    ],
                  ),
          ),
          _section(
            '定时关闭',
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                GlassChip(
                  label: '关闭',
                  selected: tts.sleepRemainingSeconds == null,
                  onTap: () => tts.setSleepMinutes(null),
                ),
                for (final minutes in [15, 30, 60])
                  GlassChip(
                    label: '$minutes 分钟',
                    selected: _isSleepSelected(tts, minutes),
                    onTap: () => tts.setSleepMinutes(minutes),
                  ),
                if (tts.sleepRemainingSeconds != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, top: 9),
                    child: Text(
                      '剩余 ${((tts.sleepRemainingSeconds ?? 0) / 60).ceil()} 分钟',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.violet,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          _section(
            '关于',
            Row(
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
                      const Text(
                        '沫兮听书 $appVersion',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '本地 TXT / PDF 朗读 · 数据不上传\ngithub.com/ssmhdssmhd/MoXiTingShu',
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.45,
                          color: AppColors.muted.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool _isSleepSelected(TtsController tts, int minutes) {
    final seconds = tts.sleepRemainingSeconds;
    if (seconds == null) return false;
    return seconds > (minutes - 1) * 60 && seconds <= minutes * 60;
  }
}

/// 播放器。
Future<void> showPlayerSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.5),
    builder: (_) => const _PlayerSheet(),
  );
}

class _PlayerSheet extends StatefulWidget {
  const _PlayerSheet();

  @override
  State<_PlayerSheet> createState() => _PlayerSheetState();
}

class _PlayerSheetState extends State<_PlayerSheet> {
  double? _rate;

  @override
  Widget build(BuildContext context) {
    final tts = context.watch<TtsController>();
    final book = tts.book;
    if (book == null) {
      return const GlassSheet(
        title: '播放器',
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text('还没有正在朗读的书', style: TextStyle(color: AppColors.muted)),
        ),
      );
    }
    final rate = _rate ?? tts.rate;
    final chapter = tts.currentChapter;
    return GlassSheet(
      title: '正在朗读',
      subtitle: '${book.author.isEmpty ? book.typeLabel : book.author} · ${book.chapterCount} 章',
      child: Column(
        children: [
          SizedBox(
            width: 150,
            child: AspectRatio(
              aspectRatio: 0.74,
              child: BookCover(book: book, progress: tts.bookProgress),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            book.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            chapter?.title ?? '',
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
          ),
          const SizedBox(height: 14),
          GlassPanel(
            radius: 16,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: SizedBox(
              width: double.infinity,
              child: Text(
                tts.currentSentenceText,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.6,
                  color: AppColors.text,
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GlassIconButton(
                icon: Icons.skip_previous_rounded,
                size: 44,
                onTap: tts.previousSentence,
              ),
              const SizedBox(width: 22),
              _BigPlayButton(
                playing: tts.isPlaying,
                onTap: tts.toggle,
              ),
              const SizedBox(width: 22),
              GlassIconButton(
                icon: Icons.skip_next_rounded,
                size: 44,
                onTap: tts.nextSentence,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.speed_rounded, size: 18, color: AppColors.muted),
              Expanded(
                child: Slider(
                  value: rate,
                  min: 0.2,
                  max: 1.0,
                  divisions: 16,
                  onChanged: (value) => setState(() => _rate = value),
                  onChangeEnd: (value) => tts.setRate(value),
                ),
              ),
              SizedBox(
                width: 44,
                child: Text(
                  '${(rate * 2).toStringAsFixed(1)}x',
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final minutes in [15, 30, 60])
                GlassChip(
                  label: '$minutes 分钟',
                  selected: _sleepSelected(tts, minutes),
                  onTap: () => tts.setSleepMinutes(minutes),
                ),
              if (tts.sleepRemainingSeconds != null)
                GlassChip(
                  label: '关闭定时',
                  selected: false,
                  onTap: () => tts.setSleepMinutes(null),
                ),
            ],
          ),
        ],
      ),
    );
  }

  bool _sleepSelected(TtsController tts, int minutes) {
    final seconds = tts.sleepRemainingSeconds;
    if (seconds == null) return false;
    return seconds > (minutes - 1) * 60 && seconds <= minutes * 60;
  }
}

class _BigPlayButton extends StatelessWidget {
  const _BigPlayButton({required this.playing, required this.onTap});

  final bool playing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 68,
        height: 68,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppGradients.brand,
          boxShadow: [
            BoxShadow(
              color: AppColors.pinkDeep.withValues(alpha: 0.45),
              blurRadius: 26,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Icon(
          playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
          size: 34,
          color: Colors.white,
        ),
      ),
    );
  }
}

enum BookAction { read, restart, delete }

Future<BookAction?> showBookActionsSheet(
  BuildContext context, {
  required Book book,
}) {
  return showModalBottomSheet<BookAction>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.5),
    builder: (sheetContext) {
      return GlassSheet(
        title: book.title,
        subtitle: '${book.author.isEmpty ? '未知作者' : book.author} · ${book.chapterCount} 章 · ${book.sizeLabel}',
        child: Column(
          children: [
            _ActionTile(
              icon: Icons.play_circle_outline_rounded,
              label: '继续阅读',
              onTap: () => Navigator.of(sheetContext).pop(BookAction.read),
            ),
            _ActionTile(
              icon: Icons.restart_alt_rounded,
              label: '从头开始',
              onTap: () => Navigator.of(sheetContext).pop(BookAction.restart),
            ),
            _ActionTile(
              icon: Icons.delete_outline_rounded,
              label: '从书架删除',
              danger: true,
              onTap: () => Navigator.of(sheetContext).pop(BookAction.delete),
            ),
          ],
        ),
      );
    },
  );
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? const Color(0xFFFB7185) : AppColors.text;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
            const Spacer(),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: color.withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }
}

Future<bool> confirmDeleteBook(BuildContext context, Book book) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    builder: (dialogContext) {
      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: GlassPanel(
          radius: 26,
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.delete_outline_rounded,
                size: 30,
                color: Color(0xFFFB7185),
              ),
              const SizedBox(height: 14),
              Text(
                '删除《${book.title}》？',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                '书籍正文与阅读进度将从本机移除，此操作不可撤销。',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.5,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.of(dialogContext).pop(false),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text(
                          '取消',
                          style: TextStyle(color: AppColors.muted, fontSize: 14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.of(dialogContext).pop(true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFF43F5E), Color(0xFFBE123C)],
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text(
                          '删除',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  return result ?? false;
}
