/// v60 Division Consoles: Game Studios, Social Media Platforms & Cinema Ops.
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../v62/assistant_wizard_sheet.dart';
import '../widgets/common_widgets.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Game Studios & Publishing Console
// ─────────────────────────────────────────────────────────────────────────────

class GameStudiosView extends StatelessWidget {
  const GameStudiosView({super.key, required this.controller});
  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final w = controller.state!;
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final unlocked = EraSystem.isAvailable(w, BusinessLine.gameStudio);

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        if (!unlocked)
          PanelCard(
            borderColor: c.warn,
            child: Text(
              'Game Studios unlock in the Mobile Gaming era (2010+). Current era: ${EraSystem.currentEra(w).label}.',
              style: t.bodySmall?.copyWith(color: c.warn),
            ),
          )
        else
          ActionButton(
            label: 'Found Game Studio',
            icon: Icons.add_business_rounded,
            onPressed: () => _openFoundStudioDialog(context),
          ),
        const SizedBox(height: 10),
        SectionHeader('Studios', trailing: '${w.empire.gameStudios.length} active'),
        if (w.empire.gameStudios.isEmpty)
          PanelCard(child: Text('Found an indie, mobile, mid-size or AAA studio to develop and publish games.', style: t.bodySmall))
        else
          for (final s in w.empire.gameStudios) ...[
            PanelCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('${s.name} (${s.tier.label})', style: t.titleMedium)),
                      Text('Tech L${s.techLevel}', style: t.labelSmall?.copyWith(color: c.gold)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      StatChip(label: 'Staff', value: '${s.staff}/${s.tier.maxStaff}'),
                      StatChip(label: 'Payroll/m', value: SimMath.formatMoney(s.monthlyPayrollM)),
                      StatChip(label: 'Shipped', value: '${s.gamesShipped}'),
                      StatChip(label: 'Rev', value: SimMath.formatMoney(s.totalRevenueM)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ActionButton(
                        label: 'New Game',
                        onPressed: () => _openNewGameDialog(context, s),
                      ),
                      ActionButton(
                        label: '+5 Staff',
                        outlined: true,
                        onPressed: () {
                          final res = controller.perform((ws) => GameStudioSystem.expandStudio(ws, s.id, addStaff: 5));
                          showFeedback(context, res.message, error: !res.ok);
                        },
                      ),
                      ActionButton(
                        label: 'Upgrade Tech',
                        outlined: true,
                        color: c.ottAccent,
                        onPressed: () {
                          final res = controller.perform((ws) => GameStudioSystem.upgradeTech(ws, s.id));
                          showFeedback(context, res.message, error: !res.ok);
                        },
                      ),
                      ActionButton(
                        label: 'Assistant',
                        outlined: true,
                        color: c.gold,
                        icon: Icons.support_agent_rounded,
                        onPressed: () => showAssistantWizardSheet(
                          context: context,
                          controller: controller,
                          role: AssistantRole.gameStudio,
                          entityKey: 'game_studio:${s.id}',
                          entityLabel: s.name,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        const SizedBox(height: 8),
        SectionHeader('Game projects', trailing: '${w.empire.gameProjects.length} total'),
        for (final p in w.empire.gameProjects.reversed.take(25)) ...[
          PanelCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(p.title, style: t.titleMedium)),
                    Text(
                      p.stage.label,
                      style: t.labelSmall?.copyWith(color: p.stage.isLive ? c.good : (p.cancelled ? c.bad : c.ottAccent)),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${p.genreId.toUpperCase()} · ${p.platforms.join(', ')} · ${p.monetization.label}'
                  '${p.stage.isPreLaunch ? ' · ${p.stageDaysLeft}d left in stage' : ''}',
                  style: t.bodySmall,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    StatChip(label: 'Budget', value: SimMath.formatMoney(p.budgetM)),
                    StatChip(label: 'Quality', value: '${p.qualityOverall.round()}'),
                    StatChip(label: 'Bugs', value: '${p.bugLevel.round()}%'),
                    if (p.stage.isLive || p.lifetimeRevenueM > 0) ...[
                      StatChip(label: 'Critic', value: '${p.criticScore.round()}'),
                      StatChip(label: 'MAU', value: SimMath.formatMillions(p.mauM)),
                      StatChip(label: 'Lifetime', value: SimMath.formatMoney(p.lifetimeRevenueM), color: c.good),
                    ],
                  ],
                ),
                if (p.stage.isPreLaunch || p.stage.isLive) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (p.stage.isPreLaunch) ...[
                        ActionButton(
                          label: '+\$2M Mktg',
                          outlined: true,
                          onPressed: () {
                            final res = controller.perform((ws) => GameStudioSystem.addMarketing(ws, p.id, 2.0));
                            showFeedback(context, res.message, error: !res.ok);
                          },
                        ),
                        ActionButton(
                          label: 'QA Pass',
                          outlined: true,
                          color: c.ottAccent,
                          onPressed: () {
                            final res = controller.perform((ws) => GameStudioSystem.runQaPass(ws, p.id));
                            showFeedback(context, res.message, error: !res.ok);
                          },
                        ),
                        ActionButton(
                          label: 'Cancel',
                          outlined: true,
                          color: c.bad,
                          onPressed: () {
                            final res = controller.perform((ws) => GameStudioSystem.cancelProject(ws, p.id));
                            showFeedback(context, res.message, error: !res.ok);
                          },
                        ),
                      ] else ...[
                        ActionButton(
                          label: '+\$2M Promo',
                          outlined: true,
                          onPressed: () {
                            final res = controller.perform((ws) => GameStudioSystem.addMarketing(ws, p.id, 2.0));
                            showFeedback(context, res.message, error: !res.ok);
                          },
                        ),
                        ActionButton(
                          label: 'End Support',
                          outlined: true,
                          color: c.warn,
                          onPressed: () {
                            final res = controller.perform((ws) => GameStudioSystem.retireGame(ws, p.id));
                            showFeedback(context, res.message, error: !res.ok);
                          },
                        ),
                      ],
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

  Future<void> _openFoundStudioDialog(BuildContext context) async {
    final name = TextEditingController();
    var tier = GameStudioTier.mobile;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Found Game Studio'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Studio Name')),
              const SizedBox(height: 8),
              DropdownButtonFormField<GameStudioTier>(
                value: tier,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Studio Tier'),
                items: [
                  for (final tr in GameStudioTier.values)
                    DropdownMenuItem(
                      value: tr,
                      child: Text('${tr.label} (${SimMath.formatMoney(GameStudioSystem.foundCostM[tr]!)})'),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) setS(() => tier = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ActionButton(label: 'Found', onPressed: () => Navigator.pop(ctx, true)),
          ],
        ),
      ),
    );
    if (ok == true && context.mounted) {
      final res = controller.perform(
        (ws) => GameStudioSystem.foundStudio(
          ws,
          companyId: ws.playerCompanyId,
          name: name.text,
          tier: tier,
        ),
      );
      showFeedback(context, res.message, error: !res.ok);
    }
    name.dispose();
  }

  Future<void> _openNewGameDialog(BuildContext context, GameStudio studio) async {
    final title = TextEditingController();
    var genre = GameGenre.action;
    var mon = GameMonetization.premium;
    var platform = 'pc';
    var budget = GameStudioSystem.minBudgetM(studio.tier, genre, 1).clamp(1.0, 120.0);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final minB = GameStudioSystem.minBudgetM(studio.tier, genre, 1);
          if (budget < minB) budget = minB;
          final fc = GameStudioSystem.forecast(
            controller.state!,
            studio,
            GameProjectSpec(
              title: title.text.isEmpty ? 'Draft' : title.text,
              genreId: genre.id,
              platforms: [platform],
              monetization: mon,
              budgetM: budget,
              teamSize: studio.staff,
            ),
          );
          return AlertDialog(
            title: Text('Greenlight at ${studio.name}'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(controller: title, decoration: const InputDecoration(labelText: 'Game Title')),
                  DropdownButtonFormField<GameGenre>(
                    value: genre,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Genre'),
                    items: [for (final g in GameGenre.values) DropdownMenuItem(value: g, child: Text(g.label))],
                    onChanged: (v) {
                      if (v != null) setS(() => genre = v);
                    },
                  ),
                  DropdownButtonFormField<String>(
                    value: platform,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Primary Platform'),
                    items: [for (final pl in GamePlatform.values) DropdownMenuItem(value: pl.id, child: Text(pl.label))],
                    onChanged: (v) {
                      if (v != null) setS(() => platform = v);
                    },
                  ),
                  DropdownButtonFormField<GameMonetization>(
                    value: mon,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Monetization'),
                    items: [for (final m in GameMonetization.values) DropdownMenuItem(value: m, child: Text(m.label))],
                    onChanged: (v) {
                      if (v != null) setS(() => mon = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  Text('Budget: ${SimMath.formatMoney(budget)} (min ${SimMath.formatMoney(minB)})'),
                  Slider(
                    min: minB,
                    max: (minB * 8.0).clamp(minB + 1.0, 220.0).toDouble(),
                    value: budget.clamp(minB, (minB * 8.0).clamp(minB + 1.0, 220.0).toDouble()).toDouble(),
                    onChanged: (v) => setS(() => budget = SimMath.round1(v)),
                  ),
                  Text(
                    'Forecast Q ${fc.expectedQuality.round()} · Rev ${SimMath.formatMoney(fc.expectedLifetimeRevenueM)} · Net ${SimMath.formatMoney(fc.expectedNetM)}',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              ActionButton(label: 'Greenlight', onPressed: () => Navigator.pop(ctx, true)),
            ],
          );
        },
      ),
    );
    if (ok == true && context.mounted) {
      final res = controller.perform(
        (ws) => GameStudioSystem.greenlight(
          ws,
          studioId: studio.id,
          spec: GameProjectSpec(
            title: title.text,
            genreId: genre.id,
            platforms: [platform],
            monetization: mon,
            budgetM: budget,
            teamSize: studio.staff,
          ),
        ),
      );
      showFeedback(context, res.message, error: !res.ok);
    }
    title.dispose();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Social Media Platforms Console
// ─────────────────────────────────────────────────────────────────────────────

class SocialPlatformsView extends StatelessWidget {
  const SocialPlatformsView({super.key, required this.controller});
  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final w = controller.state!;
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final unlocked = EraSystem.isAvailable(w, BusinessLine.socialPlatform);

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        if (!unlocked)
          PanelCard(
            borderColor: c.warn,
            child: Text(
              'Social Platforms unlock in the Social Video era (2014+). Current era: ${EraSystem.currentEra(w).label}.',
              style: t.bodySmall?.copyWith(color: c.warn),
            ),
          )
        else
          ActionButton(
            label: 'Build Social Platform',
            icon: Icons.rocket_launch_rounded,
            color: c.good,
            onPressed: () => _openFoundSocialDialog(context),
          ),
        const SizedBox(height: 10),
        SectionHeader('Platforms', trailing: '${w.empire.socialPlatforms.length} active'),
        if (w.empire.socialPlatforms.isEmpty)
          PanelCard(child: Text('Launch a short-video, live-streaming, photo, or fan-community platform.', style: t.bodySmall))
        else
          for (final p in w.empire.socialPlatforms) ...[
            PanelCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('${p.name} (${p.category.label})', style: t.titleMedium)),
                      Text(p.stage.label, style: t.labelSmall?.copyWith(color: p.isLive ? c.good : c.ottAccent)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      StatChip(label: 'MAU', value: SimMath.formatMillions(p.mauM)),
                      StatChip(label: 'DAU', value: SimMath.formatMillions(p.dauM)),
                      StatChip(label: 'Cap.', value: SimMath.formatMillions(SocialPlatformSystem.capacityMauM(p))),
                      StatChip(label: 'Appeal', value: '${SocialPlatformSystem.appealScore(p).round()}'),
                      StatChip(label: 'Rev', value: SimMath.formatMoney(p.totalRevenueM), color: c.good),
                      StatChip(label: 'Markets', value: '${p.markets.length}'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final track in const [
                        ('infra', 'Infra'),
                        ('moderation', 'Mod'),
                        ('recsys', 'RecSys'),
                        ('adtech', 'AdTech'),
                        ('creatorTools', 'Creators'),
                      ])
                        ActionChip(
                          label: Text('+ ${track.$2}'),
                          onPressed: () {
                            final res = controller.perform(
                              (ws) => SocialPlatformSystem.investLevel(ws, p.id, track: track.$1),
                            );
                            showFeedback(context, res.message, error: !res.ok);
                          },
                        ),
                      if (p.isLive)
                        ActionChip(
                          label: const Text('Expand Market'),
                          onPressed: () => _openExpandMarketDialog(context, p),
                        ),
                      ActionChip(
                        avatar: Icon(Icons.support_agent_rounded, size: 16, color: c.gold),
                        label: const Text('Assistant'),
                        onPressed: () => showAssistantWizardSheet(
                          context: context,
                          controller: controller,
                          role: AssistantRole.social,
                          entityKey: 'social:${p.id}',
                          entityLabel: p.name,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }

  Future<void> _openFoundSocialDialog(BuildContext context) async {
    final name = TextEditingController();
    var cat = SocialCategory.shortVideo;
    var marketId = controller.state!.primaryMarketId;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Build Social Platform'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Platform Name')),
              DropdownButtonFormField<SocialCategory>(
                value: cat,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [for (final sc in SocialCategory.values) DropdownMenuItem(value: sc, child: Text(sc.label))],
                onChanged: (v) {
                  if (v != null) setS(() => cat = v);
                },
              ),
              DropdownButtonFormField<String>(
                value: marketId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Launch Market'),
                items: [for (final m in MarketsData.markets) DropdownMenuItem(value: m.id, child: Text(m.name))],
                onChanged: (v) {
                  if (v != null) setS(() => marketId = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ActionButton(label: 'Start Build', onPressed: () => Navigator.pop(ctx, true)),
          ],
        ),
      ),
    );
    if (ok == true && context.mounted) {
      final res = controller.perform(
        (ws) => SocialPlatformSystem.foundPlatform(
          ws,
          companyId: ws.playerCompanyId,
          name: name.text,
          category: cat,
          primaryMarketId: marketId,
        ),
      );
      showFeedback(context, res.message, error: !res.ok);
    }
    name.dispose();
  }

  Future<void> _openExpandMarketDialog(BuildContext context, SocialPlatform p) async {
    final available = MarketsData.markets.where((m) => !p.markets.contains(m.id)).toList();
    if (available.isEmpty) {
      showFeedback(context, 'Live in every global market.');
      return;
    }
    var chosen = available.first.id;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('Expand ${p.name}'),
          content: DropdownButtonFormField<String>(
            value: chosen,
            isExpanded: true,
            items: [for (final m in available) DropdownMenuItem(value: m.id, child: Text(m.name))],
            onChanged: (v) {
              if (v != null) setS(() => chosen = v);
            },
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ActionButton(label: 'Launch Market', onPressed: () => Navigator.pop(ctx, true)),
          ],
        ),
      ),
    );
    if (ok == true && context.mounted) {
      final res = controller.perform((ws) => SocialPlatformSystem.expandMarket(ws, p.id, chosen));
      showFeedback(context, res.message, error: !res.ok);
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Cinema Exhibition Operations Console
// ─────────────────────────────────────────────────────────────────────────────

class CinemaOpsView extends StatelessWidget {
  const CinemaOpsView({super.key, required this.controller});
  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final w = controller.state!;
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final owned = w.cinemaChains.where((ch) => ch.ownerCompanyId == w.playerCompanyId).toList();
    final marketChains = w.cinemaChains.where((ch) => ch.ownerCompanyId.isEmpty).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        SectionHeader('Owned cinema chains', trailing: '${owned.length} chains'),
        if (owned.isEmpty)
          PanelCard(child: Text('Acquire an independent exhibitor chain below to control ticket pricing, concessions, PLF upgrades & upkeep.', style: t.bodySmall))
        else
          for (final ch in owned) ...[
            Builder(builder: (_) {
              final ops = CinemaOpsSystem.ensureOps(w, ch);
              final proj = CinemaOpsSystem.weeklyProjectionM(w, ch, ops);
              return PanelCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(ch.name, style: t.titleMedium)),
                        Text(MarketsData.byId(ch.marketId).shortName, style: t.labelSmall?.copyWith(color: c.gold)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        StatChip(label: 'Screens', value: '${ch.screens} (${ch.plfScreens} PLF)'),
                        StatChip(label: 'Wkly Proj.', value: SimMath.formatMoney(proj), color: proj >= 0 ? c.good : c.bad),
                        StatChip(label: 'Backlog', value: '${ops.maintenanceBacklog.round()}%', color: ops.maintenanceBacklog > 45 ? c.bad : c.text),
                        StatChip(label: 'Price Idx', value: '${ops.ticketPriceIndex.toStringAsFixed(2)}x'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ActionButton(
                          label: '+10 Screens',
                          outlined: true,
                          onPressed: () {
                            final res = controller.perform((ws) => CinemaOpsSystem.addScreens(ws, ch.id, 10));
                            showFeedback(context, res.message, error: !res.ok);
                          },
                        ),
                        ActionButton(
                          label: '+4 PLF',
                          outlined: true,
                          color: c.gold,
                          onPressed: () {
                            final res = controller.perform((ws) => CinemaOpsSystem.upgradePlf(ws, ch.id, screens: 4));
                            showFeedback(context, res.message, error: !res.ok);
                          },
                        ),
                        ActionButton(
                          label: 'Maintain (\$2M)',
                          outlined: true,
                          color: c.good,
                          onPressed: () {
                            final res = controller.perform((ws) => CinemaOpsSystem.performMaintenance(ws, ch.id, 2.0));
                            showFeedback(context, res.message, error: !res.ok);
                          },
                        ),
                        ActionButton(
                          label: 'Assistant',
                          outlined: true,
                          color: c.gold,
                          icon: Icons.support_agent_rounded,
                          onPressed: () => showAssistantWizardSheet(
                            context: context,
                            controller: controller,
                            role: AssistantRole.cinema,
                            entityKey: 'cinema:${ch.id}',
                            entityLabel: ch.name,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('Ticket Price Index: ${ops.ticketPriceIndex.toStringAsFixed(2)}x', style: t.bodySmall),
                    Slider(
                      min: 0.7,
                      max: 1.6,
                      divisions: 18,
                      value: ops.ticketPriceIndex.clamp(0.7, 1.6),
                      onChanged: (v) {
                        ops.ticketPriceIndex = SimMath.round2(v);
                        controller.notifyUiOnly();
                      },
                      onChangeEnd: (v) {
                        controller.perform((ws) => CinemaOpsSystem.setPricing(ws, ch.id, ticketPriceIndex: v));
                      },
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 8),
          ],
        const SizedBox(height: 8),
        SectionHeader('Exhibitor chains for sale', trailing: '${marketChains.length} listed'),
        for (final ch in marketChains.take(12)) ...[
          PanelCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ch.name, style: t.titleMedium),
                      Text(
                        '${MarketsData.byId(ch.marketId).shortName} · ${ch.screens} screens · ${SimMath.formatMoney(ch.valuationM)}',
                        style: t.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ActionButton(
                  label: 'Acquire',
                  onPressed: () {
                    final res = controller.perform(
                      (ws) => CinemaOpsSystem.acquireChain(
                        ws,
                        buyerCompanyId: ws.playerCompanyId,
                        chainId: ch.id,
                      ),
                    );
                    showFeedback(context, res.message, error: !res.ok);
                  },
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
