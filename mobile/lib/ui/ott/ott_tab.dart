/// Simplified OTT Streaming Platform Desk (v62.0.0):
/// - **CEO Console** — 4 focused primary destinations:
///   1. Overview  2. Content (Studio, Productions, Calendar, Acquire, Library)
///   3. Growth (Plans, Markets, Analytics, Finances)  4. Assistant
/// - **Storefront** — visual streaming catalog preview powered strictly by
///   delivered, rights-cleared titles.
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../visuals/cinematic_art.dart';
import '../widgets/common_widgets.dart';
import '../v52_sheets.dart';
import '../v62/business_assistant_panel.dart';
import 'ott_sheets.dart';
import 'ott_studio_views.dart';
import 'v70_ott_views.dart';

class OttTab extends StatefulWidget {
  const OttTab({
    super.key,
    required this.controller,
    this.initialSubTab = 0,
    this.onOpenMovieWizard,
  });

  final GameController controller;
  final int initialSubTab;
  final void Function({bool directToOtt, String genreId})? onOpenMovieWizard;

  @override
  State<OttTab> createState() => _OttTabState();
}

class _OttTabState extends State<OttTab> {
  int _sub = 0; // 0=Overview, 1=Content, 2=Growth, 3=Assistant
  int _contentSub = 0; // 0=Studio, 1=Productions, 2=Calendar, 3=Acquire/Rights, 4=Library
  int _growthSub = 0; // 0=Plans, 1=Markets, 2=Analytics, 3=Finances
  bool _previewMode = false;
  bool _showAllKpis = false;

  final _launchNameCtrl = TextEditingController(text: 'Horizon+');
  String _launchBrand = 'mass_market';
  double _launchTech = 10.0;
  double _launchMkt = 6.0;
  final Set<String> _launchExtras = {};

  final _eventTitleCtrl = TextEditingController(text: 'Global Championship Night');
  String _eventKind = 'sports';
  double _eventFee = 12.0;
  double _eventPrice = 19.99;

  String _libSearch = '';
  String _rightsSearch = '';
  String _bundleSellerId = '';
  int _outputBuyerPlatId = 0;

  @override
  void initState() {
    super.initState();
    _jumpLegacySub(widget.initialSubTab);
  }

  void _jumpLegacySub(int legacyIdx) {
    switch (legacyIdx) {
      case 1:
        _sub = 1;
        _contentSub = 1;
      case 2:
        _sub = 1;
        _contentSub = 2;
      case 3:
        _sub = 1;
        _contentSub = 3;
      case 4:
        _sub = 1;
        _contentSub = 4;
      case 5:
        _sub = 1;
        _contentSub = 5;
      case 6:
        _sub = 2;
        _growthSub = 5;
      case 7:
        _sub = 2;
        _growthSub = 1;
      case 8:
        _sub = 2;
        _growthSub = 4;
      case 9:
        _sub = 2;
        _growthSub = 0;
      default:
        _sub = 0;
    }
  }

  @override
  void dispose() {
    _launchNameCtrl.dispose();
    _eventTitleCtrl.dispose();
    super.dispose();
  }

  void _openWizard({bool directToOtt = true, String genreId = ''}) {
    widget.onOpenMovieWizard?.call(directToOtt: directToOtt, genreId: genreId);
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.controller.state!;
    final owned = w.platformsOwnedBy(w.playerCompanyId);
    final plat = widget.controller.activeOttPlatform;
    if (plat == null) return _buildLaunchPlatform(context, w);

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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                for (final entry in const [(0, 'Home'), (1, 'Content'), (2, 'Business'), (3, 'Assistant')]) ...[
                  if (entry.$1 > 0) const SizedBox(width: 6),
                  Expanded(
                    child: Material(
                      color: _sub == entry.$1 ? context.bow.ottAccent : context.bow.surface,
                      borderRadius: BorderRadius.circular(12),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => setState(() => _sub = entry.$1),
                        child: Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          alignment: Alignment.center,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              entry.$2,
                              maxLines: 1,
                              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                    color: _sub == entry.$1
                                        ? (ThemeData.estimateBrightnessForColor(context.bow.ottAccent) == Brightness.dark
                                            ? Colors.white
                                            : Colors.black)
                                        : context.bow.text,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: switch (_sub) {
              1 => _buildContentSection(context, w, plat),
              2 => _buildGrowthSection(context, w, plat),
              3 => BusinessAssistantPanel(
                  controller: widget.controller,
                  role: AssistantRole.ott,
                  entityKey: 'ott:${plat.id}',
                  entityLabel: plat.name,
                ),
              _ => _buildOverview(context, w, plat),
            },
          ),
        ],
      ],
    );
  }

  Widget _buildContentSection(BuildContext context, WorldState w, OttPlatform plat) {
    final labels = const ['Charts', 'Create', 'Productions', 'Calendar', 'Acquire', 'Library'];
    return Column(
      children: [
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: labels.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (_, i) => ChoiceChip(
              label: Text(labels[i]),
              selected: _contentSub == i,
              onSelected: (_) => setState(() => _contentSub = i),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: switch (_contentSub) {
            1 => OttContentStudioView(
                controller: widget.controller,
                platform: plat,
                onJumpSub: (i) => setState(() => _jumpLegacySub(i)),
                onOpenMovieWizard: _openWizard,
              ),
            2 => OttProductionsView(
                controller: widget.controller,
                platform: plat,
                onScheduleTap: () => showSchedulePremiereSheet(
                  context: context,
                  controller: widget.controller,
                  platform: plat,
                ),
              ),
            3 => _buildProgrammingCalendar(context, w, plat),
            4 => _buildRights(context, w, plat),
            5 => _buildLibrary(context, w, plat),
            _ => V70OttChartsSection(
                world: w,
                platform: plat,
                batterySaver: widget.controller.batterySaver,
              ),
          },
        ),
      ],
    );
  }

  Widget _buildGrowthSection(BuildContext context, WorldState w, OttPlatform plat) {
    final labels = const ['Finances', 'Plans', 'Ads & Live', 'Competition', 'Markets', 'Analytics'];
    return Column(
      children: [
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: labels.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (_, i) => ChoiceChip(
              label: Text(labels[i]),
              selected: _growthSub == i,
              onSelected: (_) => setState(() => _growthSub = i),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: switch (_growthSub) {
            1 => ListView(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
                children: [
                  V70OttSegmentMixCard(world: w, platform: plat),
                  const SizedBox(height: 10),
                  SizedBox(height: 440, child: _buildPlans(context, plat)),
                ],
              ),
            2 => ListView(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
                children: [
                  V70OttSponsorshipCard(controller: widget.controller, platform: plat),
                ],
              ),
            3 => ListView(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
                children: [
                  V70OttLeaderboardCard(world: w),
                ],
              ),
            4 => _buildRegions(context, plat),
            5 => OttAnalyticsView(controller: widget.controller, platform: plat),
            _ => ListView(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
                children: [
                  V70OttAccountingCard(world: w, platform: plat),
                  const SizedBox(height: 10),
                  SizedBox(height: 420, child: OttFinancesView(platform: plat, world: w)),
                ],
              ),
          },
        ),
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
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [c.ottAccent.withValues(alpha: 0.24), c.surface],
            ),
            border: Border.all(color: c.ottAccent.withValues(alpha: 0.42), width: 0.8),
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

  /// Mode B: Premium Simulated Streaming Storefront (14 curated real-catalog sections!).
  /// Every shelf strictly reflects delivered rights-cleared titles or scheduled slots —
  /// NEVER creates fictional catalog records through UI shortcuts.
  Widget _buildStorefrontPreview(BuildContext context, WorldState w, OttPlatform p) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final today = w.calendar.dayIndex;
    final bs = widget.controller.batterySaver;
    final catalog = RightsSystem.activeCatalogForPlatform(w, p.id)
      ..sort((a, b) => b.trendingScore.compareTo(a.trendingScore));

    LicenseContract? contractFor(ContentTitle item) {
      for (final ct in w.contracts) {
        if (ct.active && ct.titleId == item.id && ct.licenseePlatformId == p.id) return ct;
      }
      return null;
    }

    const indiaLangs = {
      'hindi', 'telugu', 'tamil', 'malayalam', 'kannada',
      'marathi', 'bengali', 'punjabi', 'gujarati',
    };

    final hero = catalog.isNotEmpty ? catalog.first : null;
    final continueWatching = catalog.where((x) => x.completionRate > 0.15 && x.completionRate < 0.92).take(10).toList();
    final topMovies = catalog.where((x) => x.contentType == ContentType.movie).take(10).toList();
    final topSeries = catalog.where((x) => x.contentType != ContentType.movie).take(10).toList();
    final originals = catalog.where((x) => x.isOriginal).toList();
    final newlyReleased = List.of(catalog)
      ..sort((a, b) => (b.premiereDayActual > 0 ? b.premiereDayActual : b.releaseDay)
          .compareTo(a.premiereDayActual > 0 ? a.premiereDayActual : a.releaseDay));
    final upcomingSlots = w.programmingSlots
        .where((s) => s.platformId == p.id && !s.launched && s.scheduledDay >= today)
        .take(10)
        .toList();
    final regional = catalog.where((x) => x.language.toLowerCase() != 'english').toList();
    final indianTitles = catalog.where((x) => indiaLangs.contains(x.language.toLowerCase())).toList();
    final genreCounts = <String, int>{};
    for (final x in catalog) {
      genreCounts[x.genreId] = (genreCounts[x.genreId] ?? 0) + 1;
    }
    final topGenreEntry = genreCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final genreFocus = topGenreEntry.isEmpty
        ? const <ContentTitle>[]
        : catalog.where((x) => x.genreId == topGenreEntry.first.key).toList();
    final awardWinners = catalog.where((x) {
      if (x.sourceMovieId > 0) {
        final m = w.movieById(x.sourceMovieId);
        if (m != null && (m.awardsWinsCount > 0 || m.criticScore >= 82)) return true;
      }
      return x.quality >= 82;
    }).toList();
    final exclusiveTitles = catalog.where((x) => contractFor(x)?.isExclusive ?? false).toList();
    final franchiseTitles = catalog.where((x) {
      if (x.sourceMovieId > 0 && (w.movieById(x.sourceMovieId)?.franchiseId ?? 0) > 0) return true;
      if (x.sourceSeriesId > 0 && (w.seriesById(x.sourceSeriesId)?.franchiseId ?? 0) > 0) return true;
      return false;
    }).toList();
    final leavingSoon = catalog.where((x) {
      final ct = contractFor(x);
      return ct != null && ct.expiryDay > 0 && ct.expiryDay - today <= 90;
    }).toList();

    Widget posterShelf(String title, List<ContentTitle> items, {String? trailing, bool ranked = false}) {
      if (items.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 14),
          SectionHeader(title, trailing: trailing ?? '${items.length}'),
          SizedBox(
            height: 158,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final item = items[i];
                final ct = contractFor(item);
                return MoviePosterCard(
                  title: item.title,
                  genreId: item.genreId,
                  seed: item.id,
                  batterySaver: bs,
                  badge: ranked ? '#${i + 1}' : (item.isOriginal ? 'ORIG' : (ct?.isExclusive == true ? 'EXCL' : '')),
                  score: item.quality,
                  subtitle: '${item.language} · ${SimMath.formatMillions(item.totalViewsM)}',
                  onTap: () => showTitleStorefrontSheet(context: context, world: w, title: item, contract: ct),
                );
              },
            ),
          ),
        ],
      );
    }

    Widget wideShelf(String title, List<ContentTitle> items, {bool showProgress = false, String? trailing}) {
      if (items.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 14),
          SectionHeader(title, trailing: trailing ?? '${items.length}'),
          SizedBox(
            height: 124,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final item = items[i];
                final ct = contractFor(item);
                return SeriesArtworkCard(
                  title: item.title,
                  genreId: item.genreId,
                  seed: item.id,
                  batterySaver: bs,
                  isOriginal: item.isOriginal,
                  badge: ct != null && ct.expiryDay > 0 && ct.expiryDay - today <= 90
                      ? '${ct.expiryDay - today}d left'
                      : 'Q${item.quality.round()}',
                  progress: showProgress ? item.completionRate : null,
                  meta: '${item.contentType.label} · ${item.language}',
                  onTap: () => showTitleStorefrontSheet(context: context, world: w, title: item, contract: ct),
                );
              },
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 28),
      children: [
        // 1. Featured Premiere — real title-specific 21:9 key-art hero banner (NO chart shader!)
        HeroBannerArtwork(
          title: hero?.title ?? p.name,
          genreId: hero?.genreId ?? 'scifi',
          seed: hero?.id ?? p.id,
          height: 214,
          batterySaver: bs,
          child: Padding(
            padding: const EdgeInsets.all(16),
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
                        style: t.labelMedium?.copyWith(color: Colors.white, letterSpacing: 1.1),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        hero != null ? '#1 FEATURED' : 'STOREFRONT',
                        style: t.labelSmall?.copyWith(color: c.gold),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  hero?.title ?? 'Empty Storefront',
                  style: t.headlineSmall?.copyWith(color: Colors.white, shadows: const [Shadow(color: Colors.black87, blurRadius: 8)]),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  hero != null
                      ? '${ContentData.genre(hero.genreId).name} · ${hero.language} · ${SimMath.formatMillions(hero.totalViewsM)} views · Q${hero.quality.round()}'
                      : 'Produce, commission, or license delivered titles to populate your streaming catalog.',
                  style: t.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (hero != null) ...[
                  const SizedBox(height: 10),
                  ActionButton(
                    label: 'View Title Details',
                    icon: Icons.info_outline,
                    color: c.ottAccent,
                    onPressed: () => showTitleStorefrontSheet(
                      context: context,
                      world: w,
                      title: hero,
                      contract: contractFor(hero),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        // 2. Continue watching simulation
        wideShelf('Continue watching', continueWatching, showProgress: true),
        // 3. Top 10 trending movies
        posterShelf('Top 10 trending movies', topMovies, ranked: true),
        // 4. Top 10 trending series
        wideShelf('Top 10 trending series', topSeries),
        // 5. Platform originals
        wideShelf('${p.name} originals', originals),
        // 6. Newly released
        posterShelf('Newly released', newlyReleased.take(10).toList()),
        // 7. Upcoming releases (real scheduled programming slots!)
        if (upcomingSlots.isNotEmpty) ...[
          const SizedBox(height: 14),
          SectionHeader('Upcoming releases', trailing: '${upcomingSlots.length} slated'),
          SizedBox(
            height: 124,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: upcomingSlots.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final sl = upcomingSlots[i];
                final ct = sl.contentId > 0 ? w.titleById(sl.contentId) : null;
                final mv = sl.sourceType == ProgrammingSourceType.movie && sl.productionId > 0
                    ? w.movieById(sl.productionId)
                    : null;
                return SeriesArtworkCard(
                  title: ct?.title ?? mv?.title ?? sl.title,
                  genreId: ct?.genreId ?? mv?.genreId ?? sl.genreId,
                  seed: sl.id,
                  batterySaver: bs,
                  badge: w.calendar.resolve(sl.scheduledDay).shortLabel,
                  meta: '${sl.premiereStatus.label} · ${sl.releaseStrategy}',
                );
              },
            ),
          ),
        ],
        // 8. Regional cinema
        posterShelf('Regional cinema', regional),
        // 9. Indian language collections
        posterShelf('Indian language collections', indianTitles),
        // 10. Genre collections
        if (topGenreEntry.isNotEmpty)
          posterShelf('${ContentData.genre(topGenreEntry.first.key).name} collection', genreFocus),
        // 11. Award-winning & acclaimed titles
        posterShelf('Award-winning & acclaimed', awardWinners),
        // 12. Exclusively licensed content
        wideShelf('Exclusively licensed', exclusiveTitles),
        // 13. Franchise collections
        posterShelf('Franchise collections', franchiseTitles),
        // 14. Leaving soon (<= 90 days)
        wideShelf('Leaving soon', leavingSoon),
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
    final fresh = ContentFreshnessEngine.computeFreshness(w, p);
    final droughts = ProgrammingCalendarSystem.droughtMonthsAhead(w, p.id);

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
            KpiTile(label: 'Op. Profit', value: SimMath.formatMoney(p.currentOperatingProfitMonthlyM), sub: 'Fresh ${(fresh.score * 100).round()}% · ${droughts.length} gap mo', accent: p.currentOperatingProfitMonthlyM >= 0 ? c.good : c.bad),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: ActionButton(
                label: 'Content',
                icon: Icons.add_box_outlined,
                color: c.ottAccent,
                onPressed: () => setState(() {
                  _sub = 1;
                  _contentSub = 0;
                }),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ActionButton(
                label: 'Assistant',
                icon: Icons.support_agent_rounded,
                outlined: true,
                color: c.gold,
                onPressed: () => setState(() => _sub = 3),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: ActionButton(
            label: 'OTT Growth & Retention Campaigns (13)',
            icon: Icons.campaign_rounded,
            outlined: true,
            color: c.ottAccent,
            onPressed: () => showOttCampaignBuilderSheet(
              context: context,
              controller: widget.controller,
              platform: p,
            ),
          ),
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
                StatChip(label: 'Watch Hrs/Mo', value: '${p.currentWatchHoursMonthlyM.toStringAsFixed(1)}M'),
                StatChip(label: 'Completion', value: '${(p.currentCompletionRate * 100).round()}%'),
                StatChip(label: 'Share', value: '${(p.globalMarketShare * 100).toStringAsFixed(1)}%'),
                StatChip(label: 'Cash Burn', value: SimMath.formatMoney(p.currentCashBurnMonthlyM)),
                StatChip(label: 'Freshness', value: '${(fresh.score * 100).round()}%'),
                StatChip(label: 'Satisfaction', value: '${(p.satisfaction * 100).round()}%'),
                StatChip(label: 'Uptime', value: '${(p.reliability * 100).toStringAsFixed(1)}%'),
                StatChip(label: 'Sharing', value: '${(p.householdSharingRate * 100).round()}%'),
                StatChip(label: 'Quality', value: p.maxQuality.label),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        const SectionHeader('Advance time'),
        V70TimeAdvanceBar(controller: widget.controller, platformId: p.id),
        const SizedBox(height: 8),
        const SectionHeader('Subscriber growth'),
        MiniLineChart(values: subHist, labels: subLbls, color: c.ottAccent, unitSuffix: 'M', label: 'Advance +1M to plot subscriber curve'),
        const SizedBox(height: 10),
        Builder(builder: (_) {
          final topM = StreamingEmpireSystem.dailyTop10Movies(w, p.id).take(3).toList();
          if (topM.isEmpty) return const SizedBox.shrink();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader('Top streaming now'),
              SizedBox(
                height: 112,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: topM.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => InkWell(
                    onTap: () => showV70TitleDetailSheet(context, w, topM[i], batterySaver: widget.controller.batterySaver),
                    child: SizedBox(
                      width: 78,
                      child: MoviePosterCard(
                        title: topM[i].title,
                        genreId: topM[i].genreId,
                        width: 78,
                        height: 110,
                        seed: topM[i].id,
                        batterySaver: widget.controller.batterySaver,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          );
        }),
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
              const SectionHeader('Quick live / sports PPV broadcast'),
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
              Text('Rights Fee: ${SimMath.formatMoney(_eventFee)} · PPV Price: \$${_eventPrice.toStringAsFixed(2)}', style: t.bodySmall),
              Slider(min: 2, max: 60, value: _eventFee, onChanged: (v) => setState(() => _eventFee = SimMath.round1(v))),
              Slider(min: 4.99, max: 39.99, value: _eventPrice, onChanged: (v) => setState(() => _eventPrice = SimMath.round2(v))),
              ActionButton(
                label: 'Acquire & Air Broadcast Rights',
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

  /// Rights-aware 12-Month Programming Calendar (§8): ZERO free-text fake title creation!
  Widget _buildProgrammingCalendar(BuildContext context, WorldState w, OttPlatform p) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final today = w.calendar.dayIndex;
    final droughts = ProgrammingCalendarSystem.droughtMonthsAhead(w, p.id);
    final fresh = ContentFreshnessEngine.computeFreshness(w, p);
    final holidays = ProgrammingCalendarSystem.holidayOpportunitiesAhead(w);

    final mySlots = w.programmingSlots.where((s) => s.platformId == p.id).toList()
      ..sort((a, b) => a.scheduledDay.compareTo(b.scheduledDay));
    final confirmed = mySlots.where((s) => s.isConfirmed).toList();
    final tentative = mySlots.where((s) => s.isTentative).toList();
    final rivalDrops = w.programmingSlots
        .where((s) => s.platformId != p.id && s.isActiveSchedule && s.scheduledDay >= today && s.scheduledDay <= today + 90)
        .toList()
      ..sort((a, b) => a.scheduledDay.compareTo(b.scheduledDay));
    final expiring = w.contracts
        .where((ct) => ct.active && ct.licenseePlatformId == p.id && ct.expiryDay > 0 && ct.expiryDay - today <= 60)
        .toList();
    final upcomingEps = <String>[];
    for (final s in w.series.where((x) => x.targetPlatformId == p.id && x.status == 'active')) {
      final sn = s.currentSeason;
      if (sn == null) continue;
      for (final ep in sn.episodes.where((e) => !e.released && e.delivered && e.airDay >= today && e.airDay <= today + 30)) {
        upcomingEps.add('${ep.title} (${w.calendar.resolve(ep.airDay).shortLabel})');
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        PanelCard(
          borderColor: c.ottAccent.withValues(alpha: 0.45),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Rights-aware release planner', style: t.titleMedium),
              Text(
                'Schedule real productions, commissions, licensed titles, or broadcast rights. Unfinished projects remain Tentative and do not eliminate content droughts.',
                style: t.bodySmall,
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ActionButton(
                  label: 'Schedule Eligible Content',
                  icon: Icons.event_available_rounded,
                  color: c.ottAccent,
                  onPressed: () => showSchedulePremiereSheet(
                    context: context,
                    controller: widget.controller,
                    platform: p,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionHeader('12-month drought heatmap', trailing: '${droughts.length} gap mo · Fresh ${(fresh.score * 100).round()}%'),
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
        SectionHeader('Confirmed premieres', trailing: '${confirmed.length}'),
        if (confirmed.isEmpty)
          const PanelCard(child: Text('Zero confirmed delivered premieres scheduled. Deliver content or license ready titles.'))
        else
          for (final s in confirmed) _buildSlotCard(context, w, s, confirmed: true),
        const SizedBox(height: 10),
        SectionHeader('Tentative & postponed', trailing: '${tentative.length}'),
        if (tentative.isEmpty)
          const PanelCard(child: Text('No tentative releases waiting on delivery or rights.'))
        else
          for (final s in tentative) _buildSlotCard(context, w, s, confirmed: false),
        if (upcomingEps.isNotEmpty) ...[
          const SizedBox(height: 10),
          SectionHeader('Delivered episodes airing soon', trailing: '${upcomingEps.length}'),
          PanelCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final e in upcomingEps.take(10))
                  Padding(padding: const EdgeInsets.only(bottom: 3), child: Text('• $e', style: t.bodySmall)),
              ],
            ),
          ),
        ],
        if (expiring.isNotEmpty) ...[
          const SizedBox(height: 10),
          SectionHeader('Licenses expiring within 60d', trailing: '${expiring.length}'),
          for (final ct in expiring) ...[
            PanelCard(
              borderColor: c.warn.withValues(alpha: 0.55),
              child: Row(
                children: [
                  Expanded(child: Text('${w.titleById(ct.titleId)?.title ?? 'Title'} · Exp ${w.calendar.resolve(ct.expiryDay).shortLabel}', style: t.bodySmall)),
                  const LifecycleBadge(stage: ContentLifecycleStage.expiringSoon),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
        ],
        if (rivalDrops.isNotEmpty) ...[
          const SizedBox(height: 10),
          SectionHeader('Competitor premieres (next 90d)', trailing: '${rivalDrops.length}'),
          for (final rs in rivalDrops.take(8)) ...[
            PanelCard(
              child: Text(
                '${w.platformById(rs.platformId)?.name ?? 'Rival'}: "${rs.title}" · ${w.calendar.resolve(rs.scheduledDay).shortLabel}',
                style: t.bodySmall,
              ),
            ),
            const SizedBox(height: 5),
          ],
        ],
        if (holidays.isNotEmpty) ...[
          const SizedBox(height: 10),
          const SectionHeader('Holiday programming windows'),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final h in holidays.take(6))
                Chip(label: Text('${h.label} (${w.calendar.resolve(h.dayIndex).shortLabel})', style: const TextStyle(fontSize: 10.5))),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildSlotCard(BuildContext context, WorldState w, ProgrammingSlot s, {required bool confirmed}) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: PanelCard(
        borderColor: confirmed ? c.good.withValues(alpha: 0.45) : (s.premiereStatus == PremiereStatus.postponed ? c.bad.withValues(alpha: 0.45) : c.warn.withValues(alpha: 0.45)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(s.title, style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
                const SizedBox(width: 6),
                LifecycleBadge(
                  stage: confirmed
                      ? ContentLifecycleStage.scheduled
                      : (s.deliveryStatus == DeliveryStatus.awaitingDelivery
                          ? ContentLifecycleStage.awaitingDelivery
                          : (s.deliveryStatus == DeliveryStatus.inProduction
                              ? ContentLifecycleStage.inProduction
                              : ContentLifecycleStage.rightsPending)),
                ),
              ],
            ),
            Text(
              '${s.sourceType.label} · ${w.calendar.resolve(s.scheduledDay).shortLabel} · ${s.premiereStatus.label} · Aw ${(s.marketingAwareness * 100).round()}%',
              style: t.bodySmall,
            ),
            if (s.failureReason.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text('⚠ ${s.failureReason}', style: t.labelSmall?.copyWith(color: c.warn)),
              ),
            if (s.marketingWasteM > 0)
              Text('Delay marketing waste: ${SimMath.formatMoney(s.marketingWasteM)}', style: t.labelSmall?.copyWith(color: c.bad)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                ActionButton(
                  label: 'Market Premiere',
                  outlined: true,
                  color: c.ottAccent,
                  onPressed: () => showPremiereMarketingSheet(context: context, controller: widget.controller, slot: s),
                ),
                TextButton(
                  onPressed: () {
                    final r = widget.controller.perform((st) => ProgrammingCalendarSystem.cancelSlot(st, s.id));
                    showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                  },
                  child: Text('Cancel', style: TextStyle(color: c.bad)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLibrary(BuildContext context, WorldState w, OttPlatform p) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final q = _libSearch.trim().toLowerCase();
    final contracts = w.contracts
        .where((ct) => ct.licenseePlatformId == p.id)
        .where((ct) {
          final title = w.titleById(ct.titleId);
          return title != null && (q.isEmpty || title.title.toLowerCase().contains(q));
        })
        .toList()
      ..sort((a, b) => (b.active ? 1 : 0).compareTo(a.active ? 1 : 0));

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        TextField(
          decoration: const InputDecoration(hintText: 'Search catalog titles…', prefixIcon: Icon(Icons.search, size: 18)),
          onChanged: (v) => setState(() => _libSearch = v),
        ),
        const SizedBox(height: 10),
        SectionHeader('Catalog & license history', trailing: '${contracts.length} record(s)'),
        for (final ct in contracts) ...[
          Builder(builder: (_) {
            final title = w.titleById(ct.titleId)!;
            final stage = ContentLifecycleSystem.stageForTitle(w, title, platformId: p.id);
            final renewFee = SimMath.round2((title.catalogValueM * 0.35).clamp(0.5, 90.0));
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: PanelCard(
                onTap: () => showTitlePerformanceSheet(context: context, world: w, titleId: title.id, platformId: p.id),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(title.title, style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
                        const SizedBox(width: 6),
                        LifecycleBadge(stage: stage),
                      ],
                    ),
                    Text('${ct.scope.label} · Q${title.quality.round()} · ${SimMath.formatMillions(title.totalViewsM)} views · ${ct.expiryDay <= 0 ? 'Permanent' : 'Exp ${w.calendar.resolve(ct.expiryDay).shortLabel}'}', style: t.bodySmall),
                    if (ct.expiryDay > 0) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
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

  /// Expanded Rights Marketplace (§15): Pre-Buys, First-Look, Bundles, Output Deals, Auctions!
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

    final unreleasedMovies = w.movies
        .where((m) =>
            m.ownerCompanyId != w.playerCompanyId &&
            (m.phase == ProductionPhase.preProduction || m.phase == ProductionPhase.shooting || m.phase == ProductionPhase.postProduction))
        .toList();

    final q = _rightsSearch.trim().toLowerCase();
    final alreadyOnPlat = w.contracts
        .where((ct) => ct.active && ct.licenseePlatformId == p.id)
        .map((ct) => ct.titleId)
        .toSet();
    final thirdPartyTitles = w.titles
        .where((ti) =>
            ti.isDelivered &&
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
        if (unreleasedMovies.isNotEmpty) ...[
          SectionHeader('Unreleased film pre-buy deals', trailing: '${unreleasedMovies.length} in prod'),
          for (final mv in unreleasedMovies.take(6)) ...[
            Builder(builder: (_) {
              final fee = SimMath.round2((mv.budgetM * 0.42).clamp(2.0, 90.0));
              return Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: PanelCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(mv.title, style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                            Text('${w.companyById(mv.ownerCompanyId)?.name ?? ''} · ${mv.phase.label} · ${ContentData.genre(mv.genreId).name}', style: t.bodySmall),
                          ],
                        ),
                      ),
                      ActionButton(
                        label: 'Pre-Buy (${SimMath.formatMoney(fee)})',
                        color: c.gold,
                        onPressed: () {
                          final r = widget.controller.perform((st) => RightsSystem.executePreBuyDeal(
                                st,
                                movieId: mv.id,
                                licenseePlatformId: p.id,
                                territories: const ['ALL'],
                                durationDays: 730,
                                preBuyFeeM: fee,
                              ));
                          showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                        },
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
          const SizedBox(height: 8),
        ],
        const SectionHeader('Bundles, first-look & output deals'),
        PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (sellers.isNotEmpty) ...[
                DropdownButtonFormField<String>(
                  key: ValueKey('bsel_$_bundleSellerId'),
                  isExpanded: true,
                  initialValue: _bundleSellerId,
                  decoration: const InputDecoration(labelText: 'Partner Studio'),
                  items: [for (final s in sellers) DropdownMenuItem(value: s.id, child: Text(s.name, overflow: TextOverflow.ellipsis))],
                  onChanged: (v) => setState(() => _bundleSellerId = v ?? sellers.first.id),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ActionButton(
                      label: '5-Title Bundle (22% off)',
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
                    ActionButton(
                      label: 'First-Look (\$3M)',
                      outlined: true,
                      color: c.ottAccent,
                      onPressed: () {
                        final r = widget.controller.perform((st) => RightsSystem.signFirstLookDeal(
                              st,
                              studioCompanyId: _bundleSellerId,
                              platformId: p.id,
                              annualRetainerM: 3.0,
                            ));
                        showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                      },
                    ),
                  ],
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
            ],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          decoration: const InputDecoration(hintText: 'Search delivered third-party rights…', prefixIcon: Icon(Icons.search, size: 18)),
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
                          Text(title.title, style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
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
                if (pl.active && !pl.type.isFree)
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
