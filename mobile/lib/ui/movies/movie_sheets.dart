/// Deep interactive modals for the Movie Business:
/// - Searchable portrait Crew & Cast picker (all 11 roles incl. Showrunner,
///   per-project profit-share drafts — NEVER mutates global `TalentMember`!)
/// - Dedicated Film Command Sheet (poster, timeline, interactive prod events,
///   ALL 6 festivals, custom FYC budget, 4K restoration, Pay-1 negotiation)
/// - Post-Production & Dubbing sheet (live fee preview, locked after release)
/// - Release Negotiator (0..120d window, Friday picker, live clash analyzer, MG)
/// - Cinematic Box Office Result Presentation (verdict badge, daily bar chart,
///   regional table, critic reviews, and attribution explaining WHY!)
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../visuals/bow_shaders.dart';
import '../visuals/cinematic_art.dart';
import '../widgets/common_widgets.dart';

class CrewSelection {
  final Map<String, int> crewIds = {};
  final List<int> leadCastIds = [];
  final List<int> supportingCastIds = [];
  final Map<int, double> draftProfitShares = {}; // local only until greenlight!

  void clear() {
    crewIds.clear();
    leadCastIds.clear();
    supportingCastIds.clear();
    draftProfitShares.clear();
  }

  int get totalCount =>
      crewIds.values.where((v) => v > 0).length + leadCastIds.length + supportingCastIds.length;
}

Future<void> showCrewPickerSheet({
  required BuildContext context,
  required WorldState world,
  required CrewSelection selection,
  required VoidCallback onChanged,
}) async {
  const roleDefs = [
    ('director', 'Director', TalentRole.director),
    ('writer', 'Screenwriter', TalentRole.writer),
    ('producer', 'Producer', TalentRole.producer),
    ('showrunner', 'Showrunner', TalentRole.showrunner),
    ('cinematographer', 'Cinematographer', TalentRole.cinematographer),
    ('editor', 'Editor', TalentRole.editor),
    ('composer', 'Composer', TalentRole.composer),
    ('production_designer', 'Prod. Designer', TalentRole.productionDesigner),
    ('vfx_supervisor', 'VFX Supervisor', TalentRole.vfxSupervisor),
    ('stunt_team', 'Stunt Team', TalentRole.stuntTeam),
  ];
  var search = '';
  var availableOnly = true;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final t = Theme.of(ctx).textTheme;
        final c = ctx.bow;
        final today = world.calendar.dayIndex;
        final q = search.trim().toLowerCase();

        List<TalentMember> poolFor(TalentRole role) {
          return world.talent.where((x) {
            if (x.retired || x.role != role) return false;
            if (availableOnly && !x.isAvailableOn(today)) return false;
            if (q.isNotEmpty && !x.name.toLowerCase().contains(q)) return false;
            return true;
          }).toList()
            ..sort((a, b) => b.skill.compareTo(a.skill));
        }

        final leads = poolFor(TalentRole.leadActor)
          ..sort((a, b) => b.starPower.compareTo(a.starPower));
        final supports = poolFor(TalentRole.supportingActor);

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.86,
          maxChildSize: 0.95,
          builder: (_, scroll) => ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              Text('Cast & Crew Roster', style: t.headlineSmall),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      decoration: const InputDecoration(
                        hintText: 'Search talent name…',
                        prefixIcon: Icon(Icons.search, size: 18),
                      ),
                      onChanged: (v) => setModal(() => search = v),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Free'),
                    selected: availableOnly,
                    onSelected: (v) => setModal(() => availableOnly = v),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const SectionHeader('Key Crew (all 10 roles)'),
              for (final rd in roleDefs)
                Builder(builder: (_) {
                  final pool = poolFor(rd.$3);
                  final cur = selection.crewIds[rd.$1] ?? 0;
                  final safeCur = pool.any((p) => p.id == cur) ? cur : 0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: DropdownButtonFormField<int>(
                      key: ValueKey('crew_${rd.$1}_$safeCur'),
                      isExpanded: true,
                      initialValue: safeCur,
                      decoration: InputDecoration(labelText: '${rd.$2} (${pool.length})'),
                      items: [
                        const DropdownMenuItem(value: 0, child: Text('Unassigned (House Staff)')),
                        for (final p in pool)
                          DropdownMenuItem(
                            value: p.id,
                            child: Text(
                              '${p.name} · S${p.skill.round()} · ${SimMath.formatMoney(p.salaryM)}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) {
                        setModal(() => selection.crewIds[rd.$1] = v ?? 0);
                        onChanged();
                      },
                    ),
                  );
                }),
              const SizedBox(height: 10),
              SectionHeader('Lead Actors (max 3)', trailing: '${leads.length} matching'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final actor in leads)
                    FilterChip(
                      avatar: CelebrityPortrait(
                        name: actor.name,
                        id: actor.id,
                        age: actor.age,
                        starPower: actor.starPower,
                        awards: actor.awardsCount,
                        size: 26,
                      ),
                      label: Text('${actor.name} (${SimMath.formatMoney(actor.salaryM)})'),
                      selected: selection.leadCastIds.contains(actor.id),
                      onSelected: (sel) {
                        setModal(() {
                          if (sel && selection.leadCastIds.length < 3) {
                            selection.leadCastIds.add(actor.id);
                          } else if (!sel) {
                            selection.leadCastIds.remove(actor.id);
                            selection.draftProfitShares.remove(actor.id);
                          }
                        });
                        onChanged();
                      },
                    ),
                ],
              ),
              if (selection.leadCastIds.isNotEmpty) ...[
                const SizedBox(height: 10),
                const SectionHeader('Per-project backend offer (optional)'),
                for (final lid in selection.leadCastIds)
                  Builder(builder: (_) {
                    final actor = world.talentById(lid);
                    if (actor == null) return const SizedBox.shrink();
                    final draft = selection.draftProfitShares[lid] ?? actor.profitShareRate;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${actor.name}: ${(draft * 100).toStringAsFixed(1)}% backend offer (draft only)',
                          style: t.bodySmall?.copyWith(color: c.gold),
                        ),
                        Slider(
                          min: 0.0,
                          max: 0.12,
                          divisions: 12,
                          value: draft.clamp(0.0, 0.12),
                          onChanged: (v) {
                            setModal(() => selection.draftProfitShares[lid] = SimMath.round4(v));
                            onChanged();
                          },
                        ),
                      ],
                    );
                  }),
              ],
              const SizedBox(height: 10),
              SectionHeader('Supporting Cast (max 4)', trailing: '${supports.length} matching'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final actor in supports)
                    FilterChip(
                      avatar: CelebrityPortrait(
                        name: actor.name,
                        id: actor.id,
                        age: actor.age,
                        starPower: actor.starPower,
                        size: 26,
                      ),
                      label: Text('${actor.name} · S${actor.skill.round()}'),
                      selected: selection.supportingCastIds.contains(actor.id),
                      onSelected: (sel) {
                        setModal(() {
                          if (sel && selection.supportingCastIds.length < 4) {
                            selection.supportingCastIds.add(actor.id);
                          } else if (!sel) {
                            selection.supportingCastIds.remove(actor.id);
                          }
                        });
                        onChanged();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),
              ActionButton(label: 'Confirm Cast & Crew (${selection.totalCount})', onPressed: () => Navigator.pop(ctx)),
            ],
          ),
        );
      },
    ),
  );
}

/// Dedicated Interactive Film Command Page (poster, cast portraits, timeline,
/// production crisis interventions, post-prod, ALL 6 festivals, custom FYC,
/// 4K restoration, release negotiation & Pay-1 decision!).
Future<void> showMovieCommandSheet({
  required BuildContext context,
  required GameController controller,
  required MovieEntity movie,
}) async {
  var fycBudget = 4.0;
  var selectedFestId = WorldSeedData.festivals.first.id;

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
        final activePlat = controller.activeOttPlatform;
        final phaseWeeks = switch (m.phase) {
          ProductionPhase.preProduction => m.preWeeks,
          ProductionPhase.shooting => m.shootWeeks,
          ProductionPhase.postProduction => m.postWeeks,
          ProductionPhase.reshoot => 3,
          _ => 1,
        };
        final progress = m.phase == ProductionPhase.ready || m.phase == ProductionPhase.released
            ? 1.0
            : (m.phaseDaysElapsed / (phaseWeeks * 7)).clamp(0.0, 1.0);
        final reshootCost = SimMath.round2((m.budgetM * 0.11).clamp(0.4, 38.0));
        final rewriteCost = SimMath.round2((m.budgetBaselineM * 0.045).clamp(0.5, 6.0));
        final isInProd = m.phase == ProductionPhase.preProduction ||
            m.phase == ProductionPhase.shooting ||
            m.phase == ProductionPhase.postProduction;

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.90,
          maxChildSize: 0.96,
          builder: (_, scroll) => ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MoviePosterCard(
                    title: m.title,
                    genreId: m.genreId,
                    seed: m.id,
                    badge: m.inTheaters ? 'LIVE' : m.phase.label,
                    rating: m.ageRating,
                    score: m.qualityOverall > 0 ? m.qualityOverall : null,
                    width: 100,
                    height: 146,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.title, style: t.headlineSmall),
                        Text(
                          '${ContentData.genre(m.genreId).name} · ${m.scale.label} · ${m.language}',
                          style: t.bodySmall?.copyWith(color: c.gold),
                        ),
                        const SizedBox(height: 4),
                        if (m.logline.isNotEmpty)
                          Text(m.logline, style: t.bodySmall, maxLines: 3, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 6),
                        Text(
                          'Budget ${SimMath.formatMoney(m.budgetM)} · Spent ${SimMath.formatMoney(m.spentM)}',
                          style: t.labelSmall,
                        ),
                        if (m.overrunM > 0 || m.delaysDays > 0 || m.taxIncentiveAccruedM > 0)
                          Text(
                            'Overrun ${SimMath.formatMoney(m.overrunM)} · Delay ${m.delaysDays}d · Tax ${SimMath.formatMoney(m.taxIncentiveAccruedM)}',
                            style: t.labelSmall?.copyWith(color: m.overrunM > 0 ? c.warn : c.good),
                          ),
                        if (m.creativeConflictPenalty > 0)
                          Text(
                            'Creative clash penalty: −${m.creativeConflictPenalty.toStringAsFixed(1)} quality',
                            style: t.labelSmall?.copyWith(color: c.bad),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (isInProd || m.phase == ProductionPhase.reshoot) ...[
                Text('PHASE: ${m.phase.label.toUpperCase()} (${(progress * 100).round()}%)', style: t.labelSmall),
                const SizedBox(height: 4),
                LinearProgressIndicator(value: progress, minHeight: 7, borderRadius: BorderRadius.circular(4), color: c.accent),
                const SizedBox(height: 12),
              ],
              if (m.allAttachedTalentIds.isNotEmpty) ...[
                const SectionHeader('Attached cast & crew'),
                SizedBox(
                  height: 76,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final tid in m.allAttachedTalentIds)
                        Builder(builder: (_) {
                          final tal = w.talentById(tid);
                          if (tal == null) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: Column(
                              children: [
                                CelebrityPortrait(name: tal.name, id: tal.id, age: tal.age, starPower: tal.starPower, awards: tal.awardsCount, size: 42),
                                const SizedBox(height: 3),
                                SizedBox(
                                  width: 68,
                                  child: Text(tal.name.split(' ').last, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: t.labelSmall),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],

              // Interactive Production Decisions!
              if (isInProd) ...[
                const SectionHeader('Active production actions'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionButton(
                      label: 'Creative Meeting (\$0.35M)',
                      outlined: true,
                      onPressed: () {
                        final r = controller.perform((st) => MovieSystem.holdCreativeMeeting(st, m.id));
                        showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                        setModal(() {});
                      },
                    ),
                    if (m.phase == ProductionPhase.preProduction || m.phase == ProductionPhase.shooting)
                      ActionButton(
                        label: 'Script Rewrite (${SimMath.formatMoney(rewriteCost)}, +7d)',
                        outlined: true,
                        onPressed: () {
                          final r = controller.perform((st) => MovieSystem.rewriteScript(st, m.id));
                          showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                          setModal(() {});
                        },
                      ),
                    if (m.phase == ProductionPhase.shooting || m.phase == ProductionPhase.postProduction)
                      ActionButton(
                        label: 'Emergency Boost (\$3M)',
                        color: c.gold,
                        onPressed: () {
                          final r = controller.perform((st) => MovieSystem.injectEmergencyBudget(st, m.id, 3.0));
                          showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                          setModal(() {});
                        },
                      ),
                    if (m.leadCastIds.isNotEmpty && (m.phase == ProductionPhase.preProduction || m.phase == ProductionPhase.shooting))
                      ActionButton(
                        label: 'Recast Lead',
                        outlined: true,
                        color: c.bad,
                        onPressed: () {
                          final replacement = w.talent
                              .where((x) => !x.retired && x.role == TalentRole.leadActor && !m.leadCastIds.contains(x.id) && x.isAvailableOn(w.calendar.dayIndex))
                              .toList()
                            ..sort((a, b) => b.starPower.compareTo(a.starPower));
                          if (replacement.isEmpty) {
                            showFeedback(ctx, 'No replacement lead actors available.', error: true);
                            return;
                          }
                          final r = controller.perform((st) => MovieSystem.replaceCastMember(st, m.id, m.leadCastIds.first, replacement.first.id));
                          showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                          setModal(() {});
                        },
                      ),
                    ActionButton(
                      label: 'Post-Prod & Dubs',
                      outlined: true,
                      color: c.ottAccent,
                      onPressed: () async {
                        await showPostProductionSheet(context: ctx, controller: controller, movie: m);
                        setModal(() {});
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],

              if (m.phase == ProductionPhase.postProduction || m.phase == ProductionPhase.ready) ...[
                const SectionHeader('Finish, test & release'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (!m.postProduction.testScreened)
                      ActionButton(
                        label: 'Test Screening (\$0.85M)',
                        outlined: true,
                        onPressed: () {
                          final r = controller.perform((st) => MovieSystem.runTestScreening(st, m.id));
                          showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                          setModal(() {});
                        },
                      ),
                    if (m.phase == ProductionPhase.ready && !m.reshootDone)
                      ActionButton(
                        label: 'Reshoots (${SimMath.formatMoney(reshootCost)}, 3w)',
                        outlined: true,
                        color: c.warn,
                        onPressed: () async {
                          final ok = await showDialog<bool>(
                            context: ctx,
                            builder: (dctx) => AlertDialog(
                              title: Text('Order Reshoots for "${m.title}"?'),
                              content: Text('Costs ${SimMath.formatMoney(reshootCost)} and delays wrap by 3 weeks to boost cut quality.'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(dctx, false), child: const Text('Cancel')),
                                ActionButton(label: 'Order Reshoots', onPressed: () => Navigator.pop(dctx, true)),
                              ],
                            ),
                          );
                          if (ok == true && ctx.mounted) {
                            final r = controller.perform((st) => MovieSystem.orderReshoots(st, m.id));
                            showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                            setModal(() {});
                          }
                        },
                      ),
                    if (m.phase == ProductionPhase.ready)
                      ActionButton(
                        label: 'Date & Release',
                        color: c.good,
                        icon: Icons.rocket_launch_rounded,
                        onPressed: () async {
                          await showReleaseNegotiatorSheet(context: ctx, controller: controller, movie: m);
                          setModal(() {});
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],

              // Festivals (ALL 6!) & FYC Awards Campaign
              if (m.phase == ProductionPhase.ready || (m.phase == ProductionPhase.released && m.releaseYear >= w.calendar.year - 1)) ...[
                const SectionHeader('Festivals & awards season'),
                DropdownButtonFormField<String>(
                  key: ValueKey('fest_$selectedFestId'),
                  isExpanded: true,
                  initialValue: selectedFestId,
                  decoration: const InputDecoration(labelText: 'Select Festival (all 6 global)'),
                  items: [
                    for (final f in WorldSeedData.festivals)
                      DropdownMenuItem(
                        value: f.id,
                        child: Text(
                          '${f.name} · Fee ${SimMath.formatMoney(f.entryFeeM)} · Prize ${SimMath.formatMoney(f.prizeM)}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) => setModal(() => selectedFestId = v ?? WorldSeedData.festivals.first.id),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionButton(
                      label: 'Submit Festival',
                      outlined: true,
                      color: c.gold,
                      onPressed: () {
                        final r = controller.perform((st) => TalentAwardsEventsSystem.submitToFestival(st, movieId: m.id, festivalId: selectedFestId));
                        showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                        setModal(() {});
                      },
                    ),
                  ],
                ),
                if (!m.awardsCampaignActive) ...[
                  const SizedBox(height: 8),
                  Text('FYC Awards Campaign Budget: ${SimMath.formatMoney(fycBudget)}', style: t.bodySmall),
                  Slider(min: 1.5, max: 25.0, value: fycBudget, onChanged: (v) => setModal(() => fycBudget = SimMath.round1(v))),
                  ActionButton(
                    label: 'Launch FYC Campaign (${SimMath.formatMoney(fycBudget)})',
                    color: c.gold,
                    onPressed: () {
                      final r = controller.perform((st) => TalentAwardsEventsSystem.launchAwardsCampaign(st, m.id, fycBudget));
                      showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                      setModal(() {});
                    },
                  ),
                ],
                const SizedBox(height: 12),
              ],

              // Released Film Actions: Report, Pay-1, 4K Restoration!
              if (m.phase == ProductionPhase.released) ...[
                const SectionHeader('Box office, Pay-1 & library'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionButton(
                      label: 'Release Result Report',
                      icon: Icons.bar_chart_rounded,
                      onPressed: () => showBoxOfficeReportSheet(context: ctx, world: w, movie: m),
                    ),
                    if (!m.inTheaters && !m.pay1Paid) ...[
                      ActionButton(
                        label: 'Sell Pay-1 Rights',
                        outlined: true,
                        color: c.good,
                        onPressed: () {
                          final r = controller.perform((st) => WindowsSynergySystem.sellPay1Rights(st, movieId: m.id));
                          showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                          setModal(() {});
                        },
                      ),
                      if (activePlat != null)
                        ActionButton(
                          label: 'Keep on ${activePlat.name}',
                          outlined: true,
                          color: c.ottAccent,
                          onPressed: () {
                            final r = controller.perform((st) => WindowsSynergySystem.retainMovieOnOwnStreamer(st, movieId: m.id, platformId: activePlat.id));
                            showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                            setModal(() {});
                          },
                        ),
                    ],
                    if (!m.inTheaters && w.calendar.year - m.releaseYear >= 2)
                      ActionButton(
                        label: '4K Restore & Re-release (\$1.4M)',
                        outlined: true,
                        color: c.gold,
                        onPressed: () {
                          final r = controller.perform((st) => MovieSystem.restoreAndRerelease(st, m.id));
                          showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                          setModal(() {});
                        },
                      ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    ),
  );
}

Future<void> showPostProductionSheet({
  required BuildContext context,
  required GameController controller,
  required MovieEntity movie,
}) async {
  final p = movie.postProduction;
  var edit = p.editingEffort;
  var music = p.musicEffort;
  var sound = p.soundDesignEffort;
  var color = p.colorGradingEffort;
  var vfx = p.vfxEffort;
  var subs = p.subtitleCount;
  var cut = p.alternateCutSelected;
  final dubs = {...p.dubbingLanguages};
  final origDubCount = p.dubbingLanguages.length;
  final origSum = p.editingEffort + p.musicEffort + p.soundDesignEffort + p.colorGradingEffort + p.vfxEffort;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final t = Theme.of(ctx).textTheme;
        final extraDubs = (dubs.length - origDubCount).clamp(0, 12);
        final dubCost = extraDubs * 0.45;
        final effortDelta = ((edit + music + sound + color + vfx) - origSum).clamp(0.0, 5.0);
        final craftCost = SimMath.round2(effortDelta * (movie.budgetBaselineM * 0.014).clamp(0.15, 2.5));
        final totalCost = SimMath.round2(dubCost + craftCost);
        final locked = movie.phase == ProductionPhase.released || movie.phase == ProductionPhase.cancelled;

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Post-Production — ${movie.title}', style: t.titleLarge),
                const SizedBox(height: 6),
                Text(
                  locked
                      ? 'Post-production is locked after release.'
                      : 'Upgrade cost: ${SimMath.formatMoney(totalCost)} (dubs ${SimMath.formatMoney(dubCost)} + craft ${SimMath.formatMoney(craftCost)})',
                  style: t.bodySmall?.copyWith(color: locked ? ctx.bow.muted : ctx.bow.gold),
                ),
                const SizedBox(height: 8),
                Text('Editing (${edit.toStringAsFixed(2)}×)', style: t.bodySmall),
                Slider(min: 0.3, max: 1.3, value: edit, onChanged: locked ? null : (v) => setModal(() => edit = v)),
                Text('Music & Score (${music.toStringAsFixed(2)}×)', style: t.bodySmall),
                Slider(min: 0.3, max: 1.3, value: music, onChanged: locked ? null : (v) => setModal(() => music = v)),
                Text('Sound Design (${sound.toStringAsFixed(2)}×)', style: t.bodySmall),
                Slider(min: 0.3, max: 1.3, value: sound, onChanged: locked ? null : (v) => setModal(() => sound = v)),
                Text('Color Grading (${color.toStringAsFixed(2)}×)', style: t.bodySmall),
                Slider(min: 0.3, max: 1.3, value: color, onChanged: locked ? null : (v) => setModal(() => color = v)),
                Text('VFX Finishing (${vfx.toStringAsFixed(2)}×)', style: t.bodySmall),
                Slider(min: 0.3, max: 1.3, value: vfx, onChanged: locked ? null : (v) => setModal(() => vfx = v)),
                Text('Subtitle Languages: $subs', style: t.bodySmall),
                Slider(min: 1, max: 30, divisions: 29, value: subs.toDouble(), onChanged: locked ? null : (v) => setModal(() => subs = v.round())),
                const SectionHeader('Dubbing Languages (+\$0.45M each)'),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final lang in ['English', 'Hindi', 'Tamil', 'Telugu', 'Spanish', 'French', 'Japanese', 'Korean', 'Mandarin'])
                      FilterChip(
                        label: Text(lang),
                        selected: dubs.contains(lang),
                        onSelected: locked
                            ? null
                            : (sel) => setModal(() {
                                  if (sel) {
                                    dubs.add(lang);
                                  } else if (dubs.length > 1) {
                                    dubs.remove(lang);
                                  }
                                }),
                      ),
                  ],
                ),
                if (movie.phase == ProductionPhase.ready) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    key: ValueKey('cut_$cut'),
                    isExpanded: true,
                    initialValue: cut,
                    decoration: const InputDecoration(labelText: 'Final Cut (applied once)'),
                    items: const [
                      DropdownMenuItem(value: 'theatrical', child: Text('Theatrical Cut')),
                      DropdownMenuItem(value: 'directors', child: Text("Director's Cut (+3.5 Critics, −1.0 Aud)")),
                      DropdownMenuItem(value: 'extended', child: Text('Extended Cut (+2.0 Audience)')),
                    ],
                    onChanged: (v) => setModal(() => cut = v ?? 'theatrical'),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ActionButton(
                    label: locked ? 'Close' : 'Apply Post-Production (${SimMath.formatMoney(totalCost)})',
                    onPressed: locked
                        ? () => Navigator.pop(ctx)
                        : () {
                            final r = controller.perform((st) => MovieSystem.configurePostProduction(
                                  st,
                                  movieId: movie.id,
                                  editingEffort: edit,
                                  musicEffort: music,
                                  soundEffort: sound,
                                  colorEffort: color,
                                  vfxEffort: vfx,
                                  dubbingLanguages: dubs.toList(),
                                  subtitleCount: subs,
                                ));
                            if (r.ok && movie.phase == ProductionPhase.ready && cut != p.alternateCutSelected) {
                              controller.perform((st) => MovieSystem.selectCut(st, movie.id, cut));
                            }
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

Future<void> showReleaseNegotiatorSheet({
  required BuildContext context,
  required GameController controller,
  required MovieEntity movie,
}) async {
  final w = controller.state!;
  var strategy = movie.releaseStrategy;
  var windowDays = movie.theatricalWindowDays.clamp(0, 120);
  var plf = movie.plfEnabled;
  var presales = movie.presalesReceivedM > 0;
  var mg = movie.minimumGuaranteeM;
  var weeksOut = 3;
  final selectedMarkets = <String>{...movie.targetMarkets.isEmpty ? [movie.homeMarketId] : movie.targetMarkets};

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final t = Theme.of(ctx).textTheme;
        final c = ctx.bow;
        final releaseDay = w.calendar.nextFridayOnOrAfter(w.calendar.dayIndex + weeksOut * 7);
        final clashes = BoxOfficeSystem.analyzeReleaseClashes(
          w,
          releaseDay: releaseDay,
          targetMarkets: selectedMarkets.toList(),
          excludeMovieId: movie.id,
        );
        final hasIntl = selectedMarkets.any((id) => id != movie.homeMarketId);
        final estPresale = SimMath.round2(movie.budgetM * 0.24 * (0.7 + movie.qualityOverall / 140.0));

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Release & Distribution — ${movie.title}', style: t.titleLarge),
                const SizedBox(height: 8),
                DropdownButtonFormField<ReleaseStrategy>(
                  key: ValueKey('rs_$strategy'),
                  isExpanded: true,
                  initialValue: strategy,
                  decoration: const InputDecoration(labelText: 'Release Strategy'),
                  items: [for (final s in ReleaseStrategy.values) DropdownMenuItem(value: s, child: Text(s.label, overflow: TextOverflow.ellipsis))],
                  onChanged: (v) => setModal(() => strategy = v ?? ReleaseStrategy.theatricalExclusive),
                ),
                const SizedBox(height: 8),
                Text('Release Friday: ${w.calendar.resolve(releaseDay).shortLabel} (in $weeksOut wk)', style: t.bodySmall?.copyWith(color: c.gold)),
                Slider(min: 1, max: 16, divisions: 15, value: weeksOut.toDouble(), onChanged: (v) => setModal(() => weeksOut = v.round())),
                if (clashes.isNotEmpty) ...[
                  PanelCard(
                    borderColor: clashes.any((x) => x.severity == 'high') ? c.bad : c.warn,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('RIVAL RELEASE CLASHES (${clashes.length})', style: t.labelSmall?.copyWith(color: c.bad)),
                        for (final cl in clashes.take(3))
                          Text(
                            '• ${cl.title} (${cl.studioName}, ${cl.dayGap}d gap, ${cl.scaleLabel})',
                            style: t.bodySmall,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (strategy != ReleaseStrategy.directToOtt) ...[
                  Text('Exclusive Theatrical Window: $windowDays days', style: t.bodySmall),
                  Slider(min: 0, max: 120, divisions: 12, value: windowDays.toDouble(), onChanged: (v) => setModal(() => windowDays = v.round())),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('IMAX / PLF Premium Format'),
                    value: plf,
                    onChanged: (v) => setModal(() => plf = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Intl Presales (~${SimMath.formatMoney(estPresale)} upfront)'),
                    subtitle: Text(hasIntl ? 'Buyers keep international rentals' : 'Add an intl market first'),
                    value: presales && hasIntl,
                    onChanged: hasIntl ? (v) => setModal(() => presales = v) : null,
                  ),
                  Text('Distributor MG Advance: ${SimMath.formatMoney(mg)} (recouped from rentals)', style: t.bodySmall),
                  Slider(
                    min: 0,
                    max: (movie.budgetM * 0.45).clamp(1.0, 90.0),
                    value: mg.clamp(0.0, (movie.budgetM * 0.45).clamp(1.0, 90.0)),
                    onChanged: (v) => setModal(() => mg = SimMath.round1(v)),
                  ),
                ],
                const SectionHeader('Target Markets'),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final mkt in MarketsData.markets)
                      FilterChip(
                        label: Text(mkt.shortName),
                        selected: selectedMarkets.contains(mkt.id),
                        onSelected: (sel) => setModal(() {
                          if (sel) {
                            selectedMarkets.add(mkt.id);
                          } else if (selectedMarkets.length > 1) {
                            selectedMarkets.remove(mkt.id);
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ActionButton(
                    label: 'Lock Release Date (${w.calendar.resolve(releaseDay).shortLabel})',
                    color: c.good,
                    onPressed: () {
                      final r = controller.perform((st) => BoxOfficeSystem.scheduleRelease(
                            st,
                            movieId: movie.id,
                            releaseDay: releaseDay,
                            strategy: strategy,
                            theatricalWindowDays: windowDays,
                            targetMarkets: selectedMarkets.toList(),
                            plfEnabled: plf,
                            sellIntlPresales: presales,
                            minimumGuaranteeM: mg,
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

/// Cinematic Box Office Release Result Presentation with verdict banner,
/// daily bar chart, regional breakdown, reviews, and WHY attribution!
Future<void> showBoxOfficeReportSheet({
  required BuildContext context,
  required WorldState world,
  required MovieEntity movie,
}) async {
  final verdict = ProgressionSystem.computeReleaseVerdict(world, movie);
  final verdictColor = switch (verdict.label) {
    'BLOCKBUSTER' => context.bow.gold,
    'HIT' => context.bow.good,
    'PROFITABLE' => context.bow.ottAccent,
    'UNDERPERFORMER' => context.bow.warn,
    _ => context.bow.bad,
  };

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      final t = Theme.of(ctx).textTheme;
      final c = ctx.bow;
      final dailyVals = movie.dailyHistory.map((d) => d.grossM).toList();
      final dailyLbls = movie.dailyHistory.map((d) => world.calendar.resolve(d.dayIndex).shortLabel).toList();
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.88,
        maxChildSize: 0.96,
        builder: (_, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: BowShaderBackdrop(
                kind: BowShaderKind.printInk,
                warmth: verdict.roiPct >= 55 ? 1.6 : 0.6,
                opacity: 0.30,
                reducedMotion: world.reducedMotion,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: verdictColor, width: 1.2),
                  ),
                  child: Row(
                    children: [
                      MoviePosterCard(
                        title: movie.title,
                        genreId: movie.genreId,
                        seed: movie.id,
                        badge: verdict.label,
                        score: movie.qualityOverall,
                        width: 78,
                        height: 112,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(verdict.label, style: t.labelMedium?.copyWith(color: verdictColor)),
                            Text(movie.title, style: t.titleLarge),
                            const SizedBox(height: 4),
                            Text(verdict.summary, style: t.bodySmall?.copyWith(color: c.text)),
                            const SizedBox(height: 6),
                            Text(
                              'Critics ${movie.criticScore.round()} · Audience ${movie.audienceScore.round()} · Awards ${movie.awardsWinsCount}',
                              style: t.labelSmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const SectionHeader('Why it performed this way'),
            PanelCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final r in verdict.reasons)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('• $r', style: t.bodySmall?.copyWith(color: c.text)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const SectionHeader('Gross vs studio revenue vs profit'),
            PanelCard(
              child: Wrap(
                spacing: 14,
                runSpacing: 10,
                children: [
                  StatChip(label: 'Opening Day', value: SimMath.formatMoney(movie.openingDayGrossM)),
                  StatChip(label: 'Opening Wknd', value: SimMath.formatMoney(movie.openingWeekendGrossM)),
                  StatChip(label: 'Domestic', value: SimMath.formatMoney(movie.domesticGrossM)),
                  StatChip(label: 'International', value: SimMath.formatMoney(movie.intlGrossM)),
                  StatChip(label: 'Worldwide', value: SimMath.formatMoney(movie.worldwideGrossM)),
                  StatChip(label: 'Studio Rentals', value: SimMath.formatMoney(movie.studioRentalsTotalM)),
                  StatChip(label: 'Ancillary (P1/PVOD)', value: SimMath.formatMoney(movie.ancillaryRevenueTotalM)),
                  StatChip(label: 'Total Cost', value: SimMath.formatMoney(movie.totalCostM)),
                  StatChip(label: 'Net Profit', value: SimMath.formatMoney(movie.netProfitM)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const SectionHeader('Daily worldwide box office'),
            InteractiveBarChart(
              values: dailyVals,
              labels: dailyLbls,
              color: c.accent,
              unitPrefix: '\$',
              unitSuffix: 'M',
              emptyText: 'No theatrical days logged yet.',
            ),
            const SizedBox(height: 12),
            const SectionHeader('Regional market performance'),
            for (final entry in movie.marketRuns.entries) ...[
              PanelCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(MarketsData.byId(entry.key).name, style: t.titleMedium)),
                        Text(SimMath.formatMoney(entry.value.grossTotalM), style: t.titleMedium?.copyWith(color: c.gold)),
                      ],
                    ),
                    Text(
                      '${entry.value.screens} screens (${entry.value.plfScreens} PLF) · Ticket \$${entry.value.ticketPrice.toStringAsFixed(2)} · Occ ${(entry.value.avgOccupancy * 100).round()}% · Rental ${(entry.value.studioShare * 100).round()}%'
                      '${entry.value.presoldOff ? ' · Presold off' : ''}',
                      style: t.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
            ],
            if (movie.reviews.isNotEmpty) ...[
              const SizedBox(height: 8),
              const SectionHeader('Critic reviews'),
              for (final rev in movie.reviews) ...[
                PanelCard(
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: rev.fresh ? c.good : c.bad,
                        foregroundColor: Colors.white,
                        radius: 18,
                        child: Text('${rev.score}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${rev.criticName} · ${rev.outlet}', style: t.titleMedium),
                            Text(rev.verdict, style: t.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
              ],
            ],
          ],
        ),
      );
    },
  );
}
