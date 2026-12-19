/// Deep interactive sheets for the OTT Streaming business:
/// - Series Detail & Episode Drop-off Bar Chart
/// - Market Tuning sheet (never loses unsaved sliders on Localization Boost!)
/// - Rights License / Negotiation launcher (conflict check + dynamic terms)
/// - Title Storefront Inspector (simulated catalog detail view)
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../visuals/cinematic_art.dart';
import '../widgets/common_widgets.dart';

Future<void> showSeriesDetailSheet({
  required BuildContext context,
  required SeriesEntity series,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      final t = Theme.of(ctx).textTheme;
      final c = ctx.bow;
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        maxChildSize: 0.94,
        builder: (_, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            SeriesArtworkCard(
              title: series.title,
              genreId: series.genreId,
              meta: '${series.format.label} · ${series.language} · ${series.status.toUpperCase()}',
              width: double.infinity,
              height: 118,
              badge: '${series.seasons.length} Season(s)',
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                StatChip(label: 'Lifetime Views', value: SimMath.formatMillions(series.lifetimeViewsM)),
                StatChip(label: 'Watch Hours', value: '${series.lifetimeWatchHoursM.toStringAsFixed(1)}M'),
                StatChip(label: 'Total Cost', value: SimMath.formatMoney(series.lifetimeCostM)),
                StatChip(label: 'Lic. Revenue', value: SimMath.formatMoney(series.lifetimeRevenueM)),
                StatChip(label: 'Avg Quality', value: '${series.avgQuality.round()}'),
                StatChip(label: 'Awards', value: '${series.awardsWinsCount}'),
              ],
            ),
            const SizedBox(height: 12),
            for (final sn in series.seasons.reversed) ...[
              const SectionHeader('Season breakdown'),
              PanelCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Season ${sn.seasonNumber} · ${sn.releaseStrategy.label}',
                            style: t.titleMedium,
                          ),
                        ),
                        Text('Q${sn.quality.round()}', style: t.titleMedium?.copyWith(color: c.ottAccent)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${sn.episodes.where((e) => e.released).length}/${sn.episodeCount} aired · Writers Room ${sn.writersRoomSkill.round()} · Ret ${(sn.seasonRetention * 100).round()}% · Subs +${SimMath.formatMillions(sn.subsDrivenM)}',
                      style: t.bodySmall,
                    ),
                    if (sn.episodes.any((e) => e.released)) ...[
                      const SizedBox(height: 8),
                      InteractiveBarChart(
                        values: sn.episodes.where((e) => e.released).map((e) => e.viewsM).toList(),
                        labels: sn.episodes.where((e) => e.released).map((e) => 'Ep ${e.episodeNumber}').toList(),
                        color: c.ottAccent,
                        unitSuffix: 'M',
                        height: 100,
                      ),
                    ],
                    const SizedBox(height: 8),
                    for (final ep in sn.episodes)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          '${ep.title} — ${ep.released ? '${SimMath.formatMillions(ep.viewsM)} views · Comp ${(ep.completionRate * 100).round()}% · ${ep.audienceRating.round()}/100' : 'Unreleased (day ${ep.airDay})'}',
                          style: t.labelSmall?.copyWith(color: ep.released ? c.text : c.muted),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ),
      );
    },
  );
}

Future<void> showMarketTuningSheet({
  required BuildContext context,
  required GameController controller,
  required OttPlatform platform,
  required OttTerritoryState territory,
}) async {
  final mDef = MarketsData.byId(territory.marketId);
  var priceIdx = territory.priceIndex;
  var mktBudget = territory.marketingBudgetMonthlyM;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final t = Theme.of(ctx).textTheme;
        final c = ctx.bow;
        final baseUsd = platform.weightedAvgPaidPriceUsd <= 0 ? 9.99 : platform.weightedAvgPaidPriceUsd;
        final effPrice = SimMath.round2(baseUsd * priceIdx);
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${mDef.name} — Tuning', style: t.titleLarge),
                const SizedBox(height: 4),
                Text(
                  'Paid ${SimMath.formatMillions(territory.paidSubscribersM)} · Free ${SimMath.formatMillions(territory.freeUsersM)} · Share ${(territory.marketShare * 100).toStringAsFixed(1)}% · Loc ${(territory.localizationScore * 100).round()}%',
                  style: t.bodySmall,
                ),
                const SizedBox(height: 12),
                Text('Local Price Index: ${priceIdx.toStringAsFixed(2)}× (≈ \$${effPrice.toStringAsFixed(2)}/mo)', style: t.bodySmall),
                Slider(min: 0.18, max: 1.80, value: priceIdx.clamp(0.18, 1.80), onChanged: (v) => setModal(() => priceIdx = SimMath.round2(v))),
                Text('Monthly Regional Marketing: ${SimMath.formatMoney(mktBudget)} (billed monthly)', style: t.bodySmall),
                Slider(min: 0.0, max: 40.0, value: mktBudget.clamp(0.0, 40.0), onChanged: (v) => setModal(() => mktBudget = SimMath.round1(v))),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ActionButton(
                        label: 'Boost Loc (\$2.5M)',
                        outlined: true,
                        color: c.gold,
                        onPressed: () {
                          final r = controller.perform((st) => OttSystem.configureMarket(
                                st,
                                platformId: platform.id,
                                marketId: territory.marketId,
                                priceIndex: priceIdx,
                                monthlyMarketingM: mktBudget,
                                localizationBoostCostM: 2.5,
                              ));
                          showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                          setModal(() {});
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ActionButton(
                        label: 'Save Tuning',
                        color: c.ottAccent,
                        onPressed: () {
                          final r = controller.perform((st) => OttSystem.configureMarket(
                                st,
                                platformId: platform.id,
                                marketId: territory.marketId,
                                priceIndex: priceIdx,
                                monthlyMarketingM: mktBudget,
                              ));
                          showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                          if (r.ok) Navigator.pop(ctx);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

Future<void> showLicenseDealSheet({
  required BuildContext context,
  required GameController controller,
  required OttPlatform platform,
  required ContentTitle title,
}) async {
  var scope = RightsScope.nonExclusive;
  var durationDays = 365;
  var autoRenew = false;
  var revShare = 0.0;
  var useNegotiation = true;
  final selectedTerr = <String>{'ALL'};
  final fairInit = RightsSystem.fairRightsValueM(
    titleValueM: title.catalogValueM,
    audienceDemand: title.audienceDemand,
    scope: scope,
    durationDays: durationDays,
  );
  var offerFee = fairInit;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final w = controller.state!;
        final t = Theme.of(ctx).textTheme;
        final c = ctx.bow;
        final fair = RightsSystem.fairRightsValueM(
          titleValueM: title.catalogValueM,
          audienceDemand: title.audienceDemand,
          scope: scope,
          durationDays: durationDays,
        );
        final conflict = RightsSystem.hasExclusivityConflict(
          state: w,
          titleId: title.id,
          scope: scope,
          territories: selectedTerr.toList(),
          startDay: w.calendar.dayIndex,
          expiryDay: durationDays <= 0 ? 0 : w.calendar.dayIndex + durationDays,
        );
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Rights Deal — ${title.title}', style: t.titleLarge),
                Text('Owner: ${w.companyById(title.ownerCompanyId)?.name ?? title.ownerCompanyId} · Fair Value: ${SimMath.formatMoney(fair)}', style: t.bodySmall),
                if (conflict) ...[
                  const SizedBox(height: 6),
                  Text('⚠ Conflict: another exclusive contract covers these territories/dates.', style: t.labelSmall?.copyWith(color: c.bad)),
                ],
                const SizedBox(height: 10),
                DropdownButtonFormField<RightsScope>(
                  key: ValueKey('lic_sc_$scope'),
                  isExpanded: true,
                  initialValue: scope,
                  decoration: const InputDecoration(labelText: 'License Scope'),
                  items: [for (final s in RightsScope.values) DropdownMenuItem(value: s, child: Text(s.label, overflow: TextOverflow.ellipsis))],
                  onChanged: (v) {
                    setModal(() {
                      scope = v ?? RightsScope.nonExclusive;
                      offerFee = RightsSystem.fairRightsValueM(
                        titleValueM: title.catalogValueM,
                        audienceDemand: title.audienceDemand,
                        scope: scope,
                        durationDays: durationDays,
                      );
                    });
                  },
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  key: ValueKey('lic_dur_$durationDays'),
                  isExpanded: true,
                  initialValue: durationDays,
                  decoration: const InputDecoration(labelText: 'Contract Duration'),
                  items: const [
                    DropdownMenuItem(value: 180, child: Text('6 Months')),
                    DropdownMenuItem(value: 365, child: Text('1 Year')),
                    DropdownMenuItem(value: 730, child: Text('2 Years')),
                    DropdownMenuItem(value: 1095, child: Text('3 Years')),
                    DropdownMenuItem(value: 0, child: Text('Permanent Ownership')),
                  ],
                  onChanged: (v) => setModal(() => durationDays = v ?? 365),
                ),
                const SizedBox(height: 8),
                Text('Offer Fee: ${SimMath.formatMoney(offerFee)} · Rev Share: ${(revShare * 100).round()}%', style: t.bodySmall),
                Slider(
                  min: 0.4,
                  max: (fair * 1.6).clamp(5.0, 420.0),
                  value: offerFee.clamp(0.4, (fair * 1.6).clamp(5.0, 420.0)),
                  onChanged: (v) => setModal(() => offerFee = SimMath.round1(v)),
                ),
                Slider(
                  min: 0.0,
                  max: 0.35,
                  divisions: 7,
                  value: revShare,
                  onChanged: (v) => setModal(() => revShare = SimMath.round2(v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Negotiate multi-round (can counter below fair value)'),
                  value: useNegotiation,
                  onChanged: (v) => setModal(() => useNegotiation = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Auto-renew on expiry'),
                  value: autoRenew,
                  onChanged: (v) => setModal(() => autoRenew = v),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ActionButton(
                    label: useNegotiation
                        ? 'Open Negotiation (${SimMath.formatMoney(offerFee)})'
                        : 'Buy Immediately (${SimMath.formatMoney(fair)})',
                    color: c.ottAccent,
                    onPressed: conflict
                        ? null
                        : () {
                            final r = useNegotiation
                                ? controller.perform((st) => RightsNegotiationSystem.startNegotiation(
                                      st,
                                      titleId: title.id,
                                      counterpartyCompanyId: title.ownerCompanyId,
                                      counterpartyPlatformId: platform.id,
                                      playerIsBuyer: true,
                                      scope: scope,
                                      territories: selectedTerr.toList(),
                                      durationDays: durationDays,
                                      offeredPriceM: offerFee,
                                      revSharePct: revShare,
                                      renewalOption: autoRenew,
                                    ))
                                : controller.perform((st) => RightsSystem.executeLicense(
                                      state: st,
                                      titleId: title.id,
                                      licenseePlatformId: platform.id,
                                      scope: scope,
                                      territories: selectedTerr.toList(),
                                      durationDays: durationDays,
                                      feeUpfrontM: fair,
                                      revSharePct: revShare,
                                      autoRenew: autoRenew,
                                    ));
                            showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                            if (r.ok) Navigator.pop(ctx);
                          },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

Future<void> showTitleStorefrontSheet({
  required BuildContext context,
  required WorldState world,
  required ContentTitle title,
  LicenseContract? contract,
}) async {
  final movie = title.sourceMovieId > 0 ? world.movieById(title.sourceMovieId) : null;
  final series = title.sourceSeriesId > 0 ? world.seriesById(title.sourceSeriesId) : null;
  final castIds = movie != null
      ? movie.leadCastIds
      : (series != null ? series.recurringCastIds : const <int>[]);
  final cast = castIds.map(world.talentById).whereType<TalentMember>().take(6).toList();
  final topRegions = title.regionalPopularity.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  final estAttribRev = title.estimatedAdContributionM + title.estimatedSubRevAttributionM;
  final basisCost = movie?.totalCostM ?? series?.lifetimeCostM ?? title.catalogValueM;
  final roi = basisCost > 0.05 ? estAttribRev / basisCost : 0.0;
  final releaseYr = world.calendar.resolve(title.releaseDay > 0 ? title.releaseDay : 1).year;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      final t = Theme.of(ctx).textTheme;
      final c = ctx.bow;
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
              height: 196,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    MoviePosterCard(
                      title: title.title,
                      genreId: title.genreId,
                      seed: title.id,
                      width: 78,
                      height: 114,
                      badge: title.isOriginal ? 'ORIG' : 'LIC',
                      score: title.quality,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title.title,
                            style: t.titleLarge?.copyWith(color: Colors.white),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${title.contentType.label} · ${ContentData.genre(title.genreId).name} · $releaseYr · ${title.language}${movie != null ? ' · ${movie.ageRating}' : ''}',
                            style: t.bodySmall?.copyWith(color: Colors.white70),
                          ),
                          if (series != null)
                            Text(
                              '${series.seasons.length} Season(s) · ${series.seasons.fold(0, (s, sn) => s + sn.episodes.length)} Episodes · ${series.status.toUpperCase()}',
                              style: t.labelSmall?.copyWith(color: c.ottAccent),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (movie != null && movie.logline.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(movie.logline, style: t.bodyMedium),
            ],
            if (cast.isNotEmpty) ...[
              const SizedBox(height: 12),
              const SectionHeader('Featured cast'),
              SizedBox(
                height: 76,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: cast.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => SizedBox(
                    width: 60,
                    child: Column(
                      children: [
                        CelebrityPortrait(
                          name: cast[i].name,
                          id: cast[i].id,
                          age: cast[i].age,
                          starPower: cast[i].starPower,
                          awards: cast[i].awardsCount,
                          size: 46,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          cast[i].name.split(' ').first,
                          style: t.labelSmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            const SectionHeader('Performance & attribution'),
            PanelCard(
              child: Wrap(
                spacing: 14,
                runSpacing: 10,
                children: [
                  StatChip(label: 'Audience Q', value: '${title.quality.round()}/100'),
                  StatChip(label: 'Total Views', value: SimMath.formatMillions(title.totalViewsM)),
                  StatChip(label: 'Watch Hours', value: '${title.totalWatchHoursM.toStringAsFixed(1)}M'),
                  StatChip(label: 'Completion', value: '${(title.completionRate * 100).round()}%'),
                  StatChip(label: 'Demand', value: '${title.audienceDemand.round()}'),
                  StatChip(label: 'Subs Retained', value: SimMath.formatMillions(title.estimatedSubsRetainedM)),
                  StatChip(label: 'Attr. Rev', value: SimMath.formatMoney(estAttribRev)),
                  StatChip(label: 'Catalog Val', value: SimMath.formatMoney(title.catalogValueM)),
                  StatChip(label: 'Est. ROI', value: '${roi.toStringAsFixed(2)}×', color: roi >= 1.0 ? c.good : c.warn),
                ],
              ),
            ),
            if (topRegions.isNotEmpty) ...[
              const SizedBox(height: 10),
              const SectionHeader('Regional popularity'),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final e in topRegions.take(5))
                    Chip(label: Text('${MarketsData.byId(e.key).shortName}: ${SimMath.formatMillions(e.value)}')),
                ],
              ),
            ],
            const SizedBox(height: 10),
            const SectionHeader('Licensing & recommendation'),
            PanelCard(
              borderColor: (contract != null && contract.expiryDay > 0 && contract.expiryDay - world.calendar.dayIndex <= 60)
                  ? c.warn
                  : c.line,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    contract != null
                        ? 'Rights: ${contract.scope.label} · ${contract.expiryDay <= 0 ? 'Permanent' : 'Expires ${world.calendar.resolve(contract.expiryDay).shortLabel}'} · Auto-Renew ${contract.autoRenew ? 'ON' : 'OFF'}'
                        : 'Owned catalog title (${title.isOriginal ? 'Original' : 'Direct Rights'}).',
                    style: t.bodySmall?.copyWith(color: c.gold),
                  ),
                  const SizedBox(height: 4),
                  Text('Territories: ${title.availableTerritories.join(', ')}', style: t.labelSmall),
                  const SizedBox(height: 6),
                  Text(
                    series != null && series.currentSeason != null
                        ? (series.currentSeason!.renewalDemand >= 0.65
                            ? 'Renewal Advice: RENEW — strong retention & demand.'
                            : 'Renewal Advice: HOLD / EVALUATE — monitor churn after finale.')
                        : (roi >= 1.15
                            ? 'Strategy Advice: Retain exclusively or greenlight sequel.'
                            : 'Strategy Advice: Consider non-exclusive licensing to recover cost.'),
                    style: t.bodySmall?.copyWith(color: roi >= 1.0 ? c.good : c.warn),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Visual chip rendering the exact 9 v51.1 Content Lifecycle stages.
class LifecycleBadge extends StatelessWidget {
  const LifecycleBadge({super.key, required this.stage});
  final ContentLifecycleStage stage;

  @override
  Widget build(BuildContext context) {
    final c = context.bow;
    final color = switch (stage) {
      ContentLifecycleStage.inDevelopment => c.muted,
      ContentLifecycleStage.inProduction => c.gold,
      ContentLifecycleStage.awaitingDelivery => c.warn,
      ContentLifecycleStage.rightsPending => c.warn,
      ContentLifecycleStage.readyToPremiere => c.ottAccent,
      ContentLifecycleStage.scheduled => const Color(0xFF42A5F5),
      ContentLifecycleStage.streaming => c.good,
      ContentLifecycleStage.expiringSoon => c.warn,
      ContentLifecycleStage.expired => c.bad,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.65), width: 0.8),
      ),
      child: Text(
        stage.label.toUpperCase(),
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
          color: color,
        ),
      ),
    );
  }
}

/// Third-party commissioning contract sheet (movie or series produced by an indie company).
Future<void> showCommissionSheet({
  required BuildContext context,
  required GameController controller,
  required OttPlatform platform,
  String initialKind = 'movie',
  String initialGenre = 'drama',
}) async {
  final w0 = controller.state!;
  final producers = CommissionSystem.eligibleProducers(w0, w0.playerCompanyId);
  if (producers.isEmpty) {
    showFeedback(context, 'No independent production companies available.', error: true);
    return;
  }
  final titleCtrl = TextEditingController(
    text: initialKind == 'series' ? 'Harbor Syndicate' : 'Paper Lanterns',
  );
  var kind = initialKind;
  var producerId = producers.first.id;
  var genre = initialGenre;
  var language = 'English';
  var budget = initialKind == 'series' ? 18.0 : 12.0;
  var episodes = 6;
  var deadlineDays = 140;
  var ownershipPct = 1.0;
  var creativeControl = 0.65;
  var exclusive = true;
  var bonusM = 2.0;
  var useCredit = w0.legacyCreditsM > 0;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final w = controller.state!;
        final c = ctx.bow;
        final t = Theme.of(ctx).textTheme;
        final ms1 = SimMath.round2(budget * 0.25);
        final creditAvail = useCredit ? SimMath.round2(w.legacyCreditsM.clamp(0.0, ms1)) : 0.0;
        final upfront = SimMath.round2(ms1 - creditAvail);
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Commission Third-Party Production', style: t.titleLarge),
                Text('Contracted studio genuinely produces the title across 3 milestones (25% / 35% / 40%).', style: t.bodySmall),
                const SizedBox(height: 10),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'movie', label: Text('Movie')),
                    ButtonSegment(value: 'series', label: Text('Series')),
                  ],
                  selected: {kind},
                  onSelectionChanged: (s) => setModal(() => kind = s.first),
                ),
                const SizedBox(height: 8),
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Project Title')),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  key: ValueKey('cm_prod_$producerId'),
                  isExpanded: true,
                  initialValue: producerId,
                  decoration: const InputDecoration(labelText: 'Production Company'),
                  items: [
                    for (final pr in producers)
                      DropdownMenuItem(value: pr.id, child: Text('${pr.name} (Rep ${pr.reputation.round()})', overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) => setModal(() => producerId = v ?? producers.first.id),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        key: ValueKey('cm_g_$genre'),
                        isExpanded: true,
                        initialValue: genre,
                        decoration: const InputDecoration(labelText: 'Genre'),
                        items: [for (final g in ContentData.genres) DropdownMenuItem(value: g.id, child: Text(g.name, overflow: TextOverflow.ellipsis))],
                        onChanged: (v) => setModal(() => genre = v ?? 'drama'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        key: ValueKey('cm_lang_$language'),
                        isExpanded: true,
                        initialValue: language,
                        decoration: const InputDecoration(labelText: 'Language'),
                        items: const [
                          DropdownMenuItem(value: 'English', child: Text('English')),
                          DropdownMenuItem(value: 'Hindi', child: Text('Hindi')),
                          DropdownMenuItem(value: 'Tamil', child: Text('Tamil')),
                          DropdownMenuItem(value: 'Telugu', child: Text('Telugu')),
                          DropdownMenuItem(value: 'Korean', child: Text('Korean')),
                          DropdownMenuItem(value: 'Japanese', child: Text('Japanese')),
                          DropdownMenuItem(value: 'Spanish', child: Text('Spanish')),
                        ],
                        onChanged: (v) => setModal(() => language = v ?? 'English'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Total Production Budget: ${SimMath.formatMoney(budget)} · Deadline: +${deadlineDays}d', style: t.bodySmall),
                Slider(min: 4.0, max: 90.0, value: budget, onChanged: (v) => setModal(() => budget = SimMath.round1(v))),
                Slider(min: 60.0, max: 270.0, value: deadlineDays.toDouble(), onChanged: (v) => setModal(() => deadlineDays = v.round())),
                if (kind == 'series') ...[
                  Text('Episodes: $episodes (${SimMath.formatMoney(budget / episodes)}/ep)', style: t.bodySmall),
                  Slider(min: 2, max: 14, divisions: 12, value: episodes.toDouble(), onChanged: (v) => setModal(() => episodes = v.round())),
                ],
                Text('Ownership: ${(ownershipPct * 100).round()}% · Creative Control: ${(creativeControl * 100).round()}% · Bonus: ${SimMath.formatMoney(bonusM)}', style: t.bodySmall),
                Slider(min: 0.25, max: 1.0, divisions: 3, value: ownershipPct, onChanged: (v) => setModal(() => ownershipPct = v)),
                Slider(min: 0.2, max: 1.0, value: creativeControl, onChanged: (v) => setModal(() => creativeControl = SimMath.round2(v))),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Exclusive platform rights'),
                  value: exclusive,
                  onChanged: (v) => setModal(() => exclusive = v),
                ),
                if (w.legacyCreditsM > 0)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Apply v51.0 credit (${SimMath.formatMoney(w.legacyCreditsM)} available)'),
                    value: useCredit,
                    onChanged: (v) => setModal(() => useCredit = v),
                  ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ActionButton(
                    label: 'Sign Commission (M1: ${SimMath.formatMoney(upfront)})',
                    color: c.ottAccent,
                    onPressed: () {
                      final r = kind == 'series'
                          ? controller.perform((st) => CommissionSystem.commissionSeries(
                                st,
                                platformId: platform.id,
                                producerCompanyId: producerId,
                                title: titleCtrl.text,
                                genreId: genre,
                                format: SeriesFormat.multiSeason,
                                episodeCount: episodes,
                                budgetPerEpisodeM: (budget / episodes).clamp(0.4, 20.0),
                                releaseStrategy: SeriesReleaseStrategy.weekly,
                                deliveryDeadlineDay: st.calendar.dayIndex + deadlineDays,
                                language: language,
                                creativeControl: creativeControl,
                                ownershipPct: ownershipPct,
                                exclusive: exclusive,
                                performanceBonusM: bonusM,
                                applyLegacyCredit: useCredit,
                              ))
                          : controller.perform((st) => CommissionSystem.commissionMovie(
                                st,
                                platformId: platform.id,
                                producerCompanyId: producerId,
                                title: titleCtrl.text,
                                genreId: genre,
                                scale: budget >= 30 ? MovieScale.mid : MovieScale.indie,
                                budgetM: budget,
                                deliveryDeadlineDay: st.calendar.dayIndex + deadlineDays,
                                language: language,
                                creativeControl: creativeControl,
                                ownershipPct: ownershipPct,
                                exclusive: exclusive,
                                performanceBonusM: bonusM,
                                applyLegacyCredit: useCredit,
                              ));
                      showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                      if (r.ok) Navigator.pop(ctx);
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
  titleCtrl.dispose();
}

/// Individual released title performance report separating ACTUAL accounting
/// items from ESTIMATED (non-additive) subscription attribution (§13).
Future<void> showTitlePerformanceSheet({
  required BuildContext context,
  required WorldState world,
  required int titleId,
  int platformId = 0,
}) async {
  final rep = ContentPerformanceSystem.reportForTitle(world, titleId, platformId: platformId);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      final c = ctx.bow;
      final t = Theme.of(ctx).textTheme;
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        builder: (_, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            Text(rep.title, style: t.headlineSmall),
            Text('${rep.contentTypeLabel} · Individual Performance Report', style: t.bodySmall),
            const SizedBox(height: 12),
            const SectionHeader('Streaming engagement'),
            Wrap(
              spacing: 14,
              runSpacing: 10,
              children: [
                StatChip(label: 'Unique Viewers', value: SimMath.formatMillions(rep.uniqueViewersM)),
                StatChip(label: 'Day-1', value: SimMath.formatMillions(rep.firstDayViewersM)),
                StatChip(label: 'Week-1', value: SimMath.formatMillions(rep.firstWeekViewersM)),
                StatChip(label: 'Watch Hours', value: '${rep.totalWatchHoursM.toStringAsFixed(1)}M'),
                StatChip(label: 'Completion', value: '${(rep.completionRate * 100).round()}%'),
                StatChip(label: 'Repeat Views', value: SimMath.formatMillions(rep.repeatViewsM)),
                if (rep.episodeDropOffPct > 0)
                  StatChip(label: 'Ep Drop-Off', value: '${rep.episodeDropOffPct.toStringAsFixed(1)}%'),
              ],
            ),
            const SizedBox(height: 12),
            const SectionHeader('Actual accounting ledger'),
            PanelCard(
              child: Wrap(
                spacing: 14,
                runSpacing: 8,
                children: [
                  StatChip(label: 'Prod / Acq Cost', value: SimMath.formatMoney(rep.productionOrAcqCostM)),
                  StatChip(label: 'Marketing', value: SimMath.formatMoney(rep.marketingSpendM)),
                  if (rep.marketingWasteM > 0)
                    StatChip(label: 'Delay Waste', value: SimMath.formatMoney(rep.marketingWasteM), color: c.bad),
                  StatChip(label: 'Licensing Inc.', value: SimMath.formatMoney(rep.licensingIncomeM), color: c.good),
                  StatChip(label: 'Amortization', value: SimMath.formatMoney(rep.amortizedCostM)),
                  StatChip(label: 'Ad Share', value: SimMath.formatMoney(rep.directAdContributionM)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const SectionHeader('Estimated attribution (non-additive)'),
            PanelCard(
              borderColor: c.gold.withValues(alpha: 0.5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 14,
                    runSpacing: 8,
                    children: [
                      StatChip(label: 'Est. Subs Acq.', value: '+${SimMath.formatMillions(rep.estimatedSubsAcquiredM)}', color: c.ottAccent),
                      StatChip(label: 'Est. Retained', value: SimMath.formatMillions(rep.estimatedSubsRetainedM)),
                      StatChip(label: 'Attr. Sub Share', value: SimMath.formatMoney(rep.estimatedSubRevenueAttributionM)),
                      StatChip(
                        label: 'Est. ROI',
                        value: '${rep.estimatedRoiPct.toStringAsFixed(0)}%',
                        color: rep.estimatedRoiPct >= 0 ? c.good : c.bad,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(rep.attributionDisclaimer, style: t.labelSmall?.copyWith(color: c.muted)),
                ],
              ),
            ),
            if (rep.renewalRecommendation.isNotEmpty) ...[
              const SizedBox(height: 12),
              const SectionHeader('Series renewal guidance'),
              PanelCard(
                borderColor: rep.renewalRecommendation == 'renew'
                    ? c.good
                    : (rep.renewalRecommendation == 'cancel' ? c.bad : c.warn),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Recommendation: ${rep.renewalRecommendation.toUpperCase()}', style: t.titleMedium),
                    Text(rep.renewalReason, style: t.bodySmall),
                  ],
                ),
              ),
            ],
            if (rep.regionalPopularity.isNotEmpty) ...[
              const SizedBox(height: 12),
              const SectionHeader('Regional popularity'),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final e in rep.regionalPopularity.entries)
                    Chip(label: Text('${MarketsData.byId(e.key).shortName}: ${SimMath.formatMillions(e.value)}')),
                ],
              ),
            ],
          ],
        ),
      );
    },
  );
}

/// All 9 OTT Premiere Marketing campaign actions (§16).
Future<void> showPremiereMarketingSheet({
  required BuildContext context,
  required GameController controller,
  required ProgrammingSlot slot,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final w = controller.state!;
        final liveSlotMatches = w.programmingSlots.where((s) => s.id == slot.id).toList();
        final s = liveSlotMatches.isEmpty ? slot : liveSlotMatches.first;
        final c = ctx.bow;
        final t = Theme.of(ctx).textTheme;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          maxChildSize: 0.92,
          builder: (_, scroll) => ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              Text('Premiere Campaign — ${s.title}', style: t.titleLarge),
              Text('Marketing shapes awareness & anticipation (zero guaranteed subscribers). Delays incur waste.', style: t.bodySmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 14,
                runSpacing: 8,
                children: [
                  StatChip(label: 'Awareness', value: '${(s.marketingAwareness * 100).round()}%', color: c.ottAccent),
                  StatChip(label: 'Anticipation', value: '${(s.marketingAnticipation * 100).round()}%', color: c.gold),
                  StatChip(label: 'Spent', value: SimMath.formatMoney(s.marketingSpendM)),
                  if (s.marketingWasteM > 0)
                    StatChip(label: 'Delay Waste', value: SimMath.formatMoney(s.marketingWasteM), color: c.bad),
                ],
              ),
              const SizedBox(height: 12),
              for (final a in PremiereMarketingSystem.actions) ...[
                Builder(builder: (_) {
                  final used = s.marketingActionCounts[a.id] ?? 0;
                  final maxed = used >= a.maxUses;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: PanelCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(a.label, style: t.titleMedium),
                                Text('Used $used/${a.maxUses} · +${(a.awareGain * 100).round()}% awareness base', style: t.bodySmall),
                              ],
                            ),
                          ),
                          ActionButton(
                            label: maxed ? 'Maxed' : SimMath.formatMoney(a.baseCostM),
                            color: c.ottAccent,
                            onPressed: maxed || !s.isActiveSchedule
                                ? null
                                : () {
                                    final r = controller.perform((st) => PremiereMarketingSystem.runAction(
                                          st,
                                          slotId: s.id,
                                          actionId: a.id,
                                        ));
                                    showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                                    setModal(() {});
                                  },
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ],
          ),
        );
      },
    ),
  );
}

/// Rights-aware Premiere Scheduler: MUST select real existing Movies, Series,
/// Commissions, Licensed Titles, or Broadcast Rights (ZERO free-text creation!).
Future<void> showSchedulePremiereSheet({
  required BuildContext context,
  required GameController controller,
  required OttPlatform platform,
}) async {
  var srcType = ProgrammingSourceType.movie;
  var selectedId = 0;
  var daysOut = 14;
  var releaseStrategy = 'direct_ott';

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final w = controller.state!;
        final c = ctx.bow;
        final t = Theme.of(ctx).textTheme;

        final eligibleMovies = w.movies
            .where((m) => m.ownerCompanyId == w.playerCompanyId && m.phase != ProductionPhase.cancelled)
            .toList();
        final eligibleSeries = w.series
            .where((s) => s.ownerCompanyId == w.playerCompanyId && s.status != 'cancelled')
            .toList();
        final eligibleComms = w.commissions
            .where((cm) => cm.commissioningPlatformId == platform.id && !cm.isCancelled)
            .toList();
        final eligibleLicensed = w.contracts
            .where((ct) => ct.active && ct.licenseePlatformId == platform.id)
            .map((ct) => w.titleById(ct.titleId))
            .whereType<ContentTitle>()
            .where((ct) => !ct.premiereExecuted)
            .toList();
        final eligibleEvents = w.broadcastRights
            .where((ev) => ev.platformId == platform.id && !ev.aired)
            .toList();

        List<(int, String)> items = switch (srcType) {
          ProgrammingSourceType.movie => [
              for (final m in eligibleMovies)
                (m.id, '${m.title} (${m.phase.label}${m.postProduction.finalDelivered ? ' · Delivered' : ''})'),
            ],
          ProgrammingSourceType.series => [
              for (final s in eligibleSeries)
                (s.id, '${s.title} S${s.currentSeason?.seasonNumber ?? 1} (${s.currentSeason?.phase.label ?? 'Dev'})'),
            ],
          ProgrammingSourceType.commission => [
              for (final cm in eligibleComms)
                (cm.id, '${cm.title} (${cm.status})'),
            ],
          ProgrammingSourceType.licensed => [
              for (final lt in eligibleLicensed)
                (lt.id, '${lt.title} (Licensed · Q${lt.quality.round()})'),
            ],
          ProgrammingSourceType.liveEvent => [
              for (final ev in eligibleEvents)
                (ev.id, '${ev.title} (${ev.eventKind})'),
            ],
        };
        if (!items.any((x) => x.$1 == selectedId)) {
          selectedId = items.isEmpty ? 0 : items.first.$1;
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Schedule Legitimate Premiere', style: t.titleLarge),
                Text('Select an existing production, commission, licensed title, or broadcast right. In-production projects are marked Tentative until delivered.', style: t.bodySmall),
                const SizedBox(height: 10),
                DropdownButtonFormField<ProgrammingSourceType>(
                  key: ValueKey('sp_src_$srcType'),
                  isExpanded: true,
                  initialValue: srcType,
                  decoration: const InputDecoration(labelText: 'Content Source'),
                  items: [
                    for (final st in ProgrammingSourceType.values)
                      DropdownMenuItem(value: st, child: Text(st.label)),
                  ],
                  onChanged: (v) => setModal(() {
                    srcType = v ?? ProgrammingSourceType.movie;
                    selectedId = 0;
                  }),
                ),
                const SizedBox(height: 8),
                if (items.isEmpty)
                  PanelCard(
                    child: Text(
                      'No eligible ${srcType.label.toLowerCase()} records exist yet. Create, commission, or license content inside Content Studio or Rights Market first.',
                      style: t.bodySmall,
                    ),
                  )
                else
                  DropdownButtonFormField<int>(
                    key: ValueKey('sp_item_${srcType}_$selectedId'),
                    isExpanded: true,
                    initialValue: selectedId,
                    decoration: const InputDecoration(labelText: 'Eligible Title / Production'),
                    items: [
                      for (final it in items)
                        DropdownMenuItem(value: it.$1, child: Text(it.$2, overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (v) => setModal(() => selectedId = v ?? 0),
                  ),
                const SizedBox(height: 8),
                Text('Release Date: ${w.calendar.resolve(w.calendar.dayIndex + daysOut).shortLabel} (+${daysOut}d)', style: t.bodySmall),
                Slider(min: 0, max: 350, value: daysOut.toDouble(), onChanged: (v) => setModal(() => daysOut = v.round())),
                if (srcType == ProgrammingSourceType.series)
                  DropdownButtonFormField<String>(
                    key: ValueKey('sp_rs_$releaseStrategy'),
                    isExpanded: true,
                    initialValue: releaseStrategy,
                    decoration: const InputDecoration(labelText: 'Rollout Strategy'),
                    items: const [
                      DropdownMenuItem(value: 'weekly', child: Text('Weekly Episodes')),
                      DropdownMenuItem(value: 'binge', child: Text('Full Season Binge')),
                      DropdownMenuItem(value: 'two_part', child: Text('Split Season')),
                    ],
                    onChanged: (v) => setModal(() => releaseStrategy = v ?? 'weekly'),
                  ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ActionButton(
                    label: 'Schedule on Calendar',
                    color: c.ottAccent,
                    onPressed: items.isEmpty || selectedId <= 0
                        ? null
                        : () {
                            final day = w.calendar.dayIndex + daysOut;
                            final r = controller.perform((st) => switch (srcType) {
                                  ProgrammingSourceType.movie => ProgrammingCalendarSystem.scheduleMoviePremiere(
                                      st,
                                      platformId: platform.id,
                                      movieId: selectedId,
                                      scheduledDay: day,
                                    ),
                                  ProgrammingSourceType.series => ProgrammingCalendarSystem.scheduleSeriesPremiere(
                                      st,
                                      platformId: platform.id,
                                      seriesId: selectedId,
                                      scheduledDay: day,
                                      releaseStrategy: releaseStrategy,
                                    ),
                                  ProgrammingSourceType.commission => ProgrammingCalendarSystem.scheduleCommissionPremiere(
                                      st,
                                      platformId: platform.id,
                                      commissionId: selectedId,
                                      scheduledDay: day,
                                    ),
                                  ProgrammingSourceType.licensed => ProgrammingCalendarSystem.scheduleLicensedTitlePremiere(
                                      st,
                                      platformId: platform.id,
                                      titleId: selectedId,
                                      scheduledDay: day,
                                    ),
                                  ProgrammingSourceType.liveEvent => ProgrammingCalendarSystem.scheduleBroadcastEventPremiere(
                                      st,
                                      platformId: platform.id,
                                      broadcastEventId: selectedId,
                                      scheduledDay: day,
                                    ),
                                });
                            showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                            if (r.ok) Navigator.pop(ctx);
                          },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
