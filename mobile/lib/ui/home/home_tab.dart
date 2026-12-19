/// CEO Office (Home): editorial trade masthead with `print_ink.frag` backdrop,
/// career progression tier ladder, dismissible onboarding checklist, executive
/// memos, urgent decision inbox with full consequence readouts, active poster
/// slate, today's box office + OTT pulse, competitor feed, and trade wire.
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../visuals/bow_shaders.dart';
import '../visuals/cinematic_art.dart';
import '../widgets/common_widgets.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key, required this.controller, required this.onJumpTab});
  final GameController controller;
  final void Function(int tabIndex, {int? subTab, int? movieId}) onJumpTab;

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  bool _checklistDismissed = false;
  bool _expandDecisions = false;
  bool _expandNews = false;

  GameController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.markNewsSeen());
  }

  @override
  Widget build(BuildContext context) {
    final w = controller.state!;
    final pc = w.playerCompany;
    final plat = controller.activeOttPlatform;
    final c = context.bow;
    final t = Theme.of(context).textTheme;

    final myMovies = w.movies.where((m) => m.ownerCompanyId == pc.id).toList();
    final activeMovies = myMovies
        .where((m) => m.phase != ProductionPhase.released && m.phase != ProductionPhase.cancelled)
        .toList();
    final runningMovies = myMovies.where((m) => m.inTheaters).toList();
    final upcomingPremieres = myMovies
        .where((m) => m.phase == ProductionPhase.ready && m.plannedReleaseDay >= w.calendar.dayIndex)
        .toList()
      ..sort((a, b) => a.plannedReleaseDay.compareTo(b.plannedReleaseDay));
    final mySeries = w.series.where((s) => s.ownerCompanyId == pc.id).toList();
    final lastMonth = pc.ledger.monthlyHistory.isNotEmpty ? pc.ledger.monthlyHistory.last : null;
    final decisions = w.openDecisions;
    final tier = ProgressionSystem.currentTier(w, activePlatform: plat);
    final memos = ProgressionSystem.executiveMemos(w, activePlatform: plat);
    final def = ContentData.originDef(w.origin);
    final todayBoM = runningMovies.fold(
      0.0,
      (s, m) => s + (m.dailyHistory.isNotEmpty ? m.dailyHistory.last.grossM : 0.0),
    );
    final rivalMoves = w.news
        .where((n) => n.sourceEntityId != pc.id &&
            (n.category == NewsCategory.acquisition ||
                n.category == NewsCategory.priceChange ||
                n.category == NewsCategory.boxOfficeRecord ||
                n.category == NewsCategory.subscriptionWar))
        .take(4)
        .toList();

    final hasMovie = myMovies.isNotEmpty;
    final hasOttOrSeries = mySeries.isNotEmpty || (plat != null && w.origin != CareerOrigin.indieOttStartup && w.origin != CareerOrigin.establishedStreamer);
    final hasMonth = pc.ledger.monthlyHistory.isNotEmpty;
    final showChecklist = !_checklistDismissed && !(hasMovie && hasOttOrSeries && hasMonth);

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      children: [
        // ── Editorial CEO Hero Masthead (print_ink.frag) ─────────────────────
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BowShaderBackdrop(
            kind: BowShaderKind.printInk,
            warmth: c.isDark ? 1.0 : 0.25,
            opacity: c.isDark ? 0.35 : 0.14,
            reducedMotion: controller.reducedMotion,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: c.gold.withValues(alpha: 0.45)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'CEO OFFICE · ${tier.trackLabel.toUpperCase()}',
                          style: t.labelSmall?.copyWith(color: c.gold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('REP ${pc.reputation.round()}/100', style: t.labelSmall?.copyWith(color: c.text)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('${tier.tierName}', style: t.headlineSmall),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: tier.progress,
                      minHeight: 5,
                      backgroundColor: c.surfaceAlt,
                      color: c.gold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tier.tierIndex >= 3
                        ? tier.perksUnlocked
                        : 'Next: ${tier.nextTierName} — ${tier.requirementSummary}',
                    style: t.bodySmall,
                  ),
                  if (!w.sandboxMode) ...[
                    const SizedBox(height: 6),
                    Text(
                      '${w.objectiveComplete ? '✓' : '◎'} Objective: ${def.objectiveTitle}',
                      style: t.labelSmall?.copyWith(color: w.objectiveComplete ? c.good : c.muted),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // ── v60 Entertainment Empire Command Strip ────────────────────────────
        PanelCard(
          borderColor: w.empire.emergencyStop
              ? c.bad
              : (w.empire.pendingApprovals.isNotEmpty ? c.warn : c.gold.withValues(alpha: 0.45)),
          onTap: () => widget.onJumpTab(4, subTab: 1),
          child: Row(
            children: [
              Icon(Icons.account_tree_rounded, color: w.empire.emergencyStop ? c.bad : c.gold, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'EMPIRE COMMAND · ${EraSystem.currentEra(w).label.toUpperCase()}',
                      style: t.labelSmall?.copyWith(color: w.empire.emergencyStop ? c.bad : c.gold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      w.empire.emergencyStop
                          ? 'Emergency Stop active · tap to resume'
                          : '${w.empire.gameStudios.length} game studio(s) · ${w.empire.socialPlatforms.length} social app(s) · ${w.empire.pendingApprovals.length} approval(s)',
                      style: t.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, size: 20),
            ],
          ),
        ),
        const SizedBox(height: 10),

        if (w.objectiveComplete) ...[
          MilestoneCelebration(
            title: 'Career Objective Achieved!',
            subtitle: '${pc.name} completed "${def.objectiveTitle}". Keep building your global empire!',
          ),
          const SizedBox(height: 10),
        ],

        if (controller.lastMigrationNotice.isNotEmpty) ...[
          PanelCard(
            borderColor: c.gold,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('SAVE MIGRATION REPORT', style: t.labelMedium?.copyWith(color: c.gold)),
                      const SizedBox(height: 4),
                      Text(controller.lastMigrationNotice, style: t.bodySmall),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Dismiss',
                  onPressed: controller.dismissMigrationNotice,
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],

        if (showChecklist) ...[
          PanelCard(
            borderColor: c.gold,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('FIRST STEPS CHECKLIST', style: t.labelMedium?.copyWith(color: c.gold)),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _checklistDismissed = true),
                      child: const Text('Dismiss'),
                    ),
                  ],
                ),
                _CheckItem(
                  done: hasMovie,
                  label: 'Greenlight your first Movie in the Wizard',
                  onTap: () => widget.onJumpTab(1, subTab: 1),
                ),
                _CheckItem(
                  done: hasOttOrSeries,
                  label: plat != null
                      ? 'Order an Original Series on ${plat.name}'
                      : 'Launch your own OTT streaming service',
                  onTap: () => widget.onJumpTab(2, subTab: plat != null ? 1 : 0),
                ),
                _CheckItem(
                  done: hasMonth,
                  label: 'Advance +1M to review your first division P&L',
                  onTap: () => widget.onJumpTab(4, subTab: 0),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],

        // ── Executive KPI Grid (accurate Movie vs OTT separation!) ───────────
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.55,
          children: [
            KpiTile(
              label: 'Treasury Cash',
              value: SimMath.formatMoney(pc.cashM),
              sub: 'Debt ${SimMath.formatMoney(pc.totalDebtM)} · ${pc.creditRating}',
              accent: pc.cashM < pc.weeklyOverheadM * 8 ? c.bad : c.good,
            ),
            KpiTile(
              label: 'Movie Division',
              value: lastMonth != null
                  ? SimMath.formatMoney(lastMonth.movieOperatingNet)
                  : SimMath.formatMoney(pc.ledger.currentWeekTx[TxCategory.theatricalDomestic.id] ?? 0),
              sub: lastMonth != null
                  ? 'Last mo · Today BO ${SimMath.formatMoney(todayBoM)}'
                  : 'Dom wk · ${runningMovies.length} in theaters',
              accent: c.accent,
            ),
            KpiTile(
              label: plat != null ? plat.name : 'OTT Business',
              value: plat != null ? SimMath.formatMillions(plat.totalPaidSubscribersM) : 'Not launched',
              sub: plat != null
                  ? 'Churn ${(plat.currentChurnRateMonthly * 100).toStringAsFixed(1)}% · ${SimMath.formatMoney(plat.currentOperatingProfitMonthlyM)}/mo'
                  : 'Tap OTT tab to launch',
              accent: c.ottAccent,
            ),
            KpiTile(
              label: 'BO Share · Awards',
              value: '${(pc.marketShareBo * 100).toStringAsFixed(1)}%',
              sub: '${pc.awardsCount} trophies · ${pc.ownedCinemaScreens} screens',
              accent: c.gold,
            ),
          ],
        ),
        const SizedBox(height: 12),

        // ── Executive Memos (Recommended Strategic Actions) ───────────────────
        if (memos.isNotEmpty) ...[
          const SectionHeader('Executive memos', trailing: 'Live advisories'),
          for (final memo in memos.take(4)) ...[
            PanelCard(
              borderColor: memo.urgency == 'high' ? c.bad : (memo.urgency == 'normal' ? c.ottAccent : null),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          memo.senderRole.toUpperCase(),
                          style: t.labelSmall?.copyWith(
                            color: memo.urgency == 'high' ? c.bad : c.ottAccent,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(memo.title, style: t.titleMedium),
                        const SizedBox(height: 2),
                        Text(memo.body, style: t.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ActionButton(
                    label: memo.actionLabel,
                    outlined: true,
                    color: memo.urgency == 'high' ? c.bad : c.accent,
                    onPressed: () => widget.onJumpTab(memo.targetTab),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],

        // ── Urgent Decisions Inbox (Full descriptions + Expiry!) ─────────────
        if (decisions.isNotEmpty) ...[
          SectionHeader(
            'Urgent decisions',
            trailing: '${decisions.length} open',
          ),
          for (final d in (_expandDecisions ? decisions : decisions.take(3))) ...[
            PanelCard(
              borderColor: c.bad,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(d.title, style: t.titleMedium)),
                      Text(
                        'Due ${w.calendar.resolve(d.expiresDay).shortLabel}',
                        style: t.labelSmall?.copyWith(color: c.bad),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(d.prompt, style: t.bodySmall),
                  const SizedBox(height: 8),
                  for (final opt in d.options) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            alignment: Alignment.centerLeft,
                            side: BorderSide(color: c.line),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                          onPressed: () {
                            final r = controller.perform(
                              (st) => TalentAwardsEventsSystem.resolveDecision(st, d.id, opt.id),
                            );
                            showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                          },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(opt.label, style: TextStyle(fontWeight: FontWeight.w700, color: c.text, fontSize: 13)),
                              if (opt.description.isNotEmpty)
                                Text(opt.description, style: t.labelSmall),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (decisions.length > 3)
            TextButton(
              onPressed: () => setState(() => _expandDecisions = !_expandDecisions),
              child: Text(_expandDecisions ? 'Show fewer decisions' : 'View all ${decisions.length} decisions'),
            ),
          const SizedBox(height: 6),
        ],

        // ── Visual Active Slate Poster Strip ─────────────────────────────────
        SectionHeader('Active slate & premieres', trailing: '${runningMovies.length} live · ${activeMovies.length} in prod'),
        if (runningMovies.isEmpty && activeMovies.isEmpty && mySeries.isEmpty)
          PanelCard(
            child: Row(
              children: [
                Expanded(child: Text('Your studio slate is empty. Launch a movie or streaming series.', style: t.bodySmall)),
                ActionButton(label: 'Create Movie', onPressed: () => widget.onJumpTab(1, subTab: 1)),
              ],
            ),
          )
        else
          SizedBox(
            height: 162,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final m in [...runningMovies, ...activeMovies]) ...[
                  MoviePosterCard(
                    title: m.title,
                    genreId: m.genreId,
                    seed: m.id,
                    badge: m.inTheaters ? 'LIVE' : m.phase.label,
                    rating: m.ageRating,
                    score: m.qualityOverall > 0 ? m.qualityOverall : null,
                    subtitle: m.inTheaters
                        ? SimMath.formatMoney(m.worldwideGrossM)
                        : SimMath.formatMoney(m.budgetM),
                    onTap: () => widget.onJumpTab(1, subTab: 0, movieId: m.id),
                  ),
                  const SizedBox(width: 10),
                ],
                for (final s in mySeries.where((x) => x.status != 'cancelled')) ...[
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Center(
                      child: SeriesArtworkCard(
                        title: s.title,
                        genreId: s.genreId,
                        meta: '${s.format.label} · ${s.status}',
                        height: 120,
                        onTap: () => widget.onJumpTab(2, subTab: 2),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

        if (upcomingPremieres.isNotEmpty) ...[
          const SizedBox(height: 10),
          const SectionHeader('Upcoming premieres'),
          for (final u in upcomingPremieres) ...[
            PanelCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(u.title, style: t.titleMedium),
                        Text(
                          '${w.calendar.resolve(u.plannedReleaseDay).shortLabel} · ${u.releaseStrategy.label} · Aware ${(u.marketing.awareness * 100).round()}%',
                          style: t.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  ActionButton(
                    label: 'Manage',
                    outlined: true,
                    onPressed: () => widget.onJumpTab(1, subTab: 0, movieId: u.id),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
        ],

        if (rivalMoves.isNotEmpty) ...[
          const SizedBox(height: 10),
          const SectionHeader('Competitor activity'),
          for (final rm in rivalMoves) ...[
            PanelCard(
              child: Row(
                children: [
                  CompanyLogoMark(
                    name: w.companyById(rm.sourceEntityId)?.name ?? rm.headline,
                    id: rm.sourceEntityId,
                    size: 34,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(rm.headline, style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                        Text(rm.detail, style: t.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
        ],

        // ── Today's Industry Headlines ───────────────────────────────────────
        const SizedBox(height: 10),
        SectionHeader('Industry trade wire', trailing: '${w.news.length} stories'),
        for (final n in (_expandNews ? w.news : w.news.take(12))) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: PanelCard(
              onTap: n.sourceEntityType == 'movie'
                  ? () => widget.onJumpTab(1, subTab: 3, movieId: int.tryParse(n.sourceEntityId))
                  : (n.sourceEntityType == 'ott' ? () => widget.onJumpTab(2) : null),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          n.category.label.toUpperCase(),
                          style: t.labelSmall?.copyWith(color: n.priority == 'important' ? c.gold : c.accent),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(w.calendar.resolve(n.dayIndex).shortLabel, style: t.labelSmall),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(n.headline, style: t.titleMedium),
                  if (n.detail.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(n.detail, style: t.bodySmall),
                  ],
                ],
              ),
            ),
          ),
        ],
        if (w.news.length > 12)
          TextButton(
            onPressed: () => setState(() => _expandNews = !_expandNews),
            child: Text(_expandNews ? 'Show latest 12 headlines' : 'Show all ${w.news.length} headlines'),
          ),
      ],
    );
  }
}

class _CheckItem extends StatelessWidget {
  const _CheckItem({required this.done, required this.label, required this.onTap});
  final bool done;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.bow;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(
              done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              size: 18,
              color: done ? c.good : c.gold,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: done ? c.muted : c.text,
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 18, color: c.muted),
          ],
        ),
      ),
    );
  }
}
