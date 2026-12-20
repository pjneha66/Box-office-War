/// Box Office War v62.0.0 — Embedded Per-Business Assistant Panel.
///
/// Renders directly inside OTT's simplified `Assistant` tab (and anywhere
/// an individual business needs clear status, 4-mode toggle, inactivity reason,
/// researched proposals, Movie Studio Priority preset, granular permissions,
/// and honest outcome evaluations).
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'assistant_wizard_sheet.dart';

class BusinessAssistantPanel extends StatelessWidget {
  const BusinessAssistantPanel({
    super.key,
    required this.controller,
    required this.role,
    required this.entityKey,
    required this.entityLabel,
  });

  final GameController controller;
  final AssistantRole role;
  final String entityKey;
  final String entityLabel;

  @override
  Widget build(BuildContext context) {
    final w = controller.state!;
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final prof = w.empire.assistant(role);
    final effMode = AssistantGovernance.effectiveEntityMode(w, entityKey);
    final reason = w.v62.inactivityReasonByRole[role.id] ?? 'Waiting for next planning cycle.';
    final proposals = w.v62.proposals
        .where((p) => p.entityKey == entityKey || p.roleId == role.id)
        .take(5)
        .toList();
    final recentDecisions = prof.decisions.take(6).toList();
    final pendingApprovals = w.empire.pendingApprovals.where((a) => a.role == role).toList();
    final reports = w.empire.reports.take(8).toList();
    final platId = role == AssistantRole.ott && entityKey.startsWith('ott:')
        ? (int.tryParse(entityKey.substring(4)) ?? 0)
        : 0;
    final altEval = platId > 0
        ? w.v70.alternativeEvals.where((e) => e.platformId == platId).firstOrNull
        : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        PanelCard(
          borderColor: w.empire.emergencyStop
              ? c.bad
              : (effMode == 'autonomous' ? c.good.withValues(alpha: 0.65) : c.line),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ASSISTANT CONTROL', style: t.labelSmall?.copyWith(color: c.gold)),
                        Text(entityLabel, style: t.titleLarge),
                      ],
                    ),
                  ),
                  ActionButton(
                    label: 'Quick Setup',
                    icon: Icons.tune_rounded,
                    outlined: true,
                    color: c.gold,
                    onPressed: () => showAssistantWizardSheet(
                      context: context,
                      controller: controller,
                      role: role,
                      entityKey: entityKey,
                      entityLabel: entityLabel,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final m in AssistantMode.values)
                    ChoiceChip(
                      selected: effMode == m.id || (effMode == 'inherit' && prof.mode == m),
                      label: Text(m.label),
                      onSelected: (_) {
                        controller.perform((ws) {
                          AssistantGovernance.setEntityMode(
                            ws,
                            entityKey: entityKey,
                            label: entityLabel,
                            mode: m.id,
                          );
                          if (m == AssistantMode.autonomous || m == AssistantMode.advisory) {
                            AssistantSystem.configure(ws, role, enabled: true, mode: m);
                          }
                          return SimResult.success(true, '$entityLabel set to ${m.label}.');
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text('Status: $reason', style: t.bodySmall?.copyWith(color: c.muted)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  StatChip(label: 'Annual Cap', value: SimMath.formatMoney(prof.limits.annualLimitM)),
                  StatChip(label: 'Reserve', value: SimMath.formatMoney(prof.limits.minCashReserveM)),
                  StatChip(label: 'Spent Yr', value: SimMath.formatMoney(prof.spentYearM)),
                ],
              ),
              const SizedBox(height: 8),
              ActionButton(
                label: w.v62.protections.movieStudioPriority
                    ? 'Movie Studio Priority Active'
                    : 'Enable Movie Studio Priority Preset',
                outlined: !w.v62.protections.movieStudioPriority,
                color: c.gold,
                icon: Icons.shield_outlined,
                onPressed: () {
                  final res = controller.perform((ws) => AssistantGovernance.applyPreset(
                        ws,
                        role: role,
                        preset: AssistantStrategyPreset.movieStudioPriority,
                        entityKey: entityKey,
                        entityLabel: entityLabel,
                      ));
                  showFeedback(context, res.message, error: !res.ok);
                },
              ),
            ],
          ),
        ),
        if (platId > 0) ...[
          const SizedBox(height: 10),
          PanelCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Structured Directive (Assistant 3.0)', style: t.titleMedium),
                const SizedBox(height: 4),
                Text(
                  w.v70.activeDirectivesByPlatform[entityKey]?.isNotEmpty == true
                      ? 'Active: "${w.v70.activeDirectivesByPlatform[entityKey]}"'
                      : 'Examples: "Grow to 10M subscribers in 2 years under \$100M annually" or "Focus on theatrical movies".',
                  style: t.bodySmall?.copyWith(color: c.muted),
                ),
                const SizedBox(height: 8),
                ActionButton(
                  label: 'Enter Directive',
                  icon: Icons.edit_note_rounded,
                  outlined: true,
                  color: c.ottAccent,
                  onPressed: () async {
                    final ctrl = TextEditingController();
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Assign Streaming Directive'),
                        content: TextField(
                          controller: ctrl,
                          maxLines: 3,
                          decoration: const InputDecoration(hintText: 'Do not produce original movies. Only acquire content and create series.'),
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                          ActionButton(label: 'Apply', onPressed: () => Navigator.pop(ctx, true)),
                        ],
                      ),
                    );
                    if (ok == true && context.mounted) {
                      final r = controller.perform((ws) => StreamingEmpireSystem.applyNaturalDirective(
                            ws,
                            platformId: platId,
                            directiveText: ctrl.text,
                          ));
                      showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                    }
                    ctrl.dispose();
                  },
                ),
              ],
            ),
          ),
        ],
        if (altEval != null) ...[
          const SizedBox(height: 10),
          PanelCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('3-Alternative Strategic Comparison', style: t.titleMedium),
                Text('Problem: ${altEval.problem}', style: t.bodySmall?.copyWith(color: c.gold)),
                const SizedBox(height: 4),
                for (final opt in altEval.options) Text('• $opt', style: t.bodySmall),
                const SizedBox(height: 4),
                Text('Choice: ${altEval.chosenLabel}', style: t.labelMedium?.copyWith(color: c.good)),
              ],
            ),
          ),
        ],
        if (pendingApprovals.isNotEmpty) ...[
          const SizedBox(height: 10),
          SectionHeader('Pending approvals', trailing: '${pendingApprovals.length}'),
          for (final ap in pendingApprovals) ...[
            PanelCard(
              borderColor: c.warn,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ap.summary, style: t.titleMedium),
                  Text(
                    'Immediate ${SimMath.formatMoney(ap.costM)} · Committed ${SimMath.formatMoney(ap.commitmentM)} · Max ${SimMath.formatMoney(ap.maxAuthorizedCostM)}',
                    style: t.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      ActionButton(
                        label: 'Approve',
                        color: c.good,
                        onPressed: () {
                          final r = controller.perform((ws) => AssistantSystem.approve(ws, ap.id));
                          showFeedback(context, r.message, error: !r.ok);
                        },
                      ),
                      ActionButton(
                        label: 'Reject',
                        outlined: true,
                        color: c.bad,
                        onPressed: () {
                          final r = controller.perform((ws) => AssistantSystem.reject(ws, ap.id));
                          showFeedback(context, r.message, error: !r.ok);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
        ],
        if (proposals.isNotEmpty) ...[
          const SizedBox(height: 10),
          SectionHeader('Researched production proposals', trailing: '${proposals.length}'),
          for (final pr in proposals) ...[
            PanelCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(pr.title, style: t.titleMedium)),
                      Text(pr.status.toUpperCase(), style: t.labelSmall?.copyWith(color: c.gold)),
                    ],
                  ),
                  Text(pr.synopsis, style: t.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text(
                    '${pr.genreId.toUpperCase()} · ${pr.language} · Script Q${pr.scriptQuality.round()} · Crew ${pr.crewIds.length} · Cast ${pr.castTalentIds.length} · ${SimMath.formatMoney(pr.budgetM)}',
                    style: t.bodySmall?.copyWith(color: c.ottAccent),
                  ),
                  Text(
                    'Range: ${SimMath.formatMoney(pr.expectedDownsideM)} / ${SimMath.formatMoney(pr.expectedBaseM)} / ${SimMath.formatMoney(pr.expectedUpsideM)}',
                    style: t.bodySmall,
                  ),
                  if (pr.status == 'proposed') ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ActionButton(
                          label: 'Edit',
                          outlined: true,
                          color: c.gold,
                          icon: Icons.edit_outlined,
                          onPressed: () => _openEditProposalDialog(context, pr),
                        ),
                        ActionButton(
                          label: 'Greenlight Proposal',
                          color: c.good,
                          onPressed: () {
                            final r = controller.perform((ws) => AssistantGovernance.executeProposal(ws, pr.id));
                            showFeedback(context, r.message, error: !r.ok);
                          },
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
        ],
        const SizedBox(height: 10),
        SectionHeader('Recent decisions & honest outcomes', trailing: '${recentDecisions.length}'),
        if (recentDecisions.isEmpty)
          PanelCard(child: Text('No decisions recorded yet. Enable Advisory or Autonomous above.', style: t.bodySmall))
        else
          for (final d in recentDecisions) ...[
            PanelCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(d.summary, style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700))),
                      Text(d.outcomeStatus.replaceAll('_', ' ').toUpperCase(), style: t.labelSmall?.copyWith(color: c.ottAccent)),
                    ],
                  ),
                  Text(
                    'Day ${d.day} · Spend ${SimMath.formatMoney(d.actualCostM)}'
                    '${d.outcomeNote.isNotEmpty ? ' · ${d.outcomeNote}' : ''}',
                    style: t.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
        if (reports.isNotEmpty) ...[
          const SizedBox(height: 6),
          PanelCard(
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('Periodic Reports (${reports.length})', style: t.titleMedium),
              subtitle: Text('Weekly, monthly, quarterly & annual summaries', style: t.bodySmall),
              children: [
                for (final rep in reports) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${rep.kind.toUpperCase()} · ${rep.periodLabel}',
                          style: t.labelSmall?.copyWith(color: c.gold),
                        ),
                        for (final line in rep.lines.take(4))
                          Text('• $line', style: t.bodySmall),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _openEditProposalDialog(BuildContext context, ContentProposal pr) async {
    final titleCtrl = TextEditingController(text: pr.title);
    final synCtrl = TextEditingController(text: pr.synopsis);
    final langCtrl = TextEditingController(text: pr.language);
    final budgetCtrl = TextEditingController(text: pr.budgetM.toStringAsFixed(1));
    var genreId = pr.genreId;
    final genres = ContentData.genres.map((g) => g.id).toList();
    if (!genres.contains(genreId)) genreId = genres.first;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Edit Production Proposal'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Title')),
                const SizedBox(height: 8),
                TextField(
                  controller: synCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Synopsis'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  key: ValueKey('pg_$genreId'),
                  isExpanded: true,
                  initialValue: genreId,
                  decoration: const InputDecoration(labelText: 'Genre'),
                  items: [
                    for (final g in ContentData.genres)
                      DropdownMenuItem(value: g.id, child: Text(g.name)),
                  ],
                  onChanged: (v) => setS(() => genreId = v ?? genreId),
                ),
                const SizedBox(height: 8),
                TextField(controller: langCtrl, decoration: const InputDecoration(labelText: 'Language')),
                const SizedBox(height: 8),
                TextField(
                  controller: budgetCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Budget (\$M)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ActionButton(label: 'Save & Re-Forecast', onPressed: () => Navigator.pop(ctx, true)),
          ],
        ),
      ),
    );
    if (saved == true && context.mounted) {
      final parsedBudget = double.tryParse(budgetCtrl.text.trim());
      final res = controller.perform((ws) => AssistantGovernance.updateProposal(
            ws,
            pr.id,
            title: titleCtrl.text,
            synopsis: synCtrl.text,
            genreId: genreId,
            language: langCtrl.text,
            budgetM: parsedBudget,
          ));
      showFeedback(context, res.ok ? res.message : res.error, error: !res.ok);
    }
    titleCtrl.dispose();
    synCtrl.dispose();
    langCtrl.dispose();
    budgetCtrl.dispose();
  }
}
