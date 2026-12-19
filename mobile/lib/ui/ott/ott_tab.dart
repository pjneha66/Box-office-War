/// Dual-mode OTT Streaming Platform Desk:
/// - **CEO Console**: all 18 KPIs, debounced budgets, custom Live PPV,
///   tech level cap (10), Sell confirmation, searchable Library w/ auto-renew,
///   Series Creator w/ Showrunner portrait picker & custom Renew/Revive/Spin-Off,
///   12-Month Programming Calendar (drought detection + clashes), dynamic
///   Rights Marketplace (zero hardcoded sellers/buyers!), Plans, and Regions.
/// - **Platform Preview**: rich simulated streaming storefront showcasing your
///   actual catalog, originals, trending Top 10, movies, series, & regional rows!
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../visuals/bow_shaders.dart';
import '../visuals/cinematic_art.dart';
import '../widgets/common_widgets.dart';
import 'ott_sheets.dart';

class OttTab extends StatefulWidget {
  const OttTab({super.key, required this.controller, this.initialSubTab = 0});
  final GameController controller;
  final int initialSubTab;

  @override
  State<OttTab> createState() => _OttTabState();
}

class _OttTabState extends State<OttTab> {
  late int _sub;
  bool _previewMode = false; // false=CEO Console, true=Platform Preview Storefront
  bool _showAllKpis = false;
  final _launchNameCtrl = TextEditingController(text: 'Horizon+');
  String _launchBrand = 'mass_market';
  double _launchTech = 10.0;
  double _launchMkt = 6.0;
  final Set<String> _launchExtras = {};

  final _seriesTitleCtrl = TextEditingController(text: 'Harbor of Echoes');
  final _eventTitleCtrl = TextEditingController(text: 'Global Championship Night');
  String _eventKind = 'sports';
  double _eventFee = 12.0;
  double _eventPrice = 19.99;

  String _seriesGenre = 'thriller';
  String _seriesLang = 'English';
  int _seriesShowrunnerId = 0;
  bool _seriesCliffhanger = true;
  SeriesFormat _seriesFormat = SeriesFormat.multiSeason;
  SeriesReleaseStrategy _releaseStrat = SeriesReleaseStrategy.weekly;
  int _episodes = 8;
  double _epBudget = 2.8;

  // 12-Month Programming Calendar form
  final _progTitleCtrl = TextEditingController(text: 'Winter Solstice Special');
  String _progType = 'holiday_special';
  String _progGenre = 'drama';
  int _progDaysOut = 21;
  double _progCost = 6.5;

  // Library & Rights search/filters (ZERO hardcoded sellers/buyers!)
  String _libSearch = '';
  String _rightsSearch = '';
  String _bundleSellerId = '';
  int _outputBuyerPlatId = 0;

  @override
  void initState() {
    super.initState();
    _sub = widget.initialSubTab;
  }

  @override
  void dispose() {
    _launchNameCtrl.dispose();
    _seriesTitleCtrl.dispose();
    _eventTitleCtrl.dispose();
    _progTitleCtrl.dispose();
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
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Expanded(
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('CEO Console'), icon: Icon(Icons.analytics_outlined, size: 16)),
                    ButtonSegment(value: true, label: Text('Storefront'), icon: Icon(Icons.play_circle_outline, size: 16)),
                  ],
                  selected: {_previewMode},
                  onSelectionChanged: (s) => setState(() => _previewMode = s.first),
                ),
              ),
            ],
          ),
        ),
        if (owned.length > 1) ...[
          const SizedBox(height: 6),
          SizedBox(
            height: 40,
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
        if (_previewMode)
          Expanded(child: _buildStorefrontPreview(context, w, plat))
        else ...[
          SubTabRail(
            labels: const ['Overview', 'Calendar', 'Library', 'Series', 'Rights', 'Plans', 'Regions'],
            selectedIndex: _sub,
            onSelected: (i) => setState(() => _sub = i),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: switch (_sub) {
              1 => _buildCalendar(context, w, plat),
              2 => _buildLibrary(context, w, plat),
              3 => _buildSeries(context, w, plat),
              4 => _buildRights(context, w, plat),
              5 => _buildPlans(context, plat),
              6 => _buildRegions(context, plat),
              _ => _buildOverview(context, w, plat),
            },
          ),
        ],
      ],
    );
  }

  Widget _buildLaunchPlatform(BuildContext context, WorldState w) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final total = 18.0 + _launchTech + _launchMkt;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BowShaderBackdrop(
            kind: BowShaderKind.boxOfficeGlow,
            warmth: 0.0,
            opacity: 0.55,
            reducedMotion: widget.controller.reducedMotion,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: c.ottAccent.withValues(alpha: 0.5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('STREAMING EXPANSION', style: t.labelMedium?.copyWith(color: c.ottAccent)),
                  const SizedBox(height: 4),
                  Text('Launch Your OTT Platform', style: t.headlineSmall),
                  const SizedBox(height: 4),
                  Text('Build a first-class streaming service equal to your theatrical studio.', style: t.bodySmall),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(controller: _launchNameCtrl, decoration: const InputDecoration(labelText: 'Platform Name')),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                key: ValueKey('lb_$_launchBrand'),
                isExpanded: true,
                initialValue: _launchBrand,
                decoration: const InputDecoration(labelText: 'Brand Identity'),
                items: const [
                  DropdownMenuItem(value: 'mass_market', child: Text('Mass Market (FAST + AVOD + Global)')),
                  DropdownMenuItem(value: 'prestige', child: Text('Prestige Originals (High Quality)')),
                  DropdownMenuItem(value: 'family', child: Text('Family & Animation')),
                ],
                onChanged: (v) => setState(() => _launchBrand = v ?? 'mass_market'),
              ),
              const SizedBox(height: 10),
              Text('Initial Tech Investment: ${SimMath.formatMoney(_launchTech)}', style: t.bodySmall),
              Slider(min: 2, max: 50, value: _launchTech, onChanged: (v) => setState(() => _launchTech = SimMath.round1(v))),
              Text('Initial Marketing Blitz: ${SimMath.formatMoney(_launchMkt)}', style: t.bodySmall),
              Slider(min: 2, max: 40, value: _launchMkt, onChanged: (v) => setState(() => _launchMkt = SimMath.round1(v))),
              const SectionHeader('Extra launch markets'),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final m in MarketsData.markets.where((x) => x.id != w.primaryMarketId))
                    FilterChip(
                      label: Text(m.shortName),
                      selected: _launchExtras.contains(m.id),
                      onSelected: (sel) => setState(() {
                        if (sel) {
                          _launchExtras.add(m.id);
                        } else {
                          _launchExtras.remove(m.id);
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ActionButton(
                  label: 'Launch Platform (${SimMath.formatMoney(total)})',
                  color: c.ottAccent,
                  onPressed: () {
                    final r = widget.controller.perform((st) => OttSystem.launchPlatform(
                          st,
                          companyId: st.playerCompanyId,
                          name: _launchNameCtrl.text,
                          brandIdentity: _launchBrand,
                          primaryMarketId: st.primaryMarketId,
                          initialTechInvestmentM: _launchTech,
                          initialMarketingM: _launchMkt,
                          extraMarkets: _launchExtras.toList(),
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

  /// Mode B: Simulated Streaming Storefront displaying actual catalog!
  Widget _buildStorefrontPreview(BuildContext context, WorldState w, OttPlatform p) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final activeIds = w.contracts
        .where((ct) => ct.active && ct.licenseePlatformId == p.id)
        .map((ct) => ct.titleId)
        .toSet();
    final catalog = activeIds.map(w.titleById).whereType<ContentTitle>().toList()
      ..sort((a, b) => b.trendingScore.compareTo(a.trendingScore));
    final originals = catalog.where((x) => x.isOriginal).toList();
    final movies = catalog.where((x) => x.contentType == ContentType.movie).toList();
    final series = catalog.where((x) => x.contentType != ContentType.movie).toList();
    final hero = catalog.isNotEmpty ? catalog.first : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BowShaderBackdrop(
            kind: BowShaderKind.boxOfficeGlow,
            warmth: 0.0,
            opacity: 0.65,
            reducedMotion: widget.controller.reducedMotion,
            child: Container(
              height: 158,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: c.ottAccent.withValues(alpha: 0.45)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CompanyLogoMark(name: p.name, id: 'plat_${p.id}', isStreamer: true, size: 30),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          p.name.toUpperCase(),
                          style: t.labelMedium?.copyWith(color: Colors.white),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('${p.brandIdentity.replaceAll('_', ' ').toUpperCase()}', style: t.labelSmall?.copyWith(color: c.ottAccent)),
                    ],
                  ),
                  const Spacer(),
                  Text(hero?.title ?? 'Empty Storefront', style: t.headlineSmall?.copyWith(color: Colors.white)),
                  Text(
                    hero != null
                        ? '#1 Trending · ${SimMath.formatMillions(hero.totalViewsM)} views · Q${hero.quality.round()} · ${hero.language}'
                        : 'License or greenlight content to fill your catalog.',
                    style: t.bodySmall?.copyWith(color: Colors.white70),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (catalog.isNotEmpty) ...[
          const SectionHeader('Top 10 trending now'),
          SizedBox(
            height: 154,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: catalog.take(10).length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final item = catalog[i];
                final cts = w.contracts.where((x) => x.active && x.titleId == item.id && x.licenseePlatformId == p.id).toList();
                final ct = cts.isEmpty ? null : cts.first;
                return MoviePosterCard(
                  title: item.title,
                  genreId: item.genreId,
                  seed: item.id,
                  badge: '#${i + 1}',
                  score: item.quality,
                  subtitle: '${SimMath.formatMillions(item.totalViewsM)} views',
                  onTap: () => showTitleStorefrontSheet(context: context, world: w, title: item, contract: ct),
                );
              },
            ),
          ),
        ],
        if (originals.isNotEmpty) ...[
          const SizedBox(height: 12),
          SectionHeader('${p.name} originals', trailing: '${originals.length} titles'),
          SizedBox(
            height: 112,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: originals.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) => SeriesArtworkCard(
                title: originals[i].title,
                genreId: originals[i].genreId,
                meta: '${originals[i].language} · Q${originals[i].quality.round()}',
                onTap: () => showTitleStorefrontSheet(context: context, world: w, title: originals[i]),
              ),
            ),
          ),
        ],
        if (movies.isNotEmpty) ...[
          const SizedBox(height: 12),
          SectionHeader('Movies library', trailing: '${movies.length}'),
          SizedBox(
            height: 146,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: movies.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) => MoviePosterCard(
                title: movies[i].title,
                genreId: movies[i].genreId,
                seed: movies[i].id,
                width: 96,
                height: 140,
                badge: movies[i].isOriginal ? 'ORIG' : 'LIC',
                onTap: () => showTitleStorefrontSheet(context: context, world: w, title: movies[i]),
              ),
            ),
          ),
        ],
        if (series.isNotEmpty) ...[
          const SizedBox(height: 12),
          SectionHeader('Series & specials', trailing: '${series.length}'),
          SizedBox(
            height: 112,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: series.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) => SeriesArtworkCard(
                title: series[i].title,
                genreId: series[i].genreId,
                isOriginal: series[i].isOriginal,
                meta: '${series[i].contentType.label} · ${series[i].language}',
                onTap: () => showTitleStorefrontSheet(context: context, world: w, title: series[i]),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildOverview(BuildContext context, WorldState w, OttPlatform p) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final subHist = p.monthlyHistory.map((h) => h.paidSubscribersM).toList();
    final subLbls = p.monthlyHistory.map((h) => h.monthLabel).toList();
    final techCost = SimMath.round2(8.0 + p.techLevel * 6.5);
    final saleEst = SimMath.round2(
      (p.totalPaidSubscribersM * SimMath.clamp(p.currentArpuUsd * 9.5, 18.0, 120.0)).clamp(5.0, 18000.0),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.55,
          children: [
            KpiTile(label: 'Paid Subs', value: SimMath.formatMillions(p.totalPaidSubscribersM), sub: 'Free ${SimMath.formatMillions(p.totalFreeUsersM)}', accent: c.ottAccent),
            KpiTile(label: 'Monthly Churn', value: '${(p.currentChurnRateMonthly * 100).toStringAsFixed(1)}%', sub: 'CAC \$${p.currentCacUsd.toStringAsFixed(1)} · LTV \$${p.currentLtvUsd.toStringAsFixed(0)}', accent: p.currentChurnRateMonthly > 0.08 ? c.bad : c.good),
            KpiTile(label: 'ARPU / Mo', value: '\$${p.currentArpuUsd.toStringAsFixed(2)}', sub: 'Ads ${SimMath.formatMoney(p.currentAdRevenueMonthlyM)}', accent: c.gold),
            KpiTile(label: 'Op. Profit', value: SimMath.formatMoney(p.currentOperatingProfitMonthlyM), sub: 'ROI ${p.currentContentRoi.toStringAsFixed(2)}× · Tech L${p.techLevel}/10', accent: p.currentOperatingProfitMonthlyM >= 0 ? c.good : c.bad),
          ],
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => setState(() => _showAllKpis = !_showAllKpis),
            child: Text(_showAllKpis ? 'Hide detailed metrics' : 'Show all 18 metrics'),
          ),
        ),
        if (_showAllKpis) ...[
          PanelCard(
            child: Wrap(
              spacing: 14,
              runSpacing: 8,
              children: [
                StatChip(label: 'Total Subs', value: SimMath.formatMillions(p.totalSubscribersM)),
                StatChip(label: 'MAU', value: SimMath.formatMillions(p.currentMauM)),
                StatChip(label: 'DAU', value: SimMath.formatMillions(p.currentDauM)),
                StatChip(label: 'Sub Rev', value: SimMath.formatMoney(p.currentSubRevenueMonthlyM)),
                StatChip(label: 'Ad Impr', value: SimMath.formatMillions(p.currentAdImpressionsMonthlyM)),
                StatChip(label: 'Watch Hrs', value: '${p.currentWatchHoursMonthlyM.toStringAsFixed(1)}M'),
                StatChip(label: 'Completion', value: '${(p.currentCompletionRate * 100).round()}%'),
                StatChip(label: 'Share', value: '${(p.globalMarketShare * 100).toStringAsFixed(1)}%'),
                StatChip(label: 'Cash Burn', value: SimMath.formatMoney(p.currentCashBurnMonthlyM)),
                StatChip(label: 'Freshness', value: '${(p.catalogFreshness * 100).round()}%'),
                StatChip(label: 'Satisfaction', value: '${(p.satisfaction * 100).round()}%'),
                StatChip(label: 'Uptime', value: '${(p.reliability * 100).toStringAsFixed(1)}%'),
                StatChip(label: 'Sharing', value: '${(p.householdSharingRate * 100).round()}%'),
                StatChip(label: 'Quality', value: p.maxQuality.label),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        const SectionHeader('Subscriber growth'),
        MiniLineChart(values: subHist, labels: subLbls, color: c.ottAccent, unitSuffix: 'M', label: 'Advance +1M to plot subscriber curve'),
        const SizedBox(height: 10),
        if (p.latestExplanations.isNotEmpty) ...[
          const SectionHeader('Why metrics changed'),
          PanelCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final e in p.latestExplanations)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('• $e', style: t.bodySmall?.copyWith(color: c.text)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        // Debounced sliders — only persist onChangeEnd!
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
                onChanged: (v) {
                  p.monthlyMarketingBudgetM = SimMath.round1(v);
                  widget.controller.notifyUiOnly();
                },
                onChangeEnd: (v) => widget.controller.perform((st) => OttSystem.setPlatformBudgets(st, platformId: p.id, monthlyMarketingM: v)),
              ),
              Text('Monthly Tech & CDN: ${SimMath.formatMoney(p.monthlyTechInvestmentM)}', style: t.bodySmall),
              Slider(
                min: 0.2,
                max: 25.0,
                value: p.monthlyTechInvestmentM.clamp(0.2, 25.0),
                onChanged: (v) {
                  p.monthlyTechInvestmentM = SimMath.round1(v);
                  widget.controller.notifyUiOnly();
                },
                onChangeEnd: (v) => widget.controller.perform((st) => OttSystem.setPlatformBudgets(st, platformId: p.id, monthlyTechM: v)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader('Live event / PPV broadcast'),
              TextField(controller: _eventTitleCtrl, decoration: const InputDecoration(labelText: 'Event Title')),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                key: ValueKey('evk_$_eventKind'),
                isExpanded: true,
                initialValue: _eventKind,
                decoration: const InputDecoration(labelText: 'Event Format'),
                items: const [
                  DropdownMenuItem(value: 'sports', child: Text('Sports Broadcast')),
                  DropdownMenuItem(value: 'concert', child: Text('Live Concert Special')),
                  DropdownMenuItem(value: 'standup', child: Text('Stand-Up Comedy Special')),
                  DropdownMenuItem(value: 'awards', child: Text('Awards Gala Broadcast')),
                ],
                onChanged: (v) => setState(() => _eventKind = v ?? 'sports'),
              ),
              const SizedBox(height: 6),
              Text('Rights/Prod Fee: ${SimMath.formatMoney(_eventFee)} · PPV Price: \$${_eventPrice.toStringAsFixed(2)}', style: t.bodySmall),
              Slider(min: 2, max: 60, value: _eventFee, onChanged: (v) => setState(() => _eventFee = SimMath.round1(v))),
              Slider(min: 4.99, max: 39.99, value: _eventPrice, onChanged: (v) => setState(() => _eventPrice = SimMath.round2(v))),
              ActionButton(
                label: 'Air Live PPV Event',
                color: c.ottAccent,
                onPressed: () {
                  final r = widget.controller.perform((st) => OttSystem.scheduleLiveEventPpv(
                        st,
                        platformId: p.id,
                        eventTitle: _eventTitleCtrl.text,
                        contentKind: _eventKind,
                        productionFeeM: _eventFee,
                        ppvPriceUsd: _eventPrice,
                      ));
                  showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                },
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
              label: p.techLevel >= 10 ? 'Tech Maxed (L10)' : 'Upgrade Tech (${SimMath.formatMoney(techCost)})',
              color: c.ottAccent,
              onPressed: p.techLevel >= 10
                  ? null
                  : () {
                      final r = widget.controller.perform((st) => OttSystem.upgradeTech(st, p.id));
                      showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                    },
            ),
            ActionButton(
              label: p.sharingCrackdownActive ? 'Pause Crackdown' : 'Crackdown Sharing',
              outlined: true,
              color: c.warn,
              onPressed: () {
                final r = widget.controller.perform((st) => OttSystem.toggleSharingCrackdown(st, p.id, !p.sharingCrackdownActive));
                showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
              },
            ),
            ActionButton(
              label: 'Sell Platform (~${SimMath.formatMoney(saleEst)})',
              outlined: true,
              color: c.bad,
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text('Sell ${p.name}?'),
                    content: Text('Estimated proceeds: ${SimMath.formatMoney(saleEst)}. Active platform licenses and output deals bound to ${p.name} will be released.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                      ActionButton(label: 'Confirm Sale', color: c.bad, onPressed: () => Navigator.pop(ctx, true)),
                    ],
                  ),
                );
                if (ok == true && context.mounted) {
                  final r = widget.controller.perform((st) => OttSystem.sellPlatform(st, p.id));
                  showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                }
              },
            ),
          ],
        ),
      ],
    );
  }

  /// 12-Month OTT Programming Calendar (drought heatmap + scheduling!)
  Widget _buildCalendar(BuildContext context, WorldState w, OttPlatform p) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final droughts = ProgrammingCalendarSystem.droughtMonthsAhead(w, p.id);
    final slots = w.programmingSlots.where((s) => s.platformId == p.id && !s.launched).toList()
      ..sort((a, b) => a.scheduledDay.compareTo(b.scheduledDay));

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        SectionHeader('12-month drought heatmap', trailing: '${droughts.length} gap month(s)'),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var m = 1; m <= 12; m++)
              Container(
                width: 52,
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: droughts.contains(m) ? c.bad.withValues(alpha: 0.18) : c.good.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: droughts.contains(m) ? c.bad : c.good, width: 0.8),
                ),
                child: Column(
                  children: [
                    Text('M+$m', style: t.labelSmall?.copyWith(color: c.text)),
                    Text(droughts.contains(m) ? 'GAP' : 'OK', style: t.labelSmall?.copyWith(color: droughts.contains(m) ? c.bad : c.good)),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader('Schedule premiere slot'),
              TextField(controller: _progTitleCtrl, decoration: const InputDecoration(labelText: 'Title')),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      key: ValueKey('pt_$_progType'),
                      isExpanded: true,
                      initialValue: _progType,
                      decoration: const InputDecoration(labelText: 'Format'),
                      items: const [
                        DropdownMenuItem(value: 'original_movie', child: Text('Original Movie')),
                        DropdownMenuItem(value: 'weekly_series', child: Text('Weekly Series')),
                        DropdownMenuItem(value: 'binge_series', child: Text('Binge Drop')),
                        DropdownMenuItem(value: 'holiday_special', child: Text('Holiday Special')),
                        DropdownMenuItem(value: 'acquisition', child: Text('Exclusive Acq.')),
                        DropdownMenuItem(value: 'documentary', child: Text('Docuseries')),
                        DropdownMenuItem(value: 'regional', child: Text('Regional Drop')),
                        DropdownMenuItem(value: 'sports_live', child: Text('Sports / Live')),
                        DropdownMenuItem(value: 'franchise_launch', child: Text('Franchise Launch')),
                      ],
                      onChanged: (v) {
                        final nt = v ?? 'original_movie';
                        setState(() {
                          _progType = nt;
                          _progCost = ProgrammingCalendarSystem.slotSpecs[nt]?.baseCostM ?? 8.0;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      key: ValueKey('pg_$_progGenre'),
                      isExpanded: true,
                      initialValue: _progGenre,
                      decoration: const InputDecoration(labelText: 'Genre'),
                      items: [for (final g in ContentData.genres) DropdownMenuItem(value: g.id, child: Text(g.name, overflow: TextOverflow.ellipsis))],
                      onChanged: (v) => setState(() => _progGenre = v ?? 'drama'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text('Air Date: ${w.calendar.resolve(w.calendar.dayIndex + _progDaysOut).shortLabel} (+${_progDaysOut}d)', style: t.bodySmall),
              Slider(min: 1, max: 350, value: _progDaysOut.toDouble(), onChanged: (v) => setState(() => _progDaysOut = v.round())),
              Text('Production / Acq Budget: ${SimMath.formatMoney(_progCost)}', style: t.bodySmall),
              Slider(min: 2.0, max: 60.0, value: _progCost.clamp(2.0, 60.0), onChanged: (v) => setState(() => _progCost = SimMath.round1(v))),
              SizedBox(
                width: double.infinity,
                child: ActionButton(
                  label: 'Lock Programming Slot (${SimMath.formatMoney(_progCost)})',
                  color: c.ottAccent,
                  onPressed: () {
                    final r = widget.controller.perform((st) => ProgrammingCalendarSystem.scheduleSlot(
                          st,
                          platformId: p.id,
                          title: _progTitleCtrl.text,
                          slotType: _progType,
                          scheduledDay: st.calendar.dayIndex + _progDaysOut,
                          genreId: _progGenre,
                          customCostM: _progCost,
                        ));
                    showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionHeader('Scheduled drops', trailing: '${slots.length}'),
        if (slots.isEmpty)
          const PanelCard(child: Text('No premieres scheduled yet. Fill gap months to curb churn!'))
        else
          for (final s in slots) ...[
            PanelCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.title, style: t.titleMedium),
                        Text('${s.slotLabel} · ${w.calendar.resolve(s.scheduledDay).shortLabel} · Est +${SimMath.formatMillions(s.expectedLiftM)}', style: t.bodySmall),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      final r = widget.controller.perform((st) => ProgrammingCalendarSystem.cancelSlot(st, s.id));
                      showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                    },
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
      ],
    );
  }

  Widget _buildLibrary(BuildContext context, WorldState w, OttPlatform p) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final q = _libSearch.trim().toLowerCase();
    final activeContracts = w.contracts
        .where((ct) => ct.active && ct.licenseePlatformId == p.id)
        .where((ct) {
          final title = w.titleById(ct.titleId);
          return title != null && (q.isEmpty || title.title.toLowerCase().contains(q));
        })
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        TextField(
          decoration: const InputDecoration(hintText: 'Search catalog titles…', prefixIcon: Icon(Icons.search, size: 18)),
          onChanged: (v) => setState(() => _libSearch = v),
        ),
        const SizedBox(height: 10),
        SectionHeader('Active catalog', trailing: '${activeContracts.length} titles'),
        for (final ct in activeContracts) ...[
          Builder(builder: (_) {
            final title = w.titleById(ct.titleId)!;
            final renewFee = SimMath.round2((title.catalogValueM * 0.35).clamp(0.5, 90.0));
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: PanelCard(
                onTap: () => showTitleStorefrontSheet(context: context, world: w, title: title, contract: ct),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(title.title, style: t.titleMedium)),
                        Text(ct.expiryDay <= 0 ? 'PERMANENT' : 'Exp ${w.calendar.resolve(ct.expiryDay).shortLabel}', style: t.labelSmall?.copyWith(color: ct.expiryDay <= 0 ? c.good : c.gold)),
                      ],
                    ),
                    Text('${ct.scope.label} · Q${title.quality.round()} · ${SimMath.formatMillions(title.totalViewsM)} views · Comp ${(title.completionRate * 100).round()}%', style: t.bodySmall),
                    if (ct.expiryDay > 0) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          ActionButton(
                            label: 'Renew (${SimMath.formatMoney(renewFee)})',
                            outlined: true,
                            color: c.ottAccent,
                            onPressed: () {
                              final r = widget.controller.perform((st) => RightsSystem.renewContract(st, contractId: ct.id));
                              showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                            },
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            label: const Text('Auto-Renew'),
                            selected: ct.autoRenew,
                            onSelected: (v) {
                              ct.autoRenew = v;
                              widget.controller.persistAndNotify();
                            },
                          ),
                        ],
                      ),
                    ],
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
    final mySeries = w.series.where((s) => s.ownerCompanyId == w.playerCompanyId).toList();
    final showrunners = w.talent
        .where((x) => !x.retired && x.isAvailableOn(w.calendar.dayIndex) && (x.role == TalentRole.showrunner || x.role == TalentRole.writer))
        .toList()
      ..sort((a, b) => b.skill.compareTo(a.skill));
    final safeSr = showrunners.any((x) => x.id == _seriesShowrunnerId) ? _seriesShowrunnerId : 0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader('Order original series'),
              TextField(controller: _seriesTitleCtrl, decoration: const InputDecoration(labelText: 'Series Title')),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      key: ValueKey('sg_$_seriesGenre'),
                      isExpanded: true,
                      initialValue: _seriesGenre,
                      decoration: const InputDecoration(labelText: 'Genre'),
                      items: [for (final g in ContentData.genres) DropdownMenuItem(value: g.id, child: Text(g.name, overflow: TextOverflow.ellipsis))],
                      onChanged: (v) => setState(() => _seriesGenre = v ?? 'thriller'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<SeriesFormat>(
                      key: ValueKey('sf_$_seriesFormat'),
                      isExpanded: true,
                      initialValue: _seriesFormat,
                      decoration: const InputDecoration(labelText: 'Format'),
                      items: [for (final f in SeriesFormat.values) DropdownMenuItem(value: f, child: Text(f.label, overflow: TextOverflow.ellipsis))],
                      onChanged: (v) => setState(() => _seriesFormat = v ?? SeriesFormat.multiSeason),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                key: ValueKey('sr_$safeSr'),
                isExpanded: true,
                initialValue: safeSr,
                decoration: InputDecoration(labelText: 'Showrunner (${showrunners.length} available)'),
                items: [
                  const DropdownMenuItem(value: 0, child: Text('House Writers Room (No fee)')),
                  for (final sr in showrunners)
                    DropdownMenuItem(value: sr.id, child: Text('${sr.name} · S${sr.skill.round()} · ${SimMath.formatMoney(sr.salaryM)}', overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => setState(() => _seriesShowrunnerId = v ?? 0),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<SeriesReleaseStrategy>(
                key: ValueKey('srs_$_releaseStrat'),
                isExpanded: true,
                initialValue: _releaseStrat,
                decoration: const InputDecoration(labelText: 'Release Strategy'),
                items: [for (final rs in SeriesReleaseStrategy.values) DropdownMenuItem(value: rs, child: Text(rs.label, overflow: TextOverflow.ellipsis))],
                onChanged: (v) => setState(() => _releaseStrat = v ?? SeriesReleaseStrategy.weekly),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                key: ValueKey('sl_$_seriesLang'),
                isExpanded: true,
                initialValue: _seriesLang,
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
              Text('Episodes: $_episodes · Budget/Ep: ${SimMath.formatMoney(_epBudget)}', style: t.bodySmall),
              Slider(min: 2, max: 16, divisions: 14, value: _episodes.toDouble(), onChanged: (v) => setState(() => _episodes = v.round())),
              Slider(min: 0.5, max: 15.0, value: _epBudget, onChanged: (v) => setState(() => _epBudget = SimMath.round1(v))),
              SizedBox(
                width: double.infinity,
                child: ActionButton(
                  label: 'Greenlight Season 1 (${SimMath.formatMoney(_episodes * _epBudget * 0.25)} upfront)',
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
                          showrunnerId: safeSr,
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
        for (final s in mySeries) ...[
          Builder(builder: (_) {
            final sn = s.currentSeason;
            final isCancelled = s.status == 'cancelled';
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: PanelCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SeriesArtworkCard(
                      title: s.title,
                      genreId: s.genreId,
                      meta: '${s.format.label} · ${s.language} · ${s.status.toUpperCase()}',
                      progress: sn == null ? null : (sn.episodes.where((e) => e.released).length / sn.episodeCount),
                      width: double.infinity,
                      height: 88,
                      onTap: () => showSeriesDetailSheet(context: context, series: s),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ActionButton(
                          label: 'Episodes & Drop-off',
                          outlined: true,
                          color: c.ottAccent,
                          onPressed: () => showSeriesDetailSheet(context: context, series: s),
                        ),
                        if (sn != null && sn.allEpisodesAired)
                          ActionButton(
                            label: isCancelled ? 'Revive S${sn.seasonNumber + 1}' : 'Renew S${sn.seasonNumber + 1}',
                            color: c.ottAccent,
                            onPressed: () {
                              final r = widget.controller.perform((st) => SeriesSystem.renewSeries(st, s.id));
                              showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                            },
                          ),
                        if (!isCancelled)
                          ActionButton(
                            label: 'Cancel',
                            outlined: true,
                            color: c.bad,
                            onPressed: () {
                              final r = widget.controller.perform((st) => SeriesSystem.cancelSeries(st, s.id));
                              showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                            },
                          ),
                        if (s.avgQuality >= 68)
                          ActionButton(
                            label: 'Movie Spin-Off',
                            outlined: true,
                            color: c.gold,
                            onPressed: () async {
                              final titleCtrl = TextEditingController(text: '${s.title}: The Film');
                              var sc = MovieScale.mid;
                              var bud = 32.0;
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => StatefulBuilder(
                                  builder: (ctx, setDlg) => AlertDialog(
                                    title: Text('Spin-Off from ${s.title}'),
                                    content: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Film Title')),
                                        const SizedBox(height: 8),
                                        DropdownButtonFormField<MovieScale>(
                                          key: ValueKey('sp_$sc'),
                                          isExpanded: true,
                                          initialValue: sc,
                                          items: [for (final x in MovieScale.values) DropdownMenuItem(value: x, child: Text(x.label))],
                                          onChanged: (v) => setDlg(() => sc = v ?? MovieScale.mid),
                                        ),
                                        Text('Budget: ${SimMath.formatMoney(bud)}'),
                                        Slider(min: 6, max: 180, value: bud, onChanged: (v) => setDlg(() => bud = SimMath.round1(v))),
                                      ],
                                    ),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                      ActionButton(label: 'Greenlight', onPressed: () => Navigator.pop(ctx, true)),
                                    ],
                                  ),
                                ),
                              );
                              if (ok == true && context.mounted) {
                                final r = widget.controller.perform((st) => WindowsSynergySystem.greenlightSeriesSpinoff(
                                      st,
                                      seriesId: s.id,
                                      movieTitle: titleCtrl.text.trim(),
                                      scale: sc,
                                      budgetM: bud,
                                    ));
                                showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                              }
                              titleCtrl.dispose();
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

  /// Dynamic Rights Marketplace & Active Negotiations (ZERO hardcoded sellers!)
  Widget _buildRights(BuildContext context, WorldState w, OttPlatform p) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final sellers = w.companies
        .where((co) => co.id != w.playerCompanyId && co.isActive && w.titles.any((ti) => ti.ownerCompanyId == co.id))
        .toList();
    if (!sellers.any((s) => s.id == _bundleSellerId) && sellers.isNotEmpty) {
      _bundleSellerId = sellers.first.id;
    }
    final rivalPlats = w.platforms.where((x) => x.active && x.ownerCompanyId != w.playerCompanyId).toList();
    if (!rivalPlats.any((x) => x.id == _outputBuyerPlatId) && rivalPlats.isNotEmpty) {
      _outputBuyerPlatId = rivalPlats.first.id;
    }

    final q = _rightsSearch.trim().toLowerCase();
    final alreadyOnPlat = w.contracts
        .where((ct) => ct.active && ct.licenseePlatformId == p.id)
        .map((ct) => ct.titleId)
        .toSet();
    final thirdPartyTitles = w.titles
        .where((ti) =>
            ti.ownerCompanyId != w.playerCompanyId &&
            !alreadyOnPlat.contains(ti.id) &&
            (q.isEmpty || ti.title.toLowerCase().contains(q) || ti.genreId.contains(q)))
        .toList()
      ..sort((a, b) => b.audienceDemand.compareTo(a.audienceDemand));

    final openNegs = w.negotiations.where((n) => n.isOpen).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        if (openNegs.isNotEmpty) ...[
          const SectionHeader('Active negotiations'),
          for (final neg in openNegs) ...[
            PanelCard(
              borderColor: c.gold,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${w.titleById(neg.titleId)?.title ?? 'Title'} · Round ${neg.round}', style: t.titleMedium),
                  Text(neg.lastMessage, style: t.bodySmall),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ActionButton(
                        label: 'Sign (${SimMath.formatMoney(neg.counterPriceM > 0 ? neg.counterPriceM : neg.offeredPriceM)})',
                        color: c.good,
                        onPressed: () {
                          final r = widget.controller.perform((st) => RightsNegotiationSystem.acceptOffer(st, negotiationId: neg.id, playerPlatformId: p.id));
                          showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                        },
                      ),
                      ActionButton(
                        label: 'Counter (-10%)',
                        outlined: true,
                        onPressed: () {
                          final base = neg.counterPriceM > 0 ? neg.counterPriceM : neg.offeredPriceM;
                          final r = widget.controller.perform((st) => RightsNegotiationSystem.counterOffer(st, negotiationId: neg.id, newPriceM: base * 0.90));
                          showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                        },
                      ),
                      TextButton(
                        onPressed: () => widget.controller.perform((st) => RightsNegotiationSystem.walkAway(st, neg.id)),
                        child: const Text('Walk Away'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
        const SectionHeader('Dynamic bundles & output deals'),
        PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (sellers.isNotEmpty) ...[
                DropdownButtonFormField<String>(
                  key: ValueKey('bsel_$_bundleSellerId'),
                  isExpanded: true,
                  initialValue: _bundleSellerId,
                  decoration: const InputDecoration(labelText: 'Catalog Bundle Seller'),
                  items: [for (final s in sellers) DropdownMenuItem(value: s.id, child: Text(s.name, overflow: TextOverflow.ellipsis))],
                  onChanged: (v) => setState(() => _bundleSellerId = v ?? sellers.first.id),
                ),
                const SizedBox(height: 8),
                ActionButton(
                  label: 'Buy 5-Title Bundle (22% off)',
                  color: c.gold,
                  onPressed: () {
                    final r = widget.controller.perform((st) => RightsSystem.licenseCatalogBundle(
                          st,
                          licenseePlatformId: p.id,
                          sellerCompanyId: _bundleSellerId,
                          maxTitles: 5,
                        ));
                    showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                  },
                ),
              ],
              if (rivalPlats.isNotEmpty) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  key: ValueKey('obuy_$_outputBuyerPlatId'),
                  isExpanded: true,
                  initialValue: _outputBuyerPlatId,
                  decoration: const InputDecoration(labelText: 'Output Deal Buyer Platform'),
                  items: [for (final rp in rivalPlats) DropdownMenuItem(value: rp.id, child: Text(rp.name, overflow: TextOverflow.ellipsis))],
                  onChanged: (v) => setState(() => _outputBuyerPlatId = v ?? rivalPlats.first.id),
                ),
                const SizedBox(height: 8),
                ActionButton(
                  label: 'Sign 4-Pic Output Deal (+15% Pay-1)',
                  outlined: true,
                  color: c.ottAccent,
                  onPressed: () {
                    final r = widget.controller.perform((st) => RightsSystem.signOutputDeal(
                          st,
                          studioCompanyId: st.playerCompanyId,
                          platformId: _outputBuyerPlatId,
                        ));
                    showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                  },
                ),
              ],
              if (w.outputDeals.where((d) => d.active).isNotEmpty) ...[
                const SizedBox(height: 8),
                for (final d in w.outputDeals.where((d) => d.active))
                  Text(
                    'Active: ${w.platformById(d.platformId)?.name ?? 'Platform'} · ${d.titlesRemaining} titles left (${d.fixedMult.toStringAsFixed(2)}×)',
                    style: t.labelSmall?.copyWith(color: c.good),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          decoration: const InputDecoration(hintText: 'Search licensable titles or genre…', prefixIcon: Icon(Icons.search, size: 18)),
          onChanged: (v) => setState(() => _rightsSearch = v),
        ),
        const SizedBox(height: 8),
        SectionHeader('Available third-party rights', trailing: '${thirdPartyTitles.length} titles'),
        for (final title in thirdPartyTitles) ...[
          Builder(builder: (_) {
            final est = RightsSystem.fairRightsValueM(
              titleValueM: title.catalogValueM,
              audienceDemand: title.audienceDemand,
              scope: RightsScope.nonExclusive,
              durationDays: 365,
            );
            return Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: PanelCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title.title, style: t.titleMedium),
                          Text('${w.companyById(title.ownerCompanyId)?.name ?? ''} · Q${title.quality.round()} · ${title.language} · Dem ${title.audienceDemand.round()}', style: t.bodySmall),
                        ],
                      ),
                    ),
                    ActionButton(
                      label: 'Deal (${SimMath.formatMoney(est)})',
                      color: c.ottAccent,
                      onPressed: () => showLicenseDealSheet(context: context, controller: widget.controller, platform: p, title: title),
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

  Widget _buildPlans(BuildContext context, OttPlatform p) {
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        for (final pl in p.plans) ...[
          PanelCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${pl.type.label} (${SimMath.formatMillions(pl.subscribersM)} subs)'),
                  subtitle: Text(pl.type.isFree ? 'Free ad-supported' : '\$${pl.monthlyPriceUsd.toStringAsFixed(2)}/mo · ${pl.maxQuality.label}'),
                  value: pl.active,
                  onChanged: (v) {
                    widget.controller.perform((st) => OttSystem.configurePlan(st, platformId: p.id, planType: pl.type, active: v, monthlyPriceUsd: pl.monthlyPriceUsd));
                  },
                ),
                if (pl.active && !pl.type.isFree) ...[
                  Slider(
                    min: 1.99,
                    max: 39.99,
                    value: pl.monthlyPriceUsd.clamp(1.99, 39.99),
                    onChanged: (v) {
                      pl.monthlyPriceUsd = SimMath.round2(v);
                      widget.controller.notifyUiOnly();
                    },
                    onChangeEnd: (v) => widget.controller.perform((st) => OttSystem.configurePlan(st, platformId: p.id, planType: pl.type, active: pl.active, monthlyPriceUsd: v)),
                  ),
                ],
                if (pl.active && pl.type.hasAds) ...[
                  Text('Ad load: ${pl.adLoadMinutesPerHour.toStringAsFixed(1)} min/hr', style: t.labelSmall),
                  Slider(
                    min: 1,
                    max: 12,
                    value: pl.adLoadMinutesPerHour.clamp(1, 12),
                    onChanged: (v) {
                      pl.adLoadMinutesPerHour = SimMath.round1(v);
                      widget.controller.notifyUiOnly();
                    },
                    onChangeEnd: (v) => widget.controller.perform((st) => OttSystem.configurePlan(st, platformId: p.id, planType: pl.type, active: pl.active, monthlyPriceUsd: pl.monthlyPriceUsd, adLoadMinutesPerHour: v)),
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

  Widget _buildRegions(BuildContext context, OttPlatform p) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        for (final m in MarketsData.markets) ...[
          Builder(builder: (_) {
            final ts = p.territories[m.id]!;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: PanelCard(
                onTap: ts.launched ? () => showMarketTuningSheet(context: context, controller: widget.controller, platform: p, territory: ts) : null,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.name, style: t.titleMedium),
                          Text(
                            ts.launched
                                ? 'Paid ${SimMath.formatMillions(ts.paidSubscribersM)} · Share ${(ts.marketShare * 100).toStringAsFixed(1)}% · Loc ${(ts.localizationScore * 100).round()}%'
                                : 'Pool ${SimMath.formatMillions(m.addressableOttHouseholdsM)} HH · CPM \$${m.adCpmUsd.toStringAsFixed(1)}',
                            style: t.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    if (!ts.launched)
                      ActionButton(
                        label: 'Launch \$5.5M',
                        color: c.ottAccent,
                        onPressed: () {
                          final r = widget.controller.perform((st) => OttSystem.launchMarket(st, platformId: p.id, marketId: m.id, priceIndex: m.affordabilityIndex));
                          showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                        },
                      )
                    else
                      const Icon(Icons.tune_rounded),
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
