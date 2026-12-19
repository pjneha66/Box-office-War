/// v60 Corporate Subsidiaries, Consolidated Accounts, Shared IP Registry & Tech Eras.
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class CorporateGroupView extends StatelessWidget {
  const CorporateGroupView({super.key, required this.controller});
  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final w = controller.state!;
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final stmt = CorporateSystem.consolidated(w);
    final subs = CorporateSystem.playerSubsidiaries(w);

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        const SectionHeader('Consolidated statement (intercompany eliminated)'),
        PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(stmt.periodLabel, style: t.labelSmall?.copyWith(color: c.gold)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  StatChip(label: 'Cash', value: SimMath.formatMoney(stmt.cashM), color: c.good),
                  StatChip(label: 'Debt', value: SimMath.formatMoney(stmt.debtM), color: stmt.debtM > 0 ? c.warn : c.text),
                  StatChip(label: 'Assets', value: SimMath.formatMoney(stmt.assetsM)),
                  StatChip(label: 'Revenue', value: SimMath.formatMoney(stmt.revenueM)),
                  StatChip(label: 'Expenses', value: SimMath.formatMoney(stmt.expensesM)),
                  StatChip(label: 'Net Profit', value: SimMath.formatMoney(stmt.netProfitM), color: stmt.netProfitM >= 0 ? c.good : c.bad),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 4,
                children: [
                  StatChip(label: 'Movie Net', value: SimMath.formatMoney(stmt.movieNetM)),
                  StatChip(label: 'OTT Net', value: SimMath.formatMoney(stmt.ottNetM)),
                  StatChip(label: 'Games Net', value: SimMath.formatMoney(stmt.gamesNetM)),
                  StatChip(label: 'Social Net', value: SimMath.formatMoney(stmt.socialNetM)),
                  StatChip(label: 'Cinema Net', value: SimMath.formatMoney(stmt.cinemaNetM)),
                  StatChip(label: 'Elim.', value: SimMath.formatMoney(stmt.eliminatedM)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ActionButton(
          label: 'Incorporate Subsidiary (\$${CorporateSystem.incorporationFeeM}M fee)',
          icon: Icons.domain_add_rounded,
          onPressed: () => _openFoundSubDialog(context),
        ),
        const SizedBox(height: 10),
        SectionHeader('Subsidiaries', trailing: '${subs.length} owned'),
        if (subs.isEmpty)
          PanelCard(child: Text('Create standalone subsidiaries for games, social, cinema or regional studios.', style: t.bodySmall))
        else
          for (final s in subs) ...[
            PanelCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(s.name, style: t.titleMedium)),
                      Text(s.divisionId.toUpperCase(), style: t.labelSmall?.copyWith(color: c.ottAccent)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      StatChip(label: 'Cash', value: SimMath.formatMoney(s.cashM)),
                      StatChip(label: 'Debt', value: SimMath.formatMoney(s.totalDebtM)),
                      StatChip(label: 'Value', value: SimMath.formatMoney(CorporateSystem.valuationM(s)), color: c.gold),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ActionButton(
                        label: 'Inject \$10M',
                        outlined: true,
                        onPressed: () {
                          final res = controller.perform((ws) => CorporateSystem.injectCapital(ws, s.id, 10.0));
                          showFeedback(context, res.message, error: !res.ok);
                        },
                      ),
                      ActionButton(
                        label: 'Dividend \$5M',
                        outlined: true,
                        color: c.good,
                        onPressed: () {
                          final res = controller.perform((ws) => CorporateSystem.payDividendUp(ws, s.id, 5.0));
                          showFeedback(context, res.message, error: !res.ok);
                        },
                      ),
                      ActionButton(
                        label: 'Sell',
                        outlined: true,
                        color: c.bad,
                        onPressed: () {
                          final res = controller.perform((ws) => CorporateSystem.sellSubsidiary(ws, s.id));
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
    );
  }

  Future<void> _openFoundSubDialog(BuildContext context) async {
    final name = TextEditingController();
    final cap = TextEditingController(text: '25');
    var div = 'games';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Incorporate Subsidiary'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Subsidiary Name')),
              TextField(controller: cap, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Initial Capital (\$M)')),
              DropdownButtonFormField<String>(
                value: div,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Division'),
                items: const [
                  DropdownMenuItem(value: 'movie', child: Text('Movies')),
                  DropdownMenuItem(value: 'ott', child: Text('OTT Streaming')),
                  DropdownMenuItem(value: 'games', child: Text('Games')),
                  DropdownMenuItem(value: 'social', child: Text('Social Platform')),
                  DropdownMenuItem(value: 'cinema', child: Text('Cinema Exhibition')),
                ],
                onChanged: (v) {
                  if (v != null) setS(() => div = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ActionButton(label: 'Incorporate', onPressed: () => Navigator.pop(ctx, true)),
          ],
        ),
      ),
    );
    if (ok == true && context.mounted) {
      final capitalM = double.tryParse(cap.text) ?? 25.0;
      final res = controller.perform(
        (ws) => CorporateSystem.foundSubsidiary(
          ws,
          parentId: ws.playerCompanyId,
          name: name.text,
          divisionId: div,
          capitalM: capitalM,
        ),
      );
      showFeedback(context, res.message, error: !res.ok);
    }
    name.dispose();
    cap.dispose();
  }
}

class IpAndErasView extends StatelessWidget {
  const IpAndErasView({super.key, required this.controller});
  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final w = controller.state!;
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final curEra = EraSystem.currentEra(w);
    final unlockedLines = EraSystem.availableLines(w);
    final lockedLines = EraSystem.lockedLines(w);
    final myIp = IpRegistrySystem.ownedByGroup(w, w.playerCompanyId);

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        const SectionHeader('Technology era progression'),
        PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${curEra.label} (${w.calendar.year})', style: t.titleMedium),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final l in unlockedLines)
                    Chip(label: Text(l.label), side: BorderSide(color: c.good)),
                  for (final l in lockedLines)
                    Chip(label: Text('${l.label} (${l.minEra.year})'), side: BorderSide(color: c.line)),
                ],
              ),
              if (EraSystem.nextEra(w) != null) ...[
                const SizedBox(height: 8),
                ActionButton(
                  label: 'Unlock ${EraSystem.nextEra(w)!.label}',
                  outlined: true,
                  color: c.gold,
                  onPressed: () {
                    final res = controller.perform((ws) => EraSystem.unlockEra(ws, EraSystem.nextEra(ws)!));
                    showFeedback(context, res.message, error: !res.ok);
                  },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: SectionHeader('Shared IP registry', trailing: '${myIp.length} owned')),
            TextButton.icon(
              onPressed: () {
                IpRegistrySystem.sync(w);
                controller.persistAndNotify();
                showFeedback(context, 'IP registry synchronized.');
              },
              icon: const Icon(Icons.sync_rounded, size: 16),
              label: const Text('Sync'),
            ),
          ],
        ),
        if (myIp.isEmpty)
          PanelCard(child: Text('Released movies, series, franchises and live games automatically register here.', style: t.bodySmall))
        else
          for (final asset in myIp.take(30)) ...[
            PanelCard(
              borderColor: asset.protectedAsset ? c.gold.withValues(alpha: 0.7) : c.line,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(asset.name, style: t.titleMedium)),
                      Text(asset.kind.toUpperCase(), style: t.labelSmall?.copyWith(color: c.ottAccent)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      StatChip(label: 'Value', value: SimMath.formatMoney(asset.commercialValueM), color: c.gold),
                      StatChip(label: 'Deals', value: '${asset.licensingDeals}'),
                      StatChip(label: 'Lic. Rev', value: SimMath.formatMoney(asset.licensingRevenueM)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      ActionButton(
                        label: asset.protectedAsset ? 'Unlock IP' : 'Protect IP',
                        outlined: true,
                        color: asset.protectedAsset ? c.gold : c.muted,
                        onPressed: () {
                          final res = controller.perform(
                            (ws) => IpRegistrySystem.setProtected(ws, asset.id, !asset.protectedAsset),
                          );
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
    );
  }
}
