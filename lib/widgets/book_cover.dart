import 'package:material_ui/material_ui.dart';

import '../models/book.dart';
import '../theme/app_theme.dart';

/// 书封：由书名种子生成渐变，叠加玻璃高光与进度。
class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    required this.book,
    this.progress = 0,
    this.radius = 22,
    this.showProgress = true,
  });

  final Book book;
  final double progress;
  final double radius;
  final bool showProgress;

  @override
  Widget build(BuildContext context) {
    final colors = AppGradients.coverFor(book.coverSeed);
    final title = book.title.trim();
    final initial = title.isEmpty ? '书' : title.substring(0, 1);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
        boxShadow: [
          BoxShadow(
            color: colors.first.withValues(alpha: 0.35),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              top: -36,
              right: -36,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.32),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -50,
              left: -30,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.black.withValues(alpha: 0.22),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          book.typeLabel,
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        Icons.graphic_eq_rounded,
                        size: 16,
                        color: Colors.white.withValues(alpha: 0.4),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Center(
                    child: Text(
                      initial,
                      style: TextStyle(
                        fontSize: 54,
                        fontWeight: FontWeight.w600,
                        height: 1,
                        color: Colors.white.withValues(alpha: 0.94),
                        fontFamilyFallback: const [
                          'Noto Serif CJK SC',
                          'Noto Serif SC',
                          'serif',
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (showProgress) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: Stack(
                        children: [
                          Container(
                            height: 3,
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                          FractionallySizedBox(
                            widthFactor: progress.clamp(0.0, 1.0).toDouble(),
                            child: Container(
                              height: 3,
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [Colors.white, Color(0xFFFDE68A)],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      progress <= 0
                          ? '未开始'
                          : '已读 ${(progress * 100).toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize: 9.5,
                        color: Colors.white.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
