import 'package:flutter/material.dart';

import 'state/board_controller.dart';
import 'theme/app_theme.dart';
import 'ui/board_screen.dart';
import 'ui/login_screen.dart';
import 'utils/desktop_window.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initDesktopWindow();

  final controller = BoardController(
    startInDemoMode: false,
    startAuthenticated: false,
    initialApiUrl: '',
  )..restoreSession();
  runApp(FlowBoardsApp(controller: controller));
}

class FlowBoardsApp extends StatelessWidget {
  const FlowBoardsApp({super.key, required this.controller});

  final BoardController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final board = controller.activeBoard;
        final accent = board != null
            ? AppTheme.parseHex(board.themeHex)
            : AppTheme.defaultAccent;

        return MaterialApp(
          title: 'FlowBoards',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(accent),
          darkTheme: AppTheme.dark(accent),
          themeMode: controller.themeMode,
          home: controller.isAuthenticated
              ? BoardScreen(controller: controller)
              : LoginScreen(controller: controller),
        );
      },
    );
  }
}
