import 'package:material_ui/material_ui.dart';

/// 全局配色：深夜紫 + 极光粉青。
class AppColors {
  const AppColors._();

  static const ink = Color(0xFF07040E);
  static const deep = Color(0xFF100A1E);
  static const violet = Color(0xFFA78BFA);
  static const violetDeep = Color(0xFF7C3AED);
  static const pink = Color(0xFFF472B6);
  static const pinkDeep = Color(0xFFEC4899);
  static const cyan = Color(0xFF67E8F9);
  static const amber = Color(0xFFFBBF24);
  static const text = Color(0xFFF5F1FF);
  static const muted = Color(0xFFB9AFD3);
  static const glass = Color(0x14FFFFFF);
  static const glassBorder = Color(0x26FFFFFF);
}

class AppGradients {
  const AppGradients._();

  static const brand = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.violet, AppColors.pink, AppColors.amber],
  );

  static const brandSoft = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8B5CF6), Color(0xFFEC4899)],
  );

  static const covers = <List<Color>>[
    [Color(0xFF7C3AED), Color(0xFF2E1065)],
    [Color(0xFFEC4899), Color(0xFF500724)],
    [Color(0xFF0EA5E9), Color(0xFF082F49)],
    [Color(0xFFF59E0B), Color(0xFF451A03)],
    [Color(0xFF10B981), Color(0xFF022C22)],
    [Color(0xFF8B5CF6), Color(0xFF1E1B4B)],
  ];

  static List<Color> coverFor(int seed) => covers[seed.abs() % covers.length];
}

class AppTheme {
  const AppTheme._();

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.violet,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.violet,
      secondary: AppColors.pink,
      surface: AppColors.deep,
      onSurface: AppColors.text,
      onSurfaceVariant: AppColors.muted,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: Colors.transparent,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      fontFamilyFallback: const [
        'Noto Sans CJK SC',
        'Source Han Sans SC',
        'Noto Sans SC',
        'sans-serif',
      ],
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: Colors.transparent,
        elevation: 0,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF1C1330),
        contentTextStyle: const TextStyle(color: AppColors.text, fontSize: 14),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        insetPadding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: AppColors.violet,
        inactiveTrackColor: Color(0x33FFFFFF),
        thumbColor: Colors.white,
        overlayColor: Color(0x337C3AED),
        trackHeight: 3,
      ),
    );
  }
}

/// 阅读页主题。
class ReadingTheme {
  const ReadingTheme({
    required this.key,
    required this.label,
    required this.background,
    required this.foreground,
    required this.secondary,
    required this.highlight,
    required this.isDark,
  });

  final String key;
  final String label;
  final Color background;
  final Color foreground;
  final Color secondary;
  final Color highlight;
  final bool isDark;

  static const night = ReadingTheme(
    key: 'night',
    label: '深色',
    background: Color(0xFF0A0712),
    foreground: Color(0xFFDCD4EC),
    secondary: Color(0xFF9186AC),
    highlight: Color(0x24A78BFA),
    isDark: true,
  );

  static const light = ReadingTheme(
    key: 'light',
    label: '浅色',
    background: Color(0xFFF6F3FB),
    foreground: Color(0xFF221B33),
    secondary: Color(0xFF6F6584),
    highlight: Color(0x2E8B5CF6),
    isDark: false,
  );

  static const paper = ReadingTheme(
    key: 'paper',
    label: '羊皮纸',
    background: Color(0xFFF3E9D8),
    foreground: Color(0xFF3B2F20),
    secondary: Color(0xFF7B6A52),
    highlight: Color(0x33C08457),
    isDark: false,
  );

  static const all = [night, light, paper];

  static ReadingTheme byKey(String? key) =>
      all.firstWhere((t) => t.key == key, orElse: () => night);
}
