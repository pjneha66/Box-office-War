/// Tab 4: Market — Real simulated Box Office & Streaming Top-10 charts,
/// Rival Companies (with M&A quote & acquire), Talent Roster (persistent
/// careers & multi-project contracts), and Active Rights Auctions.
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'market_sheets.dart';

class MarketTab extends StatefulWidget {
  const MarketTab({super.key, required this.controller});
  final GameController controller;

  @override
  State<MarketTab> createState() => _MarketTabState();
}

class _MarketTabState extends State<MarketTab> {
  int _sub = 0; // 0=BO Charts, 1=OTT Charts, 2=Rivals & M&A, 3=Talent, 4=Auctions
  String _ottChartType = 'trending';
  String _ottRegionFilter = '';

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
        const SizedBox(height: 6),
        Expanded(
          child: switch (_sub) {
            1 => _buildOttCharts(context, w),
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
    final live = ChartsSystem.boxOfficeTop10(w);
    final life = ChartsSystem.boxOfficeTop10(w, lifetime: true);
    final list = live.isNotEmpty ? live : life;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        SectionHeader(live.isNotEmpty ? 'Global box office top 10 (live)' : 'All-time box office top 10'),
        if (list.isEmpty)
          PanelCard(child: Text('No theatrical runs recorded yet. Advance time for AI and player openings.', style: t.bodySmall))
        else
          for (final e in list) ...[
            PanelCard(
              borderColor: e.isPlayer ? c.accent : null,
              child: Row(
                children: [
                  SizedBox(width: 28, child: Text('#${e.rank}', style: t.titleMedium?.copyWith(color: c.gold))),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.title, style: t.titleMedium),
                        Text(e.ownerName, style: t.bodySmall),
                      ],
                    ),
                  ),
                  Text(SimMath.formatMoney(e.metricValue), style: t.titleMedium),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
      ],
    );
  }

  Widget _buildOttCharts(BuildContext context, WorldState w) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final entries = ChartsSystem.streamingChart(
      w,
      chartType: _ottChartType,
      territoryMarketId: _ottRegionFilter.isEmpty ? null : _ottRegionFilter,
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _ottChartType,
                decoration: const InputDecoration(labelText: 'Streaming Chart'),
                items: const [
                  DropdownMenuItem(value: 'trending', child: Text('Trending Now')),
                  DropdownMenuItem(value: 'movies', child: Text('Top 10 Movies')),
                  DropdownMenuItem(value: 'series', child: Text('Top 10 Series')),
                  DropdownMenuItem(value: 'most_watched', child: Text('Most Watched')),
                  DropdownMenuItem(value: 'completion', child: Text('Completion %')),
                  DropdownMenuItem(value: 'original', child: Text('Originals')),
                  DropdownMenuItem(value: 'licensed', child: Text('Licensed')),
                ],
                onChanged: (v) => setState(() => _ottChartType = v ?? 'trending'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _ottRegionFilter,
                decoration: const InputDecoration(labelText: 'Region'),
                items: [
                  const DropdownMenuItem(value: '', child: Text('Global')),
                  for (final m in MarketsData.markets)
                    DropdownMenuItem(value: m.id, child: Text(m.shortName)),
                ],
                onChanged: (v) => setState(() => _ottRegionFilter = v ?? ''),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final e in entries) ...[
          PanelCard(
            borderColor: e.isPlayer ? c.ottAccent : null,
            child: Row(
              children: [
                SizedBox(width: 28, child: Text('#${e.rank}', style: t.titleMedium?.copyWith(color: c.ottAccent))),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.title, style: t.titleMedium),
                      Text('${e.ownerName} · ${e.contentType}', style: t.bodySmall),
                    ],
                  ),
                ),
                Text(
                  _ottChartType == 'completion'
                      ? '${e.metricValue.toStringAsFixed(0)}%'
                      : SimMath.formatMillions(e.metricValue),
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
    final rivals = w.companies.where((x) => !x.isPlayer).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        const SectionHeader('Industry rivals & M&A targets'),
        for (final r in rivals) ...[
          Builder(builder: (_) {
            final q = MaSystem.quoteCompany(w, r.id);
            final plats = w.platformsOwnedBy(r.id);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: PanelCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(r.name, style: t.titleMedium)),
                        Text(
                          r.bankrupt ? 'BANKRUPT' : (r.acquiredByCompanyId.isNotEmpty ? 'ACQUIRED' : r.creditRating),
                          style: t.labelSmall?.copyWith(color: r.bankrupt ? c.bad : c.gold),
                        ),
                      ],
                    ),
                    Text('${r.kind.label} · ${r.strategy.label} · CEO: ${r.leadershipName}', style: t.bodySmall),
                    Text('Cash ${SimMath.formatMoney(r.cashM)} · Debt ${SimMath.formatMoney(r.totalDebtM)} · BO Share ${(r.marketShareBo * 100).toStringAsFixed(1)}%', style: t.bodySmall),
                    if (plats.isNotEmpty)
                      Text('OTT: ${plats.first.name} (${SimMath.formatMillions(plats.first.totalPaidSubscribersM)} paid subs)', style: t.bodySmall?.copyWith(color: c.ottAccent)),
                    if (r.isActive && r.kind == CompanyKind.agency) ...[
                      const SizedBox(height: 8),
                      ActionButton(
                        label: 'Agency Retainer (\$6M, -6% fees)',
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
                        label: 'Hire Ad Campaign (\$8M)',
                        outlined: true,
                        color: c.ottAccent,
                        onPressed: () {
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
                                'Antitrust Approval Odds: ${(q.regulatoryApprovalOdds * 100).round()}%\n\n'
                                'Existing third-party licensing contracts will be honored.',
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

  Widget _buildTalent(BuildContext context, WorldState w) {
    final t = Theme.of(context).textTheme;
    final active = w.talent.where((x) => !x.retired).toList()
      ..sort((a, b) => b.starPower.compareTo(a.starPower));
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      itemCount: active.length.clamp(0, 60),
      itemBuilder: (ctx, i) {
        final person = active[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: PanelCard(
            onTap: () => showTalentProfileSheet(
              context: context,
              controller: widget.controller,
              world: w,
              person: person,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${person.name} (${person.age})', style: t.titleMedium),
                      Text(
                        '${person.role.label} · Skill ${person.skill.round()} · Star ${person.starPower.toStringAsFixed(1)} · ${person.language} · ${person.awardsCount} awards',
                        style: t.bodySmall,
                      ),
                      Text(
                        person.isAvailableOn(w.calendar.dayIndex)
                            ? 'Available · ${SimMath.formatMoney(person.salaryM)}/pic'
                            : 'Booked: ${person.bookedProjectTitle}',
                        style: t.labelSmall,
                      ),
                    ],
                  ),
                ),
                ActionButton(
                  label: '3-Pic Deal',
                  outlined: true,
                  onPressed: () {
                    final r = widget.controller.perform((st) => TalentAwardsEventsSystem.signMultiProjectContract(
                          st,
                          companyId: st.playerCompanyId,
                          talentId: person.id,
                          projectsCount: 3,
                        ));
                    showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAuctions(BuildContext context, WorldState w) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final open = w.auctions.where((a) => !a.resolved).toList();
    final myTitles = w.titles.where((x) => x.ownerCompanyId == w.playerCompanyId).take(5).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        const SectionHeader('Active rights auctions'),
        if (open.isEmpty)
          PanelCard(child: Text('No auctions open right now. Auction one of your catalog titles below.', style: t.bodySmall))
        else
          for (final a in open) ...[
            PanelCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(w.titleById(a.titleId)?.title ?? 'Title', style: t.titleMedium),
                        Text('${a.scope.label} · High Bid: ${a.highestBid != null ? SimMath.formatMoney(a.highestBid!.offerM) : 'None'} (${a.bids.length} bids)', style: t.bodySmall),
                      ],
                    ),
                  ),
                  ActionButton(
                    label: 'Bids & Action',
                    color: c.gold,
                    onPressed: () => showAuctionDetailSheet(
                      context: context,
                      controller: widget.controller,
                      world: w,
                      auction: a,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        const SizedBox(height: 10),
        const SectionHeader('Auction your catalog'),
        for (final title in myTitles) ...[
          PanelCard(
            child: Row(
              children: [
                Expanded(child: Text(title.title, style: t.titleMedium)),
                ActionButton(
                  label: 'Open Auction',
                  outlined: true,
                  onPressed: () {
                    final r = widget.controller.perform((st) => RightsSystem.openAuction(
                          st,
                          titleId: title.id,
                          scope: RightsScope.firstWindow,
                          territories: const ['ALL'],
                          durationDays: 365,
                        ));
                    showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}
