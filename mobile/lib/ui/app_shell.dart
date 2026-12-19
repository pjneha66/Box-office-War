/// Responsive App Shell: portrait bottom navigation on phones, side
/// NavigationRail on tablets/landscape (>=720dp), GLSL cinema masthead,
/// unified calendar time controls (+1D, +1W, +1M, Auto/Pause), Isolate
/// progress indicator, and rich bankruptcy / recovery screen.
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
import 'visuals/bow_shaders.dart';
import 'visuals/cinematic_art.dart';
import 'widgets/common_widgets.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.controller});
  final GameController controller;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int _tab = 0;
  int _companyInitialSub = 0;
  int _moviesInitialSub = 0;
  int _ottInitialSub = 0;
  int _navNonce = 0;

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
      switch (code) {
        case 'create':
          _tab = 1;
          _moviesInitialSub = 1;
        case 'ott':
          _tab = 2;
          _ottInitialSub = 0;
        case 'market':
          _tab = 3;
        case 'treasury':
          _tab = 4;
          _companyInitialSub = 0;
        case 'settings':
          _tab = 4;
          _companyInitialSub = 6;
        case 'studio':
          _tab = 4;
          _companyInitialSub = 2;
        default:
          _tab = 0;
      }
    });
  }

  void _jumpTo(int tab, {int? subTab, int? movieId}) {
    if (movieId != null && movieId > 0) c.setFocusMovie(movieId);
    setState(() {
      _tab = tab;
      _navNonce++;
      if (subTab != null) {
        if (tab == 1) _moviesInitialSub = subTab;
        if (tab == 2) _ottInitialSub = subTab;
        if (tab == 4) _companyInitialSub = subTab;
      }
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

  Future<void> _confirmNewEmpire() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Start a New Empire?'),
        content: const Text('Your current autosave will be cleared. Manual save slots stay safe.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ActionButton(label: 'Clear & Restart', onPressed: () => Navigator.pop(ctx, true)),
        ],
      ),
    );
    if (ok == true) c.closeCareer();
  }

  @override
  Widget build(BuildContext context) {
    final w = c.state;
    if (w == null) return const SizedBox.shrink();
    final pc = w.playerCompany;
    final plat = c.activeOttPlatform;
    final colors = context.bow;
    final t = Theme.of(context).textTheme;

    if (w.gameOver) {
      final myMovies = w.movies.where((m) => m.ownerCompanyId == pc.id).toList();
      final peakGross = myMovies.fold(0.0, (mx, m) => m.worldwideGrossM > mx ? m.worldwideGrossM : mx);
      return Scaffold(
        backgroundColor: colors.bg,
        body: BowShaderBackdrop(
          kind: BowShaderKind.studioLot,
          warmth: 0.4,
          reducedMotion: c.reducedMotion,
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: PanelCard(
                  borderColor: colors.bad,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CompanyLogoMark(name: pc.name, id: pc.id, size: 52),
                      const SizedBox(height: 12),
                      Text(w.gameOverTitle, style: t.headlineSmall, textAlign: TextAlign.center),
                      const SizedBox(height: 6),
                      Text(w.gameOverReason, style: t.bodyMedium, textAlign: TextAlign.center),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          StatChip(label: 'Years', value: '${w.calendar.elapsedYears + 1}'),
                          StatChip(label: 'Movies', value: '${myMovies.length}'),
                          StatChip(label: 'Peak Gross', value: SimMath.formatMoney(peakGross)),
                          StatChip(label: 'Awards', value: '${pc.awardsCount}'),
                        ],
                      ),
                      const SizedBox(height: 18),
                      if (c.slots.any((s) => s.exists)) ...[
                        ActionButton(
                          label: 'Load Latest Manual Save',
                          outlined: true,
                          color: colors.ottAccent,
                          onPressed: () {
                            final latest = c.slots.where((s) => s.exists).last;
                            c.loadSlot(latest.slot);
                          },
                        ),
                        const SizedBox(height: 8),
                      ],
                      ActionButton(label: 'Start New Empire', onPressed: _confirmNewEmpire),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final pages = [
      HomeTab(
        key: ValueKey('home_${c.careerEpoch}'),
        controller: c,
        onJumpTab: (i, {int? subTab, int? movieId}) =>
            _jumpTo(i, subTab: subTab, movieId: movieId),
      ),
      MoviesTab(
        key: ValueKey('movies_${c.careerEpoch}_${_moviesInitialSub}_$_navNonce'),
        controller: c,
        initialSubTab: _moviesInitialSub,
      ),
      OttTab(
        key: ValueKey('ott_${c.careerEpoch}_$_ottInitialSub'),
        controller: c,
        initialSubTab: _ottInitialSub,
        onOpenMovieWizard: ({bool directToOtt = true, String genreId = ''}) {
          c.requestMovieWizard(directToOtt: directToOtt, genreId: genreId);
          _jumpTo(1, subTab: 1);
        },
      ),
      MarketTab(
        key: ValueKey('market_${c.careerEpoch}'),
        controller: c,
      ),
      CompanyTab(
        key: ValueKey('company_${c.careerEpoch}_${_companyInitialSub}_$_navNonce'),
        controller: c,
        initialSubTab: _companyInitialSub,
      ),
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
                  // Cinematic masthead with subtle title_rays shader & company emblem
                  SizedBox(
                    height: 60,
                    child: BowShaderBackdrop(
                      kind: BowShaderKind.titleRays,
                      warmth: colors.isDark ? 1.0 : 0.25,
                      opacity: colors.isDark ? 0.24 : 0.06,
                      reducedMotion: c.reducedMotion,
                      batterySaver: c.batterySaver,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: colors.line, width: 0.8)),
                        ),
                        child: Row(
                          children: [
                            CompanyLogoMark(
                              name: pc.name,
                              id: pc.id,
                              isStreamer: w.origin == CareerOrigin.indieOttStartup ||
                                  w.origin == CareerOrigin.establishedStreamer,
                              size: 36,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(pc.name, style: t.titleLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
                                  Text(
                                    '${w.calendar.current.shortLabel} · ${SimMath.formatMoney(pc.cashM)}'
                                    '${plat != null ? ' · ${SimMath.formatMillions(plat.totalPaidSubscribersM)} subs' : ''}',
                                    style: t.labelSmall,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            if (w.openDecisions.isNotEmpty)
                              IconButton(
                                tooltip: '${w.openDecisions.length} urgent decision(s)',
                                onPressed: () => setState(() => _tab = 0),
                                icon: Badge.count(
                                  count: w.openDecisions.length,
                                  backgroundColor: colors.bad,
                                  child: Icon(Icons.notifications_active_outlined, color: colors.gold),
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
                    ),
                  ),
                  if (c.advancing)
                    LinearProgressIndicator(minHeight: 2.5, color: colors.gold, backgroundColor: colors.surfaceAlt),
                  Expanded(
                    child: IndexedStack(
                      key: ValueKey('stack_${c.careerEpoch}'),
                      index: _tab,
                      children: [
                        for (var i = 0; i < pages.length; i++)
                          TickerMode(enabled: _tab == i, child: pages[i]),
                      ],
                    ),
                  ),
                  // Unified calendar fast-forward bar (true calendar end-of-month!)
                  Container(
                    padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      border: Border(top: BorderSide(color: colors.line, width: 0.8)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: ActionButton(
                            label: '+1D',
                            outlined: true,
                            onPressed: c.advancing ? null : () => _step(1),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ActionButton(
                            label: '+1W',
                            onPressed: c.advancing ? null : () => _step(7),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ActionButton(
                            label: '+1M',
                            outlined: true,
                            color: colors.ottAccent,
                            onPressed: c.advancing
                                ? null
                                : () => _step(
                                      w.calendar.current.daysRemainingInMonth > 0
                                          ? w.calendar.current.daysRemainingInMonth
                                          : 30,
                                    ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton.filledTonal(
                          tooltip: c.autoPlay ? 'Pause auto-play' : 'Auto-play weekly',
                          style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
                          onPressed: c.advancing ? null : c.toggleAutoPlay,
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
