/// Modular v51.1 OTT Console sub-views keeping `ott_tab.dart` clean:
/// - **Content Studio** (§4): hub wired strictly to real engines
/// - **Productions** (§17): shared Movie/Series/Commission records (zero duplicates)
///   with all 9 distinct lifecycle stage badges
/// - **Analytics** (§12–13): watch-time capacity, retention & individual title ROI
/// - **Finances** (§20): dedicated OTT division P&L, cash burn, amortization
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../visuals/cinematic_art.dart';
import '../widgets/common_widgets.dart';
import 'ott_sheets.dart';

class OttContentStudioView extends StatelessWidget {
  const OttContentStudioView({
    super.key,
    required this.controller,
    required this.platform,
    required this.onJumpSub,
    required this.onOpenMovieWizard,
  });

  final GameController controller;
  final OttPlatform platform;
  final ValueChanged<int> onJumpSub;
  final void Function({bool directToOtt, String genreId}) onOpenMovieWizard;

  @override
  Widget build(BuildContext context) {
    final w = controller.state!;
    final c = context.bow;
    final t = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        if (w.legacyCreditsM > 0) ...[
          PanelCard(
            borderColor: c.gold,
            child: Row(
              children: [
                Icon(Icons.credit_score_rounded, color: c.gold),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'v51.0 Legacy Credit available: ${SimMath.formatMoney(w.legacyCreditsM)}. Apply directly inside any 3rd-party commission.',
                    style: t.bodySmall?.copyWith(color: c.gold),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        const SectionHeader('Original production (shared engines)'),
        _StudioActionTile(
          icon: Icons.movie_creation_rounded,
          color: c.accent,
          title: 'Produce Original Movie',
          subtitle: 'Full 8-stage Movie Wizard pre-set for Direct-to-OTT. Appears in both Movies & OTT.',
          onTap: () => onOpenMovieWizard(directToOtt: true, genreId: ''),
        ),
        const SizedBox(height: 8),
        _StudioActionTile(
          icon: Icons.live_tv_rounded,
          color: c.ottAccent,
          title: 'Produce Original Web Series',
          subtitle: 'Order a full series with showrunner, episodes, release rollout, and renewal tracking.',
          onTap: () => _openQuickSeriesCreator(context),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _StudioActionTile(
                icon: Icons.menu_book_rounded,
                color: c.gold,
                title: 'Documentary',
                subtitle: 'Full film workflow',
                onTap: () => onOpenMovieWizard(directToOtt: true, genreId: 'documentary'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StudioActionTile(
                icon: Icons.animation_rounded,
                color: c.good,
                title: 'Animation',
                subtitle: 'Full film workflow',
                onTap: () => onOpenMovieWizard(directToOtt: true, genreId: 'animation'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const SectionHeader('Third-party commissioning'),
        _StudioActionTile(
          icon: Icons.handshake_rounded,
          color: c.ottAccent,
          title: 'Commission Third-Party Movie',
          subtitle: 'Hire an indie studio with milestone payouts, delivery deadlines & bonus terms.',
          onTap: () => showCommissionSheet(context: context, controller: controller, platform: platform, initialKind: 'movie'),
        ),
        const SizedBox(height: 8),
        _StudioActionTile(
          icon: Icons.video_camera_back_rounded,
          color: c.gold,
          title: 'Commission Third-Party Series',
          subtitle: 'Contract an external production house to deliver a full streaming season.',
          onTap: () => showCommissionSheet(context: context, controller: controller, platform: platform, initialKind: 'series'),
        ),
        const SizedBox(height: 12),
        const SectionHeader('Acquire & license rights'),
        _StudioActionTile(
          icon: Icons.storefront_rounded,
          color: c.good,
          title: 'Acquire Completed Movie / Series',
          subtitle: 'Browse Rights Market for delivered titles, exclusives, or catalog bundles.',
          onTap: () => onJumpSub(4),
        ),
        const SizedBox(height: 8),
        _StudioActionTile(
          icon: Icons.gavel_rounded,
          color: c.warn,
          title: 'Negotiate Exclusive / Pre-Buy Rights',
          subtitle: 'Multi-round bargaining on completed or unreleased movies in production.',
          onTap: () => onJumpSub(4),
        ),
        const SizedBox(height: 8),
        _StudioActionTile(
          icon: Icons.sports_soccer_rounded,
          color: c.accent,
          title: 'Acquire Sports / Live Broadcast Rights',
          subtitle: 'Purchase legitimate live event rights and schedule on the Programming Calendar.',
          onTap: () => _openBroadcastRightsDialog(context),
        ),
      ],
    );
  }

  Future<void> _openQuickSeriesCreator(BuildContext context) async {
    final titleCtrl = TextEditingController(text: 'Harbor of Echoes');
    var genre = 'thriller';
    var lang = 'English';
    var format = SeriesFormat.multiSeason;
    var strategy = SeriesReleaseStrategy.weekly;
    var episodes = 8;
    var epBud = 2.8;
    var srId = 0;
    var cliff = true;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final w = controller.state!;
          final t = Theme.of(ctx).textTheme;
          final c = ctx.bow;
          final srs = w.talent
              .where((x) => !x.retired && x.isAvailableOn(w.calendar.dayIndex) && (x.role == TalentRole.showrunner || x.role == TalentRole.writer))
              .toList()
            ..sort((a, b) => b.skill.compareTo(a.skill));
          final safeSr = srs.any((x) => x.id == srId) ? srId : 0;
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Produce Original Web Series', style: t.titleLarge),
                  const SizedBox(height: 8),
                  TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Series Title')),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          key: ValueKey('cs_sg_$genre'),
                          isExpanded: true,
                          initialValue: genre,
                          decoration: const InputDecoration(labelText: 'Genre'),
                          items: [for (final g in ContentData.genres) DropdownMenuItem(value: g.id, child: Text(g.name, overflow: TextOverflow.ellipsis))],
                          onChanged: (v) => setModal(() => genre = v ?? 'thriller'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<SeriesFormat>(
                          key: ValueKey('cs_sf_$format'),
                          isExpanded: true,
                          initialValue: format,
                          decoration: const InputDecoration(labelText: 'Format'),
                          items: [for (final f in SeriesFormat.values) DropdownMenuItem(value: f, child: Text(f.label, overflow: TextOverflow.ellipsis))],
                          onChanged: (v) => setModal(() => format = v ?? SeriesFormat.multiSeason),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    key: ValueKey('cs_sr_$safeSr'),
                    isExpanded: true,
                    initialValue: safeSr,
                    decoration: const InputDecoration(labelText: 'Showrunner'),
                    items: [
                      const DropdownMenuItem(value: 0, child: Text('House Writers Room')),
                      for (final sr in srs)
                        DropdownMenuItem(value: sr.id, child: Text('${sr.name} (S${sr.skill.round()})', overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (v) => setModal(() => srId = v ?? 0),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<SeriesReleaseStrategy>(
                          key: ValueKey('cs_rs_$strategy'),
                          isExpanded: true,
                          initialValue: strategy,
                          decoration: const InputDecoration(labelText: 'Release'),
                          items: [for (final rs in SeriesReleaseStrategy.values) DropdownMenuItem(value: rs, child: Text(rs.label, overflow: TextOverflow.ellipsis))],
                          onChanged: (v) => setModal(() => strategy = v ?? SeriesReleaseStrategy.weekly),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          key: ValueKey('cs_ln_$lang'),
                          isExpanded: true,
                          initialValue: lang,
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
                          onChanged: (v) => setModal(() => lang = v ?? 'English'),
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Season cliffhanger'),
                    value: cliff,
                    onChanged: (v) => setModal(() => cliff = v),
                  ),
                  Text('Episodes: $episodes · Budget/Ep: ${SimMath.formatMoney(epBud)}', style: t.bodySmall),
                  Slider(min: 2, max: 16, divisions: 14, value: episodes.toDouble(), onChanged: (v) => setModal(() => episodes = v.round())),
                  Slider(min: 0.5, max: 15.0, value: epBud, onChanged: (v) => setModal(() => epBud = SimMath.round1(v))),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ActionButton(
                      label: 'Greenlight S1 (${SimMath.formatMoney(episodes * epBud * 0.25)} upfront)',
                      color: c.ottAccent,
                      onPressed: () {
                        final r = controller.perform((st) => SeriesSystem.greenlightSeries(
                              st,
                              companyId: st.playerCompanyId,
                              title: titleCtrl.text,
                              genreId: genre,
                              format: format,
                              episodeCount: episodes,
                              budgetPerEpisodeM: epBud,
                              releaseStrategy: strategy,
                              showrunnerId: safeSr,
                              targetPlatformId: platform.id,
                              seasonCliffhanger: cliff,
                              language: lang,
                            ));
                        showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                        if (r.ok) {
                          Navigator.pop(ctx);
                          onJumpSub(2);
                        }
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
    titleCtrl.dispose();
  }

  Future<void> _openBroadcastRightsDialog(BuildContext context) async {
    final titleCtrl = TextEditingController(text: 'Global Championship Night');
    var kind = 'sports';
    var fee = 12.0;
    var ppv = 19.99;
    var daysOut = 14;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final t = Theme.of(ctx).textTheme;
          final c = ctx.bow;
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Acquire Broadcast Rights', style: t.titleLarge),
                  Text('Creates a valid BroadcastEventRight + ContentTitle + LicenseContract for scheduling.', style: t.bodySmall),
                  const SizedBox(height: 8),
                  TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Event Title')),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    key: ValueKey('br_k_$kind'),
                    isExpanded: true,
                    initialValue: kind,
                    decoration: const InputDecoration(labelText: 'Format'),
                    items: const [
                      DropdownMenuItem(value: 'sports', child: Text('Sports Broadcast')),
                      DropdownMenuItem(value: 'concert', child: Text('Live Concert')),
                      DropdownMenuItem(value: 'standup', child: Text('Stand-Up Special')),
                      DropdownMenuItem(value: 'awards', child: Text('Awards Gala')),
                    ],
                    onChanged: (v) => setModal(() => kind = v ?? 'sports'),
                  ),
                  const SizedBox(height: 6),
                  Text('Rights Fee: ${SimMath.formatMoney(fee)} · PPV: \$${ppv.toStringAsFixed(2)} · Airs in +${daysOut}d', style: t.bodySmall),
                  Slider(min: 2, max: 60, value: fee, onChanged: (v) => setModal(() => fee = SimMath.round1(v))),
                  Slider(min: 4.99, max: 39.99, value: ppv, onChanged: (v) => setModal(() => ppv = SimMath.round2(v))),
                  Slider(min: 0, max: 180, value: daysOut.toDouble(), onChanged: (v) => setModal(() => daysOut = v.round())),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ActionButton(
                      label: 'Buy Rights & Schedule (${SimMath.formatMoney(fee)})',
                      color: c.ottAccent,
                      onPressed: () {
                        final r = controller.perform((st) {
                          final evRes = BroadcastRightsSystem.acquireBroadcastRights(
                            st,
                            platformId: platform.id,
                            eventTitle: titleCtrl.text,
                            eventKind: kind,
                            eventDay: st.calendar.dayIndex + daysOut,
                            rightsFeeM: fee,
                            ppvPriceUsd: ppv,
                          );
                          if (!evRes.ok || evRes.value == null) return evRes;
                          ProgrammingCalendarSystem.scheduleBroadcastEventPremiere(
                            st,
                            platformId: platform.id,
                            broadcastEventId: evRes.value!.id,
                            scheduledDay: evRes.value!.eventDay,
                          );
                          return evRes;
                        });
                        showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                        if (r.ok) {
                          Navigator.pop(ctx);
                          onJumpSub(3);
                        }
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
    titleCtrl.dispose();
  }
}

class _StudioActionTile extends StatelessWidget {
  const _StudioActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return PanelCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.titleMedium),
                Text(subtitle, style: t.bodySmall),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}

/// Shared Productions view showing REAL `MovieEntity`, `SeriesEntity`, and
/// `CommissionContract` records with all 9 lifecycle badges (zero duplicates!).
class OttProductionsView extends StatelessWidget {
  const OttProductionsView({
    super.key,
    required this.controller,
    required this.platform,
    required this.onScheduleTap,
  });

  final GameController controller;
  final OttPlatform platform;
  final VoidCallback onScheduleTap;

  @override
  Widget build(BuildContext context) {
    final w = controller.state!;
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final movies = w.movies.where((m) => m.ownerCompanyId == w.playerCompanyId).toList()
      ..sort((a, b) => b.id.compareTo(a.id));
    final series = w.series.where((s) => s.ownerCompanyId == w.playerCompanyId).toList()
      ..sort((a, b) => b.id.compareTo(a.id));
    final comms = w.commissions.where((cm) => cm.commissioningPlatformId == platform.id).toList()
      ..sort((a, b) => b.id.compareTo(a.id));

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        if (comms.isNotEmpty) ...[
          SectionHeader('Commissioned 3rd-party projects', trailing: '${comms.length}'),
          for (final cm in comms) ...[
            PanelCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(cm.title, style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      const SizedBox(width: 6),
                      LifecycleBadge(stage: ContentLifecycleSystem.stageForCommission(w, cm)),
                    ],
                  ),
                  Text(
                    'Producer: ${w.companyById(cm.producerCompanyId)?.name ?? cm.producerCompanyId} · Paid ${SimMath.formatMoney(cm.paidSoFarM)} / ${SimMath.formatMoney(cm.totalBudgetM)} · Deadline ${w.calendar.resolve(cm.deliveryDeadlineDay).shortLabel}',
                    style: t.bodySmall,
                  ),
                  if (cm.overrunIncurredM > 0)
                    Text('Cost overrun reported: +${SimMath.formatMoney(cm.overrunIncurredM)}', style: t.labelSmall?.copyWith(color: c.warn)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final ms in cm.milestones)
                        Chip(
                          label: Text('${ms.label}: ${ms.paid ? 'PAID' : 'DUE'}', style: const TextStyle(fontSize: 10.5)),
                          backgroundColor: ms.paid ? c.good.withValues(alpha: 0.16) : c.surfaceAlt,
                        ),
                    ],
                  ),
                  if (!cm.isDelivered && !cm.isCancelled) ...[
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          final r = controller.perform((st) => CommissionSystem.cancelCommission(st, cm.id));
                          showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                        },
                        child: Text('Cancel Commission', style: TextStyle(color: c.bad)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
        SectionHeader('Original series (shared records)', trailing: '${series.length}'),
        if (series.isEmpty)
          const PanelCard(child: Text('No series ordered yet. Open Content Studio to produce one.'))
        else
          for (final s in series) ...[
            Builder(builder: (_) {
              final sn = s.currentSeason;
              final isCancelled = s.status == 'cancelled';
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: PanelCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(s.title, style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
                          const SizedBox(width: 6),
                          LifecycleBadge(stage: ContentLifecycleSystem.stageForSeries(w, s, platformId: platform.id)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      SeriesArtworkCard(
                        title: s.title,
                        genreId: s.genreId,
                        meta: '${s.format.label} · ${s.language} · ${sn?.episodes.where((e) => e.released).length ?? 0}/${sn?.episodeCount ?? 0} aired',
                        progress: sn == null ? null : (sn.episodes.where((e) => e.delivered).length / sn.episodeCount),
                        width: double.infinity,
                        height: 82,
                        onTap: () => showSeriesDetailSheet(context: context, series: s),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ActionButton(
                            label: 'Episodes & Drop-Off',
                            outlined: true,
                            color: c.ottAccent,
                            onPressed: () => showSeriesDetailSheet(context: context, series: s),
                          ),
                          if (sn != null && sn.allEpisodesAired)
                            ActionButton(
                              label: isCancelled ? 'Revive S${sn.seasonNumber + 1}' : 'Renew S${sn.seasonNumber + 1}',
                              color: c.ottAccent,
                              onPressed: () {
                                final r = controller.perform((st) => SeriesSystem.renewSeries(st, s.id));
                                showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                              },
                            ),
                          if (!isCancelled)
                            ActionButton(
                              label: 'Cancel',
                              outlined: true,
                              color: c.bad,
                              onPressed: () {
                                final r = controller.perform((st) => SeriesSystem.cancelSeries(st, s.id));
                                showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                              },
                            ),
                          if (s.avgQuality >= 68)
                            ActionButton(
                              label: 'Spin-Off Movie',
                              outlined: true,
                              color: c.gold,
                              onPressed: () {
                                final r = controller.perform((st) => WindowsSynergySystem.greenlightSeriesSpinoff(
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
        const SizedBox(height: 8),
        SectionHeader('Studio movies (shared w/ Movies desk)', trailing: '${movies.length}'),
        if (movies.isEmpty)
          const PanelCard(child: Text('No movies produced yet. Use Content Studio → Produce Original Movie.'))
        else
          for (final m in movies.take(25)) ...[
            PanelCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.title, style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                        Text('${m.releaseStrategy.label} · ${m.phase.label} · ${SimMath.formatMoney(m.budgetM)}', style: t.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  LifecycleBadge(stage: ContentLifecycleSystem.stageForMovie(w, m, platformId: platform.id)),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
        const SizedBox(height: 6),
        SizedBox(
          width: double.infinity,
          child: ActionButton(
            label: 'Schedule Eligible Production on Calendar',
            color: c.ottAccent,
            icon: Icons.calendar_month_rounded,
            onPressed: onScheduleTap,
          ),
        ),
      ],
    );
  }
}

/// OTT Analytics view (§12–13): Watch-time capacity bound + individual title ROI sheets.
class OttAnalyticsView extends StatelessWidget {
  const OttAnalyticsView({super.key, required this.controller, required this.platform});
  final GameController controller;
  final OttPlatform platform;

  @override
  Widget build(BuildContext context) {
    final w = controller.state!;
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final fresh = ContentFreshnessEngine.computeFreshness(w, platform);
    final catalog = RightsSystem.activeCatalogForPlatform(w, platform.id)
      ..sort((a, b) => b.totalWatchHoursM.compareTo(a.totalWatchHoursM));
    final capPct = platform.dailyWatchHoursCapacityM > 0
        ? (platform.lastDailyWatchHoursM / platform.dailyWatchHoursCapacityM).clamp(0.0, 1.0)
        : 0.0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        const SectionHeader('Audience viewing time capacity'),
        PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${platform.lastDailyWatchHoursM.toStringAsFixed(1)}M / ${platform.dailyWatchHoursCapacityM.toStringAsFixed(1)}M hrs/day used',
                      style: t.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text('${(capPct * 100).round()}%', style: t.labelMedium?.copyWith(color: c.ottAccent)),
                ],
              ),
              const SizedBox(height: 6),
              LinearProgressIndicator(value: capPct, color: c.ottAccent, backgroundColor: c.surfaceAlt),
              const SizedBox(height: 6),
              Text('Catalog freshness ${(fresh.score * 100).round()}% · ${fresh.summary}', style: t.bodySmall),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionHeader('Individual title performance', trailing: '${catalog.length} delivered'),
        PanelCard(
          borderColor: c.gold.withValues(alpha: 0.45),
          child: Text(
            'Tap any title to inspect actual costs, ad share, watch hours, and non-additive subscription attribution (never double-counted).',
            style: t.bodySmall,
          ),
        ),
        const SizedBox(height: 8),
        for (final item in catalog) ...[
          PanelCard(
            onTap: () => showTitlePerformanceSheet(
              context: context,
              world: w,
              titleId: item.id,
              platformId: platform.id,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.title, style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(
                        '${item.totalWatchHoursM.toStringAsFixed(1)}M hrs · Uniq ${SimMath.formatMillions(item.uniqueViewersM)} · Comp ${(item.completionRate * 100).round()}% · +${SimMath.formatMillions(item.estimatedSubsAcquiredM)} est.',
                        style: t.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.insights_rounded, size: 20),
              ],
            ),
          ),
          const SizedBox(height: 6),
        ],
      ],
    );
  }
}

/// Dedicated OTT Division Finances view (§20).
class OttFinancesView extends StatelessWidget {
  const OttFinancesView({super.key, required this.platform, required this.world});
  final OttPlatform platform;
  final WorldState world;

  @override
  Widget build(BuildContext context) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final revVals = platform.monthlyHistory.map((h) => h.subRevenueM + h.adRevenueM).toList();
    final profVals = platform.monthlyHistory.map((h) => h.operatingProfitM).toList();
    final lbls = platform.monthlyHistory.map((h) => h.monthLabel).toList();
    final totalCommitted = world.commissions
        .where((cm) => cm.commissioningPlatformId == platform.id && !cm.isDelivered && !cm.isCancelled)
        .fold(0.0, (s, cm) => s + (cm.totalBudgetM - cm.paidSoFarM));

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
            KpiTile(label: 'Sub Revenue/Mo', value: SimMath.formatMoney(platform.currentSubRevenueMonthlyM), accent: c.ottAccent),
            KpiTile(label: 'Ad Revenue/Mo', value: SimMath.formatMoney(platform.currentAdRevenueMonthlyM), accent: c.gold),
            KpiTile(
              label: 'Op. Profit/Mo',
              value: SimMath.formatMoney(platform.currentOperatingProfitMonthlyM),
              sub: 'Burn ${SimMath.formatMoney(platform.currentCashBurnMonthlyM)}',
              accent: platform.currentOperatingProfitMonthlyM >= 0 ? c.good : c.bad,
            ),
            KpiTile(
              label: 'Open Commitments',
              value: SimMath.formatMoney(totalCommitted),
              sub: 'ROI ${platform.currentContentRoi.toStringAsFixed(2)}×',
              accent: c.warn,
            ),
          ],
        ),
        const SizedBox(height: 12),
        const SectionHeader('Monthly gross OTT revenue'),
        MiniLineChart(values: revVals, labels: lbls, color: c.ottAccent, unitPrefix: '\$', unitSuffix: 'M', label: 'Advance +1M to plot OTT revenue'),
        const SizedBox(height: 10),
        const SectionHeader('Monthly operating profit'),
        MiniLineChart(values: profVals, labels: lbls, color: c.good, unitPrefix: '\$', unitSuffix: 'M', label: 'Advance +1M to plot operating margin'),
        const SizedBox(height: 12),
        const SectionHeader('Monthly P&L history'),
        for (final h in platform.monthlyHistory.reversed.take(12)) ...[
          PanelCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(h.monthLabel, style: t.titleMedium),
                      Text('Subs ${SimMath.formatMoney(h.subRevenueM)} · Ads ${SimMath.formatMoney(h.adRevenueM)} · Churn ${(h.churnRateMonthly * 100).toStringAsFixed(1)}%', style: t.bodySmall),
                    ],
                  ),
                ),
                Text(
                  SimMath.formatMoney(h.operatingProfitM),
                  style: t.titleMedium?.copyWith(color: h.operatingProfitM >= 0 ? c.good : c.bad),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
        ],
      ],
    );
  }
}
