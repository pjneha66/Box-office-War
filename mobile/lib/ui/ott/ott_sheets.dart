/// Modal sheets for deep OTT platform management:
/// - Series & Episode-by-Episode analytics sheet
/// - Regional price/marketing/localization tuning sheet
/// - Rights licensing deal negotiator sheet
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

Future<void> showSeriesDetailSheet({
  required BuildContext context,
  required SeriesEntity series,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.bow.surface,
    builder: (ctx) {
      final c = ctx.bow;
      final t = Theme.of(ctx).textTheme;
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        maxChildSize: 0.94,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(16),
          children: [
            Text('${series.title} (${series.format.label})', style: t.titleLarge),
            Text(
              'Status: ${series.status.toUpperCase()} · Lifetime Views ${SimMath.formatMillions(series.lifetimeViewsM)} · Watch Hrs ${SimMath.formatMillions(series.lifetimeWatchHoursM)}',
              style: t.bodySmall,
            ),
            const SizedBox(height: 12),
            for (final sn in series.seasons.reversed) ...[
              SectionHeader(
                'Season ${sn.seasonNumber} (${sn.releaseStrategy.label})',
                trailing: 'Q ${sn.quality.round()} · Ret ${(sn.seasonRetention * 100).round()}%',
              ),
              Text(
                'Views ${SimMath.formatMillions(sn.totalViewsM)} · Comp ${(sn.completionRate * 100).round()}% · Renewal Demand ${(sn.renewalDemand * 100).round()}% · Subs Driven +${SimMath.formatMillions(sn.subsDrivenM)}',
                style: t.bodySmall,
              ),
              const SizedBox(height: 6),
              for (final ep in sn.episodes) ...[
                PanelCard(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ep ${ep.episodeNumber}${ep.hasCliffhanger ? ' · Cliffhanger' : ''}',
                              style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              ep.released
                                  ? 'Views ${SimMath.formatMillions(ep.viewsM)} · Comp ${(ep.completionRate * 100).round()}% · Rating ${ep.audienceRating.round()}'
                                  : 'Airs day ${ep.airDay}',
                              style: t.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (ep.released)
                        Text(SimMath.formatMillions(ep.watchHoursM), style: t.labelSmall?.copyWith(color: c.ottAccent)),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
              ],
              const SizedBox(height: 10),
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
  required MarketDef market,
  required OttTerritoryState territory,
}) async {
  var priceIdx = territory.priceIndex.clamp(0.20, 1.60);
  var mktBudget = territory.marketingBudgetMonthlyM.clamp(0.0, 25.0);

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.bow.surface,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final t = Theme.of(ctx).textTheme;
        final c = ctx.bow;
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(ctx).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${market.name} · Regional Settings', style: t.titleLarge),
              const SizedBox(height: 6),
              Text(
                'Paid ${SimMath.formatMillions(territory.paidSubscribersM)} · Free ${SimMath.formatMillions(territory.freeUsersM)} · Share ${(territory.marketShare * 100).toStringAsFixed(1)}%',
                style: t.bodySmall,
              ),
              Text(
                'Adds +${SimMath.formatMillions(territory.monthlyGrossAddsM)} · Returning +${SimMath.formatMillions(territory.monthlyReturningM)} · Churn -${SimMath.formatMillions(territory.monthlyChurnM)}',
                style: t.bodySmall,
              ),
              const SizedBox(height: 10),
              Text('Local Price Index: ${(priceIdx * 100).round()}% (Norm ${(market.affordabilityIndex * 100).round()}%)', style: t.bodySmall),
              Slider(min: 0.20, max: 1.60, value: priceIdx, onChanged: (v) => setModal(() => priceIdx = v)),
              Text('Monthly Regional Marketing: ${SimMath.formatMoney(mktBudget)}', style: t.bodySmall),
              Slider(min: 0.0, max: 25.0, value: mktBudget, onChanged: (v) => setModal(() => mktBudget = SimMath.round1(v))),
              Text('Localization: ${(territory.localizationScore * 100).round()}%', style: t.bodySmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionButton(
                    label: 'Save Region',
                    color: c.ottAccent,
                    onPressed: () {
                      final r = controller.perform((st) => OttSystem.configureMarket(
                            st,
                            platformId: platform.id,
                            marketId: market.id,
                            priceIndex: priceIdx,
                            monthlyMarketingM: mktBudget,
                          ));
                      Navigator.pop(ctx);
                      showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                    },
                  ),
                  ActionButton(
                    label: 'Boost Localization (\$2.5M)',
                    outlined: true,
                    color: c.ottAccent,
                    onPressed: () {
                      final r = controller.perform((st) => OttSystem.configureMarket(
                            st,
                            platformId: platform.id,
                            marketId: market.id,
                            localizationBoostCostM: 2.5,
                          ));
                      Navigator.pop(ctx);
                      showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                    },
                  ),
                ],
              ),
            ],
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
  var territory = 'ALL';

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.bow.surface,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final t = Theme.of(ctx).textTheme;
        final c = ctx.bow;
        final fee = RightsSystem.fairRightsValueM(
          titleValueM: title.catalogValueM,
          audienceDemand: title.audienceDemand,
          scope: scope,
          durationDays: durationDays,
        );
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(ctx).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('License "${title.title}"', style: t.titleLarge),
              const SizedBox(height: 8),
              DropdownButtonFormField<RightsScope>(
                value: scope,
                decoration: const InputDecoration(labelText: 'Rights Scope'),
                items: const [
                  DropdownMenuItem(value: RightsScope.nonExclusive, child: Text('Non-Exclusive')),
                  DropdownMenuItem(value: RightsScope.regional, child: Text('Regional Exclusive')),
                  DropdownMenuItem(value: RightsScope.exclusiveWorldwide, child: Text('Exclusive Worldwide')),
                  DropdownMenuItem(value: RightsScope.firstWindow, child: Text('First-Window (Pay-1)')),
                  DropdownMenuItem(value: RightsScope.permanentOwnership, child: Text('Permanent Ownership')),
                ],
                onChanged: (v) => setModal(() => scope = v ?? RightsScope.nonExclusive),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: territory,
                decoration: const InputDecoration(labelText: 'Territory'),
                items: [
                  const DropdownMenuItem(value: 'ALL', child: Text('Worldwide')),
                  for (final m in MarketsData.markets)
                    DropdownMenuItem(value: m.id, child: Text(m.name)),
                ],
                onChanged: (v) => setModal(() => territory = v ?? 'ALL'),
              ),
              if (scope != RightsScope.permanentOwnership) ...[
                const SizedBox(height: 6),
                Text('Term: $durationDays days', style: t.bodySmall),
                Slider(min: 180, max: 1095, divisions: 15, value: durationDays.toDouble(), onChanged: (v) => setModal(() => durationDays = v.round())),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Auto-Renew on Expiry'),
                  value: autoRenew,
                  onChanged: (v) => setModal(() => autoRenew = v),
                ),
              ],
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ActionButton(
                  label: 'Sign Deal (${SimMath.formatMoney(fee)})',
                  color: c.ottAccent,
                  onPressed: () {
                    final r = controller.perform((st) => RightsSystem.executeLicense(
                          state: st,
                          titleId: title.id,
                          licenseePlatformId: platform.id,
                          scope: scope,
                          territories: [territory],
                          durationDays: scope == RightsScope.permanentOwnership ? 0 : durationDays,
                          feeUpfrontM: fee,
                          autoRenew: autoRenew,
                        ));
                    Navigator.pop(ctx);
                    showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                  },
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
