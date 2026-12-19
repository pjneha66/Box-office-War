/// Tab 3: OTT — Co-equal primary streaming platform management!
/// Sub-tabs: Overview (all 18 KPIs + causal explanations), Library (ownership &
/// expiries), Series (multi-season, episode drop-offs, renew/spin-off), Rights
/// (auctions & licensing), Plans (all 11 tiers w/ independent prices), Regions
/// (12 global markets incl. India).
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'ott_sheets.dart';

class OttTab extends StatefulWidget {
  const OttTab({super.key, required this.controller});
  final GameController controller;

  @override
  State<OttTab> createState() => _OttTabState();
}

class _OttTabState extends State<OttTab> {
  int _sub = 0; // 0=Overview, 1=Library, 2=Series, 3=Rights, 4=Plans, 5=Regions
  final _launchNameCtrl = TextEditingController(text: 'Horizon+');
  final _seriesTitleCtrl = TextEditingController(text: 'Harbor of Echoes');
  final _eventTitleCtrl = TextEditingController(text: 'Global Championship Night');
  String _seriesGenre = 'thriller';
  String _seriesLang = 'English';
  bool _seriesCliffhanger = true;
  SeriesFormat _seriesFormat = SeriesFormat.multiSeason;
  SeriesReleaseStrategy _releaseStrat = SeriesReleaseStrategy.weekly;
  int _episodes = 8;
  double _epBudget = 3.0;

  @override
  void dispose() {
    _launchNameCtrl.dispose();
    _seriesTitleCtrl.dispose();
    _eventTitleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.controller.state!;
    final owned = w.platformsOwnedBy(w.playerCompanyId);
    final plat = widget.controller.activeOttPlatform;
    if (plat == null) {
      return _buildLaunchPlatform(context, w);
    }

    return Column(
      children: [
        if (owned.length > 1) ...[
          const SizedBox(height: 6),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: owned.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ChoiceChip(
                label: Text(owned[i].name),
                selected: owned[i].id == plat.id,
                onSelected: (_) => widget.controller.selectOttPlatform(owned[i].id),
              ),
            ),
          ),
        ],
        const SizedBox(height: 6),
        SubTabRail(
          labels: const ['Overview', 'Library', 'Series', 'Rights', 'Plans', 'Regions'],
          selectedIndex: _sub,
          accentColor: context.bow.ottAccent,
          onSelected: (i) => setState(() => _sub = i),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: switch (_sub) {
            1 => _buildLibrary(context, w, plat),
            2 => _buildSeries(context, w, plat),
            3 => _buildRightsMarket(context, w, plat),
            4 => _buildPlans(context, w, plat),
            5 => _buildRegions(context, w, plat),
            _ => _buildOverview(context, w, plat),
          },
        ),
      ],
    );
  }

  Widget _buildLaunchPlatform(BuildContext context, WorldState w) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        PanelCard(
          borderColor: c.ottAccent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('LAUNCH YOUR STREAMING PLATFORM', style: t.labelMedium?.copyWith(color: c.ottAccent)),
              const SizedBox(height: 6),
              Text('Build a first-class OTT business competing against StreamNova, PulsePlay, and Sunburst+.', style: t.bodySmall),
              const SizedBox(height: 12),
              TextField(controller: _launchNameCtrl, decoration: const InputDecoration(labelText: 'Platform Name')),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ActionButton(
                  label: 'Launch Platform (\$34.0M total)',
                  color: c.ottAccent,
                  icon: Icons.live_tv_rounded,
                  onPressed: () {
                    final r = widget.controller.perform((st) => OttSystem.launchPlatform(
                          st,
                          companyId: st.playerCompanyId,
                          name: _launchNameCtrl.text,
                          brandIdentity: 'mass_market',
                          primaryMarketId: st.primaryMarketId,
                          initialTechInvestmentM: 10.0,
                          initialMarketingM: 6.0,
                        ));
                    showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOverview(BuildContext context, WorldState w, OttPlatform p) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final last = p.monthlyHistory.isEmpty ? null : p.monthlyHistory.last;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        Row(
          children: [
            Expanded(child: Text(p.name, style: t.headlineSmall)),
            Text('TECH L${p.techLevel} · ${(p.reliability * 100).toStringAsFixed(1)}% UP', style: t.labelSmall?.copyWith(color: c.ottAccent)),
          ],
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.9,
          children: [
            KpiTile(label: 'Paid Subscribers', value: SimMath.formatMillions(p.totalPaidSubscribersM), sub: 'Free ${SimMath.formatMillions(p.totalFreeUsersM)} · Share ${(p.globalMarketShare * 100).toStringAsFixed(1)}%', valueColor: c.ottAccent),
            KpiTile(label: 'MAU / DAU', value: SimMath.formatMillions(p.currentMauM), sub: 'DAU ${SimMath.formatMillions(p.currentDauM)}'),
            KpiTile(label: 'Monthly Churn', value: '${(p.currentChurnRateMonthly * 100).toStringAsFixed(2)}%', sub: last != null ? 'Net Adds ${SimMath.formatMillions(last.netAddsM)}' : 'First billing pending', valueColor: p.currentChurnRateMonthly > 0.08 ? c.bad : c.good),
            KpiTile(label: 'ARPU / CAC / LTV', value: '\$${p.currentArpuUsd.toStringAsFixed(2)}', sub: 'CAC \$${p.currentCacUsd.toStringAsFixed(1)} · LTV \$${p.currentLtvUsd.toStringAsFixed(0)}'),
            KpiTile(label: 'Ad Revenue (mo)', value: SimMath.formatMoney(p.currentAdRevenueMonthlyM), sub: '${SimMath.formatMillions(p.currentAdImpressionsMonthlyM)} impressions'),
            KpiTile(label: 'Operating Profit', value: SimMath.formatMoney(p.currentOperatingProfitMonthlyM), sub: 'ROI ${p.currentContentRoi.toStringAsFixed(2)}× · Burn ${SimMath.formatMoney(p.currentCashBurnMonthlyM)}', valueColor: p.currentOperatingProfitMonthlyM >= 0 ? c.good : c.bad),
          ],
        ),
        const SizedBox(height: 10),
        MiniLineChart(
          values: p.monthlyHistory.map((h) => h.paidSubscribersM).toList(),
          color: c.ottAccent,
          height: 92,
          label: 'Subscriber trend populates after month-end billing',
        ),
        const SizedBox(height: 10),
        PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader('Why metrics changed'),
              if (p.latestExplanations.isEmpty)
                Text('Run one month to calculate cohort explanations.', style: t.bodySmall)
              else
                for (final r in p.latestExplanations)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('• $r', style: t.bodyMedium),
                  ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader('Global operating budgets'),
              Text('Monthly Marketing: ${SimMath.formatMoney(p.monthlyMarketingBudgetM)}', style: t.bodySmall),
              Slider(
                min: 0.5,
                max: 40.0,
                value: p.monthlyMarketingBudgetM.clamp(0.5, 40.0),
                onChanged: (v) => widget.controller.perform((st) => OttSystem.setPlatformBudgets(st, platformId: p.id, monthlyMarketingM: v)),
              ),
              Text('Monthly Tech & CDN: ${SimMath.formatMoney(p.monthlyTechInvestmentM)}', style: t.bodySmall),
              Slider(
                min: 0.2,
                max: 25.0,
                value: p.monthlyTechInvestmentM.clamp(0.2, 25.0),
                onChanged: (v) => widget.controller.perform((st) => OttSystem.setPlatformBudgets(st, platformId: p.id, monthlyTechM: v)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader('Live event / sports PPV broadcast'),
              TextField(controller: _eventTitleCtrl, decoration: const InputDecoration(labelText: 'Event Name')),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionButton(
                    label: 'Air Sports PPV (\$12M)',
                    color: c.ottAccent,
                    onPressed: () {
                      final r = widget.controller.perform((st) => OttSystem.scheduleLiveEventPpv(
                            st,
                            platformId: p.id,
                            eventTitle: _eventTitleCtrl.text,
                            contentKind: 'sports',
                            productionFeeM: 12.0,
                            ppvPriceUsd: 19.99,
                          ));
                      showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                    },
                  ),
                  ActionButton(
                    label: 'Air Concert Special (\$6M)',
                    outlined: true,
                    color: c.ottAccent,
                    onPressed: () {
                      final r = widget.controller.perform((st) => OttSystem.scheduleLiveEventPpv(
                            st,
                            platformId: p.id,
                            eventTitle: _eventTitleCtrl.text,
                            contentKind: 'concert',
                            productionFeeM: 6.0,
                            ppvPriceUsd: 12.99,
                          ));
                      showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionButton(
              label: 'Upgrade Tech (L${p.techLevel + 1})',
              color: c.ottAccent,
              onPressed: () {
                final r = widget.controller.perform((st) => OttSystem.upgradeTech(st, p.id));
                showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
              },
            ),
            ActionButton(
              label: p.sharingCrackdownActive ? 'Pause Crackdown' : 'Sharing Crackdown',
              outlined: true,
              color: c.warn,
              onPressed: () {
                final r = widget.controller.perform((st) => OttSystem.toggleSharingCrackdown(st, p.id, !p.sharingCrackdownActive));
                showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
              },
            ),
            ActionButton(
              label: 'Sell Platform',
              outlined: true,
              color: c.bad,
              onPressed: () {
                final r = widget.controller.perform((st) => OttSystem.sellPlatform(st, p.id));
                showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLibrary(BuildContext context, WorldState w, OttPlatform p) {
    final t = Theme.of(context).textTheme;
    final activeContracts = w.contracts.where((ct) => ct.active && ct.licenseePlatformId == p.id).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        SectionHeader('Active catalog', trailing: '${activeContracts.length} titles'),
        if (activeContracts.isEmpty)
          PanelCard(child: Text('No licensed titles active. Produce originals or acquire rights in the Rights tab.', style: t.bodySmall))
        else
          for (final ct in activeContracts) ...[
            Builder(builder: (_) {
              final title = w.titleById(ct.titleId);
              if (title == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: PanelCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title.title, style: t.titleMedium),
                            Text(
                              '${title.contentType.label} · ${ContentData.genre(title.genreId).name} · Q ${title.quality.round()} · ${ct.scope.label}',
                              style: t.bodySmall,
                            ),
                            Text(
                              ct.expiryDay <= 0
                                  ? 'Permanent ownership'
                                  : 'Expires day ${ct.expiryDay} (${(ct.expiryDay - w.calendar.dayIndex).clamp(0, 9999)}d left)',
                              style: t.labelSmall,
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(SimMath.formatMillions(title.totalViewsM), style: t.labelMedium),
                          if (ct.expiryDay > 0)
                            TextButton(
                              onPressed: () {
                                final r = widget.controller.perform((st) => RightsSystem.renewContract(st, contractId: ct.id));
                                showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                              },
                              child: const Text('Renew'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
      ],
    );
  }

  Widget _buildSeries(BuildContext context, WorldState w, OttPlatform p) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final mine = w.series.where((s) => s.ownerCompanyId == w.playerCompanyId).toList().reversed.toList();
    final sr = w.talent.where((x) => !x.retired && x.role == TalentRole.showrunner).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader('Order new series / original'),
              TextField(controller: _seriesTitleCtrl, decoration: const InputDecoration(labelText: 'Series Title')),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _seriesGenre,
                      decoration: const InputDecoration(labelText: 'Genre'),
                      items: [for (final g in ContentData.genres) DropdownMenuItem(value: g.id, child: Text(g.name))],
                      onChanged: (v) => setState(() => _seriesGenre = v ?? 'drama'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<SeriesFormat>(
                      value: _seriesFormat,
                      decoration: const InputDecoration(labelText: 'Format'),
                      items: [for (final f in SeriesFormat.values) DropdownMenuItem(value: f, child: Text(f.label))],
                      onChanged: (v) => setState(() => _seriesFormat = v ?? SeriesFormat.multiSeason),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<SeriesReleaseStrategy>(
                value: _releaseStrat,
                decoration: const InputDecoration(labelText: 'Episode Release Strategy'),
                items: [for (final rs in SeriesReleaseStrategy.values) DropdownMenuItem(value: rs, child: Text(rs.label))],
                onChanged: (v) => setState(() => _releaseStrat = v ?? SeriesReleaseStrategy.weekly),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                isExpanded: true,
                value: _seriesLang,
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
                onChanged: (v) => setState(() => _seriesLang = v ?? 'English'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Season Cliffhanger (boosts S2 retention)'),
                value: _seriesCliffhanger,
                onChanged: (v) => setState(() => _seriesCliffhanger = v),
              ),
              const SizedBox(height: 6),
              Text('Episodes: $_episodes · Budget/Ep: ${SimMath.formatMoney(_epBudget)}', style: t.bodySmall),
              Slider(min: 2, max: 16, divisions: 14, value: _episodes.toDouble(), onChanged: (v) => setState(() => _episodes = v.round())),
              Slider(min: 0.5, max: 15.0, value: _epBudget, onChanged: (v) => setState(() => _epBudget = SimMath.round1(v))),
              SizedBox(
                width: double.infinity,
                child: ActionButton(
                  label: 'Greenlight Season 1 (${SimMath.formatMoney(_episodes * _epBudget)})',
                  color: c.ottAccent,
                  onPressed: () {
                    final r = widget.controller.perform((st) => SeriesSystem.greenlightSeries(
                          st,
                          companyId: st.playerCompanyId,
                          title: _seriesTitleCtrl.text,
                          genreId: _seriesGenre,
                          format: _seriesFormat,
                          episodeCount: _episodes,
                          budgetPerEpisodeM: _epBudget,
                          releaseStrategy: _releaseStrat,
                          showrunnerId: sr.isEmpty ? 0 : sr.first.id,
                          targetPlatformId: p.id,
                          seasonCliffhanger: _seriesCliffhanger,
                          language: _seriesLang,
                        ));
                    showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final s in mine) ...[
          Builder(builder: (_) {
            final sn = s.currentSeason;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: PanelCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(s.title, style: t.titleMedium)),
                        Text(s.status.toUpperCase(), style: t.labelSmall?.copyWith(color: c.ottAccent)),
                      ],
                    ),
                    if (sn != null)
                      Text(
                        'S${sn.seasonNumber} · ${sn.episodes.where((e) => e.released).length}/${sn.episodeCount} aired · Ret ${(sn.seasonRetention * 100).round()}% · Views ${SimMath.formatMillions(sn.totalViewsM)}',
                        style: t.bodySmall,
                      ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ActionButton(
                          label: 'Episodes',
                          outlined: true,
                          color: c.ottAccent,
                          onPressed: () => showSeriesDetailSheet(context: context, series: s),
                        ),
                        if (sn != null && sn.allEpisodesAired)
                          ActionButton(
                            label: 'Renew S${sn.seasonNumber + 1}',
                            color: c.ottAccent,
                            onPressed: () {
                              final r = widget.controller.perform((st) => SeriesSystem.renewSeries(st, s.id));
                              showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                            },
                          ),
                        if (s.status != 'cancelled')
                          ActionButton(
                            label: 'Cancel',
                            outlined: true,
                            color: c.bad,
                            onPressed: () {
                              final r = widget.controller.perform((st) => SeriesSystem.cancelSeries(st, s.id));
                              showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                            },
                          ),
                        if (sn != null && sn.allEpisodesAired)
                          ActionButton(
                            label: 'Movie Spin-Off',
                            outlined: true,
                            color: c.accent,
                            onPressed: () {
                              final r = widget.controller.perform((st) => WindowsSynergySystem.greenlightSeriesSpinoff(
                                    st,
                                    seriesId: s.id,
                                    movieTitle: '${s.title}: The Film',
                                    scale: MovieScale.mid,
                                    budgetM: 32,
                                  ));
                              showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildRightsMarket(BuildContext context, WorldState w, OttPlatform p) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final thirdPartyTitles = w.titles
        .where((x) => x.ownerCompanyId != w.playerCompanyId)
        .take(16)
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        const SectionHeader('Bundles & multi-picture output deals'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionButton(
              label: 'Buy 5-Title Apex Bundle (22% off)',
              color: c.gold,
              onPressed: () {
                final r = widget.controller.perform((st) => RightsSystem.licenseCatalogBundle(
                      st,
                      licenseePlatformId: p.id,
                      sellerCompanyId: 'apex_pictures',
                      maxTitles: 5,
                    ));
                showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
              },
            ),
            if (w.platforms.any((x) => x.ownerCompanyId != w.playerCompanyId && x.active))
              ActionButton(
                label: 'Sign 4-Pic Output Deal',
                outlined: true,
                color: c.ottAccent,
                onPressed: () {
                  final buyer = w.platforms.firstWhere((x) => x.ownerCompanyId != w.playerCompanyId && x.active);
                  final r = widget.controller.perform((st) => RightsSystem.signOutputDeal(
                        st,
                        studioCompanyId: st.playerCompanyId,
                        platformId: buyer.id,
                      ));
                  showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                },
              ),
          ],
        ),
        const SizedBox(height: 12),
        const SectionHeader('License third-party content'),
        for (final title in thirdPartyTitles) ...[
          Builder(builder: (_) {
            final fair = RightsSystem.fairRightsValueM(
              titleValueM: title.catalogValueM,
              audienceDemand: title.audienceDemand,
              scope: RightsScope.regional,
              durationDays: 365,
            );
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: PanelCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title.title, style: t.titleMedium),
                          Text('${title.contentType.label} · ${ContentData.genre(title.genreId).name} · Q ${title.quality.round()}', style: t.bodySmall),
                        ],
                      ),
                    ),
                    ActionButton(
                      label: 'License ${SimMath.formatMoney(fair)}',
                      color: c.ottAccent,
                      onPressed: () => showLicenseDealSheet(
                        context: context,
                        controller: widget.controller,
                        platform: p,
                        title: title,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildPlans(BuildContext context, WorldState w, OttPlatform p) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        const SectionHeader('Independent subscription tier pricing'),
        for (final plan in p.plans) ...[
          PanelCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(plan.type.label, style: t.titleMedium)),
                    Switch(
                      value: plan.active,
                      onChanged: (val) => widget.controller.perform((st) => OttSystem.configurePlan(
                            st,
                            platformId: p.id,
                            planType: plan.type,
                            active: val,
                            monthlyPriceUsd: plan.monthlyPriceUsd,
                          )),
                    ),
                  ],
                ),
                Text(
                  '${plan.maxQuality.label} · ${plan.maxStreams} streams · ${SimMath.formatMillions(plan.subscribersM)} subs',
                  style: t.bodySmall,
                ),
                if (plan.type.hasAds && plan.active) ...[
                  Text('Ad Load: ${plan.adLoadMinutesPerHour.toStringAsFixed(0)} min/hr', style: t.bodySmall),
                  Slider(
                    min: 1.0,
                    max: 12.0,
                    divisions: 11,
                    value: plan.adLoadMinutesPerHour.clamp(1.0, 12.0),
                    onChanged: (v) => widget.controller.perform((st) => OttSystem.configurePlan(
                          st,
                          platformId: p.id,
                          planType: plan.type,
                          active: true,
                          monthlyPriceUsd: plan.monthlyPriceUsd,
                          adLoadMinutesPerHour: v,
                        )),
                  ),
                ],
                if (!plan.type.isFree && plan.active) ...[
                  Row(
                    children: [
                      Expanded(child: Text('Price: \$${plan.monthlyPriceUsd.toStringAsFixed(2)}/mo', style: t.bodyMedium)),
                      IconButton(
                        onPressed: () => widget.controller.perform((st) => OttSystem.configurePlan(
                              st,
                              platformId: p.id,
                              planType: plan.type,
                              active: true,
                              monthlyPriceUsd: (plan.monthlyPriceUsd - 1.0).clamp(0.99, 99.99),
                            )),
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      IconButton(
                        onPressed: () => widget.controller.perform((st) => OttSystem.configurePlan(
                              st,
                              platformId: p.id,
                              planType: plan.type,
                              active: true,
                              monthlyPriceUsd: (plan.monthlyPriceUsd + 1.0).clamp(0.99, 99.99),
                            )),
                        icon: Icon(Icons.add_circle_outline, color: c.ottAccent),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildRegions(BuildContext context, WorldState w, OttPlatform p) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        const SectionHeader('Global markets (12 territories)'),
        for (final m in MarketsData.markets) ...[
          Builder(builder: (_) {
            final st = p.territories[m.id];
            final launched = st?.launched ?? false;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: PanelCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.name, style: t.titleMedium),
                          Text(
                            launched
                                ? 'Paid ${SimMath.formatMillions(st!.paidSubscribersM)} · Share ${(st.marketShare * 100).toStringAsFixed(1)}% · Ad \$${m.adCpmUsd.toStringAsFixed(1)} CPM'
                                : 'Addressable ${SimMath.formatMillions(m.addressableOttHouseholdsM)} HH · Afford ${(m.affordabilityIndex * 100).round()}%',
                            style: t.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    if (!launched)
                      ActionButton(
                        label: 'Launch \$5.5M',
                        color: c.ottAccent,
                        onPressed: () {
                          final r = widget.controller.perform((ws) => OttSystem.launchMarket(ws, platformId: p.id, marketId: m.id, priceIndex: m.affordabilityIndex));
                          showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                        },
                      )
                    else
                      ActionButton(
                        label: 'Tune',
                        outlined: true,
                        color: c.good,
                        onPressed: () => showMarketTuningSheet(
                          context: context,
                          controller: widget.controller,
                          platform: p,
                          market: m,
                          territory: st!,
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }
}
