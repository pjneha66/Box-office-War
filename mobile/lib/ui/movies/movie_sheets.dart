/// Modal sheets for deep movie management:
/// - Full 11-role crew & cast picker
/// - Post-production craft sliders, dubbing, subtitles & alternate cuts
/// - Release strategy & window negotiator (all 9 strategies, territories, presales)
/// - Full Box Office report (per-market table & critic reviews)
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class CrewSelection {
  CrewSelection({
    Map<String, int>? crewIds,
    List<int>? leadCastIds,
    List<int>? supportingCastIds,
  })  : crewIds = Map.of(crewIds ?? const {}),
        leadCastIds = List.of(leadCastIds ?? const []),
        supportingCastIds = List.of(supportingCastIds ?? const []);

  final Map<String, int> crewIds;
  final List<int> leadCastIds;
  final List<int> supportingCastIds;

  int get totalAttached =>
      crewIds.values.where((id) => id > 0).length +
      leadCastIds.length +
      supportingCastIds.length;
}

Future<void> showCrewPickerSheet({
  required BuildContext context,
  required WorldState world,
  required CrewSelection selection,
  required VoidCallback onChanged,
}) async {
  const crewRoles = [
    (key: 'director', role: TalentRole.director),
    (key: 'writer', role: TalentRole.writer),
    (key: 'producer', role: TalentRole.producer),
    (key: 'cinematographer', role: TalentRole.cinematographer),
    (key: 'editor', role: TalentRole.editor),
    (key: 'composer', role: TalentRole.composer),
    (key: 'production_designer', role: TalentRole.productionDesigner),
    (key: 'vfx_supervisor', role: TalentRole.vfxSupervisor),
    (key: 'stunt_team', role: TalentRole.stuntTeam),
  ];

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.bow.surface,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final t = Theme.of(ctx).textTheme;
        final c = ctx.bow;
        final leads = world.talent.where((x) => !x.retired && x.role == TalentRole.leadActor).toList()
          ..sort((a, b) => b.starPower.compareTo(a.starPower));
        final supports = world.talent.where((x) => !x.retired && x.role == TalentRole.supportingActor).toList()
          ..sort((a, b) => b.skill.compareTo(a.skill));

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.82,
          minChildSize: 0.5,
          maxChildSize: 0.94,
          builder: (_, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(child: Text('Crew & Cast Picker', style: t.titleLarge)),
                  Text('${selection.totalAttached} attached', style: t.labelSmall?.copyWith(color: c.accent)),
                ],
              ),
              const SizedBox(height: 10),
              const SectionHeader('Key creative & craft crew'),
              for (final cr in crewRoles) ...[
                Builder(builder: (_) {
                  final pool = world.talent
                      .where((x) => !x.retired && x.role == cr.role && x.isAvailableOn(world.calendar.dayIndex))
                      .toList()
                    ..sort((a, b) => b.skill.compareTo(a.skill));
                  final selectedId = selection.crewIds[cr.key] ?? 0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: DropdownButtonFormField<int>(
                      value: pool.any((p) => p.id == selectedId) ? selectedId : 0,
                      decoration: InputDecoration(labelText: cr.role.label),
                      items: [
                        const DropdownMenuItem(value: 0, child: Text('Unassigned (studio staff)')),
                        for (final p in pool.take(10))
                          DropdownMenuItem(
                            value: p.id,
                            child: Text('${p.name} · S${p.skill.round()} · ${SimMath.formatMoney(p.salaryM)}'),
                          ),
                      ],
                      onChanged: (v) {
                        setModal(() {
                          if (v == null || v == 0) {
                            selection.crewIds.remove(cr.key);
                          } else {
                            selection.crewIds[cr.key] = v;
                          }
                        });
                        onChanged();
                      },
                    ),
                  );
                }),
              ],
              const SizedBox(height: 8),
              const SectionHeader('Lead actors (max 3)'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final a in leads.where((x) => x.isAvailableOn(world.calendar.dayIndex)).take(10))
                    FilterChip(
                      label: Text('${a.name} (${a.starPower.toStringAsFixed(1)}★)'),
                      selected: selection.leadCastIds.contains(a.id),
                      onSelected: (sel) {
                        setModal(() {
                          if (sel && selection.leadCastIds.length < 3) {
                            selection.leadCastIds.add(a.id);
                          } else {
                            selection.leadCastIds.remove(a.id);
                          }
                        });
                        onChanged();
                      },
                    ),
                ],
              ),
              if (selection.leadCastIds.isNotEmpty) ...[
                const SizedBox(height: 8),
                const SectionHeader('Backend profit participation (leads)'),
                for (final lid in selection.leadCastIds)
                  Builder(builder: (_) {
                    final actor = world.talentById(lid);
                    if (actor == null) return const SizedBox.shrink();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${actor.name}: ${(actor.profitShareRate * 100).toStringAsFixed(1)}% of net profit', style: t.bodySmall),
                        Slider(
                          min: 0.0,
                          max: 0.12,
                          divisions: 12,
                          value: actor.profitShareRate.clamp(0.0, 0.12),
                          onChanged: (v) {
                            setModal(() => actor.profitShareRate = SimMath.round4(v));
                            onChanged();
                          },
                        ),
                      ],
                    );
                  }),
              ],
              const SizedBox(height: 12),
              const SectionHeader('Supporting actors (max 4)'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final a in supports.where((x) => x.isAvailableOn(world.calendar.dayIndex)).take(10))
                    FilterChip(
                      label: Text('${a.name} (S${a.skill.round()})'),
                      selected: selection.supportingCastIds.contains(a.id),
                      onSelected: (sel) {
                        setModal(() {
                          if (sel && selection.supportingCastIds.length < 4) {
                            selection.supportingCastIds.add(a.id);
                          } else {
                            selection.supportingCastIds.remove(a.id);
                          }
                        });
                        onChanged();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 14),
              ActionButton(label: 'Done', onPressed: () => Navigator.pop(ctx)),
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
  var editing = movie.postProduction.editingEffort;
  var music = movie.postProduction.musicEffort;
  var sound = movie.postProduction.soundDesignEffort;
  var color = movie.postProduction.colorGradingEffort;
  var vfx = movie.postProduction.vfxEffort;
  var subs = movie.postProduction.subtitleCount;
  final dubs = List<String>.of(movie.postProduction.dubbingLanguages);
  var cut = movie.postProduction.alternateCutSelected;

  const dubOptions = ['English', 'Hindi', 'Tamil', 'Telugu', 'Spanish', 'French', 'German', 'Japanese', 'Korean', 'Mandarin', 'Arabic', 'Portuguese'];

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.bow.surface,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final t = Theme.of(ctx).textTheme;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.80,
          maxChildSize: 0.94,
          builder: (_, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.all(16),
            children: [
              Text('Post-Production · ${movie.title}', style: t.titleLarge),
              const SizedBox(height: 10),
              Text('Editing Effort (${(editing * 100).round()}%)', style: t.bodySmall),
              Slider(min: 0.3, max: 1.3, value: editing, onChanged: (v) => setModal(() => editing = v)),
              Text('Score & Music (${(music * 100).round()}%)', style: t.bodySmall),
              Slider(min: 0.3, max: 1.3, value: music, onChanged: (v) => setModal(() => music = v)),
              Text('Sound Design (${(sound * 100).round()}%)', style: t.bodySmall),
              Slider(min: 0.3, max: 1.3, value: sound, onChanged: (v) => setModal(() => sound = v)),
              Text('Color Grading (${(color * 100).round()}%)', style: t.bodySmall),
              Slider(min: 0.3, max: 1.3, value: color, onChanged: (v) => setModal(() => color = v)),
              Text('VFX Polish (${(vfx * 100).round()}%)', style: t.bodySmall),
              Slider(min: 0.3, max: 1.3, value: vfx, onChanged: (v) => setModal(() => vfx = v)),
              Text('Subtitle Languages ($subs)', style: t.bodySmall),
              Slider(min: 1, max: 24, divisions: 23, value: subs.toDouble(), onChanged: (v) => setModal(() => subs = v.round())),
              const SectionHeader('Dubbing Languages (+\$0.45M each added)'),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final lang in dubOptions)
                    FilterChip(
                      label: Text(lang),
                      selected: dubs.contains(lang),
                      onSelected: (sel) => setModal(() {
                        if (sel && !dubs.contains(lang)) dubs.add(lang);
                        if (!sel && dubs.length > 1) dubs.remove(lang);
                      }),
                    ),
                ],
              ),
              if (movie.phase == ProductionPhase.ready) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: cut,
                  decoration: const InputDecoration(labelText: 'Selected Cut'),
                  items: const [
                    DropdownMenuItem(value: 'theatrical', child: Text('Theatrical Cut')),
                    DropdownMenuItem(value: 'directors', child: Text("Director's Cut (+Critics)")),
                    DropdownMenuItem(value: 'extended', child: Text('Extended Cut (+Audience)')),
                  ],
                  onChanged: (v) => setModal(() => cut = v ?? 'theatrical'),
                ),
              ],
              const SizedBox(height: 14),
              ActionButton(
                label: 'Save Post-Production',
                onPressed: () {
                  final r = controller.perform((st) => MovieSystem.configurePostProduction(
                        st,
                        movieId: movie.id,
                        editingEffort: editing,
                        musicEffort: music,
                        soundEffort: sound,
                        colorEffort: color,
                        vfxEffort: vfx,
                        dubbingLanguages: dubs,
                        subtitleCount: subs,
                      ));
                  if (movie.phase == ProductionPhase.ready && cut != movie.postProduction.alternateCutSelected) {
                    controller.perform((st) => MovieSystem.selectCut(st, movie.id, cut));
                  }
                  Navigator.pop(ctx);
                  showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                },
              ),
            ],
          ),
        );
      },
    ),
  );
}

Future<void> showReleaseNegotiatorSheet({
  required BuildContext context,
  required GameController controller,
  required WorldState world,
  required MovieEntity movie,
}) async {
  var strategy = movie.releaseStrategy;
  var windowDays = movie.theatricalWindowDays.clamp(0, 90);
  var weeksOut = 2;
  var plf = movie.plfEnabled;
  var presales = movie.presalesReceivedM > 0;
  final markets = <String>{...movie.targetMarkets};

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.bow.surface,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final t = Theme.of(ctx).textTheme;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.80,
          maxChildSize: 0.94,
          builder: (_, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.all(16),
            children: [
              Text('Distribution & Release · ${movie.title}', style: t.titleLarge),
              const SizedBox(height: 10),
              DropdownButtonFormField<ReleaseStrategy>(
                value: strategy,
                decoration: const InputDecoration(labelText: 'Release Strategy'),
                items: [for (final rs in ReleaseStrategy.values) DropdownMenuItem(value: rs, child: Text(rs.label))],
                onChanged: (v) => setModal(() => strategy = v ?? ReleaseStrategy.wide),
              ),
              const SizedBox(height: 8),
              Text('Release Date Offset: +$weeksOut weeks', style: t.bodySmall),
              Slider(min: 1, max: 16, divisions: 15, value: weeksOut.toDouble(), onChanged: (v) => setModal(() => weeksOut = v.round())),
              if (strategy != ReleaseStrategy.directToOtt) ...[
                Text('Theatrical Exclusive Window: $windowDays days', style: t.bodySmall),
                Slider(min: 0, max: 90, divisions: 18, value: windowDays.toDouble(), onChanged: (v) => setModal(() => windowDays = v.round())),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('PLF / IMAX-style Premium Screens'),
                  value: plf,
                  onChanged: (v) => setModal(() => plf = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Sell Intl Territory Presales (cash upfront, buyers keep intl rentals)'),
                  value: presales,
                  onChanged: movie.presalesReceivedM > 0 ? null : (v) => setModal(() => presales = v),
                ),
                const SectionHeader('Release Territories'),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final m in MarketsData.markets)
                      FilterChip(
                        label: Text(m.shortName),
                        selected: markets.contains(m.id),
                        onSelected: (sel) => setModal(() {
                          if (sel) {
                            markets.add(m.id);
                          } else if (markets.length > 1) {
                            markets.remove(m.id);
                          }
                        }),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              ActionButton(
                label: 'Confirm Release Plan',
                onPressed: () {
                  final releaseDay = strategy == ReleaseStrategy.directToOtt
                      ? world.calendar.dayIndex + weeksOut * 7
                      : world.calendar.nextFridayOnOrAfter(world.calendar.dayIndex + weeksOut * 7);
                  final r = controller.perform((st) => BoxOfficeSystem.scheduleRelease(
                        st,
                        movieId: movie.id,
                        releaseDay: releaseDay,
                        strategy: strategy,
                        theatricalWindowDays: windowDays,
                        targetMarkets: markets.toList(),
                        plfEnabled: plf,
                        sellIntlPresales: presales,
                      ));
                  Navigator.pop(ctx);
                  showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                },
              ),
            ],
          ),
        );
      },
    ),
  );
}

Future<void> showBoxOfficeReportSheet({
  required BuildContext context,
  required MovieEntity movie,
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
        initialChildSize: 0.80,
        maxChildSize: 0.94,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(16),
          children: [
            Text('${movie.title} · Box Office Report', style: t.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Opening Day ${SimMath.formatMoney(movie.openingDayGrossM)} · Opening Weekend ${SimMath.formatMoney(movie.openingWeekendGrossM)} · Drop ${movie.lastWeekendDropPct.toStringAsFixed(1)}%',
              style: t.bodySmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Gross WW ${SimMath.formatMoney(movie.worldwideGrossM)} vs Studio Rentals ${SimMath.formatMoney(movie.studioRentalsTotalM)} vs Exhibitors ${SimMath.formatMoney(movie.exhibitionIncomeM)}',
              style: t.bodyMedium,
            ),
            Text(
              'PVOD ${SimMath.formatMoney(movie.pvodRevenueM)} · Physical ${SimMath.formatMoney(movie.physicalRevenueM)} · Ancillary ${SimMath.formatMoney(movie.ancillaryRevenueTotalM)} · Net Profit ${SimMath.formatMoney(movie.netProfitM)}',
              style: t.bodySmall?.copyWith(color: movie.netProfitM >= 0 ? c.good : c.bad),
            ),
            if (movie.dailyHistory.length >= 2) ...[
              const SizedBox(height: 10),
              MiniLineChart(
                values: movie.dailyHistory.map((p) => p.grossM).toList(),
                color: c.accent,
                height: 86,
              ),
            ],
            const SizedBox(height: 12),
            const SectionHeader('Per-market breakdown'),
            for (final run in movie.marketRuns.values) ...[
              PanelCard(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${MarketsData.byId(run.marketId).name}${run.presoldOff ? ' (Presold)' : ''}', style: t.titleMedium),
                    Text('Screens: ${run.screens} (PLF ${run.plfScreens}) · Occ ${(run.avgOccupancy * 100).toStringAsFixed(1)}% · PSA \$${run.perScreenAvgUsd.toStringAsFixed(0)}', style: t.bodySmall),
                    Text('Gross ${SimMath.formatMoney(run.totalGrossM)} · Studio Rental ${SimMath.formatMoney(run.studioRevenueM)}', style: t.bodySmall),
                  ],
                ),
              ),
              const SizedBox(height: 6),
            ],
            if (movie.reviews.isNotEmpty) ...[
              const SizedBox(height: 8),
              const SectionHeader('Critic reviews'),
              for (final rv in movie.reviews) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 40,
                        child: Text('${rv.score}', style: t.titleMedium?.copyWith(color: rv.fresh ? c.good : c.bad)),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${rv.criticName} · ${rv.outlet}', style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                            Text(rv.verdict, style: t.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ],
        ),
      );
    },
  );
}
