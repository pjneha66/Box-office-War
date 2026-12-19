/// v60 Cinema Exhibition Operations system.
///
/// Upgrades owned cinema chains from static "screen counts" into live
/// businesses: seat capacity, showtimes, dynamic ticket pricing, concessions,
/// premium large format (PLF) screens, maintenance backlog and weekly P&L.
///
/// Revenue is derived from actual in-market theatrical runs (their occupancy
/// and the market's weekly admissions) and only books the *exhibitor share*
/// (`1 − studio rental share`), so studio rentals and exhibition income are
/// never counted twice. All flows go through the company ledger.
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../data/markets_data.dart';
import '../models/empire_models.dart';
import '../models/events_awards.dart';
import '../models/world_state.dart';
import 'ma_system.dart';

class CinemaOpsSystem {
  CinemaOpsSystem._();

  static const double screenBuildCostM = 0.055;

  static CinemaOpsState ensureOps(WorldState state, CinemaChainEntity chain) =>
      state.empire.cinemaOps.putIfAbsent(
        chain.id,
        () => CinemaOpsState(
          chainId: chain.id,
          operatorCompanyId: chain.ownerCompanyId,
        ),
      );

  /// Buys an independent cinema chain (delegates to the M&A system so the
  /// acquisition is booked identically to every other purchase).
  static SimResult<CinemaChainEntity> acquireChain(
    WorldState state, {
    required String buyerCompanyId,
    required String chainId,
  }) {
    final res = MaSystem.acquireCinemaChain(
      state,
      buyerCompanyId: buyerCompanyId,
      chainId: chainId,
    );
    if (res.ok && res.value != null) {
      final ops = ensureOps(state, res.value!);
      ops.operatorCompanyId = buyerCompanyId;
    }
    return res;
  }

  /// Builds new screens on an owned chain (capex through the ledger).
  static SimResult<CinemaChainEntity> addScreens(
    WorldState state,
    String chainId,
    int count,
  ) {
    final idx = state.cinemaChains.indexWhere((c) => c.id == chainId);
    if (idx < 0) return const SimResult.failure('Cinema chain not found.');
    final chain = state.cinemaChains[idx];
    if (chain.ownerCompanyId.isEmpty) {
      return const SimResult.failure('Acquire the chain before building screens.');
    }
    final comp = state.companyById(chain.ownerCompanyId);
    if (comp == null || !comp.isActive) return const SimResult.failure('Owner inactive.');
    final market = MarketsData.byId(chain.marketId);
    final room = market.totalScreens - chain.screens;
    if (room <= 0) return SimResult.failure('${market.shortName} is already fully built out.');
    final build = count.clamp(1, room);
    final cost = SimMath.round2(build * screenBuildCostM * (1.0 + market.affordabilityIndex * 0.35));
    if (!comp.ledger.spend(TxCategory.cinemaOperations, cost,
        idempotencyKey: 'cin_build_${chain.id}_${chain.screens}_${state.calendar.dayIndex}')) {
      return SimResult.failure('Building $build screens needs ${SimMath.formatMoney(cost)}.');
    }
    chain.screens += build;
    chain.valuationM = SimMath.round2(chain.valuationM + cost * 0.8);
    comp.ownedCinemaScreens += build;
    comp.fixedAssetValueM = SimMath.round2(comp.fixedAssetValueM + cost * 0.8);
    return SimResult.success(chain, 'Built $build new screens at ${chain.name}.');
  }

  /// Upgrades regular screens to premium large format at a capex cost.
  static SimResult<CinemaChainEntity> upgradePlf(
    WorldState state,
    String chainId, {
    int screens = 10,
  }) {
    final idx = state.cinemaChains.indexWhere((c) => c.id == chainId);
    if (idx < 0) return const SimResult.failure('Cinema chain not found.');
    final chain = state.cinemaChains[idx];
    final comp = state.companyById(chain.ownerCompanyId);
    if (comp == null || !comp.isActive) return const SimResult.failure('Chain is not owned.');
    final room = chain.screens - chain.plfScreens;
    if (room <= 0) return const SimResult.failure('All screens are already premium format.');
    final build = screens.clamp(1, room);
    final cost = SimMath.round2(build * 0.16);
    if (!comp.ledger.spend(TxCategory.cinemaOperations, cost,
        idempotencyKey: 'cin_plf_${chain.id}_${chain.plfScreens}_${state.calendar.dayIndex}')) {
      return SimResult.failure('PLF conversion needs ${SimMath.formatMoney(cost)}.');
    }
    chain.plfScreens += build;
    final ops = ensureOps(state, chain);
    ops.premiumFormatInvestment = SimMath.round2(ops.premiumFormatInvestment + cost);
    return SimResult.success(chain, 'Converted $build screens to premium large format.');
  }

  static SimResult<CinemaOpsState> setPricing(
    WorldState state,
    String chainId, {
    double? ticketPriceIndex,
    double? concessionSpendPerPatron,
  }) {
    final idx = state.cinemaChains.indexWhere((c) => c.id == chainId);
    if (idx < 0) return const SimResult.failure('Cinema chain not found.');
    final chain = state.cinemaChains[idx];
    if (chain.ownerCompanyId.isEmpty) return const SimResult.failure('Chain is not owned.');
    final ops = ensureOps(state, chain);
    if (ticketPriceIndex != null) {
      ops.ticketPriceIndex = SimMath.round2(SimMath.clamp(ticketPriceIndex, 0.7, 1.6));
    }
    if (concessionSpendPerPatron != null) {
      ops.concessionSpendPerPatron = SimMath.round2(SimMath.clamp(concessionSpendPerPatron, 0.0, 12.0));
    }
    return SimResult.success(ops, 'Updated ${chain.name} pricing.');
  }

  static SimResult<CinemaOpsState> performMaintenance(
    WorldState state,
    String chainId,
    double amountM,
  ) {
    final idx = state.cinemaChains.indexWhere((c) => c.id == chainId);
    if (idx < 0) return const SimResult.failure('Cinema chain not found.');
    final chain = state.cinemaChains[idx];
    final comp = state.companyById(chain.ownerCompanyId);
    if (comp == null) return const SimResult.failure('Chain is not owned.');
    final ops = ensureOps(state, chain);
    final amt = SimMath.round2(SimMath.clamp(amountM, 0.1, 200.0));
    if (!comp.ledger.spend(TxCategory.cinemaMaintenance, amt,
        idempotencyKey: 'cin_maint_${chain.id}_${state.calendar.dayIndex}_${(amt * 100).round()}')) {
      return const SimResult.failure('Could not fund maintenance.');
    }
    ops.maintenanceBacklog = SimMath.round1(SimMath.clamp(ops.maintenanceBacklog - amt * 9.0, 0, 100));
    return SimResult.success(ops, 'Completed maintenance on ${chain.name} (backlog ${ops.maintenanceBacklog.round()}%).');
  }

  /// Estimated weekly admissions (millions) for a chain given in-market demand.
  static double weeklyAdmissionsM(WorldState state, CinemaChainEntity chain, CinemaOpsState ops) {
    final market = MarketsData.byId(chain.marketId);
    // Market theatrical heat: average occupancy of active runs, or a floor.
    var occSum = 0.0;
    var runCount = 0;
    for (final m in state.movies) {
      final run = m.marketRuns[chain.marketId];
      if (run == null || !run.active) continue;
      occSum += SimMath.clamp(run.avgOccupancy, 0.02, 0.95);
      runCount++;
    }
    final heat = runCount > 0 ? SimMath.clamp(occSum / runCount, 0.06, 0.8) : 0.14;
    final targetFactor = SimMath.clamp(ops.occupancyTarget / 0.35, 0.4, 1.6);
    final priceFactor = SimMath.clamp(1.28 - (ops.ticketPriceIndex - 1.0) * 0.95, 0.45, 1.35);
    final maintFactor = SimMath.clamp(1.0 - ops.maintenanceBacklog / 180.0, 0.55, 1.0);
    final occupancy = SimMath.clamp(heat * targetFactor * priceFactor * maintFactor * 1.15, 0.03, 0.92);
    final seats = chain.screens * market.avgSeatsPerScreen * market.showsPerDay * 7.0;
    return SimMath.round4(seats * occupancy / 1e6);
  }

  static double weeklyProjectionM(WorldState state, CinemaChainEntity chain, CinemaOpsState ops) {
    final market = MarketsData.byId(chain.marketId);
    final admissions = weeklyAdmissionsM(state, chain, ops);
    final plfShare = chain.screens > 0 ? chain.plfScreens / chain.screens : 0.0;
    final avgTicket = market.avgTicketUsd * (1.0 + plfShare * 0.38) * ops.ticketPriceIndex;
    final gross = admissions * avgTicket;
    final filmShare = gross * (1.0 - market.studioRentalShare);
    final concessions = admissions * (2.8 + ops.concessionSpendPerPatron * 1.6);
    final opex = chain.screens * 0.011 + admissions * 1.1 + chain.screens * 0.00035 * ops.maintenanceBacklog;
    return SimMath.round2(filmShare + concessions - opex);
  }

  /// Weekly exhibition settlement.
  static void tickWeekly(WorldState state) {
    final week = state.calendar.weekIndex;
    for (final chain in state.cinemaChains) {
      if (chain.ownerCompanyId.isEmpty) continue;
      final comp = state.companyById(chain.ownerCompanyId);
      if (comp == null || !comp.isActive) continue;
      final ops = ensureOps(state, chain);
      ops.operatorCompanyId = comp.id;
      final market = MarketsData.byId(chain.marketId);

      final admissions = weeklyAdmissionsM(state, chain, ops);
      final plfShare = chain.screens > 0 ? SimMath.clamp(chain.plfScreens / chain.screens, 0.0, 1.0) : 0.0;
      final avgTicket = market.avgTicketUsd * (1.0 + plfShare * 0.38) * ops.ticketPriceIndex;
      final gross = SimMath.round4(admissions * avgTicket);
      final filmShare = SimMath.round4(gross * (1.0 - market.studioRentalShare));
      final concessions = SimMath.round4(admissions * (2.8 + ops.concessionSpendPerPatron * 1.6));
      final opex = SimMath.round2(
          chain.screens * 0.011 + admissions * 1.1 + chain.screens * 0.00035 * ops.maintenanceBacklog);
      final maintAuto = SimMath.round2(chain.screens * 0.0004);

      if (filmShare > 0) {
        comp.ledger.earn(TxCategory.cinemaExhibition, filmShare,
            idempotencyKey: 'cin_film_${chain.id}_w$week');
      }
      if (concessions > 0) {
        comp.ledger.earn(TxCategory.cinemaConcessions, concessions,
            idempotencyKey: 'cin_conc_${chain.id}_w$week');
      }
      if (opex > 0) {
        comp.ledger.spend(TxCategory.cinemaOperations, opex,
            idempotencyKey: 'cin_op_${chain.id}_w$week');
      }
      if (maintAuto > 0) {
        comp.ledger.spend(TxCategory.cinemaMaintenance, maintAuto,
            idempotencyKey: 'cin_mt_${chain.id}_w$week');
      }

      // Wear and tear: maintenance backlog creeps up unless maintained.
      ops.maintenanceBacklog = SimMath.round1(
          SimMath.clamp(ops.maintenanceBacklog + 1.3 - maintAuto * 6.0 - SimMath.clamp(ops.maintenanceBacklog, 0, 100) * 0.004, 0, 100));

      final net = filmShare + concessions - opex - maintAuto;
      ops.lastWeekendAttendanceM = admissions;
      ops.lastWeekendRevenueM = SimMath.round2(filmShare + concessions);
      ops.lastWeekendConcessionsM = concessions;
      ops.lastWeekendOpexM = opex;
      ops.cumulativeRevenueM = SimMath.round2(ops.cumulativeRevenueM + filmShare + concessions);
      ops.cumulativeProfitM = SimMath.round2(ops.cumulativeProfitM + net);

      // Keep owner screen totals synced and asset values drifting with upkeep.
      final totalOwned = state.cinemaChains
          .where((c) => c.ownerCompanyId == comp.id)
          .fold<int>(0, (s, c) => s + c.screens);
      comp.ownedCinemaScreens = totalOwned;
    }
  }

  /// Creates an owned chain from legacy expansion cinema screens (migration).
  static CinemaChainEntity createLegacyOwnedChain(
    WorldState state, {
    required String ownerCompanyId,
    required String name,
    required int screens,
    required String marketId,
  }) {
    final market = MarketsData.byId(marketId);
    final cap = screens.clamp(50, market.totalScreens);
    final chain = CinemaChainEntity(
      id: 'own_cinema_${state.ids.next()}',
      name: name,
      marketId: market.id,
      screens: cap,
      plfScreens: SimMath.clampInt((cap * 0.08).round(), 0, cap),
      studioShare: market.studioRentalShare,
      valuationM: SimMath.round2(cap * screenBuildCostM * 0.8),
      ownerCompanyId: ownerCompanyId,
      relationship: 100,
    );
    state.cinemaChains.add(chain);
    ensureOps(state, chain);
    return chain;
  }
}
