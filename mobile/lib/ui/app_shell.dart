/// Responsive App Shell: portrait bottom navigation on phones, side
/// NavigationRail on tablets/landscape (>=720dp), persistent unified calendar
/// time controls (+1D, +1W, +1M, Auto/Pause), and bankruptcy screen.
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../services/game_controller.dart';
import 'company/company_tab.dart';
import 'home/home_tab.dart';
import 'market/market_tab.dart';
import 'movies/movies_tab.dart';
import 'ott/ott_tab.dart';
import 'theme/app_theme.dart';
import 'widgets/common_widgets.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.controller});
  final GameController controller;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int _tab = 0;

  GameController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    c.shortcut.addListener(_handleShortcut);
    WidgetsBinding.instance.addPostFrameCallback((_) => c.consumeShortcut());
  }

  @override
  void dispose() {
    c.shortcut.removeListener(_handleShortcut);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) c.consumeShortcut();
  }

  void _handleShortcut() {
    final code = c.shortcut.value;
    if (code == null || !mounted) return;
    c.shortcut.value = null;
    setState(() {
      _tab = switch (code) {
        'create' => 1,
        'ott' => 2,
        'market' => 3,
        'studio' || 'treasury' || 'settings' => 4,
        _ => 0,
      };
    });
  }

  Future<void> _step(int days) async {
    final report = await c.advanceDays(days);
    if (!mounted || report == null) return;
    if (report.pausedForDecision) {
      setState(() => _tab = 0);
      showFeedback(context, 'Paused: an urgent decision needs your input.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = c.state;
    if (w == null) return const SizedBox.shrink();
    final pc = w.playerCompany;
    final colors = context.bow;
    final t = Theme.of(context).textTheme;

    if (w.gameOver) {
      return Scaffold(
        backgroundColor: colors.bg,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: PanelCard(
                borderColor: colors.bad,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(w.gameOverTitle, style: t.headlineSmall),
                    const SizedBox(height: 8),
                    Text(w.gameOverReason, style: t.bodyMedium, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ActionButton(label: 'Start New Empire', onPressed: c.closeCareer),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final pages = [
      HomeTab(controller: c, onJumpTab: (i) => setState(() => _tab = i)),
      MoviesTab(controller: c),
      OttTab(controller: c),
      MarketTab(controller: c),
      CompanyTab(controller: c),
    ];

    const destinations = [
      (label: 'Home', icon: Icons.home_rounded),
      (label: 'Movies', icon: Icons.movie_creation_outlined),
      (label: 'OTT', icon: Icons.live_tv_rounded),
      (label: 'Market', icon: Icons.equalizer_rounded),
      (label: 'Company', icon: Icons.business_center_rounded),
    ];

    final isWide = MediaQuery.sizeOf(context).width >= 720;

    return Scaffold(
      backgroundColor: colors.bg,
      body: SafeArea(
        bottom: false,
        child: Row(
          children: [
            if (isWide)
              NavigationRail(
                backgroundColor: colors.surface,
                selectedIndex: _tab,
                onDestinationSelected: (i) => setState(() => _tab = i),
                labelType: NavigationRailLabelType.all,
                destinations: [
                  for (final d in destinations)
                    NavigationRailDestination(icon: Icon(d.icon), label: Text(d.label)),
                ],
              ),
            Expanded(
              child: Column(
                children: [
                  // Compact masthead
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 8, 12, 8),
                    decoration: BoxDecoration(
                      color: colors.bg,
                      border: Border(bottom: BorderSide(color: colors.line, width: 0.8)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(pc.name, style: t.titleLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
                              Text(
                                '${w.calendar.current.shortLabel} · ${SimMath.formatMoney(pc.cashM)}'
                                '${w.playerPrimaryPlatform != null ? ' · ${SimMath.formatMillions(w.playerPrimaryPlatform!.totalPaidSubscribersM)} subs' : ''}',
                                style: t.labelSmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Toggle Light/Dark theme',
                          onPressed: c.toggleTheme,
                          icon: Icon(c.isDarkTheme ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: IndexedStack(index: _tab, children: pages),
                  ),
                  // Unified calendar fast-forward bar
                  Container(
                    padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      border: Border(top: BorderSide(color: colors.line, width: 0.8)),
                    ),
                    child: Row(
                      children: [
                        Expanded(child: ActionButton(label: '+1D', outlined: true, onPressed: c.advancing ? null : () => _step(1))),
                        const SizedBox(width: 6),
                        Expanded(child: ActionButton(label: '+1W', onPressed: c.advancing ? null : () => _step(7))),
                        const SizedBox(width: 6),
                        Expanded(child: ActionButton(label: '+1M', outlined: true, color: colors.ottAccent, onPressed: c.advancing ? null : () => _step(30))),
                        const SizedBox(width: 6),
                        IconButton.filledTonal(
                          tooltip: c.autoPlay ? 'Pause auto-play' : 'Auto-play weekly',
                          style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
                          onPressed: c.toggleAutoPlay,
                          icon: Icon(c.autoPlay ? Icons.pause_rounded : Icons.play_arrow_rounded),
                        ),
                      ],
                    ),
                  ),
                  if (!isWide)
                    NavigationBar(
                      backgroundColor: colors.surface,
                      height: 64,
                      selectedIndex: _tab,
                      onDestinationSelected: (i) => setState(() => _tab = i),
                      destinations: [
                        for (final d in destinations)
                          NavigationDestination(icon: Icon(d.icon), label: d.label),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
