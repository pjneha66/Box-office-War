/// Tab 5: Company — Consolidated Balance Sheet, separate Movie & OTT P&L,
/// 12-week cashflow forecast, Debt/Bonds/IPO/Dividends/Buybacks, Cinema Chains,
/// Optional Expansions (progressively unlocked), Awards, Theme/Motion, and
/// Saves (6 slots + export/import v50 / v49 / v48.4).
library;

import 'dart:convert';
import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class CompanyTab extends StatefulWidget {
  const CompanyTab({super.key, required this.controller});
  final GameController controller;

  @override
  State<CompanyTab> createState() => _CompanyTabState();
}

class _CompanyTabState extends State<CompanyTab> {
  int _sub = 0; // 0=Finance, 1=Expansions, 2=Awards, 3=Saves, 4=Settings
  String _statementPeriod = 'monthly'; // weekly, monthly, quarterly, annual

  @override
  Widget build(BuildContext context) {
    final w = widget.controller.state!;
    return Column(
      children: [
        const SizedBox(height: 6),
        SubTabRail(
          labels: const ['Finance', 'Expansions', 'Awards', 'Saves', 'Guide', 'Settings'],
          selectedIndex: _sub,
          onSelected: (i) => setState(() => _sub = i),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: switch (_sub) {
            1 => _buildExpansions(context, w),
            2 => _buildAwards(context, w),
            3 => _buildSaves(context, w),
            4 => _buildFieldGuide(context),
            5 => _buildSettings(context, w),
            _ => _buildFinance(context, w),
          },
        ),
      ],
    );
  }

  Widget _buildFinance(BuildContext context, WorldState w) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final pc = w.playerCompany;
    final bs = pc.balanceSheet();
    final ev = FinanceRules.companyValuationM(company: pc, ownedPlatforms: w.platformsOwnedBy(pc.id));
    final forecast = FinanceSystem.cashflowForecast12Weeks(w, pc.id);

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.9,
          children: [
            KpiTile(label: 'Enterprise Value', value: SimMath.formatMoney(ev), sub: 'Credit ${pc.creditRating}', valueColor: c.gold),
            KpiTile(label: 'Equity', value: SimMath.formatMoney(bs.equityM), sub: 'Assets ${SimMath.formatMoney(bs.totalAssetsM)}'),
            KpiTile(label: 'Loans + Bonds', value: SimMath.formatMoney(bs.totalDebtM), sub: 'Limit ${SimMath.formatMoney(pc.creditLimitM)}'),
            KpiTile(label: 'Commitments', value: SimMath.formatMoney(bs.contractCommitmentsM), sub: 'AR ${SimMath.formatMoney(bs.accountsReceivableM)}'),
          ],
        ),
        const SizedBox(height: 10),
        const SectionHeader('12-week cashflow forecast'),
        MiniLineChart(values: forecast, color: c.good, height: 84),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionButton(
              label: 'Borrow \$25M',
              outlined: true,
              onPressed: () {
                final r = widget.controller.perform((st) => FinanceSystem.takeLoan(st, companyId: pc.id, amountM: 25));
                showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
              },
            ),
            ActionButton(
              label: 'Repay \$20M',
              outlined: true,
              onPressed: () {
                final r = widget.controller.perform((st) => FinanceSystem.repayLoan(st, companyId: pc.id, amountM: 20));
                showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
              },
            ),
            ActionButton(
              label: 'Issue \$50M Bond',
              outlined: true,
              onPressed: () {
                final r = widget.controller.perform((st) => FinanceSystem.issueBond(st, companyId: pc.id, faceValueM: 50));
                showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
              },
            ),
            ActionButton(
              label: 'Investor Equity (\$40M)',
              outlined: true,
              onPressed: () {
                final r = widget.controller.perform((st) => FinanceSystem.raisePrivateInvestorRound(st, pc.id, 40));
                showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
              },
            ),
            if (!pc.equity.isPublic)
              ActionButton(
                label: 'Execute IPO',
                color: c.gold,
                onPressed: () {
                  final r = widget.controller.perform((st) => FinanceSystem.executeIpo(st, companyId: pc.id));
                  showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                },
              )
            else ...[
              ActionButton(
                label: 'Buyback \$10M',
                outlined: true,
                onPressed: () {
                  final r = widget.controller.perform((st) => FinanceSystem.buybackShares(st, pc.id, 10));
                  showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                },
              ),
              ActionButton(
                label: 'Dividend \$5M',
                outlined: true,
                onPressed: () {
                  final r = widget.controller.perform((st) => FinanceSystem.payDividend(st, pc.id, 5));
                  showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                },
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        const SectionHeader('Financial statements (Movie vs OTT vs Corporate)'),
        SubTabRail(
          labels: const ['Weekly', 'Monthly', 'Quarterly', 'Annual'],
          selectedIndex: switch (_statementPeriod) { 'weekly' => 0, 'quarterly' => 2, 'annual' => 3, _ => 1 },
          onSelected: (i) => setState(() => _statementPeriod = const ['weekly', 'monthly', 'quarterly', 'annual'][i]),
        ),
        const SizedBox(height: 8),
        for (final snap in switch (_statementPeriod) {
          'weekly' => pc.ledger.weeklyHistory.reversed.take(8),
          'quarterly' => pc.ledger.quarterlyHistory.reversed.take(8),
          'annual' => pc.ledger.annualHistory.reversed.take(8),
          _ => pc.ledger.monthlyHistory.reversed.take(8),
        }) ...[
          PanelCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(snap.periodLabel, style: t.titleMedium),
                      Text(
                        'Movies ${SimMath.formatMoney(snap.movieOperatingNet)} · OTT ${SimMath.formatMoney(snap.ottOperatingNet)} · Corp ${SimMath.formatMoney(snap.corporateOperatingNet)}',
                        style: t.bodySmall,
                      ),
                    ],
                  ),
                ),
                Text(
                  SimMath.formatMoney(snap.operatingProfit),
                  style: t.titleMedium?.copyWith(color: snap.operatingProfit >= 0 ? c.good : c.bad),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
        ],
      ],
    );
  }

  Widget _buildExpansions(BuildContext context, WorldState w) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final pc = w.playerCompany;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        const SizedBox(height: 12),
        const SectionHeader('Cinema chains (M&A)'),
        for (final ch in w.cinemaChains) ...[
          PanelCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ch.name, style: t.titleMedium),
                      Text('${ch.screens} screens · ${ch.plfScreens} PLF · ${MarketsData.byId(ch.marketId).shortName}', style: t.bodySmall),
                    ],
                  ),
                ),
                if (ch.ownerCompanyId.isEmpty)
                  ActionButton(
                    label: 'Buy ${SimMath.formatMoney(ch.valuationM)}',
                    outlined: true,
                    onPressed: () {
                      final r = widget.controller.perform((st) => MaSystem.acquireCinemaChain(
                            st,
                            buyerCompanyId: st.playerCompanyId,
                            chainId: ch.id,
                          ));
                      showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                    },
                  )
                else
                  Text(ch.ownerCompanyId == pc.id ? 'OWNED' : 'TAKEN', style: t.labelSmall?.copyWith(color: c.good)),
              ],
            ),
          ),
          const SizedBox(height: 6),
        ],
        const SizedBox(height: 12),
        const SectionHeader('Optional secondary businesses'),
        for (final entry in TalentAwardsEventsSystem.expansionSpecs.entries) ...[
          Builder(builder: (_) {
            final lvl = pc.expansions[entry.key.id] ?? 0;
            final cost = SimMath.round2(entry.value.baseCost * SimMath.powSafe(1.55, lvl));
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: PanelCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${entry.key.label} (L$lvl/5)', style: t.titleMedium),
                          Text('Unlock rep ${entry.value.unlockRep.round()} · Est +${SimMath.formatMoney(entry.value.weeklyRev - entry.value.weeklyExp)}/wk', style: t.bodySmall),
                        ],
                      ),
                    ),
                    ActionButton(
                      label: lvl >= 5 ? 'Maxed' : SimMath.formatMoney(cost),
                      color: c.gold,
                      onPressed: lvl >= 5
                          ? null
                          : () {
                              final r = widget.controller.perform((st) => TalentAwardsEventsSystem.upgradeExpansion(st, entry.key));
                              showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                            },
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildAwards(BuildContext context, WorldState w) {
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        const SectionHeader('Awards history'),
        if (w.awardsHistory.isEmpty)
          PanelCard(child: Text('Awards resolve automatically every year-end across Film, TV, Critics, Regional, and Audience shows.', style: t.bodySmall))
        else
          for (final a in w.awardsHistory.take(30)) ...[
            PanelCard(
              child: Text('${a.year} · ${a.showName} — ${a.category}: "${a.winnerTitle}"', style: t.bodyMedium),
            ),
            const SizedBox(height: 6),
          ],
      ],
    );
  }

  Widget _buildSaves(BuildContext context, WorldState w) {
    final t = Theme.of(context).textTheme;
    final vh = widget.controller.vaultHealth;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        if (vh.isNotEmpty) ...[
          PanelCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('NATIVE VAULT (SHA-256)', style: t.labelSmall),
                      Text('Saves: ${vh['saves'] ?? 0} · Backups: ${vh['backups'] ?? 0} · Corrupt: ${vh['corrupt'] ?? 0}', style: t.bodySmall),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh vault health',
                  onPressed: widget.controller.refreshVaultHealth,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionButton(
              label: 'Copy Export Code',
              icon: Icons.copy,
              onPressed: () {
                final code = widget.controller.exportCurrentSave();
                Clipboard.setData(ClipboardData(text: code));
                showFeedback(context, 'Export code copied (${code.length} chars).');
              },
            ),
            ActionButton(
              label: 'Import Save / Legacy',
              icon: Icons.file_upload_outlined,
              outlined: true,
              onPressed: () async {
                final ctrl = TextEditingController();
                final err = await showDialog<String>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Import Save (v50 / v49 / v48.4)'),
                    content: TextField(controller: ctrl, maxLines: 5, decoration: const InputDecoration(hintText: 'Paste JSON or export code')),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, null), child: const Text('Cancel')),
                      ActionButton(
                        label: 'Import',
                        onPressed: () async {
                          final r = await widget.controller.importSaveOrLegacy(ctrl.text);
                          if (ctx.mounted) Navigator.pop(ctx, r);
                        },
                      ),
                    ],
                  ),
                );
                ctrl.dispose();
                if (!context.mounted || err == null) return;
                showFeedback(context, err.isEmpty ? 'Save imported cleanly.' : err, error: err.isNotEmpty);
              },
            ),
            ActionButton(
              label: 'Import Custom DB JSON',
              icon: Icons.dataset_outlined,
              outlined: true,
              onPressed: () async {
                final ctrl = TextEditingController();
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Custom Database Pack'),
                    content: TextField(
                      controller: ctrl,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        hintText: '{"companies":[...],"talentNames":[...],"movieTitles":[...]}',
                      ),
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                      ActionButton(
                        label: 'Load',
                        onPressed: () {
                          try {
                            final raw = jsonDecode(ctrl.text);
                            if (raw is Map<String, dynamic>) {
                              w.importCustomDatabase(raw);
                              Navigator.pop(ctx, true);
                            } else {
                              Navigator.pop(ctx, false);
                            }
                          } catch (_) {
                            Navigator.pop(ctx, false);
                          }
                        },
                      ),
                    ],
                  ),
                );
                ctrl.dispose();
                if (context.mounted && ok != null) {
                  showFeedback(context, ok ? 'Custom names imported offline.' : 'Invalid JSON pack.', error: !ok);
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        const SectionHeader('Manual career slots'),
        for (final s in widget.controller.slots) ...[
          PanelCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Slot ${s.slot}${s.exists ? ' · ${s.companyName}' : ' · Empty'}', style: t.titleMedium),
                      if (s.exists) Text('${s.dateLabel} · ${SimMath.formatMoney(s.cashM)}', style: t.bodySmall),
                    ],
                  ),
                ),
                ActionButton(label: 'Save', outlined: true, onPressed: () => widget.controller.saveSlot(s.slot)),
                if (s.exists) ...[
                  const SizedBox(width: 6),
                  ActionButton(
                    label: 'Load',
                    onPressed: () async {
                      final err = await widget.controller.loadSlot(s.slot);
                      if (context.mounted && err.isNotEmpty) showFeedback(context, err, error: true);
                    },
                  ),
                  IconButton(
                    tooltip: 'Delete slot',
                    onPressed: () => widget.controller.deleteSlot(s.slot),
                    icon: const Icon(Icons.delete_outline),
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

  Widget _buildFieldGuide(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        const SectionHeader('Simulation rules & field guide'),
        for (final g in ContentData.fieldGuideEntries) ...[
          PanelCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(g.title, style: t.titleMedium),
                const SizedBox(height: 4),
                Text(g.body, style: t.bodySmall),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildSettings(BuildContext context, WorldState w) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        PanelCard(
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('Dark Theme'),
                value: widget.controller.isDarkTheme,
                onChanged: (_) => widget.controller.toggleTheme(),
              ),
              SwitchListTile(
                title: const Text('Sound & Ambient Score'),
                value: w.soundEnabled,
                onChanged: (_) => widget.controller.toggleSound(),
              ),
              SwitchListTile(
                title: const Text('Haptic Feedback'),
                value: w.hapticsEnabled,
                onChanged: (_) => widget.controller.toggleHaptics(),
              ),
              SwitchListTile(
                title: const Text('Reduced Motion (disables animated GLSL)'),
                value: widget.controller.reducedMotion,
                onChanged: (_) => widget.controller.toggleReducedMotion(),
              ),
              SwitchListTile(
                title: const Text('Auto-Pause on Urgent Decisions'),
                value: w.autoPauseOnDecisions,
                onChanged: (_) => widget.controller.toggleAutoPause(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ActionButton(
          label: 'Return to Start Screen',
          outlined: true,
          onPressed: widget.controller.closeCareer,
        ),
      ],
    );
  }
}
