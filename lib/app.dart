import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'screens/home_screen.dart';
import 'services/tts_controller.dart';
import 'state/library_controller.dart';
import 'theme/app_theme.dart';

class MoxiApp extends StatelessWidget {
  const MoxiApp({super.key, required this.library, required this.tts});

  final LibraryController library;
  final TtsController tts;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<LibraryController>.value(value: library),
        ChangeNotifierProvider<TtsController>.value(value: tts),
      ],
      child: MaterialApp(
        title: '沫兮听书',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(),
        home: const HomeScreen(),
      ),
    );
  }
}
