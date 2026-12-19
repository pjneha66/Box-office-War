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
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) {
      final t = Theme.of(ctx).textTheme;
      final c = ctx.bow;
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SeriesArtworkCard(
              title: title.title,
              genreId: title.genreId,
              isOriginal: title.isOriginal,
              meta: '${title.contentType.label} · ${ContentData.genre(title.genreId).name} · ${title.language}',
              badge: 'Q${title.quality.round()}',
              width: double.infinity,
              height: 112,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                StatChip(label: 'Total Views', value: SimMath.formatMillions(title.totalViewsM)),
                StatChip(label: 'Watch Hours', value: '${title.totalWatchHoursM.toStringAsFixed(1)}M'),
                StatChip(label: 'Completion', value: '${(title.completionRate * 100).round()}%'),
                StatChip(label: 'Demand', value: '${title.audienceDemand.round()}'),
                StatChip(label: 'Catalog Val', value: SimMath.formatMoney(title.catalogValueM)),
                StatChip(label: 'Peak Day', value: SimMath.formatMillions(title.everPremierePeakM)),
              ],
            ),
            if (contract != null) ...[
              const SizedBox(height: 10),
              Text(
                'Rights: ${contract.scope.label} · ${contract.expiryDay <= 0 ? 'Permanent' : 'Expires ${world.calendar.resolve(contract.expiryDay).shortLabel}'} · Auto-Renew ${contract.autoRenew ? 'ON' : 'OFF'}',
                style: t.bodySmall?.copyWith(color: c.gold),
              ),
            ],
            const SizedBox(height: 6),
            Text('Territories: ${title.availableTerritories.join(', ')}', style: t.labelSmall),
          ],
        ),
      );
    },
  );
}
