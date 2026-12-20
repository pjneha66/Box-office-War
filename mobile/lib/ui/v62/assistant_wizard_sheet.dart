/// Box Office War v62.0.0 — Quick Assistant Setup Wizard (8-step modal sheet).
///
/// Gives the player a simple, plain-language way to configure any business
/// (Movie Studio, OTT Platform, Game Studio, Social Platform, Cinema Chain)
/// with 4 explicit modes (OFF / Manual / Advisory / Autonomous), 8 strategy
/// presets (including Movie Studio Priority), budget caps, protected cash
/// reserve, granular permissions, and approval policy.
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

Future<void> showAssistantWizardSheet({
  required BuildContext context,
  required GameController controller,
  required AssistantRole role,
  required String entityKey,
  required String entityLabel,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => _AssistantWizardBody(
      controller: controller,
      role: role,
      entityKey: entityKey,
      entityLabel: entityLabel,
    ),
  );
}

class _AssistantWizardBody extends StatefulWidget {
  const _AssistantWizardBody({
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
  State<_AssistantWizardBody> createState() => _AssistantWizardBodyState();
}

class _AssistantWizardBodyState extends State<_AssistantWizardBody> {
  late AssistantMode _mode;
  late AssistantStrategyPreset _preset;
  late double _monthlyM;
  late double _annualM;
  late double _reserveM;
  late bool _requireApproval;
  final Set<String> _enabledPerms = {};
  final _targetValueCtrl = TextEditingController();
  String _targetMetric = '';

  @override
  void dispose() {
    _targetValueCtrl.dispose();
    super.dispose();
  }

  List<(String, String)> get _metricOptions => switch (widget.role) {
        AssistantRole.ott => const [
            ('', 'None'),
            ('subscribers_m', 'Paid Subscribers (M)'),
            ('group_cash_m', 'Group Cash (\$M)'),
          ],
        AssistantRole.gameStudio => const [
            ('', 'None'),
            ('game_revenue_annual_m', 'Annual Game Revenue (\$M)'),
            ('game_mau_m', 'Game MAU (M)'),
          ],
        AssistantRole.social => const [
            ('', 'None'),
            ('social_mau_m', 'Social MAU (M)'),
            ('social_ad_revenue_annual_m', 'Social Ad Revenue (\$M)'),
          ],
        AssistantRole.cinema => const [
            ('', 'None'),
            ('cinema_screens', 'Total Screens'),
            ('group_cash_m', 'Group Cash (\$M)'),
          ],
        _ => const [
            ('', 'None'),
            ('group_cash_m', 'Group Cash (\$M)'),
            ('reputation', 'Studio Reputation'),
          ],
      };

  List<(String, String)> get _rolePerms => switch (widget.role) {
        AssistantRole.ott => const [
            (AssistantPermission.createOriginalMovies, 'Create Original Movies'),
            (AssistantPermission.createSeries, 'Create Series'),
            (AssistantPermission.commissionContent, 'Commission Indie Films'),
            (AssistantPermission.licenseMovies, 'License Existing Movies'),
            (AssistantPermission.licenseSeries, 'License Existing Series'),
            (AssistantPermission.renewRights, 'Renew Catalog Rights'),
            (AssistantPermission.renewSeries, 'Renew Profitable Series'),
            (AssistantPermission.changeReleaseDates, 'Schedule Premieres'),
            (AssistantPermission.managePrices, 'Adjust Subscription Prices'),
            (AssistantPermission.expandMarkets, 'Launch New Markets'),
            (AssistantPermission.upgradeTech, 'Upgrade Streaming Tech'),
          ],
        AssistantRole.gameStudio => const [
            (AssistantPermission.developGames, 'Develop, QA & DLC'),
            (AssistantPermission.publishGames, 'Publishing Deals'),
            (AssistantPermission.manageMarketing, 'Market Games'),
            (AssistantPermission.upgradeTech, 'Upgrade Studio Tech'),
            (AssistantPermission.cancelProjects, 'Cancel Doomed Games'),
            (AssistantPermission.retireGames, 'Retire Unprofitable Live-Ops'),
          ],
        AssistantRole.social => const [
            (AssistantPermission.operateSocial, 'Launch & Operate Apps'),
            (AssistantPermission.manageMarketing, 'Acquisition & Creators'),
            (AssistantPermission.upgradeTech, 'Fix Capacity / Safety'),
            (AssistantPermission.expandMarkets, 'Expand to New Regions'),
          ],
        AssistantRole.cinema => const [
            (AssistantPermission.operateCinema, 'Screens, PLF & Maintenance'),
            (AssistantPermission.managePrices, 'Adjust Ticket Prices'),
          ],
        _ => const [
            (AssistantPermission.createOriginalMovies, 'Propose & Greenlight Movies'),
            (AssistantPermission.manageMarketing, 'Coordinate Campaigns'),
            (AssistantPermission.manageDebt, 'Repay Highest-APR Debt'),
            (AssistantPermission.acquireCompanies, 'Acquire Strategic Fits'),
          ],
      };

  @override
  void initState() {
    super.initState();
    final w = widget.controller.state!;
    final prof = w.empire.assistant(widget.role);
    final eff = AssistantGovernance.effectiveEntityMode(w, widget.entityKey);
    _mode = eff == 'inherit' ? prof.mode : AssistantMode.fromId(eff);
    _preset = AssistantStrategyPreset.fromId(prof.strategy);
    _monthlyM = prof.limits.monthlyLimitM.clamp(5.0, 500.0);
    _annualM = prof.limits.annualLimitM.clamp(20.0, 2000.0);
    _reserveM = prof.limits.minCashReserveM.clamp(10.0, 500.0);
    _requireApproval = prof.approvalThresholdM > 0 && prof.approvalThresholdM <= 35.0;
    for (final p in _rolePerms) {
      if (AssistantGovernance.isPermissionAllowed(w, widget.entityKey, p.$1)) {
        _enabledPerms.add(p.$1);
      }
    }
  }

  void _save() {
    final res = widget.controller.perform((ws) {
      AssistantGovernance.applyPreset(
        ws,
        role: widget.role,
        preset: _preset,
        entityKey: widget.entityKey,
        entityLabel: widget.entityLabel,
        mode: _mode,
        monthlyBudgetM: _monthlyM,
        annualBudgetM: _annualM,
        reserveCashM: _reserveM,
      );
      final prof = ws.empire.assistant(widget.role);
      prof.approvalThresholdM = _requireApproval ? 25.0 : 0.0;
      for (final p in _rolePerms) {
        AssistantGovernance.setPermission(
          ws,
          entityKey: widget.entityKey,
          permissionKey: p.$1,
          allowed: _enabledPerms.contains(p.$1),
        );
      }
      final rawTarget = double.tryParse(_targetValueCtrl.text.trim());
      if (_targetMetric.isNotEmpty && rawTarget != null && rawTarget > 0) {
        final label = _metricOptions.firstWhere((e) => e.$1 == _targetMetric, orElse: () => ('', 'Target')).$2;
        final tRes = AssistantSystem.addTask(
          ws,
          widget.role,
          name: '${widget.entityLabel}: $label ${rawTarget.toStringAsFixed(1)}',
          metricId: _targetMetric,
          targetValue: rawTarget,
          deadlineDays: 365,
          targetEntityKey: widget.entityKey,
          maxBudgetM: _annualM,
        );
        if (!tRes.ok) return tRes;
      }
      return SimResult.success(true, 'Saved assistant setup for ${widget.entityLabel}.');
    });
    if (mounted) {
      Navigator.pop(context);
      showFeedback(context, res.message, error: !res.ok);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (_, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Text('ASSISTANT SETUP WIZARD', style: t.labelSmall?.copyWith(color: c.gold)),
          const SizedBox(height: 2),
          Text(widget.entityLabel, style: t.headlineSmall),
          const SizedBox(height: 12),
          Text('1. Management Mode', style: t.titleMedium),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final m in AssistantMode.values)
                ChoiceChip(
                  selected: _mode == m,
                  label: Text(m.label),
                  onSelected: (_) => setState(() => _mode = m),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text('2. Strategy Preset', style: t.titleMedium),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final pr in AssistantStrategyPreset.values)
                ChoiceChip(
                  selected: _preset == pr,
                  label: Text(pr.label),
                  onSelected: (_) => setState(() => _preset = pr),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text('3. Monthly Limit: ${SimMath.formatMoney(_monthlyM)}', style: t.bodyMedium),
          Slider(
            min: 5.0,
            max: 500.0,
            divisions: 99,
            value: _monthlyM,
            onChanged: (v) => setState(() => _monthlyM = SimMath.round1(v)),
          ),
          Text('4. Annual Limit: ${SimMath.formatMoney(_annualM)}', style: t.bodyMedium),
          Slider(
            min: 20.0,
            max: 2000.0,
            divisions: 99,
            value: _annualM,
            onChanged: (v) => setState(() => _annualM = SimMath.round1(v)),
          ),
          Text('5. Protected Cash Reserve: ${SimMath.formatMoney(_reserveM)}', style: t.bodyMedium),
          Slider(
            min: 10.0,
            max: 500.0,
            divisions: 49,
            value: _reserveM,
            onChanged: (v) => setState(() => _reserveM = SimMath.round1(v)),
          ),
          const SizedBox(height: 8),
          Text('6. Permitted Actions', style: t.titleMedium),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final p in _rolePerms)
                FilterChip(
                  selected: _enabledPerms.contains(p.$1),
                  label: Text(p.$2),
                  onSelected: (sel) => setState(() {
                    if (sel) {
                      _enabledPerms.add(p.$1);
                    } else {
                      _enabledPerms.remove(p.$1);
                    }
                  }),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text('7. Approval Policy', style: t.titleMedium),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Require CEO Approval Over \$25M'),
            subtitle: const Text('Large bets reserve funds and pause for your sign-off.'),
            value: _requireApproval,
            onChanged: (v) => setState(() => _requireApproval = v),
          ),
          const SizedBox(height: 8),
          Text('8. Growth Target (Optional)', style: t.titleMedium),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: DropdownButtonFormField<String>(
                  key: ValueKey('tm_$_targetMetric'),
                  isExpanded: true,
                  initialValue: _metricOptions.any((e) => e.$1 == _targetMetric) ? _targetMetric : '',
                  decoration: const InputDecoration(labelText: 'Metric'),
                  items: [
                    for (final m in _metricOptions)
                      DropdownMenuItem(value: m.$1, child: Text(m.$2, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) => setState(() => _targetMetric = v ?? ''),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _targetValueCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Target'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ActionButton(
              label: 'Save Assistant Configuration',
              icon: Icons.check_circle_outline_rounded,
              color: c.gold,
              onPressed: _save,
            ),
          ),
        ],
      ),
    );
  }
}
