/// Company HQ Desk:
/// - Finance: Career Tier, Macro Economy, Board Approval, forward 12-week cashflow,
///   custom amount sliders, IPO confirm dialog, active loans/bonds, full P&L!
/// - Expansions: cinema chain M&A confirmation w/ owner name, risk/ROI warning
/// - Awards: all 6 festivals calendar, active submissions, multi-category winners
/// - Saves: confirmations on Save/Load/Delete/Restart, fixed Custom DB persist,
///   NativeVault SHA-256 health & Restore Backup button!
/// - Guide & Settings
library;

import 'dart:convert';
import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../empire/empire_hub.dart';
import '../visuals/artwork_engine.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class CompanyTab extends StatefulWidget {
  const CompanyTab({super.key, required this.controller, this.initialSubTab = 0});
  final GameController controller;
  final int initialSubTab;

  @override
  State<CompanyTab> createState() => _CompanyTabState();
}

class _CompanyTabState extends State<CompanyTab> {
  late int _sub;
  int _stmtPeriod = 1; // 0=Weekly, 1=Monthly, 2=Quarterly, 3=Annual
  double _finAmount = 25.0;
  bool _expandStmts = false;

  @override
  void initState() {
    super.initState();
    _sub = widget.initialSubTab;
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.controller.state!;
    return Column(
      children: [
        const SizedBox(height: 6),
        SubTabRail(
          labels: const ['Finance', 'Empire', 'Expansions', 'Awards', 'Saves', 'Guide', 'Settings'],
          selectedIndex: _sub,
          onSelected: (i) => setState(() => _sub = i),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: switch (_sub) {
            1 => EmpireHubView(controller: widget.controller),
            2 => _buildExpansions(context, w),
            3 => _buildAwards(context, w),
            4 => _buildSaves(context, w),
            5 => _buildFieldGuide(context),
            6 => _buildSettings(context, w),
            _ => _buildFinance(context, w),
          },
        ),
      ],
    );
  }

  Widget _buildFinance(BuildContext context, WorldState w) {
    final pc = w.playerCompany;
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final forecast = FinanceSystem.cashflowForecast12Weeks(w, pc.id);
    final eco = w.economy;
    final peWait = (180 - (w.calendar.dayIndex - w.lastPrivateRoundDay)).clamp(0, 180);

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        // Macro Economy banner
        PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('MACRO ECONOMY & GOVERNANCE', style: t.labelSmall?.copyWith(color: c.gold)),
              const SizedBox(height: 4),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  StatChip(label: 'GDP', value: '${(eco.gdpGrowth * 100).toStringAsFixed(1)}%'),
                  StatChip(label: 'Base Rate', value: '${(eco.baseInterestRate * 100).toStringAsFixed(1)}%'),
                  StatChip(label: 'Piracy', value: '${eco.globalPiracy.round()}%'),
                  StatChip(label: 'Board', value: '${pc.boardApproval.round()}%'),
                  if (pc.equity.isPublic)
                    StatChip(label: 'Share Px', value: '\$${pc.equity.sharePrice.toStringAsFixed(2)}'),
                ],
              ),
              if (eco.activeDisruptionLabel.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text('⚠ ${eco.activeDisruptionLabel} (${eco.disruptionDaysLeft}d left)', style: t.labelSmall?.copyWith(color: c.bad)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.55,
          children: [
            KpiTile(label: 'Cash', value: SimMath.formatMoney(pc.cashM), sub: 'Limit ${SimMath.formatMoney(pc.creditLimitM)}', accent: c.good),
            KpiTile(label: 'Total Debt', value: SimMath.formatMoney(pc.totalDebtM), sub: 'Rating ${pc.creditRating} · Dist ${pc.weeksInDistress}w', accent: pc.weeksInDistress > 0 ? c.bad : c.gold),
            KpiTile(label: 'Valuation', value: SimMath.formatMoney(FinanceRules.companyValuationM(company: pc, ownedPlatforms: w.platformsOwnedBy(pc.id))), sub: 'Founder ${(pc.equity.founderOwnership * 100).round()}%', accent: c.ottAccent),
            KpiTile(label: 'Fixed Assets', value: SimMath.formatMoney(pc.fixedAssetValueM), sub: '${pc.ownedCinemaScreens} screens', accent: c.accent),
          ],
        ),
        const SizedBox(height: 10),
        const SectionHeader('12-week & 12-month financial forecast'),
        Builder(builder: (_) {
          final wFc = FinanceSystem.structuredForecast(w, pc.id, monthly: false);
          final mFc = FinanceSystem.structuredForecast(w, pc.id, monthly: true);
          return PanelCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MiniLineChart(
                  values: forecast,
                  labels: [for (var i = 0; i < forecast.length; i++) 'W+$i'],
                  color: c.good,
                  unitPrefix: '\$',
                  unitSuffix: 'M',
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    StatChip(label: '12W Commit.', value: SimMath.formatMoney(wFc.totalFirmCommitmentsM)),
                    StatChip(label: '12W Debt Due', value: SimMath.formatMoney(wFc.totalDebtDueM)),
                    StatChip(label: '12W Stress Min', value: SimMath.formatMoney(wFc.downsideMinCashM), color: wFc.downsideMinCashM < 0 ? c.bad : c.gold),
                    StatChip(label: '12M Stress Min', value: SimMath.formatMoney(mFc.downsideMinCashM), color: mFc.downsideMinCashM < 0 ? c.bad : c.ottAccent),
                  ],
                ),
                const SizedBox(height: 6),
                Text(mFc.warningSummary, style: t.bodySmall?.copyWith(color: mFc.downsideMinCashM < 0 ? c.bad : c.muted)),
              ],
            ),
          );
        }),
        const SizedBox(height: 10),
        PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Transaction Amount: ${SimMath.formatMoney(_finAmount)}', style: t.titleMedium),
              Slider(min: 5, max: 200, value: _finAmount, onChanged: (v) => setState(() => _finAmount = SimMath.round1(v))),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionButton(
                    label: 'Borrow',
                    onPressed: () {
                      final r = widget.controller.perform((st) => FinanceSystem.takeLoan(st, companyId: st.playerCompanyId, amountM: _finAmount));
                      showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                    },
                  ),
                  ActionButton(
                    label: 'Repay Loan',
                    outlined: true,
                    color: c.good,
                    onPressed: () {
                      final r = widget.controller.perform((st) => FinanceSystem.repayLoan(st, companyId: st.playerCompanyId, amountM: _finAmount));
                      showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                    },
                  ),
                  ActionButton(
                    label: 'Issue Bond',
                    outlined: true,
                    color: c.gold,
                    onPressed: () {
                      final r = widget.controller.perform((st) => FinanceSystem.issueBond(st, companyId: st.playerCompanyId, faceValueM: _finAmount.clamp(10, 200)));
                      showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                    },
                  ),
                  ActionButton(
                    label: peWait > 0 ? 'Private Equity (${peWait}d)' : 'Raise Equity (10%)',
                    outlined: true,
                    color: c.ottAccent,
                    onPressed: peWait > 0
                        ? null
                        : () {
                            final r = widget.controller.perform((st) => FinanceSystem.raisePrivateInvestorRound(st, st.playerCompanyId, _finAmount));
                            showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                          },
                  ),
                  if (!pc.equity.isPublic)
                    ActionButton(
                      label: 'Execute IPO',
                      color: c.ottAccent,
                      onPressed: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: Text('Take ${pc.name} Public?'),
                            content: const Text('Sells 25% equity float at current market valuation. Requires reputation ≥ 48.'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                              ActionButton(label: 'Confirm IPO', onPressed: () => Navigator.pop(ctx, true)),
                            ],
                          ),
                        );
                        if (ok == true && context.mounted) {
                          final r = widget.controller.perform((st) => FinanceSystem.executeIpo(st, companyId: st.playerCompanyId));
                          showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                        }
                      },
                    )
                  else ...[
                    ActionButton(
                      label: 'Buyback',
                      outlined: true,
                      onPressed: () {
                        final r = widget.controller.perform((st) => FinanceSystem.buybackShares(st, st.playerCompanyId, _finAmount));
                        showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                      },
                    ),
                    ActionButton(
                      label: 'Dividend',
                      outlined: true,
                      color: c.gold,
                      onPressed: () {
                        final r = widget.controller.perform((st) => FinanceSystem.payDividend(st, st.playerCompanyId, _finAmount.clamp(1, 50)));
                        showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                      },
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        if (pc.loans.isNotEmpty || pc.bonds.where((b) => !b.redeemed).isNotEmpty) ...[
          const SizedBox(height: 10),
          const SectionHeader('Active debt instruments'),
          for (final l in pc.loans)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('Loan #${l.id} (${l.lenderName}): ${SimMath.formatMoney(l.balanceM)} @ ${(l.annualRate * 100).toStringAsFixed(1)}% · Due ${w.calendar.resolve(l.maturityDay).shortLabel}', style: t.bodySmall),
            ),
          for (final b in pc.bonds.where((x) => !x.redeemed))
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('Bond #${b.id} (${b.creditRating}): ${SimMath.formatMoney(b.faceValueM)} @ ${(b.couponRateAnnual * 100).toStringAsFixed(1)}% · Matures ${w.calendar.resolve(b.maturityDay).shortLabel}', style: t.bodySmall),
            ),
        ],
        const SizedBox(height: 12),
        const SectionHeader('Division statements (Movie vs OTT vs Corporate)'),
        SubTabRail(
          labels: const ['Weekly', 'Monthly', 'Quarterly', 'Annual'],
          selectedIndex: _stmtPeriod,
          onSelected: (i) => setState(() => _stmtPeriod = i),
        ),
        const SizedBox(height: 8),
        Builder(builder: (_) {
          final raw = switch (_stmtPeriod) {
            0 => pc.ledger.weeklyHistory.reversed.toList(),
            2 => pc.ledger.quarterlyHistory.reversed.toList(),
            3 => pc.ledger.annualHistory.reversed.toList(),
            _ => pc.ledger.monthlyHistory.reversed.toList(),
          };
          final shown = _expandStmts ? raw : raw.take(10).toList();
          if (shown.isEmpty) {
            return const PanelCard(child: Text('Advance time to close your first financial statement.'));
          }
          return Column(
            children: [
              for (final s in shown) ...[
                PanelCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(s.periodLabel, style: t.titleMedium)),
                          Text(
                            SimMath.formatMoney(s.operatingProfit),
                            style: t.titleMedium?.copyWith(color: s.operatingProfit >= 0 ? c.good : c.bad),
                          ),
                        ],
                      ),
                      Text('Movie ${SimMath.formatMoney(s.movieOperatingNet)} · OTT ${SimMath.formatMoney(s.ottOperatingNet)} · Corp ${SimMath.formatMoney(s.corporateOperatingNet)}', style: t.bodySmall),
                      Text('Rev ${SimMath.formatMoney(s.totalRevenue)} · Exp ${SimMath.formatMoney(s.totalExpenses)}', style: t.labelSmall),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
              ],
              if (raw.length > 10)
                TextButton(
                  onPressed: () => setState(() => _expandStmts = !_expandStmts),
                  child: Text(_expandStmts ? 'Show recent 10' : 'Show all ${raw.length} statements'),
                ),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildExpansions(BuildContext context, WorldState w) {
    final pc = w.playerCompany;
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        const SectionHeader('Cinema chains (exhibition M&A)'),
        for (final ch in w.cinemaChains) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: PanelCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ch.name, style: t.titleMedium),
                        Text(
                          '${MarketsData.byId(ch.marketId).shortName} · ${ch.screens} screens (${ch.plfScreens} PLF)'
                          '${ch.ownerCompanyId.isNotEmpty ? ' · Owner: ${w.companyById(ch.ownerCompanyId)?.name ?? ch.ownerCompanyId}' : ''}',
                          style: t.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  ActionButton(
                    label: ch.ownerCompanyId.isEmpty ? SimMath.formatMoney(ch.valuationM) : 'Owned',
                    color: ch.ownerCompanyId.isEmpty ? c.gold : c.muted,
                    onPressed: ch.ownerCompanyId.isNotEmpty
                        ? null
                        : () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: Text('Acquire ${ch.name}?'),
                                content: Text('Price: ${SimMath.formatMoney(ch.valuationM)} for ${ch.screens} screens in ${MarketsData.byId(ch.marketId).name}.'),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                  ActionButton(label: 'Confirm Purchase', onPressed: () => Navigator.pop(ctx, true)),
                                ],
                              ),
                            );
                            if (ok == true && context.mounted) {
                              final r = widget.controller.perform((st) => MaSystem.acquireCinemaChain(st, buyerCompanyId: st.playerCompanyId, chainId: ch.id));
                              showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                            }
                          },
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 10),
        const SectionHeader('Secondary divisions & facilities (cyclical ROI)'),
        for (final entry in TalentAwardsEventsSystem.expansionSpecs.entries) ...[
          Builder(builder: (_) {
            final type = entry.key;
            final spec = entry.value;
            final lvl = pc.expansions[type.id] ?? 0;
            final unlocked = w.sandboxMode || pc.reputation >= spec.unlockRep;
            final cost = SimMath.round2(spec.baseCost * SimMath.powSafe(1.55, lvl));
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: PanelCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${type.label} (Lvl $lvl/5)', style: t.titleMedium),
                          Text('Unlock Rep ${spec.unlockRep.round()} · Est. rev ${SimMath.formatMoney(spec.weeklyRev * 0.72 * (1 + lvl * 0.4))}/wk (varies w/ GDP)', style: t.bodySmall),
                        ],
                      ),
                    ),
                    ActionButton(
                      label: lvl >= 5
                          ? 'Max'
                          : (!unlocked ? 'Rep ${spec.unlockRep.round()}' : SimMath.formatMoney(cost)),
                      color: unlocked && lvl < 5 ? c.gold : c.muted,
                      onPressed: (!unlocked || lvl >= 5)
                          ? null
                          : () {
                              final r = widget.controller.perform((st) => TalentAwardsEventsSystem.upgradeExpansion(st, type));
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
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        if (w.festivalSubmissions.isNotEmpty) ...[
          const SectionHeader('Festival submissions'),
          for (final sub in w.festivalSubmissions.reversed) ...[
            PanelCard(
              child: Text(
                '${w.movieById(sub.movieId)?.title ?? 'Film'} @ ${WorldSeedData.festivals.firstWhere((f) => f.id == sub.festivalId, orElse: () => WorldSeedData.festivals.first).name} — '
                '${sub.resolved ? (sub.won ? 'WON (${SimMath.formatMoney(sub.prizeM)})' : 'Not selected') : 'Resolves ${w.calendar.resolve(sub.resolutionDay).shortLabel}'}',
                style: t.bodySmall?.copyWith(color: sub.won ? c.gold : c.text),
              ),
            ),
            const SizedBox(height: 6),
          ],
          const SizedBox(height: 8),
        ],
        SectionHeader('Awards season honours', trailing: '${w.awardsHistory.length} records'),
        if (w.awardsHistory.isEmpty)
          const PanelCard(child: Text('Award ceremonies fire across Jan (Critics), Mar (Golden Reel), Apr (Bharat), Sep (Crown TV) & Nov (Audience).'))
        else
          for (final a in w.awardsHistory) ...[
            PanelCard(
              borderColor: a.winnerCompanyId == w.playerCompanyId ? c.gold : null,
              child: Row(
                children: [
                  Icon(Icons.emoji_events_rounded, color: a.winnerCompanyId == w.playerCompanyId ? c.gold : c.muted, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${a.year} · ${a.showName} — ${a.category}', style: t.labelSmall?.copyWith(color: c.gold)),
                        Text('${a.winnerTitle} (${w.companyById(a.winnerCompanyId)?.name ?? a.winnerCompanyId})', style: t.titleMedium),
                      ],
                    ),
                  ),
                ],
              ),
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
                IconButton(tooltip: 'Refresh', onPressed: widget.controller.refreshVaultHealth, icon: const Icon(Icons.refresh)),
                TextButton(
                  onPressed: () async {
                    final ok = await widget.controller.restoreNativeBackup();
                    if (context.mounted) {
                      showFeedback(context, ok ? 'Restored verified NativeVault backup.' : 'No native backup needed/available.', error: !ok);
                    }
                  },
                  child: const Text('Restore'),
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
              label: 'Export Save Code',
              outlined: true,
              onPressed: () {
                final code = widget.controller.exportCurrentSave();
                showDialog<void>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Offline Save Code (v70.0)'),
                    content: SelectableText(code.length > 160 ? '${code.substring(0, 160)}… (${code.length} chars)' : code),
                    actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
                  ),
                );
              },
            ),
            ActionButton(
              label: 'Import Save / Legacy',
              outlined: true,
              color: context.bow.ottAccent,
              onPressed: () async {
                final ctrl = TextEditingController();
                final err = await showDialog<String>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Import Save Code / JSON'),
                    content: TextField(controller: ctrl, maxLines: 5, decoration: const InputDecoration(hintText: 'Paste v70 / v62 / v61 / v60 / v52 / v51 / v50 / v49 / v48.4 save')),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, null), child: const Text('Cancel')),
                      ActionButton(label: 'Import', onPressed: () async {
                        final res = await widget.controller.importSaveOrLegacy(ctrl.text);
                        if (ctx.mounted) Navigator.pop(ctx, res);
                      }),
                    ],
                  ),
                );
                ctrl.dispose();
                if (context.mounted && err != null) {
                  showFeedback(context, err.isEmpty ? 'Imported save cleanly.' : err, error: err.isNotEmpty);
                }
              },
            ),
            ActionButton(
              label: 'Custom DB JSON',
              outlined: true,
              color: context.bow.gold,
              onPressed: () async {
                final ctrl = TextEditingController(text: '{"movieTitles": ["Solaris Echo", "Glass Horizon"]}');
                final raw = await showDialog<String>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Import Custom Name Database'),
                    content: TextField(controller: ctrl, maxLines: 5),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, null), child: const Text('Cancel')),
                      ActionButton(label: 'Load DB', onPressed: () => Navigator.pop(ctx, ctrl.text)),
                    ],
                  ),
                );
                ctrl.dispose();
                if (raw != null && context.mounted) {
                  try {
                    w.importCustomDatabase(jsonDecode(raw) as Map<String, dynamic>);
                    await widget.controller.persistAndNotify();
                    if (context.mounted) showFeedback(context, 'Custom database imported & saved.');
                  } catch (e) {
                    if (context.mounted) showFeedback(context, 'Invalid DB JSON: $e', error: true);
                  }
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        const SectionHeader('Career slots (1–6)'),
        for (final s in widget.controller.slots) ...[
          PanelCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.exists ? 'Slot ${s.slot}: ${s.companyName}' : 'Slot ${s.slot}: Empty', style: t.titleMedium),
                      if (s.exists)
                        Text('${s.dateLabel} · ${SimMath.formatMoney(s.cashM)} · ${s.originId}', style: t.bodySmall),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    final ok = !s.exists ||
                        await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: Text('Overwrite Slot ${s.slot}?'),
                                content: Text('Replace "${s.companyName}" with your current empire?'),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                  ActionButton(label: 'Overwrite', onPressed: () => Navigator.pop(ctx, true)),
                                ],
                              ),
                            ) ==
                            true;
                    if (ok) {
                      await widget.controller.saveSlot(s.slot);
                      if (context.mounted) showFeedback(context, 'Saved to Slot ${s.slot}.');
                    }
                  },
                  child: const Text('Save'),
                ),
                if (s.exists) ...[
                  TextButton(
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text('Load Slot ${s.slot}?'),
                          content: const Text('Current unsaved progress since last manual save will be replaced.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                            ActionButton(label: 'Load', onPressed: () => Navigator.pop(ctx, true)),
                          ],
                        ),
                      );
                      if (ok == true) {
                        final err = await widget.controller.loadSlot(s.slot);
                        if (context.mounted) showFeedback(context, err.isEmpty ? 'Loaded Slot ${s.slot}.' : err, error: err.isNotEmpty);
                      }
                    },
                    child: const Text('Load'),
                  ),
                  IconButton(
                    tooltip: 'Delete slot',
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text('Delete Slot ${s.slot}?'),
                          content: Text('Permanently delete "${s.companyName}"?'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                            ActionButton(label: 'Delete', color: context.bow.bad, onPressed: () => Navigator.pop(ctx, true)),
                          ],
                        ),
                      );
                      if (ok == true) {
                        await widget.controller.deleteSlot(s.slot);
                        if (context.mounted) showFeedback(context, 'Deleted Slot ${s.slot}.');
                      }
                    },
                    icon: const Icon(Icons.delete_outline, size: 18),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 6),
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
                title: const Text('Battery Saver (static art, shaders off)'),
                value: widget.controller.batterySaver,
                onChanged: (_) => widget.controller.toggleBatterySaver(),
              ),
              SwitchListTile(
                title: const Text('Reduced Motion (static GLSL frames)'),
                value: widget.controller.reducedMotion,
                onChanged: (_) => widget.controller.toggleReducedMotion(),
              ),
              ListTile(
                title: const Text('Artwork Quality Tier'),
                subtitle: Text(
                  'Device: ${ArtworkEngine.deviceManager.tier.toUpperCase()} · '
                  'Cache: ${ArtworkEngine.cache.length}/${ArtworkEngine.cache.maxEntries} '
                  '(${ArtworkEngine.cache.hits} hits, ${ArtworkEngine.cache.evictions} evictions)',
                ),
                trailing: DropdownButton<String>(
                  value: widget.controller.artworkQuality,
                  items: const [
                    DropdownMenuItem(value: 'battery', child: Text('Battery')),
                    DropdownMenuItem(value: 'standard', child: Text('Standard')),
                    DropdownMenuItem(value: 'cinematic', child: Text('Cinematic')),
                  ],
                  onChanged: (v) {
                    if (v != null) widget.controller.setArtworkQuality(v);
                  },
                ),
              ),
              ListTile(
                title: const Text('Artwork Cache & Offline Engine'),
                subtitle: const Text('Hybrid library: 13 key-art plates + 4 graded variants · 0 MB neural runtime'),
                trailing: TextButton(
                  onPressed: () {
                    ArtworkEngine.cache.clear();
                    showFeedback(context, 'Cleared composited artwork cache.');
                    setState(() {});
                  },
                  child: const Text('Clear'),
                ),
              ),
              SwitchListTile(
                title: const Text('Auto-pause on Urgent Decisions'),
                value: w.autoPauseOnDecisions,
                onChanged: (_) => widget.controller.toggleAutoPause(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ActionButton(
          label: 'Return to Start Screen',
          outlined: true,
          color: context.bow.bad,
          onPressed: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Close Current Career?'),
                content: const Text('This clears your current autosave. Save to a manual slot first if you want to return later.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                  ActionButton(label: 'Close & Exit', color: context.bow.bad, onPressed: () => Navigator.pop(ctx, true)),
                ],
              ),
            );
            if (ok == true) widget.controller.closeCareer();
          },
        ),
      ],
    );
  }
}
