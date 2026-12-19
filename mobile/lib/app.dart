/// Root Flutter application widget wiring `GameController`, Dark/Light themes,
/// Start Screen, and responsive 5-tab AppShell.
library;

import 'package:flutter/material.dart';
import 'services/game_controller.dart';
import 'ui/app_shell.dart';
import 'ui/start/start_screen.dart';
import 'ui/theme/app_theme.dart';

class BoxOfficeApp extends StatefulWidget {
  const BoxOfficeApp({super.key});

  @override
  State<BoxOfficeApp> createState() => _BoxOfficeAppState();
}

class _BoxOfficeAppState extends State<BoxOfficeApp> {
  final GameController _controller = GameController();

  @override
  void initState() {
    super.initState();
    _controller.init();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final palette = _controller.isDarkTheme ? BowColors.dark : BowColors.light;
        return MaterialApp(
          title: 'Box Office War',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(palette),
          home: !_controller.ready
              ? Scaffold(
                  backgroundColor: palette.bg,
                  body: const Center(child: CircularProgressIndicator()),
                )
              : (_controller.hasGame
                  ? AppShell(controller: _controller)
                  : StartScreen(controller: _controller)),
        );
      },
    );
  }
}
