import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'services/book_repository.dart';
import 'services/tts_controller.dart';
import 'state/library_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final repository = await BookRepository.create();
  final library = LibraryController(repository);
  final tts = TtsController();
  tts.onProgress = library.saveReadingProgress;

  await library.init();
  await tts.init();

  runApp(MoxiApp(library: library, tts: tts));
}
