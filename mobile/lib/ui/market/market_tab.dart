/// Living Industry Market Desk:
/// - Box Office Charts (Live vs Lifetime toggle, `boxoffice_glow.frag` hero, clickable!)
/// - Streaming Charts (all 8 real rankings + regional territory filter)
/// - Rival Companies (logos, ALL owned OTT platforms, strategy pivots, M&A confirm, agencies)
/// - Talent Market (searchable, filterable, sortable FULL roster w/ portraits!)
/// - Rights Auctions (custom auction launcher + active negotiations!)
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../movies/movie_sheets.dart';
import '../theme/app_theme.dart';
import '../visuals/cinematic_art.dart';
import '../widgets/common_widgets.dart';
import '../v52_sheets.dart';
import 'market_sheets.dart';

class MarketTab extends StatefulWidget {
  const MarketTab({super.key, required this.controller});
  final GameController controller;

  @override
  State<MarketTab> createState() => _MarketTabState();
}

class _MarketTabState extends State<MarketTab> {
  int _sub = 0; // 0=BO, 1=Streaming, 2=Rivals, 3=Talent, 4=Auctions
  bool _boLifetime = false;
  String _chartType = 'trending';
  String _regionFilter = '';
  String _talentSearch = '';
  String _talentRoleFilter = 'all';
  String _talentSort = 'star'; // star, skill, salary, age
  bool _talentFreeOnly = false;

  @override
  Widget build(BuildContext context) {
    final w = widget.controller.state!;
    return Column(
      children: [
        const SizedBox(height: 6),
        SubTabRail(
          labels: const ['Box Office', 'Streaming', 'Rivals', 'Talent', 'Auctions'],
          selectedIndex: _sub,
          onSelected: (i) => setState(() => _sub = i),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: switch (_sub) {
            1 => _buildStreamingCharts(context, w),
            2 => _buildRivals(context, w),
            3 => _buildTalent(context, w),
            4 => _buildAuctions(context, w),
            _ => _buildBoCharts(context, w),
          },
        ),
      ],
    );
  }

  Widget _buildBoCharts(BuildContext context, WorldState w) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final top = ChartsSystem.boxOfficeTop10(w, lifetime: _boLifetime);
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [c.surfaceAlt, c.surface],
            ),
            border: Border.all(color: c.gold.withValues(alpha: 0.28), width: 0.8),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('GLOBAL BOX OFFICE', style: t.labelSmall?.copyWith(color: c.gold)),
                    Text(_boLifetime ? 'All-Time Worldwide Top 10' : 'Live In-Theaters Top 10', style: t.titleLarge),
                  ],
                ),
              ),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Live')),
                  ButtonSegment(value: true, label: Text('All')),
                ],
                selected: {_boLifetime},
                onSelectionChanged: (s) => setState(() => _boLifetime = s.first),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (top.isEmpty)
          const PanelCard(child: Text('No releases in theaters yet — advance time or launch your movie!'))
        else
          for (final e in top) ...[
            PanelCard(
              borderColor: e.isPlayer ? c.gold : null,
              onTap: () {
                final m = w.movieById(e.titleId);
                if (m != null) showBoxOfficeReportSheet(context: context, world: w, movie: m);
              },
              child: Row(
                children: [
                  SizedBox(width: 26, child: Text('#${e.rank}', style: t.titleMedium?.copyWith(color: c.gold))),
                  MoviePosterCard(
                    title: e.title,
                    genreId: w.movieById(e.titleId)?.genreId ?? 'drama',
                    seed: e.titleId,
                    width: 40,
                    height: 58,
                    batterySaver: widget.controller.batterySaver,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.title, style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                        Text(e.ownerName, style: t.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(SimMath.formatMoney(e.metricValue), style: t.titleMedium?.copyWith(color: e.isPlayer ? c.gold : c.text)),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
      ],
    );
  }

  Widget _buildStreamingCharts(BuildContext context, WorldState w) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final rows = ChartsSystem.streamingChart(
      w,
      chartType: _chartType,
      territoryMarketId: _regionFilter.isEmpty ? null : _regionFilter,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                key: ValueKey('sc_$_chartType'),
                isExpanded: true,
                initialValue: _chartType,
                decoration: const InputDecoration(labelText: 'Chart'),
                items: const [
                  DropdownMenuItem(value: 'trending', child: Text('Trending Now')),
                  DropdownMenuItem(value: 'movies', child: Text('Top 10 Movies')),
                  DropdownMenuItem(value: 'series', child: Text('Top 10 Series')),
                  DropdownMenuItem(value: 'most_watched', child: Text('Most Watched (Hrs)')),
                  DropdownMenuItem(value: 'completion', child: Text('Highest Completion')),
                  DropdownMenuItem(value: 'premiere', child: Text('Biggest Premiere')),
                  DropdownMenuItem(value: 'original', child: Text('Top Originals')),
                  DropdownMenuItem(value: 'licensed', child: Text('Top Licensed')),
                ],
                onChanged: (v) => setState(() => _chartType = v ?? 'trending'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DropdownButtonFormField<String>(
                key: ValueKey('rf_$_regionFilter'),
                isExpanded: true,
                initialValue: _regionFilter,
                decoration: const InputDecoration(labelText: 'Region'),
                items: [
                  const DropdownMenuItem(value: '', child: Text('Global')),
                  for (final m in MarketsData.markets) DropdownMenuItem(value: m.id, child: Text(m.shortName, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => setState(() => _regionFilter = v ?? ''),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final e in rows) ...[
          PanelCard(
            borderColor: e.isPlayer ? c.ottAccent : null,
            child: Row(
              children: [
                SizedBox(width: 26, child: Text('#${e.rank}', style: t.titleMedium?.copyWith(color: c.ottAccent))),
                SeriesArtworkCard(
                  title: e.title,
                  genreId: w.titleById(e.titleId)?.genreId ?? 'drama',
                  meta: e.contentType,
                  seed: e.titleId,
                  width: 72,
                  height: 44,
                  batterySaver: widget.controller.batterySaver,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.title, style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text('${e.ownerName} · ${e.contentType}', style: t.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  _chartType == 'completion'
                      ? '${e.metricValue.round()}%'
                      : _chartType == 'licensed'
                          ? SimMath.formatMoney(e.metricValue)
                          : e.metricValue.toStringAsFixed(1),
                  style: t.titleMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
        ],
      ],
    );
  }

  Widget _buildRivals(BuildContext context, WorldState w) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final rivals = w.companies.where((x) => !x.isPlayer).toList()
      ..sort((a, b) => b.marketShareBo.compareTo(a.marketShareBo));
    final adCooldown = (30 - (w.calendar.dayIndex - w.lastAdCampaignDay)).clamp(0, 30);

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        for (final r in rivals) ...[
          Builder(builder: (_) {
            final q = MaSystem.quoteCompany(w, r.id);
            final plats = w.platformsOwnedBy(r.id);
            final activeSlate = w.movies.where((m) => m.ownerCompanyId == r.id && m.phase != ProductionPhase.released && m.phase != ProductionPhase.cancelled).length;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: PanelCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CompanyLogoMark(name: r.name, id: r.id, isStreamer: plats.isNotEmpty, size: 38),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r.name, style: t.titleMedium),
                              Text('${r.strategy.label} · CEO: ${r.leadershipName} (${r.leadershipTenureYears}y)', style: t.labelSmall),
                            ],
                          ),
                        ),
                        Text(r.isActive ? 'REP ${r.reputation.round()}' : 'ACQUIRED', style: t.labelSmall?.copyWith(color: r.isActive ? c.gold : c.muted)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Cash ${SimMath.formatMoney(r.cashM)} · Debt ${SimMath.formatMoney(r.totalDebtM)} · BO ${(r.marketShareBo * 100).toStringAsFixed(1)}% · Slate $activeSlate · 🏆 ${r.awardsCount}',
                      style: t.bodySmall,
                    ),
                    for (final pl in plats)
                      Text(
                        'OTT: ${pl.name} (${SimMath.formatMillions(pl.totalPaidSubscribersM)} paid · Share ${(pl.globalMarketShare * 100).toStringAsFixed(1)}%)',
                        style: t.bodySmall?.copyWith(color: c.ottAccent),
                      ),
                    if (r.isActive && r.kind != CompanyKind.bank && r.kind != CompanyKind.agency && r.kind != CompanyKind.adAgency) ...[
                      const SizedBox(height: 6),
                      ActionButton(
                        label: 'Competitor Intel Profile',
                        outlined: true,
                        color: c.gold,
                        onPressed: () => showRivalIntelligenceSheet(
                          context: context,
                          world: w,
                          companyId: r.id,
                        ),
                      ),
                    ],
                    if (r.isActive && r.kind == CompanyKind.agency) ...[
                      const SizedBox(height: 8),
                      ActionButton(
                        label: 'Annual Retainer (\$6M, -6% roster fees)',
                        outlined: true,
                        color: c.ottAccent,
                        onPressed: () {
                          final res = widget.controller.perform((st) => TalentAwardsEventsSystem.signAgencyPartnership(st, r.id));
                          showFeedback(context, res.ok ? res.message : res.error, error: !res.ok);
                        },
                      ),
                    ] else if (r.isActive && r.kind == CompanyKind.adAgency) ...[
                      const SizedBox(height: 8),
                      ActionButton(
                        label: adCooldown > 0 ? 'Cooldown (${adCooldown}d)' : 'Global Ad Blitz (\$8M)',
                        outlined: true,
                        color: c.ottAccent,
                        onPressed: adCooldown > 0
                            ? null
                            : () {
                                final res = widget.controller.perform((st) => TalentAwardsEventsSystem.hireAdAgencyCampaign(st, r.id));
                                showFeedback(context, res.ok ? res.message : res.error, error: !res.ok);
                              },
                      ),
                    ] else if (r.isActive && r.kind != CompanyKind.bank) ...[
                      const SizedBox(height: 8),
                      ActionButton(
                        label: 'Review M&A (${SimMath.formatMoney(q.offerPriceM)})',
                        outlined: true,
                        onPressed: () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text('Acquire ${r.name}?'),
                              content: Text(
                                'Enterprise Value: ${SimMath.formatMoney(q.enterpriseValueM)}\n'
                                'Assumed Debt: ${SimMath.formatMoney(q.debtAssumedM)}\n'
                                'Offer Price: ${SimMath.formatMoney(q.offerPriceM)}\n'
                                'Integration Cost: ${SimMath.formatMoney(q.integrationCostM)}\n'
                                'Antitrust Odds: ${(q.regulatoryApprovalOdds * 100).round()}%\n\n'
                                'All pre-existing licensing contracts stay honored.',
                              ),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                ActionButton(label: 'Submit Offer', onPressed: () => Navigator.pop(ctx, true)),
                              ],
                            ),
                          );
                          if (confirmed == true && context.mounted) {
                            final res = widget.controller.perform((st) => MaSystem.acquireCompany(
                                  st,
                                  buyerCompanyId: st.playerCompanyId,
                                  targetCompanyId: r.id,
                                ));
                            showFeedback(context, res.ok ? res.message : res.error, error: !res.ok);
                          }
                        },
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

  /// Searchable, filterable, sortable FULL talent roster (no 60-person cap!)
  Widget _buildTalent(BuildContext context, WorldState w) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final q = _talentSearch.trim().toLowerCase();
    final today = w.calendar.dayIndex;
    final active = w.talent.where((x) {
      if (x.retired) return false;
      if (_talentFreeOnly && !x.isAvailableOn(today)) return false;
      if (_talentRoleFilter != 'all' && x.role.id != _talentRoleFilter) return false;
      if (q.isNotEmpty && !x.name.toLowerCase().contains(q) && !x.language.toLowerCase().contains(q)) return false;
      return true;
    }).toList();
    active.sort((a, b) => switch (_talentSort) {
          'skill' => b.skill.compareTo(a.skill),
          'salary' => b.salaryM.compareTo(a.salaryM),
          'age' => a.age.compareTo(b.age),
          _ => b.starPower.compareTo(a.starPower),
        });

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      decoration: const InputDecoration(hintText: 'Search name or language…', prefixIcon: Icon(Icons.search, size: 18)),
                      onChanged: (v) => setState(() => _talentSearch = v),
                    ),
                  ),
                  const SizedBox(width: 6),
                  FilterChip(
                    label: const Text('Free'),
                    selected: _talentFreeOnly,
                    onSelected: (v) => setState(() => _talentFreeOnly = v),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      key: ValueKey('tr_$_talentRoleFilter'),
                      isExpanded: true,
                      initialValue: _talentRoleFilter,
                      decoration: const InputDecoration(labelText: 'Role'),
                      items: [
                        const DropdownMenuItem(value: 'all', child: Text('All Roles')),
                        for (final r in TalentRole.values) DropdownMenuItem(value: r.id, child: Text(r.label, overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (v) => setState(() => _talentRoleFilter = v ?? 'all'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      key: ValueKey('ts_$_talentSort'),
                      isExpanded: true,
                      initialValue: _talentSort,
                      decoration: const InputDecoration(labelText: 'Sort'),
                      items: const [
                        DropdownMenuItem(value: 'star', child: Text('Star Power')),
                        DropdownMenuItem(value: 'skill', child: Text('Skill')),
                        DropdownMenuItem(value: 'salary', child: Text('Salary')),
                        DropdownMenuItem(value: 'age', child: Text('Youngest')),
                      ],
                      onChanged: (v) => setState(() => _talentSort = v ?? 'star'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
            itemCount: active.length,
            itemBuilder: (_, i) {
              final person = active[i];
              final free = person.isAvailableOn(today);
              return Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: PanelCard(
                  onTap: () => showTalentProfileSheet(context: context, controller: widget.controller, talent: person),
                  child: Row(
                    children: [
                      CelebrityPortrait(
                        name: person.name,
                        id: person.id,
                        age: person.age,
                        starPower: person.starPower,
                        awards: person.awardsCount,
                        size: 46,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(person.name, style: t.titleMedium),
                            Text('${person.role.label} · Age ${person.age} · ${person.language} · ${free ? 'Free' : 'Booked'}', style: t.bodySmall),
                            Text('Skill ${person.skill.round()} · Star ${person.starPower.toStringAsFixed(1)} · 🏆 ${person.awardsCount}', style: t.labelSmall?.copyWith(color: free ? c.gold : c.muted)),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(SimMath.formatMoney(person.salaryM), style: t.titleMedium),
                          TextButton(
                            onPressed: () => showTalentNegotiationRoomSheet(
                              context: context,
                              controller: widget.controller,
                              talent: person,
                            ),
                            child: const Text('Negotiate'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAuctions(BuildContext context, WorldState w) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final myTitles = w.titles.where((x) => x.ownerCompanyId == w.playerCompanyId).toList();
    final openAuctions = w.auctions.where((a) => !a.resolved).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        const SectionHeader('Active rights auctions'),
        if (openAuctions.isEmpty)
          const PanelCard(child: Text('No active auctions right now. Open one below to draw competitive rival bids!'))
        else
          for (final a in openAuctions) ...[
            PanelCard(
              onTap: () => showAuctionDetailSheet(context: context, controller: widget.controller, auction: a),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(w.titleById(a.titleId)?.title ?? 'Title #${a.titleId}', style: t.titleMedium),
                        Text(
                          '${a.scope.label} · Top bid ${SimMath.formatMoney(a.highestBid?.offerM ?? 0)} (${a.bids.length} bids)',
                          style: t.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.gavel_rounded),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
        const SizedBox(height: 12),
        SectionHeader('Auction your library', trailing: '${myTitles.length} titles'),
        for (final ti in myTitles) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: PanelCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ti.title, style: t.titleMedium),
                        Text('Est. value ${SimMath.formatMoney(ti.catalogValueM)} · Q${ti.quality.round()}', style: t.bodySmall),
                      ],
                    ),
                  ),
                  ActionButton(
                    label: 'Open Auction',
                    outlined: true,
                    color: c.gold,
                    onPressed: () async {
                      var scope = RightsScope.firstWindow;
                      var dur = 365;
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => StatefulBuilder(
                          builder: (ctx, setDlg) => AlertDialog(
                            title: Text('Auction "${ti.title}"'),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                DropdownButtonFormField<RightsScope>(
                                  key: ValueKey('asc_$scope'),
                                  isExpanded: true,
                                  initialValue: scope,
                                  items: [for (final s in RightsScope.values) DropdownMenuItem(value: s, child: Text(s.label, overflow: TextOverflow.ellipsis))],
                                  onChanged: (v) => setDlg(() => scope = v ?? RightsScope.firstWindow),
                                ),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<int>(
                                  key: ValueKey('adur_$dur'),
                                  isExpanded: true,
                                  initialValue: dur,
                                  items: const [
                                    DropdownMenuItem(value: 365, child: Text('1 Year')),
                                    DropdownMenuItem(value: 730, child: Text('2 Years')),
                                    DropdownMenuItem(value: 1095, child: Text('3 Years')),
                                  ],
                                  onChanged: (v) => setDlg(() => dur = v ?? 365),
                                ),
                              ],
                            ),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                              ActionButton(label: 'Start Auction', onPressed: () => Navigator.pop(ctx, true)),
                            ],
                          ),
                        ),
                      );
                      if (ok == true && context.mounted) {
                        final r = widget.controller.perform((st) => RightsSystem.openAuction(
                              st,
                              titleId: ti.id,
                              scope: scope,
                              territories: const ['ALL'],
                              durationDays: dur,
                            ));
                        showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
