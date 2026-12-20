/// Box Office War v60 — Entertainment Empire Hub.
///
/// Unified command view for all v60 expansion subsystems:
/// Overview, Executive Assistants, Game Studios, Social Platforms,
/// Cinema Operations, Corporate Group / Subsidiaries, and Shared IP & Tech Eras.
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../v61/intel_and_trends_views.dart';
import '../v61/intelligent_empire_views.dart';
import '../v62/assistant_wizard_sheet.dart';
import 'assistant_views.dart';
import 'corporate_ip_views.dart';
import 'divisions_views.dart';

class EmpireHubView extends StatefulWidget {
  const EmpireHubView({
    super.key,
    required this.controller,
    this.initialSection = 0,
  });

  final GameController controller;
  final int initialSection;

  @override
  State<EmpireHubView> createState() => _EmpireHubViewState();
}

class _EmpireHubViewState extends State<EmpireHubView> {
  late int _section;

  @override
  void initState() {
    super.initState();
    _section = widget.initialSection;
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.controller.state!;
    return Column(
      children: [
        const SizedBox(height: 4),
        SubTabRail(
          labels: const [
            'Overview',
            'Assistants',
            'Tasks+',
            'Creative',
            'Games',
            'Social',
            'Cinemas',
            'Corporate',
            'IP & Eras',
            'Intel',
            'Analytics',
          ],
          selectedIndex: _section,
          accentColor: context.bow.gold,
          onSelected: (i) => setState(() => _section = i),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: switch (_section) {
            1 => AssistantsView(controller: widget.controller),
            2 => AssistantTasksAndProfilesView(controller: widget.controller),
            3 => CreativeStudioAndUniverseView(controller: widget.controller),
            4 => GameStudiosView(controller: widget.controller),
            5 => SocialPlatformsView(controller: widget.controller),
            6 => CinemaOpsView(controller: widget.controller),
            7 => CorporateGroupView(controller: widget.controller),
            8 => IpAndErasView(controller: widget.controller),
            9 => ResearchAndBookingsView(controller: widget.controller),
            10 => NewsAndAnalyticsView(controller: widget.controller),
            _ => _buildOverview(context, w),
          },
        ),
      ],
    );
  }

  Widget _buildOverview(BuildContext context, WorldState w) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final era = EraSystem.currentEra(w);
    final nextEra = EraSystem.nextEra(w);
    final stmt = CorporateSystem.consolidated(w);
    final pending = w.empire.pendingApprovals;
    final activeAst = w.empire.assistants.values.where((a) => a.enabled).length;
    final autoAst = w.empire.assistants.values.where((a) => a.isAutonomous).length;
    final ownedChains = w.cinemaChains.where((ch) => ch.ownerCompanyId == w.playerCompanyId).length;
    final ipValue = IpRegistrySystem.totalGroupIpValueM(w, w.playerCompanyId);

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        // Era & Emergency Stop header card
        PanelCard(
          borderColor: w.empire.emergencyStop ? c.bad : c.gold.withValues(alpha: 0.55),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('TECH ERA · ${w.calendar.year}', style: t.labelSmall?.copyWith(color: c.gold)),
                        const SizedBox(height: 2),
                        Text(era.label, style: t.titleLarge),
                      ],
                    ),
                  ),
                  if (nextEra != null)
                    Text(
                      'Next: ${nextEra.year}',
                      style: t.labelSmall?.copyWith(color: c.muted),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      w.empire.emergencyStop
                          ? 'EMERGENCY STOP ACTIVE — All autonomous assistants halted.'
                          : 'Assistants: $activeAst enabled ($autoAst autonomous) · ${pending.length} pending',
                      style: t.bodySmall?.copyWith(
                        color: w.empire.emergencyStop ? c.bad : c.muted,
                        fontWeight: w.empire.emergencyStop ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ActionButton(
                    label: 'Quick Setup',
                    icon: Icons.tune_rounded,
                    outlined: true,
                    color: c.gold,
                    onPressed: () => showAssistantWizardSheet(
                      context: context,
                      controller: widget.controller,
                      role: AssistantRole.movieStudio,
                      entityKey: 'movie:${w.playerCompanyId}',
                      entityLabel: w.playerCompany.name,
                    ),
                  ),
                  const SizedBox(width: 6),
                  ActionButton(
                    label: w.empire.emergencyStop ? 'Resume' : 'Stop All',
                    color: w.empire.emergencyStop ? c.good : c.bad,
                    outlined: !w.empire.emergencyStop,
                    onPressed: () {
                      AssistantSystem.setEmergencyStop(w, !w.empire.emergencyStop);
                      widget.controller.persistAndNotify();
                      showFeedback(
                        context,
                        w.empire.emergencyStop
                            ? 'Emergency stop engaged. Autonomous spending halted.'
                            : 'Emergency stop released.',
                        error: w.empire.emergencyStop,
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const SectionHeader('Consolidated group snapshot'),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.5,
          children: [
            KpiTile(
              label: 'Group Cash',
              value: SimMath.formatMoney(stmt.cashM),
              sub: '${stmt.subsidiaryCount} subsidiaries',
              accent: c.good,
            ),
            KpiTile(
              label: 'Monthly Net',
              value: SimMath.formatMoney(stmt.netProfitM),
              sub: stmt.periodLabel,
              accent: stmt.netProfitM >= 0 ? c.good : c.bad,
            ),
            KpiTile(
              label: 'Group IP Value',
              value: SimMath.formatMoney(ipValue),
              sub: '${IpRegistrySystem.ownedByGroup(w, w.playerCompanyId).length} assets',
              accent: c.gold,
            ),
            KpiTile(
              label: 'Divisions',
              value: '${w.empire.gameStudios.length}G · ${w.empire.socialPlatforms.length}S · ${ownedChains}C',
              sub: 'Games · Social · Cinemas',
              accent: c.ottAccent,
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (pending.isNotEmpty) ...[
          SectionHeader('Pending CEO approvals', trailing: '${pending.length} waiting'),
          for (final ap in pending.take(4)) ...[
            PanelCard(
              borderColor: c.warn.withValues(alpha: 0.65),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${ap.role.label} · ${SimMath.formatMoney(ap.costM)}', style: t.labelSmall?.copyWith(color: c.warn)),
                  const SizedBox(height: 2),
                  Text(ap.summary, style: t.titleMedium),
                  const SizedBox(height: 3),
                  Text(ap.rationale, style: t.bodySmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ActionButton(
                        label: 'Approve',
                        color: c.good,
                        onPressed: () {
                          final res = widget.controller.perform((ws) => AssistantSystem.approve(ws, ap.id));
                          showFeedback(context, res.message, error: !res.ok);
                        },
                      ),
                      ActionButton(
                        label: 'Reject',
                        outlined: true,
                        color: c.bad,
                        onPressed: () {
                          final res = widget.controller.perform((ws) => AssistantSystem.reject(ws, ap.id));
                          showFeedback(context, res.message, error: !res.ok);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
        const SectionHeader('Quick launch'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionButton(
              label: 'Assistants',
              icon: Icons.support_agent_rounded,
              outlined: true,
              onPressed: () => setState(() => _section = 1),
            ),
            ActionButton(
              label: 'Tasks+',
              icon: Icons.checklist_rounded,
              outlined: true,
              color: c.gold,
              onPressed: () => setState(() => _section = 2),
            ),
            ActionButton(
              label: 'Creative',
              icon: Icons.auto_stories_rounded,
              outlined: true,
              color: c.ottAccent,
              onPressed: () => setState(() => _section = 3),
            ),
            ActionButton(
              label: 'Game Studios',
              icon: Icons.sports_esports_rounded,
              outlined: true,
              color: c.ottAccent,
              onPressed: () => setState(() => _section = 4),
            ),
            ActionButton(
              label: 'Social Apps',
              icon: Icons.forum_rounded,
              outlined: true,
              color: c.good,
              onPressed: () => setState(() => _section = 5),
            ),
            ActionButton(
              label: 'Cinema Ops',
              icon: Icons.theaters_rounded,
              outlined: true,
              color: c.gold,
              onPressed: () => setState(() => _section = 6),
            ),
            ActionButton(
              label: 'Corporate',
              icon: Icons.account_tree_rounded,
              outlined: true,
              onPressed: () => setState(() => _section = 7),
            ),
            ActionButton(
              label: 'IP & Eras',
              icon: Icons.auto_awesome_rounded,
              outlined: true,
              color: c.gold,
              onPressed: () => setState(() => _section = 8),
            ),
            ActionButton(
              label: 'Intel & Trends',
              icon: Icons.biotech_rounded,
              outlined: true,
              onPressed: () => setState(() => _section = 9),
            ),
            ActionButton(
              label: 'Analytics',
              icon: Icons.query_stats_rounded,
              outlined: true,
              color: c.good,
              onPressed: () => setState(() => _section = 10),
            ),
          ],
        ),
        if (w.empire.reports.isNotEmpty) ...[
          const SizedBox(height: 12),
          const SectionHeader('Latest executive reports'),
          for (final rep in w.empire.reports.take(3)) ...[
            PanelCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${rep.kind.toUpperCase()} · ${rep.periodLabel}', style: t.labelSmall?.copyWith(color: c.gold)),
                  const SizedBox(height: 4),
                  for (final line in rep.lines.take(5))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text('• $line', style: t.bodySmall),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
        ],
      ],
    );
  }
}
