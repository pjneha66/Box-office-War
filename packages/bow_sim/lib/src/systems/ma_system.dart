/// Mergers & Acquisitions System.
/// Supports acquiring rival studios, streaming platforms, cinema chains, and
/// film libraries with real valuation, debt assumption, regulatory approval,
/// integration costs, and strict preservation of pre-existing licenses!
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../models/enums.dart';
import '../models/events_awards.dart';
import '../models/world_state.dart';
import 'rules_finance.dart';

class AcquisitionQuote {
  const AcquisitionQuote({
    required this.targetId,
    required this.targetName,
    required this.targetType, // company, cinema_chain, library
    required this.enterpriseValueM,
    required this.debtAssumedM,
    required this.offerPriceM,
    required this.integrationCostM,
    required this.regulatoryApprovalOdds,
  });

  final String targetId;
  final String targetName;
  final String targetType;
  final double enterpriseValueM;
  final double debtAssumedM;
  final double offerPriceM;
  final double integrationCostM;
  final double regulatoryApprovalOdds;
}

class MaSystem {
  MaSystem._();

  static AcquisitionQuote quoteCompany(WorldState state, String targetCompanyId, {String? buyerCompanyId}) {
    final target = state.companyById(targetCompanyId);
    if (target == null) {
      return const AcquisitionQuote(
        targetId: '',
        targetName: 'Unknown',
        targetType: 'company',
        enterpriseValueM: 0,
        debtAssumedM: 0,
        offerPriceM: 0,
        integrationCostM: 0,
        regulatoryApprovalOdds: 0,
      );
    }
    final ev = FinanceRules.companyValuationM(
      company: target,
      ownedPlatforms: state.platformsOwnedBy(target.id),
    );
    final debt = target.totalDebtM;
    final offer = FinanceRules.acquisitionPriceM(
      enterpriseValueM: ev,
      debtAssumedM: debt,
      controlPremium: target.bankrupt ? -0.35 : 0.18,
    );
    final integ = FinanceRules.integrationCostM(offer);
    final buyer = state.companyById(buyerCompanyId ?? state.playerCompanyId) ?? state.playerCompany;
    final buyerShare = buyer.marketShareBo + buyer.marketShareOtt;
    final regOdds = SimMath.clamp(0.92 - buyerShare * 0.65, 0.35, 0.96);
    return AcquisitionQuote(
      targetId: target.id,
      targetName: target.name,
      targetType: 'company',
      enterpriseValueM: ev,
      debtAssumedM: debt,
      offerPriceM: offer,
      integrationCostM: integ,
      regulatoryApprovalOdds: SimMath.round2(regOdds),
    );
  }

  /// Acquires a rival studio or streaming platform, preserving all existing
  /// third-party licensing agreements on its catalog!
  static SimResult<String> acquireCompany(
    WorldState state, {
    required String buyerCompanyId,
    required String targetCompanyId,
  }) {
    final buyer = state.companyById(buyerCompanyId);
    final target = state.companyById(targetCompanyId);
    if (buyer == null || target == null || buyer.id == target.id || !target.isActive) {
      return const SimResult.failure('Invalid acquisition target.');
    }
    final q = quoteCompany(state, target.id, buyerCompanyId: buyer.id);
    final totalCashNeeded = SimMath.round2(q.offerPriceM + q.integrationCostM);
    if (!state.sandboxMode && buyer.cashM < totalCashNeeded) {
      return SimResult.failure(
          'Need ${SimMath.formatMoney(totalCashNeeded)} (${SimMath.formatMoney(q.offerPriceM)} + ${SimMath.formatMoney(q.integrationCostM)} integration).');
    }

    // Regulatory antitrust review
    if (!state.sandboxMode && !state.rng.chance(q.regulatoryApprovalOdds)) {
      return const SimResult.failure(
          'Regulators blocked the merger on antitrust concentration grounds.');
    }

    buyer.ledger.spend(TxCategory.acquisition, q.offerPriceM, idempotencyKey: 'ma_${target.id}');
    buyer.ledger.spend(TxCategory.acquisition, q.integrationCostM, idempotencyKey: 'ma_int_${target.id}');

    // Transfer assets, cash, receivables, facilities, platforms, titles, franchises & liabilities!
    // Existing LicenseContracts keep their exact licensee/expiry (respects granted rights!).
    for (final p in state.platforms.where((x) => x.ownerCompanyId == target.id)) {
      p.ownerCompanyId = buyer.id;
    }
    for (final t in state.titles.where((x) => x.ownerCompanyId == target.id)) {
      t.ownerCompanyId = buyer.id;
    }
    for (final m in state.movies.where((x) => x.ownerCompanyId == target.id)) {
      m.ownerCompanyId = buyer.id;
    }
    for (final s in state.series.where((x) => x.ownerCompanyId == target.id)) {
      s.ownerCompanyId = buyer.id;
    }
    for (final f in state.franchises.where((x) => x.ownerCompanyId == target.id)) {
      f.ownerCompanyId = buyer.id;
      f.ownershipShares[buyer.id] = 1.0;
    }
    for (final d in state.outputDeals.where((x) => x.studioCompanyId == target.id)) {
      d.studioCompanyId = buyer.id;
    }
    if (target.cashM > 0) {
      final acquiredCash = target.cashM;
      target.ledger.spend(TxCategory.divestiture, acquiredCash, idempotencyKey: 'ma_cash_out_${target.id}');
      buyer.ledger.earn(TxCategory.divestiture, acquiredCash, idempotencyKey: 'ma_cash_in_${target.id}');
    }
    buyer.receivables.addAll(target.receivables);
    target.receivables.clear();
    target.facilities.forEach((k, v) {
      if ((buyer.facilities[k] ?? 0) < v) buyer.facilities[k] = v;
    });
    target.expansions.forEach((k, v) {
      final cur = buyer.expansions[k] ?? 0;
      if (v > cur) buyer.expansions[k] = v;
    });
    buyer.loans.addAll(target.loans);
    target.loans.clear();
    buyer.bonds.addAll(target.bonds);
    target.bonds.clear();
    buyer.ownedCinemaScreens += target.ownedCinemaScreens;
    buyer.fixedAssetValueM = SimMath.round2(buyer.fixedAssetValueM + target.fixedAssetValueM * 0.85);
    target.acquiredByCompanyId = buyer.id;

    state.emitNews(
      category: NewsCategory.acquisition,
      headline: '${buyer.name} acquires ${target.name} (${SimMath.formatMoney(q.offerPriceM)})',
      detail: 'Catalog, platforms, and liabilities integrated; pre-existing licensing contracts honored.',
      sourceEntityType: 'company',
      sourceEntityId: buyer.id,
      priority: 'important',
    );
    return SimResult.success(
      target.name,
      'Acquired ${target.name} for ${SimMath.formatMoney(q.offerPriceM)}.',
    );
  }

  /// Acquires an independent cinema chain.
  static SimResult<CinemaChainEntity> acquireCinemaChain(
    WorldState state, {
    required String buyerCompanyId,
    required String chainId,
  }) {
    final buyer = state.companyById(buyerCompanyId);
    final idx = state.cinemaChains.indexWhere((c) => c.id == chainId);
    if (buyer == null || idx < 0) return const SimResult.failure('Cinema chain not found.');
    final chain = state.cinemaChains[idx];
    if (chain.ownerCompanyId.isNotEmpty) {
      return const SimResult.failure('This cinema chain is already owned.');
    }
    if (buyer.isPlayer && !state.sandboxMode && buyer.cashM < chain.valuationM) {
      return SimResult.failure('Need ${SimMath.formatMoney(chain.valuationM)} to buy ${chain.name}.');
    }
    buyer.ledger.spend(TxCategory.acquisition, chain.valuationM, idempotencyKey: 'chain_${chain.id}');
    chain.ownerCompanyId = buyer.id;
    buyer.ownedCinemaScreens += chain.screens;
    buyer.fixedAssetValueM = SimMath.round2(buyer.fixedAssetValueM + chain.valuationM);
    buyer.expansions[ExpansionType.cinemaOwnership.id] =
        (buyer.expansions[ExpansionType.cinemaOwnership.id] ?? 0) + 1;
    state.emitNews(
      category: NewsCategory.acquisition,
      headline: '${buyer.name} buys ${chain.name} (${chain.screens} screens)',
      detail: 'Acquired for ${SimMath.formatMoney(chain.valuationM)}. Studio rental shares lifted.',
      sourceEntityType: 'company',
      sourceEntityId: buyer.id,
    );
    return SimResult.success(chain, 'Acquired ${chain.name}.');
  }
}
