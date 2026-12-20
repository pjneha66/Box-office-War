/// Box Office War v70.0.0 — Streaming Empire OTT UI Views (v63–v70).
///
/// Reuses existing [ArtworkEngine] / [MoviePosterCard] / [HeroBannerArtwork]
/// and ledger-backed [StreamingEmpireSystem] analytics. Zero fake numbers.
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../visuals/cinematic_art.dart';
import '../widgets/common_widgets.dart';

/// v70 authoritative time-advance strip (`+1d`, `+1w`, `+1m`, `Premiere`, `Prod`, `Approval`).
class V70TimeAdvanceBar extends StatelessWidget {
  const V70TimeAdvanceBar({
    super.key,
    required this.controller,
    required this.platformId,
  });

  final GameController controller;
  final int platformId;

  @override
  Widget build(BuildContext context) {
    final busy = controller.advancing;
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final btn in [
            ('+1 Day', () => controller.advanceDays(1)),
            ('+1 Week', () => controller.advanceDays(7)),
            ('+1 Month', () => controller.advanceDays(30)),
            ('Next Premiere', () => controller.advanceUntilNextPremiere(platformId)),
            ('Prod Done', () => controller.advanceUntilProductionCompletes()),
            ('Next Approval', () => controller.advanceUntilApprovalNeeded()),
          ]) ...[
            ActionChip(
              label: Text(btn.$1),
              onPressed: busy
                  ? null
                  : () async {
                      final r = await btn.$2();
                      if (context.mounted && r != null) {
                        showFeedback(context, 'Advanced ${r.daysAdvanced}d${r.pausedForDecision ? ' (paused)' : ''}.');
                      }
                    },
            ),
            const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }
}

/// v63: Per-platform Cash Flow vs Accounting Profit, Amortization, Runway & 12M Forecast.
class V70OttAccountingCard extends StatelessWidget {
  const V70OttAccountingCard({
    super.key,
    required this.world,
    required this.platform,
  });

  final WorldState world;
  final OttPlatform platform;

  @override
  Widget build(BuildContext context) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final acc = world.v70.accountingFor(platform.id);
    if (acc == null) {
      return PanelCard(
        child: Text(
          'Advance +1 month to generate per-platform cash flow, amortization, break-even, and 12-month forecast.',
          style: t.bodySmall,
        ),
      );
    }
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Platform P&L · ${acc.monthLabel}', style: t.titleMedium)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: c.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(acc.stageEnum.label.toUpperCase(), style: t.labelSmall?.copyWith(color: c.gold)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              StatChip(label: 'Cash Flow', value: SimMath.formatMoney(acc.cashFlowM), color: acc.cashFlowM >= 0 ? c.good : c.bad),
              StatChip(label: 'Acct Profit', value: SimMath.formatMoney(acc.accountingProfitM), color: acc.accountingProfitM >= 0 ? c.good : c.bad),
              StatChip(label: 'Amortized', value: SimMath.formatMoney(acc.amortizedContentM)),
              StatChip(label: 'Content Cash', value: SimMath.formatMoney(acc.cashContentOutM)),
              StatChip(label: 'Runway', value: acc.runwayMonths >= 99 ? '∞' : '${acc.runwayMonths.toStringAsFixed(1)}m'),
              StatChip(label: 'Break-Even', value: SimMath.formatMillions(acc.breakEvenSubsM)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Rev: Subs ${SimMath.formatMoney(acc.subRevM)} · Ads ${SimMath.formatMoney(acc.adRevM)} · '
            'TVOD ${SimMath.formatMoney(acc.transactionalRevM)} · Sponsor ${SimMath.formatMoney(acc.sponsorshipRevM)}',
            style: t.bodySmall,
          ),
          Text(
            'OpEx: BW ${SimMath.formatMoney(acc.bandwidthM)} · Tech ${SimMath.formatMoney(acc.techM)} · '
            'Mkt ${SimMath.formatMoney(acc.marketingM)} · Ops ${SimMath.formatMoney(acc.operationsM)}',
            style: t.bodySmall?.copyWith(color: c.muted),
          ),
          if (acc.forecastCashflow12M.isNotEmpty) ...[
            const SizedBox(height: 8),
            MiniLineChart(
              values: acc.forecastCashflow12M,
              labels: [for (var i = 1; i <= acc.forecastCashflow12M.length; i++) 'M$i'],
              color: c.ottAccent,
              unitSuffix: 'M',
              label: '12-Month Cash-Flow Forecast',
            ),
          ],
        ],
      ),
    );
  }
}

/// v67: Dynamic 8-Segment Customer Choice breakdown + TVOD/EST revenue.
class V70OttSegmentMixCard extends StatelessWidget {
  const V70OttSegmentMixCard({super.key, required this.world, required this.platform});
  final WorldState world;
  final OttPlatform platform;

  @override
  Widget build(BuildContext context) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final seg = world.v70.segmentMixByPlatform['${platform.id}'];
    final tvod = world.v70.lastTransactionalRevByPlatform['${platform.id}'] ?? 0.0;
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('8-Segment Customer Choice', style: t.titleMedium)),
              Text('TVOD ${SimMath.formatMoney(tvod)}/mo', style: t.labelSmall?.copyWith(color: c.gold)),
            ],
          ),
          const SizedBox(height: 6),
          if (seg == null || seg.isEmpty)
            Text('Advance +1 month to simulate customer plan selection across 8 audience groups.', style: t.bodySmall)
          else
            Wrap(
              spacing: 10,
              runSpacing: 6,
              children: [
                for (final e in seg.entries)
                  StatChip(label: e.key.replaceAll('_', ' ').toUpperCase(), value: '${(e.value * 100).round()}%'),
              ],
            ),
        ],
      ),
    );
  }
}

/// v68: Advertising Sponsorships & Brand Partnerships manager.
class V70OttSponsorshipCard extends StatelessWidget {
  const V70OttSponsorshipCard({
    super.key,
    required this.controller,
    required this.platform,
  });

  final GameController controller;
  final OttPlatform platform;

  @override
  Widget build(BuildContext context) {
    final w = controller.state!;
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final active = w.v70.sponsorships.where((s) => s.platformId == platform.id && s.active).toList();
    final acc = w.v70.accountingFor(platform.id);
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Ad Inventory & Sponsorships', style: t.titleMedium)),
              Text(
                'Fill ${((acc?.effectiveFillRate ?? 0.52) * 100).round()}% · CPM \$${(acc?.avgAdCpmUsd ?? 14.0).toStringAsFixed(1)}',
                style: t.labelSmall?.copyWith(color: c.ottAccent),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (active.isEmpty)
            Text('No active brand sponsorships. Sign one to boost monthly ad revenue (heavy loads reduce satisfaction).', style: t.bodySmall)
          else
            for (final s in active)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '• ${s.sponsorName} (${s.category}): ${SimMath.formatMoney(s.monthlyFeeM)}/mo · +${s.adLoadPenalty.toStringAsFixed(1)}m/hr ad load · ${(s.endDay - w.calendar.dayIndex).clamp(0, 9999)}d left',
                  style: t.bodySmall,
                ),
              ),
          const SizedBox(height: 8),
          ActionButton(
            label: 'Sign Brand Sponsorship',
            icon: Icons.handshake_outlined,
            color: c.gold,
            outlined: true,
            onPressed: () => _openSponsorDialog(context),
          ),
        ],
      ),
    );
  }

  Future<void> _openSponsorDialog(BuildContext context) async {
    final nameCtrl = TextEditingController(text: 'Apex Global Auto');
    var cat = 'brand_bundle';
    var fee = 2.5;
    var months = 6;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Sign Sponsorship Deal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Sponsor Name')),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                key: ValueKey('sc_$cat'),
                isExpanded: true,
                initialValue: cat,
                decoration: const InputDecoration(labelText: 'Category'),
                items: const [
                  DropdownMenuItem(value: 'brand_bundle', child: Text('Brand Bundle (+0.5m/hr ads)')),
                  DropdownMenuItem(value: 'title_sponsor', child: Text('Title Sponsor (+0.9m/hr ads)')),
                  DropdownMenuItem(value: 'sports', child: Text('Live Sports Partner (+1.3m/hr ads)')),
                ],
                onChanged: (v) => setS(() => cat = v ?? 'brand_bundle'),
              ),
              const SizedBox(height: 8),
              Text('Monthly Fee: ${SimMath.formatMoney(fee)}'),
              Slider(min: 0.5, max: 12.0, divisions: 23, value: fee, onChanged: (v) => setS(() => fee = SimMath.round1(v))),
              Text('Term: $months months'),
              Slider(min: 3, max: 24, divisions: 7, value: months.toDouble(), onChanged: (v) => setS(() => months = v.round())),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ActionButton(label: 'Sign Contract', onPressed: () => Navigator.pop(ctx, true)),
          ],
        ),
      ),
    );
    if (ok == true && context.mounted) {
      final penalty = cat == 'sports' ? 1.3 : (cat == 'title_sponsor' ? 0.9 : 0.5);
      final r = controller.perform((ws) => StreamingEmpireSystem.signSponsorship(
            ws,
            platformId: platform.id,
            sponsorName: nameCtrl.text,
            category: cat,
            monthlyFeeM: fee,
            durationMonths: months,
            adLoadPenalty: penalty,
          ));
      showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
    }
    nameCtrl.dispose();
  }
}

/// v66: Global Streaming Wars Monthly Leaderboard.
class V70OttLeaderboardCard extends StatelessWidget {
  const V70OttLeaderboardCard({super.key, required this.world});
  final WorldState world;

  @override
  Widget build(BuildContext context) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final board = world.v70.leaderboard;
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Global Streaming Wars Leaderboard', style: t.titleMedium),
          const SizedBox(height: 6),
          if (board.isEmpty)
            Text('Advance +1 month to populate the global streaming leaderboard.', style: t.bodySmall)
          else
            for (final e in board.take(10))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(width: 26, child: Text('#${e.rank}', style: t.labelMedium?.copyWith(color: e.isPlayer ? c.gold : c.muted))),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.name, style: t.bodyMedium?.copyWith(fontWeight: e.isPlayer ? FontWeight.w800 : FontWeight.w500, color: e.isPlayer ? c.gold : c.text)),
                          Text('${OttLifecycleStage.fromId(e.lifecycleStage).label} · ${e.originalsCount} orig', style: t.labelSmall?.copyWith(color: c.muted)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(SimMath.formatMillions(e.paidSubsM), style: t.labelMedium),
                        Text('${(e.marketShare * 100).toStringAsFixed(1)}% · ${SimMath.formatMoney(e.monthlyProfitM)}', style: t.labelSmall?.copyWith(color: e.monthlyProfitM >= 0 ? c.good : c.bad)),
                      ],
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

/// v64: Title-Level Charts (Top 10 Movies, Top 10 Series, Weekly, All-Time, Originals, Licensed, Underperforming).
class V70OttChartsSection extends StatefulWidget {
  const V70OttChartsSection({
    super.key,
    required this.world,
    required this.platform,
    required this.batterySaver,
  });

  final WorldState world;
  final OttPlatform platform;
  final bool batterySaver;

  @override
  State<V70OttChartsSection> createState() => _V70OttChartsSectionState();
}

class _V70OttChartsSectionState extends State<V70OttChartsSection> {
  int _chart = 0;

  @override
  Widget build(BuildContext context) {
    final pid = widget.platform.id;
    final list = switch (_chart) {
      1 => StreamingEmpireSystem.dailyTop10Series(widget.world, pid).take(10).toList(),
      2 => StreamingEmpireSystem.weeklyChart(widget.world, pid).take(10).toList(),
      3 => StreamingEmpireSystem.allTimeMostWatched(widget.world, pid).take(10).toList(),
      4 => StreamingEmpireSystem.topOriginals(widget.world, pid).take(10).toList(),
      5 => StreamingEmpireSystem.mostProfitableLicensed(widget.world, pid).take(10).toList(),
      6 => StreamingEmpireSystem.underperformingTitles(widget.world, pid).take(10).toList(),
      _ => StreamingEmpireSystem.dailyTop10Movies(widget.world, pid).take(10).toList(),
    };
    const labels = ['Top Movies', 'Top Series', 'Weekly', 'All-Time', 'Originals', 'Licensed+', 'Underperf'];
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: labels.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (_, i) => ChoiceChip(
              label: Text(labels[i]),
              selected: _chart == i,
              onSelected: (_) => setState(() => _chart = i),
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (list.isEmpty)
          PanelCard(child: Text('No delivered titles match this chart yet.', style: Theme.of(context).textTheme.bodySmall))
        else
          for (var i = 0; i < list.length; i++) ...[
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => showV70TitleDetailSheet(context, widget.world, list[i], batterySaver: widget.batterySaver),
              child: PanelCard(
                child: Row(
                  children: [
                    SizedBox(
                      width: 28,
                      child: Text('#${i + 1}', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: context.bow.gold)),
                    ),
                    MoviePosterCard(
                      title: list[i].title,
                      genreId: list[i].genreId,
                      width: 44,
                      height: 64,
                      seed: list[i].id,
                      batterySaver: widget.batterySaver,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(list[i].title, style: Theme.of(context).textTheme.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text(
                            '${list[i].genreId.toUpperCase()} · ${list[i].isOriginal ? 'ORIGINAL' : 'LICENSED'} · Q${list[i].quality.round()}',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: context.bow.ottAccent),
                          ),
                          Text(
                            'Day ${SimMath.formatMillions(list[i].dailyViewsM)} · Wk ${SimMath.formatMillions(list[i].weeklyViewsM)} · ${list[i].totalWatchHoursM.toStringAsFixed(1)}M hrs',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      SimMath.formatMoney(StreamingEmpireSystem.titleProfitM(list[i])),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: StreamingEmpireSystem.titleProfitM(list[i]) >= 0 ? context.bow.good : context.bow.bad,
                          ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
          ],
      ],
    );
  }
}

/// v64: Clickable Title Performance Page with poster, cast, history & profitability.
void showV70TitleDetailSheet(
  BuildContext context,
  WorldState world,
  ContentTitle title, {
  bool batterySaver = false,
}) {
  final profit = StreamingEmpireSystem.titleProfitM(title);
  final rewatch = title.totalViewsM > 0.01 ? (title.repeatViewsM / title.totalViewsM) : 0.0;
  final movie = title.sourceMovieId > 0 ? world.movieById(title.sourceMovieId) : null;
  final castNames = movie == null
      ? const <String>[]
      : movie.leadCastIds.map((id) => world.talentById(id)?.name ?? '').where((s) => s.isNotEmpty).toList();
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) {
      final c = ctx.bow;
      final t = Theme.of(ctx).textTheme;
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        maxChildSize: 0.94,
        builder: (_, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            HeroBannerArtwork(
              title: title.title,
              genreId: title.genreId,
              seed: title.id,
              height: 160,
              batterySaver: batterySaver,
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${title.contentType.label.toUpperCase()} · ${title.isOriginal ? 'ORIGINAL' : 'LICENSED'}', style: t.labelSmall?.copyWith(color: c.gold)),
                      Text(title.title, style: t.headlineSmall),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                StatChip(label: 'Daily Views', value: SimMath.formatMillions(title.dailyViewsM)),
                StatChip(label: 'Weekly Views', value: SimMath.formatMillions(title.weeklyViewsM)),
                StatChip(label: 'Total Views', value: SimMath.formatMillions(title.totalViewsM)),
                StatChip(label: 'Watch Hrs', value: '${title.totalWatchHoursM.toStringAsFixed(1)}M'),
                StatChip(label: 'Completion', value: '${(title.completionRate * 100).round()}%'),
                StatChip(label: 'Rewatch', value: '${(rewatch * 100).round()}%'),
                StatChip(label: 'Quality', value: '${title.quality.round()}/100'),
                StatChip(label: 'Unique', value: SimMath.formatMillions(title.uniqueViewersM)),
              ],
            ),
            const SizedBox(height: 10),
            PanelCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Attribution & Profitability', style: t.titleMedium),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      StatChip(label: 'Subs Acq.', value: SimMath.formatMillions(title.estimatedSubsAcquiredM)),
                      StatChip(label: 'Subs Ret.', value: SimMath.formatMillions(title.estimatedSubsRetainedM)),
                      StatChip(label: 'Sub Rev', value: SimMath.formatMoney(title.estimatedSubRevAttributionM)),
                      StatChip(label: 'Ad Rev', value: SimMath.formatMoney(title.estimatedAdContributionM)),
                      StatChip(label: 'Cost', value: SimMath.formatMoney(title.productionOrAcqCostM + title.marketingSpendM)),
                      StatChip(label: 'Net Profit', value: SimMath.formatMoney(profit), color: profit >= 0 ? c.good : c.bad),
                    ],
                  ),
                ],
              ),
            ),
            if (castNames.isNotEmpty) ...[
              const SizedBox(height: 8),
              PanelCard(child: Text('Cast: ${castNames.join(', ')}', style: t.bodySmall)),
            ],
            if (title.regionalPopularity.isNotEmpty) ...[
              const SizedBox(height: 8),
              PanelCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Regional Popularity', style: t.titleMedium),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      children: [
                        for (final e in title.regionalPopularity.entries.take(6))
                          StatChip(label: MarketsData.byId(e.key).shortName, value: SimMath.formatMillions(e.value)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}
