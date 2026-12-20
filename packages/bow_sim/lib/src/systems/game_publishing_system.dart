/// v61 Advanced Game Publishing, Wishlists, Early Access, DLC & Remasters.
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../models/empire_models.dart';
import '../models/v61_models.dart';
import '../models/world_state.dart';

class GamePublishingSystem {
  GamePublishingSystem._();

  static GamePublishingDeal? dealForProject(WorldState state, int projectId) {
    for (final d in state.v61.gamePublishingDeals) {
      if (d.projectId == projectId) return d;
    }
    return null;
  }

  static SimResult<GamePublishingDeal> signPublishingDeal(
    WorldState state, {
    required int projectId,
    required String publisherCompanyId,
    required double advanceM,
    required double revenueSharePct,
    String exclusivePlatform = '',
  }) {
    final p = state.empire.projectById(projectId);
    final pub = state.companyById(publisherCompanyId);
    final dev = p != null ? state.companyById(p.ownerCompanyId) : null;
    if (p == null || pub == null || dev == null) {
      return const SimResult.failure('Project or companies missing.');
    }
    if (dealForProject(state, projectId) != null) {
      return const SimResult.failure('Publishing deal already signed for this project.');
    }
    final adv = SimMath.round2(SimMath.clamp(advanceM, 0.5, 250.0));
    final key = 'gpub_${p.id}_${pub.id}';
    if (pub.id != dev.id) {
      if (!pub.ledger.spend(TxCategory.gamePublishing, adv, idempotencyKey: '${key}_out')) {
        return SimResult.failure('${pub.name} cannot fund ${SimMath.formatMoney(adv)} advance.');
      }
      dev.ledger.earn(TxCategory.gameLicensingOut, adv, idempotencyKey: '${key}_in');
    }
    final deal = GamePublishingDeal(
      id: state.ids.next(),
      projectId: projectId,
      publisherCompanyId: publisherCompanyId,
      advanceM: adv,
      revenueSharePct: SimMath.round2(SimMath.clamp(revenueSharePct, 0.05, 0.65)),
      exclusivePlatform: exclusivePlatform,
    );
    state.v61.gamePublishingDeals.insert(0, deal);
    return SimResult.success(deal, 'Signed publishing deal (${SimMath.formatMoney(adv)} advance, ${(deal.revenueSharePct * 100).round()}% share).');
  }

  /// Early access is only valid in alpha/beta — generates modest preview sales
  /// distinct from ordinary full-launch revenue.
  static SimResult<double> openEarlyAccess(WorldState state, int projectId) {
    final p = state.empire.projectById(projectId);
    if (p == null) return const SimResult.failure('Game project not found.');
    if (p.stage != GameProjectStage.alpha && p.stage != GameProjectStage.beta) {
      return const SimResult.failure('Early access is only available in Alpha or Beta.');
    }
    final comp = state.companyById(p.ownerCompanyId);
    if (comp == null) return const SimResult.failure('Owner missing.');
    final deal = dealForProject(state, projectId) ??
        (GamePublishingDeal(
          id: state.ids.next(),
          projectId: projectId,
          publisherCompanyId: p.ownerCompanyId,
        )..alsoAdd(state.v61.gamePublishingDeals));
    if (deal.earlyAccess) return const SimResult.failure('Early access already active.');
    deal.earlyAccess = true;
    final previewRev = SimMath.round2(SimMath.clamp(p.budgetM * 0.08 * (p.qualityOverall / 70.0), 0.15, 12.0));
    if (comp.ledger.earn(TxCategory.gameSales, previewRev, idempotencyKey: 'gea_${p.id}')) {
      p.lifetimeRevenueM = SimMath.round2(p.lifetimeRevenueM + previewRev);
      deal.communityScore = SimMath.round1(SimMath.clamp(deal.communityScore + (p.bugLevel < 15 ? 4 : -4), 10, 99));
    }
    return SimResult.success(previewRev, 'Early access launched (${SimMath.formatMoney(previewRev)} preview sales).');
  }

  static SimResult<double> releaseDlc(
    WorldState state,
    int projectId, {
    required String dlcTitle,
    double devCostM = 2.0,
  }) {
    final p = state.empire.projectById(projectId);
    if (p == null || !p.stage.isLive) {
      return const SimResult.failure('DLC requires a launched game.');
    }
    final comp = state.companyById(p.ownerCompanyId);
    if (comp == null) return const SimResult.failure('Company missing.');
    final cost = SimMath.round2(SimMath.clamp(devCostM, 0.4, 60.0));
    final deal = dealForProject(state, projectId) ??
        (GamePublishingDeal(id: state.ids.next(), projectId: projectId, publisherCompanyId: p.ownerCompanyId)
          ..alsoAdd(state.v61.gamePublishingDeals));
    final key = 'gdlc_${p.id}_${deal.dlcCount + 1}';
    if (!comp.ledger.spend(TxCategory.gameDevelopment, cost, idempotencyKey: '${key}_cost')) {
      return SimResult.failure('DLC needs ${SimMath.formatMoney(cost)}.');
    }
    deal.dlcCount++;
    final attachRate = SimMath.clamp(0.14 + (p.userScore / 100.0) * 0.22 - deal.dlcCount * 0.02, 0.04, 0.35);
    final rev = SimMath.round2((p.unitsSoldM * attachRate * 14.0 + p.mauM * 1.4).clamp(0.2, cost * 3.8));
    comp.ledger.earn(TxCategory.gameDlc, rev, idempotencyKey: '${key}_rev');
    p.lifetimeRevenueM = SimMath.round2(p.lifetimeRevenueM + rev);
    return SimResult.success(rev, 'Released DLC "$dlcTitle" (${SimMath.formatMoney(rev)} revenue).');
  }

  static SimResult<double> remasterGame(WorldState state, int projectId) {
    final p = state.empire.projectById(projectId);
    if (p == null || p.stage != GameProjectStage.endOfSupport) {
      return const SimResult.failure('Only retired games can be remastered.');
    }
    final comp = state.companyById(p.ownerCompanyId);
    if (comp == null) return const SimResult.failure('Company missing.');
    final deal = dealForProject(state, projectId) ??
        (GamePublishingDeal(id: state.ids.next(), projectId: projectId, publisherCompanyId: p.ownerCompanyId)
          ..alsoAdd(state.v61.gamePublishingDeals));
    if (deal.remastered) return const SimResult.failure('Already remastered.');
    final cost = SimMath.round2(SimMath.clamp(p.budgetM * 0.28, 1.0, 25.0));
    if (!comp.ledger.spend(TxCategory.gameDevelopment, cost, idempotencyKey: 'grem_${p.id}_c')) {
      return SimResult.failure('Remaster needs ${SimMath.formatMoney(cost)}.');
    }
    deal.remastered = true;
    final rev = SimMath.round2((p.lifetimeRevenueM * 0.16 * (p.userScore / 70.0)).clamp(0.3, cost * 3.2));
    comp.ledger.earn(TxCategory.gameSales, rev, idempotencyKey: 'grem_${p.id}_r');
    p.lifetimeRevenueM = SimMath.round2(p.lifetimeRevenueM + rev);
    return SimResult.success(rev, 'Remastered "${p.title}" (${SimMath.formatMoney(rev)} revenue).');
  }

  static void tickMonthly(WorldState state) {
    for (final p in state.empire.gameProjects) {
      if (p.cancelled || !p.stage.isPreLaunch) continue;
      final deal = dealForProject(state, p.id);
      if (deal == null) continue;
      final growth = (p.hype * 2.5 + p.qualityOverall * 0.6) * (0.85 + state.rng.nextDouble() * 0.3);
      deal.wishlistsK = SimMath.round1((deal.wishlistsK + growth).clamp(0, 50000));
      if (p.stage.index >= GameProjectStage.beta.index) {
        deal.preordersK = SimMath.round1((deal.wishlistsK * 0.18).clamp(0, 20000));
      }
    }
  }
}

extension on GamePublishingDeal {
  void alsoAdd(List<GamePublishingDeal> list) => list.insert(0, this);
}
