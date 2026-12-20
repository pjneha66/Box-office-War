/// v60 Autonomous Executive Assistants Control Desk.
///
/// Full controls for all 8 roles: enable/disable, Manual/Advisory/Autonomous,
/// primary & secondary objectives, custom task translation + presets,
/// spending limits, approval policy toggles, restrictions, goal progress,
/// pending approval queue, and recent decision log.
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class AssistantsView extends StatefulWidget {
  const AssistantsView({super.key, required this.controller});
  final GameController controller;

  @override
  State<AssistantsView> createState() => _AssistantsViewState();
}

class _AssistantsViewState extends State<AssistantsView> {
  AssistantRole _selected = AssistantRole.movieStudio;

  @override
  Widget build(BuildContext context) {
    final w = widget.controller.state!;
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final prof = w.empire.assistant(_selected);
    final progress = AssistantSystem.objectiveProgress(w, prof);
    final presets = AssistantSystem.presetsFor(_selected);
    final pendingForRole = w.empire.pendingApprovals.where((a) => a.role == _selected).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        // Role selector rail
        SizedBox(
          height: 46,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: AssistantRole.values.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (_, i) {
              final r = AssistantRole.values[i];
              final rp = w.empire.assistant(r);
              final active = r == _selected;
              return ChoiceChip(
                selected: active,
                label: Text(
                  '${r.label.replaceAll(' Assistant', '').replaceAll(' Executive', '')}'
                  '${rp.enabled ? (rp.isAutonomous ? ' • AUTO' : ' • ADV') : ''}',
                  overflow: TextOverflow.ellipsis,
                ),
                onSelected: (_) => setState(() => _selected = r),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        // Master toggle & mode
        PanelCard(
          borderColor: prof.isAutonomous
              ? c.good.withValues(alpha: 0.7)
              : (prof.enabled ? c.ottAccent.withValues(alpha: 0.6) : c.line),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(prof.role.label, style: t.titleMedium),
                subtitle: Text(
                  w.empire.emergencyStop
                      ? 'Halted by global Emergency Stop'
                      : (prof.enabled
                          ? 'Mode: ${prof.mode.label} · Lifetime spend ${SimMath.formatMoney(prof.lifetimeSpentM)}'
                          : 'OFF — manual player control only'),
                  style: t.bodySmall,
                ),
                value: prof.enabled,
                onChanged: (v) {
                  AssistantSystem.setEnabled(w, _selected, v);
                  widget.controller.persistAndNotify();
                  showFeedback(
                    context,
                    v ? '${prof.role.label} enabled (${prof.mode.label}).' : '${prof.role.label} disabled.',
                  );
                },
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final m in AssistantMode.values)
                    ChoiceChip(
                      selected: prof.mode == m,
                      label: Text(m.label),
                      onSelected: (_) {
                        final res = widget.controller.perform(
                          (ws) => AssistantSystem.configure(
                            ws,
                            _selected,
                            mode: m,
                            enabled: m != AssistantMode.manual && m != AssistantMode.off,
                          ),
                        );
                        showFeedback(context, res.message, error: !res.ok);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  StatChip(label: 'Today', value: '${SimMath.formatMoney(prof.spentTodayM)} / ${SimMath.formatMoney(prof.limits.dailyLimitM)}'),
                  StatChip(label: 'Month', value: '${SimMath.formatMoney(prof.spentMonthM)} / ${SimMath.formatMoney(prof.limits.monthlyLimitM)}'),
                  StatChip(label: 'Exec', value: '${prof.executedCount}'),
                  StatChip(label: 'Blocked', value: '${prof.blockedCount}'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Objectives & Custom Task
        const SectionHeader('Objectives & custom task'),
        PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<AssistantObjective>(
                value: prof.primaryObjective,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Primary Objective'),
                items: [
                  for (final o in AssistantObjective.values)
                    DropdownMenuItem(value: o, child: Text(o.label, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  widget.controller.perform(
                    (ws) => AssistantSystem.configure(ws, _selected, primaryObjective: v),
                  );
                },
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<AssistantObjective>(
                value: prof.secondaryObjective,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Secondary Objective'),
                items: [
                  for (final o in AssistantObjective.values)
                    DropdownMenuItem(value: o, child: Text(o.label, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  widget.controller.perform(
                    (ws) => AssistantSystem.configure(ws, _selected, secondaryObjective: v),
                  );
                },
              ),
              const SizedBox(height: 10),
              if (prof.customTask.isNotEmpty) ...[
                Text('Active task: "${prof.customTask}"', style: t.bodySmall?.copyWith(color: c.gold)),
                const SizedBox(height: 6),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionButton(
                    label: 'Set Custom Task',
                    icon: Icons.edit_note_rounded,
                    onPressed: () => _openTaskDialog(context, prof),
                  ),
                  ActionButton(
                    label: 'Spending Limits',
                    icon: Icons.tune_rounded,
                    outlined: true,
                    onPressed: () => _openLimitsDialog(context, prof),
                  ),
                ],
              ),
              if (presets.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text('Quick presets:', style: t.labelSmall?.copyWith(color: c.muted)),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final pr in presets)
                      ActionChip(
                        label: Text(pr['label'] ?? '', overflow: TextOverflow.ellipsis),
                        onPressed: () {
                          final res = widget.controller.perform(
                            (ws) => AssistantSystem.setPresetTask(ws, _selected, pr['id'] ?? ''),
                          );
                          showFeedback(context, res.message, error: !res.ok);
                        },
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (progress.isNotEmpty) ...[
          const SizedBox(height: 10),
          const SectionHeader('Goal progress'),
          for (final g in progress) ...[
            PanelCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(g.label, style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700))),
                      const SizedBox(width: 8),
                      Text(
                        g.onTrack ? 'ON TRACK' : 'AT RISK',
                        style: t.labelSmall?.copyWith(color: g.onTrack ? c.good : c.warn),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: g.progress.clamp(0.0, 1.0),
                      minHeight: 6,
                      backgroundColor: c.surfaceAlt,
                      color: g.onTrack ? c.good : c.warn,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Current: ${g.currentValue.toStringAsFixed(1)}${g.unit} / Target: ${g.targetValue.toStringAsFixed(1)}${g.unit}',
                    style: t.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
        ],
        const SizedBox(height: 10),
        const SectionHeader('Restrictions & approval gates'),
        PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final rid in AssistantSystem.restrictionIds)
                    FilterChip(
                      selected: prof.restrictions.contains(rid),
                      label: Text(rid.replaceAll('_', ' ')),
                      onSelected: (sel) {
                        final next = Set<String>.of(prof.restrictions);
                        if (sel) {
                          next.add(rid);
                        } else {
                          next.remove(rid);
                        }
                        widget.controller.perform(
                          (ws) => AssistantSystem.configure(ws, _selected, restrictions: next),
                        );
                      },
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text('Approval Threshold: ${SimMath.formatMoney(prof.approvalThresholdM)}', style: t.bodySmall),
              Slider(
                min: 0,
                max: 250,
                divisions: 25,
                value: prof.approvalThresholdM.clamp(0, 250),
                onChanged: (v) {
                  prof.approvalThresholdM = SimMath.round2(v);
                  widget.controller.notifyUiOnly();
                },
                onChangeEnd: (v) {
                  widget.controller.perform(
                    (ws) => AssistantSystem.configure(ws, _selected, approvalThresholdM: v),
                  );
                },
              ),
            ],
          ),
        ),
        if (pendingForRole.isNotEmpty) ...[
          const SizedBox(height: 10),
          const SectionHeader('Role approval queue'),
          for (final ap in pendingForRole) ...[
            PanelCard(
              borderColor: c.warn,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ap.summary, style: t.titleMedium),
                  const SizedBox(height: 2),
                  Text('${SimMath.formatMoney(ap.costM)} · ${ap.rationale}', style: t.bodySmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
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
            const SizedBox(height: 6),
          ],
        ],
        const SizedBox(height: 10),
        SectionHeader('Decision log', trailing: '${prof.decisions.length} recorded'),
        if (prof.decisions.isEmpty)
          PanelCard(child: Text('No decisions recorded yet for ${prof.role.label}.', style: t.bodySmall))
        else
          for (final d in prof.decisions.reversed.take(15)) ...[
            PanelCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(d.summary, style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700))),
                      const SizedBox(width: 6),
                      Text(d.status.label, style: t.labelSmall?.copyWith(color: _statusColor(c, d.status))),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text('Day ${d.day} · Est cost ${SimMath.formatMoney(d.expectedCostM)} · ${d.rationale}', style: t.bodySmall),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
      ],
    );
  }

  Color _statusColor(BowColors c, AssistantActionStatus s) => switch (s) {
        AssistantActionStatus.executed || AssistantActionStatus.approved => c.good,
        AssistantActionStatus.pendingApproval => c.warn,
        AssistantActionStatus.blocked || AssistantActionStatus.failed || AssistantActionStatus.rejected => c.bad,
        _ => c.ottAccent,
      };

  Future<void> _openTaskDialog(BuildContext context, AssistantProfile prof) async {
    final ctrl = TextEditingController(text: prof.customTask);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${prof.role.label} Task'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'e.g. Grow annual game revenue by 20% and keep spending under \$60M per year.',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ActionButton(label: 'Apply Task', onPressed: () => Navigator.pop(ctx, true)),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      final res = widget.controller.perform(
        (ws) => AssistantSystem.setCustomTask(ws, _selected, ctrl.text),
      );
      showFeedback(context, res.message, error: !res.ok);
    }
    ctrl.dispose();
  }

  Future<void> _openLimitsDialog(BuildContext context, AssistantProfile prof) async {
    final l = prof.limits;
    final daily = TextEditingController(text: l.dailyLimitM.toStringAsFixed(0));
    final monthly = TextEditingController(text: l.monthlyLimitM.toStringAsFixed(0));
    final reserve = TextEditingController(text: l.minCashReserveM.toStringAsFixed(0));
    final maxTx = TextEditingController(text: l.maxTransactionM.toStringAsFixed(0));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Spending Limits (\$M)'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: daily, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Daily Limit (\$M)')),
              TextField(controller: monthly, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Monthly Limit (\$M)')),
              TextField(controller: maxTx, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Max Single Transaction (\$M)')),
              TextField(controller: reserve, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Min Cash Reserve (\$M)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ActionButton(label: 'Save Limits', onPressed: () => Navigator.pop(ctx, true)),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      final next = AssistantLimits(
        dailyLimitM: double.tryParse(daily.text) ?? l.dailyLimitM,
        weeklyLimitM: l.weeklyLimitM,
        monthlyLimitM: double.tryParse(monthly.text) ?? l.monthlyLimitM,
        annualLimitM: l.annualLimitM,
        maxTransactionM: double.tryParse(maxTx.text) ?? l.maxTransactionM,
        minCashReserveM: double.tryParse(reserve.text) ?? l.minCashReserveM,
        maxProjectBudgetM: l.maxProjectBudgetM,
        maxAuthorizedDebtM: l.maxAuthorizedDebtM,
        maxActiveProjects: l.maxActiveProjects,
        riskTolerance: l.riskTolerance,
      );
      final res = widget.controller.perform(
        (ws) => AssistantSystem.updateLimits(ws, _selected, next),
      );
      showFeedback(context, res.message, error: !res.ok);
    }
    daily.dispose();
    monthly.dispose();
    reserve.dispose();
    maxTx.dispose();
  }
}
