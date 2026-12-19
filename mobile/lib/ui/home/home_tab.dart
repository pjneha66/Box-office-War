/// Tab 1: Home — Cash, Movie vs OTT performance split, urgent decisions,
/// active productions, approaching releases, and state-linked news feed.
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({
    super.key,
    required this.controller,
    required this.onJumpTab,
  });

  final GameController controller;
  final ValueChanged<int> onJumpTab;

  @override
  Widget build(BuildContext context) {
    final w = controller.state!;
    final pc = w.playerCompany;
    final plat = w.playerPrimaryPlatform;
    final c = context.bow;
    final t = Theme.of(context).textTheme;

    final activeMovies = w.movies
        .where((m) => m.ownerCompanyId == pc.id &&
            m.phase != ProductionPhase.released &&
            m.phase != ProductionPhase.cancelled)
        .toList();
    final runningMovies = w.movies
        .where((m) => m.ownerCompanyId == pc.id && m.inTheaters)
        .toList();
    final decisions = w.openDecisions;
    final lastMonth = pc.ledger.monthlyHistory.isEmpty ? null : pc.ledger.monthlyHistory.last;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
      children: [
        if (controller.lastMigrationNotice.isNotEmpty) ...[
          PanelCard(
            borderColor: c.ottAccent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('SAVE MIGRATION REPORT', style: t.labelMedium?.copyWith(color: c.ottAccent)),
                const SizedBox(height: 4),
                Text(controller.lastMigrationNotice, style: t.bodySmall),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (w.calendar.dayIndex <= 60) ...[
          Builder(builder: (_) {
            final hasMovie = w.movies.any((m) => m.ownerCompanyId == pc.id);
            final hasSeries = w.series.any((s) => s.ownerCompanyId == pc.id);
            final hasMonth = pc.ledger.monthlyHistory.isNotEmpty;
            if (hasMovie && hasSeries && hasMonth) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: PanelCard(
                borderColor: c.gold,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('QUICK START CHECKLIST', style: t.labelMedium?.copyWith(color: c.gold)),
                    const SizedBox(height: 6),
                    Text('${hasMovie ? '✓' : '○'} Greenlight your first Movie (Movies tab)', style: t.bodySmall),
                    Text('${hasSeries || plat == null ? '✓' : '○'} Order an Original Series or Launch OTT (OTT tab)', style: t.bodySmall),
                    Text('${hasMonth ? '✓' : '○'} Advance +1M to review your first Movie vs OTT P&L', style: t.bodySmall),
                  ],
                ),
              ),
            );
          }),
        ],
        // Executive KPI Grid (Dual Movie + OTT balance!)
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.9,
          children: [
            KpiTile(
              label: 'Cash Reserves',
              value: SimMath.formatMoney(pc.cashM),
              sub: 'Debt ${SimMath.formatMoney(pc.totalDebtM)} · ${pc.creditRating}',
              valueColor: pc.cashM < 0 ? c.bad : c.text,
            ),
            KpiTile(
              label: 'Movie Division',
              value: SimMath.formatMoney(lastMonth?.movieOperatingNet ?? pc.ledger.currentWeekOperatingNet),
              sub: '${runningMovies.length} in theaters · ${activeMovies.length} active',
              valueColor: (lastMonth?.movieOperatingNet ?? 0) >= 0 ? c.good : c.accent,
            ),
            KpiTile(
              label: plat != null ? '${plat.name} Paid Subs' : 'OTT Platform',
              value: plat != null ? SimMath.formatMillions(plat.totalPaidSubscribersM) : 'Not Launched',
              sub: plat != null
                  ? 'Churn ${(plat.currentChurnRateMonthly * 100).toStringAsFixed(1)}% · ARPU \$${plat.currentArpuUsd.toStringAsFixed(2)}'
                  : 'Launch inside OTT tab',
              valueColor: c.ottAccent,
            ),
            KpiTile(
              label: 'Reputation',
              value: '${pc.reputation.round()}/100',
              sub: 'BO Share ${(pc.marketShareBo * 100).toStringAsFixed(1)}%',
              valueColor: c.gold,
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Urgent Decisions (Auto-pause lands player right here!)
        if (decisions.isNotEmpty) ...[
          const SectionHeader('Urgent decisions', trailing: 'ACTION REQUIRED'),
          for (final d in decisions.take(3)) ...[
            PanelCard(
              borderColor: c.warn,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.title, style: t.titleMedium),
                  const SizedBox(height: 4),
                  Text(d.prompt, style: t.bodySmall),
                  const SizedBox(height: 10),
                  for (final opt in d.options) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: SizedBox(
                        width: double.infinity,
                        child: ActionButton(
                          label: opt.label,
                          outlined: true,
                          color: c.warn,
                          onPressed: () {
                            final res = controller.perform(
                              (st) => TalentAwardsEventsSystem.resolveDecision(st, d.id, opt.id),
                            );
                            showFeedback(context, res.ok ? res.message : res.error, error: !res.ok);
                          },
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],

        // Approaching Releases & Active Slate
        SectionHeader('Active slate & releases', trailing: '${activeMovies.length + runningMovies.length} titles'),
        if (activeMovies.isEmpty && runningMovies.isEmpty)
          PanelCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('No movies active yet.', style: t.titleMedium),
                const SizedBox(height: 4),
                Text('Greenlight a movie or launch a streaming original to grow your empire.', style: t.bodySmall),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionButton(label: 'Go to Movies', onPressed: () => onJumpTab(1)),
                    ActionButton(label: 'Go to OTT', color: c.ottAccent, outlined: true, onPressed: () => onJumpTab(2)),
                  ],
                ),
              ],
            ),
          )
        else ...[
          for (final m in [...runningMovies.take(3), ...activeMovies.take(4)]) ...[
            PanelCard(
              onTap: () => onJumpTab(1),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.title, style: t.titleMedium),
                        Text(
                          m.inTheaters
                              ? 'In Theaters · ${m.totalActiveScreens} screens · WW ${SimMath.formatMoney(m.worldwideGrossM)}'
                              : '${m.phase.label} · ${ContentData.genre(m.genreId).name} · Budget ${SimMath.formatMoney(m.budgetM)}',
                          style: t.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: c.muted),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],

        const SizedBox(height: 10),
        SectionHeader('Industry wire', trailing: '${w.news.length} stories'),
        PanelCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: w.news.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text('No headlines yet. Advance the calendar.', style: t.bodySmall),
                )
              : Column(
                  children: [
                    for (final n in w.news.take(10)) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              margin: const EdgeInsets.only(top: 5, right: 10),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: n.priority == 'important' ? c.accent : c.muted,
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(n.headline, style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                                  Text(n.detail, style: t.bodySmall),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text('D${n.dayIndex}', style: t.labelSmall),
                          ],
                        ),
                      ),
                      Divider(height: 1, color: c.line),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}
