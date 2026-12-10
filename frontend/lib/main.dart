import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'state/board_controller.dart';
import 'theme/app_theme.dart';
import 'ui/board_screen.dart';
import 'ui/login_screen.dart';
import 'ui/public_board_screen.dart';
import 'utils/desktop_window.dart';

String? _extractPublicTokenFromUri() {
  if (!kIsWeb) return null;
  final frag = Uri.base.fragment; // e.g. /public/<token>
  if (frag.startsWith('/public/')) {
    final token = frag.substring('/public/'.length).trim();
    if (token.isNotEmpty) return token;
  }
  final segs = Uri.base.pathSegments;
  if (segs.length >= 2 && segs[0] == 'public' && segs[1].isNotEmpty) {
    return segs[1];
  }
  return null;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initDesktopWindow();

  final controller = BoardController(
    startInDemoMode: false,
    startAuthenticated: false,
    initialApiUrl: '',
  )..restoreSession();

  final publicToken = _extractPublicTokenFromUri();
  runApp(
    FlowBoardsApp(
      controller: controller,
      initialPublicToken: publicToken,
    ),
  );
}

class FlowBoardsApp extends StatefulWidget {
  const FlowBoardsApp({
    super.key,
    required this.controller,
    this.initialPublicToken,
  });

  final BoardController controller;
  final String? initialPublicToken;

  @override
  State<FlowBoardsApp> createState() => _FlowBoardsAppState();
}

class _FlowBoardsAppState extends State<FlowBoardsApp> {
  String? _publicToken;

  @override
  void initState() {
    super.initState();
    _publicToken = widget.initialPublicToken;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final board = widget.controller.activeBoard;
        final accent = board != null
            ? AppTheme.parseHex(board.themeHex)
            : AppTheme.defaultAccent;

        return MaterialApp(
          title: 'FlowBoards',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(accent),
          darkTheme: AppTheme.dark(accent),
          themeMode: widget.controller.themeMode,
          home: _publicToken != null
              ? PublicBoardScreen(
                  serverUrl: kIsWeb
                      ? Uri.base.origin
                      : widget.controller.apiBaseUrl,
                  shareToken: _publicToken!,
                  onBackToLogin: () => setState(() => _publicToken = null),
                )
              : (widget.controller.isAuthenticated
                  ? BoardScreen(controller: widget.controller)
                  : LoginScreen(controller: widget.controller)),
        );
      },
    );
  }
}
