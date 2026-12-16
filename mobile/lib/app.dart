import 'package:flutter/material.dart';
import 'services/game_controller.dart';
import 'ui/shell.dart';
import 'ui/start_screen.dart';
import 'ui/theme.dart';
import 'ui/widgets.dart';

class BowApp extends StatelessWidget {
  const BowApp({super.key, required this.controller});
  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final palette = BowPalette.byId(controller.game?.themeId ?? 'frontpage');
        return MaterialApp(
          title: 'Box Office War',
          debugShowCheckedModeBanner: false,
          theme: buildBowTheme(palette),
          home: !controller.ready
              ? const _BootScreen()
              : (!controller.hasGame ? StartScreen(controller: controller) : Shell(controller: controller)),
        );
      },
    );
  }
}

class _BootScreen extends StatelessWidget {
  const _BootScreen();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: p.ink,
      body: Stack(fit: StackFit.expand, children: [
        const BowShader(asset: 'shaders/studio_lot.frag', warmth: 0.6),
        DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [p.ink.withValues(alpha: 0.25), p.ink.withValues(alpha: 0.85), p.ink], stops: const [0, 0.65, 1]))),
        SafeArea(child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 58, height: 58, alignment: Alignment.center, decoration: BoxDecoration(color: p.ember, borderRadius: BorderRadius.circular(17)), child: Text('B', style: TextStyle(color: p.ink, fontFamily: 'serif', fontWeight: FontWeight.w900, fontSize: 36, height: 1))),
          const SizedBox(height: 20),
          Text('Box Office War', style: t.displayMedium?.copyWith(fontSize: 34)),
          const SizedBox(height: 6),
          Text('NATIVE EDITION', style: t.labelMedium?.copyWith(color: p.ember, letterSpacing: 2)),
          const SizedBox(height: 26),
          SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: p.ember)),
          const SizedBox(height: 12),
          Text('Opening the studio files…', style: t.bodySmall),
        ]))),
      ]),
    );
  }
}
