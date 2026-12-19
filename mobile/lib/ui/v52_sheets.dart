/// v52.0.0 Interactive Rooms & Presentation Sheets:
/// - **Talent Negotiation Room** (multi-round offers, backend, bonuses, rivals)
/// - **Rival Intelligence Profile** (fog-of-war strategy, plan & counter-moves)
/// - **Movie Marketing Campaign Builder & 18-Stage Timeline + Trailer Lab**
/// - **OTT Marketing & Retention Campaigns** (13 ledger-backed campaign types)
/// - **Cinematic Release-Day Result Screen** (verdict, splits, regional chart)
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../services/game_controller.dart';
import 'theme/app_theme.dart';
import 'visuals/bow_shaders.dart';
import 'visuals/cinematic_art.dart';
import 'widgets/common_widgets.dart';

/// 1. Interactive Talent Negotiation Room (§31)
Future<void> showTalentNegotiationRoomSheet({
  required BuildContext context,
  required GameController controller,
  required TalentMember talent,
}) async {
  final w0 = controller.state!;
  final prefs = TalentNegotiationSystem.preferencesFor(talent);
  final myMovies = w0.movies
      .where((m) => m.ownerCompanyId == w0.playerCompanyId && m.phase != ProductionPhase.released && m.phase != ProductionPhase.cancelled)
      .toList();
  final titleCtrl = TextEditingController(
    text: myMovies.isNotEmpty ? myMovies.first.title : 'Untitled Feature',
  );
  var upfront = talent.salaryM;
  var profitShare = prefs.careerGoal == 'blockbuster' ? 0.05 : 0.02;
  var boBonus = 1.5;
  var scriptQ = myMovies.isNotEmpty ? myMovies.first.scriptQuality : 74.0;
  var genre = myMovies.isNotEmpty ? myMovies.first.genreId : (prefs.preferredGenres.isEmpty ? 'drama' : prefs.preferredGenres.first);
  var exclusive = false;
  var multiPic = 1;
  var sequel = false;
  var activeOfferId = 0;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final w = controller.state!;
        final c = ctx.bow;
        final t = Theme.of(ctx).textTheme;
        final openOffers = w.talentOffers.where((o) => o.id == activeOfferId || (o.talentId == talent.id && o.isOpen)).toList();
        final openOffer = openOffers.isEmpty ? null : openOffers.first;

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.84,
          maxChildSize: 0.95,
          builder: (_, scroll) => ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              Row(
                children: [
                  CelebrityPortrait(
                    name: talent.name,
                    id: talent.id,
                    age: talent.age,
                    starPower: talent.starPower,
                    awards: talent.awardsCount,
                    size: 54,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(talent.name, style: t.titleLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
                        Text(
                          '${talent.role.label} · Goal: ${prefs.careerGoal.toUpperCase()} · Ask ${SimMath.formatMoney(talent.salaryM)}',
                          style: t.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  StatChip(label: 'Skill', value: '${talent.skill.round()}'),
                  StatChip(label: 'Star Power', value: talent.starPower.toStringAsFixed(1)),
                  StatChip(label: 'Rep', value: '${talent.reputation.round()}'),
                  StatChip(label: 'Fee Pri.', value: '${(prefs.feePriority * 100).round()}%'),
                  StatChip(label: 'Prestige Pri.', value: '${(prefs.prestigePriority * 100).round()}%'),
                  if (talent.injuryDaysLeft > 0)
                    StatChip(label: 'Injury', value: '${talent.injuryDaysLeft}d', color: c.bad),
                ],
              ),
              if (openOffer != null) ...[
                const SizedBox(height: 10),
                PanelCard(
                  borderColor: openOffer.status == 'rejected'
                      ? c.bad
                      : (openOffer.acceptanceScore >= 0.72 ? c.good : c.gold),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Round ${openOffer.round} · ${openOffer.status.toUpperCase()}', style: t.labelMedium?.copyWith(color: c.gold)),
                      Text(openOffer.lastMessage, style: t.bodyMedium),
                      if (openOffer.rivalOfferM > 0)
                        Text('Rival Offer: ${openOffer.rivalName} at ${SimMath.formatMoney(openOffer.rivalOfferM)}', style: t.labelSmall?.copyWith(color: c.warn)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (openOffer.isOpen && openOffer.acceptanceScore >= 0.72)
                            ActionButton(
                              label: 'Sign Contract',
                              color: c.good,
                              onPressed: () {
                                final r = controller.perform((st) => TalentNegotiationSystem.acceptOffer(st, openOffer.id));
                                showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                                if (r.ok) Navigator.pop(ctx);
                              },
                            ),
                          if (openOffer.isOpen)
                            ActionButton(
                              label: 'Match Counter',
                              outlined: true,
                              color: c.gold,
                              onPressed: () {
                                final target = openOffer.counterUpfrontM > 0 ? openOffer.counterUpfrontM : upfront;
                                final r = controller.perform((st) => TalentNegotiationSystem.counterOffer(
                                      st,
                                      offerId: openOffer.id,
                                      newUpfrontM: target,
                                      newProfitSharePct: openOffer.counterProfitSharePct > 0 ? openOffer.counterProfitSharePct : profitShare,
                                      newBoBonusM: openOffer.counterBoBonusM > 0 ? openOffer.counterBoBonusM : boBonus,
                                    ));
                                showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                                setModal(() {});
                              },
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Project Title')),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      key: ValueKey('tn_g_$genre'),
                      isExpanded: true,
                      initialValue: genre,
                      decoration: const InputDecoration(labelText: 'Genre'),
                      items: [for (final g in ContentData.genres) DropdownMenuItem(value: g.id, child: Text(g.name, overflow: TextOverflow.ellipsis))],
                      onChanged: (v) => setModal(() => genre = v ?? 'drama'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      key: ValueKey('tn_mp_$multiPic'),
                      isExpanded: true,
                      initialValue: multiPic,
                      decoration: const InputDecoration(labelText: 'Term'),
                      items: const [
                        DropdownMenuItem(value: 1, child: Text('Single Picture')),
                        DropdownMenuItem(value: 2, child: Text('2-Picture Deal')),
                        DropdownMenuItem(value: 3, child: Text('3-Picture Deal')),
                      ],
                      onChanged: (v) => setModal(() => multiPic = v ?? 1),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('Upfront Salary: ${SimMath.formatMoney(upfront)} · Script Quality: ${scriptQ.round()}', style: t.bodySmall),
              Slider(min: 0.2, max: (talent.salaryM * 2.2).clamp(4.0, 60.0), value: upfront.clamp(0.2, (talent.salaryM * 2.2).clamp(4.0, 60.0)), onChanged: (v) => setModal(() => upfront = SimMath.round1(v))),
              Slider(min: 30, max: 96, value: scriptQ, onChanged: (v) => setModal(() => scriptQ = v)),
              Text('Backend Profit Share: ${(profitShare * 100).toStringAsFixed(1)}% · BO Bonus: ${SimMath.formatMoney(boBonus)}', style: t.bodySmall),
              Slider(min: 0.0, max: 0.15, divisions: 15, value: profitShare, onChanged: (v) => setModal(() => profitShare = SimMath.round4(v))),
              Slider(min: 0.0, max: 12.0, value: boBonus, onChanged: (v) => setModal(() => boBonus = SimMath.round1(v))),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Exclusive studio obligation'), value: exclusive, onChanged: (v) => setModal(() => exclusive = v)),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Sequel option commitment'), value: sequel, onChanged: (v) => setModal(() => sequel = v)),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ActionButton(
                  label: openOffer != null && openOffer.isOpen ? 'Send Counter Offer' : 'Submit Formal Offer',
                  color: c.gold,
                  onPressed: () {
                    final r = openOffer != null && openOffer.isOpen
                        ? controller.perform((st) => TalentNegotiationSystem.counterOffer(
                              st,
                              offerId: openOffer.id,
                              newUpfrontM: upfront,
                              newProfitSharePct: profitShare,
                              newBoBonusM: boBonus,
                              sequelCommitted: sequel,
                            ))
                        : controller.perform((st) => TalentNegotiationSystem.submitOffer(
                              st,
                              talentId: talent.id,
                              companyId: st.playerCompanyId,
                              movieTitle: titleCtrl.text,
                              genreId: genre,
                              scriptQuality: scriptQ,
                              directorReputation: st.playerCompany.reputation,
                              isFranchise: sequel,
                              upfrontSalaryM: upfront,
                              profitSharePct: profitShare,
                              boBonusM: boBonus,
                              sequelCommitted: sequel,
                              multiPictureCount: multiPic,
                              exclusive: exclusive,
                            ));
                    if (r.ok && r.value != null) activeOfferId = r.value!.id;
                    showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                    setModal(() {});
                  },
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
  titleCtrl.dispose();
}

/// 2. Fog-of-War Competitor Intelligence Profile (§18)
Future<void> showRivalIntelligenceSheet({
  required BuildContext context,
  required WorldState world,
  required String companyId,
}) async {
  final intel = StrategicRivalSystem.buildIntelligence(world, companyId);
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
            Row(
              children: [
                CompanyLogoMark(name: intel.name, id: intel.companyId, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(intel.name, style: t.headlineSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text('${intel.archetypeLabel} · ${intel.financialHealthLabel} (${intel.creditRating})', style: t.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                StatChip(label: 'BO Share', value: '${(intel.marketShareBo * 100).toStringAsFixed(1)}%'),
                StatChip(label: 'OTT Share', value: '${(intel.marketShareOtt * 100).toStringAsFixed(1)}%'),
                StatChip(label: 'OTT Trend', value: intel.subscriberTrendLabel),
              ],
            ),
            const SizedBox(height: 12),
            const SectionHeader('Strategic outlook'),
            PanelCard(child: Text(intel.nextYearPlan, style: t.bodyMedium)),
            const SizedBox(height: 10),
            const SectionHeader('Production slate (fog of war)'),
            PanelCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(intel.activeProdRangeLabel, style: t.bodySmall?.copyWith(color: c.gold)),
                  for (final rel in intel.upcomingDatedReleases)
                    Padding(padding: const EdgeInsets.only(top: 4), child: Text('• Dated: $rel', style: t.bodySmall)),
                ],
              ),
            ),
            if (intel.successfulFranchises.isNotEmpty) ...[
              const SizedBox(height: 10),
              const SectionHeader('Key franchises'),
              Wrap(spacing: 6, runSpacing: 6, children: [for (final f in intel.successfulFranchises) Chip(label: Text(f))]),
            ],
            if (intel.recentDecisions.isNotEmpty) ...[
              const SizedBox(height: 10),
              const SectionHeader('Recent competitive moves'),
              PanelCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final d in intel.recentDecisions)
                      Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $d', style: t.bodySmall)),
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

/// 3. Movie Marketing Campaign Builder + 18-Stage Gated Timeline + Trailer Lab (§9–13)
Future<void> showMovieCampaignBuilderSheet({
  required BuildContext context,
  required GameController controller,
  required MovieEntity movie,
}) async {
  var budget = (movie.budgetM * 0.18).clamp(2.0, 45.0);
  var duration = 21;
  var region = 'ALL';
  var audience = movie.targetAudience;
  var creative = 'mass_spectacle';
  final channels = <String>{'digital', 'social'};

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final w = controller.state!;
        final m = w.movieById(movie.id) ?? movie;
        final c = ctx.bow;
        final t = Theme.of(ctx).textTheme;
        final fc = MarketingCampaignSystem.forecastCampaign(
          w,
          entityType: 'movie',
          budgetM: budget,
          channels: channels.toList(),
          targetRegion: region,
          durationDays: duration,
          movieId: m.id,
        );
        final phaseRank = MarketingCampaignSystem.phaseRank(m.phase);

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.88,
          maxChildSize: 0.96,
          builder: (_, scroll) => ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              Text('Marketing Studio — ${m.title}', style: t.titleLarge),
              Text('Phase: ${m.phase.label} · Spent ${SimMath.formatMoney(m.marketing.spendM)} · Awareness ${(m.marketing.awareness * 100).round()}%', style: t.bodySmall),
              const SizedBox(height: 10),
              if (m.trailerHistory.isNotEmpty) ...[
                const SectionHeader('Trailer performance history'),
                for (final tp in m.trailerHistory.reversed.take(3)) ...[
                  PanelCard(
                    borderColor: tp.verdict == 'BACKLASH' ? c.bad : (tp.verdict == 'VIRAL' ? c.good : c.gold),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text('Trailer Cut #${tp.cutNumber}', style: t.titleMedium)),
                            Text(tp.verdict, style: t.labelMedium?.copyWith(color: tp.verdict == 'BACKLASH' ? c.bad : c.good)),
                          ],
                        ),
                        Text(tp.summary, style: t.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
              ],
              const SectionHeader('Strategic campaign builder'),
              PanelCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Budget: ${SimMath.formatMoney(budget)} · Duration: ${duration}d', style: t.bodySmall),
                    Slider(min: 1.0, max: 60.0, value: budget, onChanged: (v) => setModal(() => budget = SimMath.round1(v))),
                    Slider(min: 7, max: 60, value: duration.toDouble(), onChanged: (v) => setModal(() => duration = v.round())),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey('camp_reg_$region'),
                            isExpanded: true,
                            initialValue: region,
                            decoration: const InputDecoration(labelText: 'Region'),
                            items: [
                              const DropdownMenuItem(value: 'ALL', child: Text('Global (ALL)')),
                              for (final mk in MarketsData.markets)
                                DropdownMenuItem(value: mk.id, child: Text(mk.shortName)),
                            ],
                            onChanged: (v) => setModal(() => region = v ?? 'ALL'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey('camp_aud_$audience'),
                            isExpanded: true,
                            initialValue: audience,
                            decoration: const InputDecoration(labelText: 'Audience'),
                            items: const [
                              DropdownMenuItem(value: 'four_quadrant', child: Text('4-Quadrant')),
                              DropdownMenuItem(value: 'young_adult', child: Text('Young Adult')),
                              DropdownMenuItem(value: 'family', child: Text('Family')),
                              DropdownMenuItem(value: 'adult_prestige', child: Text('Prestige')),
                              DropdownMenuItem(value: 'regional', child: Text('Regional')),
                            ],
                            onChanged: (v) => setModal(() => audience = v ?? movie.targetAudience),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      key: ValueKey('camp_dir_$creative'),
                      isExpanded: true,
                      initialValue: creative,
                      decoration: const InputDecoration(labelText: 'Creative Strategy'),
                      items: const [
                        DropdownMenuItem(value: 'mass_spectacle', child: Text('Mass Spectacle')),
                        DropdownMenuItem(value: 'critics_prestige', child: Text('Critics & Prestige')),
                        DropdownMenuItem(value: 'fan_nostalgia', child: Text('Fan & Franchise')),
                        DropdownMenuItem(value: 'viral_mystery', child: Text('Viral / Mystery')),
                      ],
                      onChanged: (v) => setModal(() => creative = v ?? 'mass_spectacle'),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final ch in ['digital', 'social', 'tv', 'outdoor', 'press'])
                          FilterChip(
                            label: Text(ch.toUpperCase(), style: const TextStyle(fontSize: 10.5)),
                            selected: channels.contains(ch),
                            onSelected: (sel) => setModal(() {
                              if (sel) {
                                channels.add(ch);
                              } else if (channels.length > 1) {
                                channels.remove(ch);
                              }
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Forecast: Reach ${(fc.estimatedReach * 100).round()}% · +${(fc.expectedAwarenessGain * 100).round()}% aw · ${fc.competitorActivityNote}',
                      style: t.labelSmall?.copyWith(color: c.gold),
                    ),
                    Text(fc.breakevenNote, style: t.labelSmall),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ActionButton(
                        label: 'Launch Campaign (${SimMath.formatMoney(budget)})',
                        color: c.accent,
                        onPressed: () {
                          final r = controller.perform((st) => MarketingCampaignSystem.launchCampaign(
                                st,
                                entityType: 'movie',
                                movieId: m.id,
                                objective: 'opening_weekend',
                                targetAudience: audience,
                                targetRegion: region,
                                budgetM: budget,
                                durationDays: duration,
                                channels: channels.toList(),
                                creativeDirection: creative,
                              ));
                          showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                          setModal(() {});
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const SectionHeader('18-stage production-gated timeline'),
              for (final st in MarketingCampaignSystem.movieStages) ...[
                Builder(builder: (_) {
                  final unlocked = phaseRank >= st.minPhase && (m.phase != ProductionPhase.released || st.minPhase == 4);
                  final used = m.marketing.actionCounts[st.id] ?? 0;
                  final maxed = used >= st.maxUses;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: PanelCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(st.label, style: t.titleMedium?.copyWith(color: unlocked ? c.text : c.muted)),
                                Text(
                                  unlocked ? 'Used $used/${st.maxUses}' : 'Locked until ${st.minPhase == 1 ? 'Shooting' : (st.minPhase == 2 ? 'Post-Prod' : (st.minPhase == 3 ? 'Ready' : 'Released'))}',
                                  style: t.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          ActionButton(
                            label: maxed ? 'Max' : (unlocked ? SimMath.formatMoney(st.baseCostM) : 'Locked'),
                            outlined: !unlocked || maxed,
                            onPressed: (!unlocked || maxed)
                                ? null
                                : () {
                                    final r = controller.perform((ws) => MarketingCampaignSystem.runGatedStage(ws, movieId: m.id, stageId: st.id));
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

/// 4. OTT Marketing & Growth Campaigns (13 types, ledger-backed, zero guarantees!)
Future<void> showOttCampaignBuilderSheet({
  required BuildContext context,
  required GameController controller,
  required OttPlatform platform,
}) async {
  var selectedId = 'acquisition';
  var budget = 5.5;
  var region = 'ALL';

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final w = controller.state!;
        final c = ctx.bow;
        final t = Theme.of(ctx).textTheme;
        final spec = MarketingCampaignSystem.ottCampaignTypes.firstWhere((x) => x.id == selectedId);
        final fc = MarketingCampaignSystem.forecastCampaign(
          w,
          entityType: 'ott',
          budgetM: budget,
          channels: const ['digital', 'social', 'tv'],
          targetRegion: region,
          durationDays: 21,
          platformId: platform.id,
        );
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('OTT Marketing — ${platform.name}', style: t.titleLarge),
                Text('No guaranteed signups. Promotional discounts & campaigns post directly to central ledger.', style: t.bodySmall),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  key: ValueKey('oc_$selectedId'),
                  isExpanded: true,
                  initialValue: selectedId,
                  decoration: const InputDecoration(labelText: 'Campaign Type (13)'),
                  items: [
                    for (final ct in MarketingCampaignSystem.ottCampaignTypes)
                      DropdownMenuItem(value: ct.id, child: Text(ct.label, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) {
                    final nid = v ?? 'acquisition';
                    final ns = MarketingCampaignSystem.ottCampaignTypes.firstWhere((x) => x.id == nid);
                    setModal(() {
                      selectedId = nid;
                      budget = ns.baseCostM;
                    });
                  },
                ),
                const SizedBox(height: 6),
                Text(spec.desc, style: t.bodySmall?.copyWith(color: c.gold)),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  key: ValueKey('ocr_$region'),
                  isExpanded: true,
                  initialValue: region,
                  decoration: const InputDecoration(labelText: 'Target Region'),
                  items: [
                    const DropdownMenuItem(value: 'ALL', child: Text('All Launched Markets')),
                    for (final m in MarketsData.markets)
                      DropdownMenuItem(value: m.id, child: Text(m.name, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) => setModal(() => region = v ?? 'ALL'),
                ),
                const SizedBox(height: 6),
                Text('Budget: ${SimMath.formatMoney(budget)} · Est. Reach ${(fc.estimatedReach * 100).round()}% · CAC ~\$${fc.estimatedCacUsd.toStringAsFixed(1)}', style: t.bodySmall),
                Slider(min: 1.0, max: 40.0, value: budget, onChanged: (v) => setModal(() => budget = SimMath.round1(v))),
                Text(fc.breakevenNote, style: t.labelSmall),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ActionButton(
                    label: 'Launch ${spec.label} (${SimMath.formatMoney(budget)})',
                    color: c.ottAccent,
                    onPressed: () {
                      final r = controller.perform((st) => MarketingCampaignSystem.launchCampaign(
                            st,
                            entityType: 'ott',
                            platformId: platform.id,
                            objective: spec.id,
                            targetAudience: 'four_quadrant',
                            targetRegion: region,
                            budgetM: budget,
                            durationDays: 21,
                            channels: const ['digital', 'social', 'tv'],
                            creativeDirection: spec.discountPct > 0 ? 'value' : 'mass_spectacle',
                            discountPct: spec.discountPct,
                            trialDays: spec.trialDays,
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

/// 5. Cinematic Release-Day Result Presentation (§32)
Future<void> showReleaseDayResultSheet({
  required BuildContext context,
  required ReleaseResultSnapshot result,
  required bool reducedMotion,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      final c = ctx.bow;
      final t = Theme.of(ctx).textTheme;
      final vColor = switch (result.verdictLabel) {
        'BLOCKBUSTER' || 'HIT' => c.good,
        'PROFITABLE' => c.gold,
        _ => c.bad,
      };
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        maxChildSize: 0.94,
        builder: (_, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: BowShaderBackdrop(
                kind: BowShaderKind.printInk,
                warmth: result.netOutcomeM >= 0 ? 1.5 : 0.3,
                opacity: 0.45,
                reducedMotion: reducedMotion,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      MoviePosterCard(title: result.title, genreId: result.genreId, seed: result.entityId, width: 76, height: 112),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(result.verdictLabel, style: t.labelMedium?.copyWith(color: vColor, fontWeight: FontWeight.w800)),
                            Text(result.title, style: t.titleLarge, maxLines: 2, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 4),
                            Text('Critics ${result.criticScore.round()} · Audience ${result.audienceScore.round()}', style: t.bodySmall),
                            Text('${result.primaryMetricLabel}: ${SimMath.formatMoney(result.primaryMetricValueM)}', style: t.titleMedium?.copyWith(color: c.gold)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const SectionHeader('Financial outcome'),
            Wrap(
              spacing: 14,
              runSpacing: 8,
              children: [
                StatChip(label: 'Total Cost', value: SimMath.formatMoney(result.totalCostM)),
                StatChip(label: 'Studio Income', value: SimMath.formatMoney(result.studioIncomeM)),
                StatChip(label: 'Net Outcome', value: SimMath.formatMoney(result.netOutcomeM), color: result.netOutcomeM >= 0 ? c.good : c.bad),
              ],
            ),
            const SizedBox(height: 10),
            const SectionHeader('Why it performed this way'),
            PanelCard(child: Text(result.explanation, style: t.bodyMedium)),
            if (result.regionalBreakdown.isNotEmpty) ...[
              const SizedBox(height: 10),
              const SectionHeader('Regional breakdown'),
              InteractiveBarChart(
                values: result.regionalBreakdown.values.toList(),
                labels: result.regionalBreakdown.keys.map((k) => MarketsData.byId(k).shortName).toList(),
                color: c.gold,
                unitPrefix: '\$',
                unitSuffix: 'M',
                height: 110,
              ),
            ],
            const SizedBox(height: 10),
            const SectionHeader('Recommended next moves'),
            PanelCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final rec in result.followUpRecommendations)
                    Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $rec', style: t.bodySmall)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ActionButton(label: 'Close Report', onPressed: () => Navigator.pop(ctx)),
            ),
          ],
        ),
      );
    },
  );
}
