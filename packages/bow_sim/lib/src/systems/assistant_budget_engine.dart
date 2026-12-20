/// v61 Unified Corporate Budget Reservation & Liquidity Authorization Engine.
///
/// Prevents multiple assistants from double-spending the same corporate cash,
/// checks the ACTUAL paying company's ledger and cash liquidity (not only group
/// cash), tracks realized spend + active reservations + mandatory obligations +
/// player-reserved funds + emergency liquidity reserves without double counting,
/// and supports approval-time revalidation.
library;

import '../core/math_utils.dart';
import '../models/company.dart';
import '../models/empire_models.dart';
import '../models/enums.dart';
import '../models/v61_models.dart';
import '../models/world_state.dart';

class BudgetCheckResult {
  const BudgetCheckResult({
    required this.ok,
    required this.availableForPayerM,
    required this.reason,
  });

  final bool ok;
  final double availableForPayerM;
  final String reason;
}

class AssistantBudgetEngine {
  AssistantBudgetEngine._();

  static const int maxReservations = 64;

  static void pruneExpired(WorldState state) {
    final today = state.calendar.dayIndex;
    for (final r in state.v61.reservations) {
      if (r.isActive && r.expiresDay > 0 && today > r.expiresDay) {
        r.status = 'released';
      }
    }
    state.v61.reservations.removeWhere((r) => !r.isActive && today - r.createdDay > 30);
    if (state.v61.reservations.length > maxReservations) {
      state.v61.reservations.removeRange(maxReservations, state.v61.reservations.length);
    }
  }

  /// Total cash currently held by active reservations on [companyId].
  static double activeReservedM(WorldState state, String companyId, {String excludeActionKey = ''}) {
    var total = 0.0;
    for (final r in state.v61.reservations) {
      if (!r.isActive || r.payerCompanyId != companyId) continue;
      if (excludeActionKey.isNotEmpty && r.actionKey == excludeActionKey) continue;
      total += r.immediateM;
    }
    return SimMath.round2(total);
  }

  /// Total future commitments held by active reservations on [companyId].
  static double activeFutureReservedM(WorldState state, String companyId, {String excludeActionKey = ''}) {
    var total = 0.0;
    for (final r in state.v61.reservations) {
      if (!r.isActive || r.payerCompanyId != companyId) continue;
      if (excludeActionKey.isNotEmpty && r.actionKey == excludeActionKey) continue;
      total += r.futureCommitmentM;
    }
    return SimMath.round2(total);
  }

  /// One month of unavoidable operating obligations for a SINGLE company.
  static double companyMonthlyObligationsM(WorldState state, CompanyEntity comp) {
    var total = comp.weeklyOverheadM * 4.33;
    for (final l in comp.loans) {
      if (!l.isRepaid) total += l.balanceM * l.annualRate / 12.0;
    }
    for (final b in comp.bonds) {
      if (!b.redeemed) total += b.faceValueM * b.couponRateAnnual / 12.0;
    }
    for (final st in state.empire.gameStudios) {
      if (st.ownerCompanyId == comp.id) total += st.monthlyPayrollM + st.marketingBudgetMonthlyM;
    }
    for (final s in state.empire.socialPlatforms) {
      if (s.ownerCompanyId == comp.id) {
        total += s.marketingMonthlyM + s.creatorFundMonthlyM + s.moderationBudgetMonthlyM;
      }
    }
    for (final p in state.platforms) {
      if (p.ownerCompanyId == comp.id && p.active) {
        total += p.monthlyMarketingBudgetM + p.monthlyTechInvestmentM;
      }
    }
    for (final ch in state.cinemaChains) {
      if (ch.ownerCompanyId == comp.id) total += ch.screens * 0.0022 * 4.33;
    }
    return SimMath.round2(total);
  }

  /// Remaining unspent production budget committed directly to [companyId].
  /// Uses `m.spentM` (NOT `m.totalCostM`) so expensed marketing is never mixed
  /// into capitalized production obligations, and includes active Series seasons!
  static double companyOpenProjectCommitmentsM(WorldState state, String companyId) {
    var total = 0.0;
    for (final p in state.empire.gameProjects) {
      if (p.ownerCompanyId == companyId && !p.cancelled && p.stage.isPreLaunch) {
        total += p.remainingBudgetM;
      }
    }
    for (final m in state.movies) {
      if (m.ownerCompanyId != companyId) continue;
      if (m.phase == ProductionPhase.released || m.phase == ProductionPhase.cancelled) continue;
      final rem = m.budgetM - m.spentM;
      if (rem > 0) total += rem;
    }
    for (final s in state.series) {
      if (s.ownerCompanyId != companyId || s.status == 'cancelled') continue;
      final sn = s.currentSeason;
      if (sn == null || sn.phase == ProductionPhase.released || sn.phase == ProductionPhase.cancelled) continue;
      final rem = sn.totalBudgetM - sn.spentM;
      if (rem > 0) total += rem;
    }
    return SimMath.round2(total);
  }

  /// Computes cash actually free for a single paying company after reserves,
  /// player-protected funds, emergency liquidity, obligations, and reservations.
  static double freeCashForCompanyM(
    WorldState state,
    String payerCompanyId, {
    required double assistantMinReserveM,
    String excludeActionKey = '',
  }) {
    final comp = state.companyById(payerCompanyId);
    if (comp == null || !comp.isActive) return 0.0;
    final obligations = companyMonthlyObligationsM(state, comp);
    final reserved = activeReservedM(state, payerCompanyId, excludeActionKey: excludeActionKey);
    final isPlayerRoot = payerCompanyId == state.playerCompanyId;
    final playerProtected = isPlayerRoot ? state.v61.playerReservedCashM : 0.0;
    final emergencyFloor = isPlayerRoot ? state.v61.emergencyLiquidityM : 0.0;
    final floor = assistantMinReserveM + obligations + reserved + playerProtected + emergencyFloor;
    final free = comp.cashM - floor;
    return SimMath.round2(free < 0 ? 0.0 : free);
  }

  /// Validates an immediate + future + recurring expense against the paying
  /// company's real liquidity and debt limits.
  static BudgetCheckResult checkAffordability(
    WorldState state, {
    required String payerCompanyId,
    required AssistantProfile profile,
    required double immediateM,
    double futureCommitmentM = 0.0,
    double recurringMonthlyM = 0.0,
    String excludeActionKey = '',
    bool isDebtAction = false,
  }) {
    final comp = state.companyById(payerCompanyId);
    if (comp == null || !comp.isActive) {
      return const BudgetCheckResult(ok: false, availableForPayerM: 0, reason: 'paying company inactive');
    }
    if (state.empire.emergencyStop) {
      return const BudgetCheckResult(ok: false, availableForPayerM: 0, reason: 'emergency stop engaged');
    }
    final lim = profile.limits;
    if (isDebtAction && comp.totalDebtM + immediateM > lim.maxAuthorizedDebtM + 0.001) {
      return BudgetCheckResult(
        ok: false,
        availableForPayerM: 0,
        reason: 'exceeds max authorized debt (${SimMath.formatMoney(lim.maxAuthorizedDebtM)})',
      );
    }
    final free = freeCashForCompanyM(
      state,
      payerCompanyId,
      assistantMinReserveM: lim.minCashReserveM,
      excludeActionKey: excludeActionKey,
    );
    // Immediate cash must fit inside the company's actual free cash.
    if (immediateM > 0 && immediateM > free + 0.001) {
      return BudgetCheckResult(
        ok: false,
        availableForPayerM: free,
        reason: '${comp.name} free cash ${SimMath.formatMoney(free)} < ${SimMath.formatMoney(immediateM)}',
      );
    }
    // Future commitment + 3 months of recurring burn must also remain coverable
    // alongside already-held future reservations on the same company.
    final neededFuture = futureCommitmentM + recurringMonthlyM * 3.0;
    if (neededFuture > 0) {
      final heldFuture = activeFutureReservedM(state, payerCompanyId, excludeActionKey: excludeActionKey);
      final openProj = companyOpenProjectCommitmentsM(state, payerCompanyId);
      final liquidityHeadroom = comp.cashM - immediateM - activeReservedM(state, payerCompanyId, excludeActionKey: excludeActionKey) -
          (payerCompanyId == state.playerCompanyId ? state.v61.emergencyLiquidityM : 0.0);
      final requiredCover = (heldFuture + openProj + neededFuture) * 0.35;
      if (requiredCover > liquidityHeadroom + comp.creditLimitM * 0.25) {
        return BudgetCheckResult(
          ok: false,
          availableForPayerM: free,
          reason: '${comp.name} commitment cover insufficient for ${SimMath.formatMoney(neededFuture)}',
        );
      }
    }
    return BudgetCheckResult(ok: true, availableForPayerM: free, reason: 'within company liquidity');
  }

  /// Creates (or replaces) a cash/commitment reservation so competing assistants
  /// cannot commit the same dollars during the same planning cycle.
  static BudgetReservation reserve(
    WorldState state, {
    required String payerCompanyId,
    required String ownerRoleId,
    required String actionKey,
    required double immediateM,
    double futureCommitmentM = 0.0,
    double recurringMonthlyM = 0.0,
    int ttlDays = 21,
  }) {
    releaseByKey(state, actionKey);
    final res = BudgetReservation(
      id: state.ids.next(),
      payerCompanyId: payerCompanyId,
      ownerRoleId: ownerRoleId,
      actionKey: actionKey,
      immediateM: SimMath.round2(immediateM < 0 ? 0 : immediateM),
      futureCommitmentM: SimMath.round2(futureCommitmentM < 0 ? 0 : futureCommitmentM),
      recurringMonthlyM: SimMath.round2(recurringMonthlyM < 0 ? 0 : recurringMonthlyM),
      createdDay: state.calendar.dayIndex,
      expiresDay: state.calendar.dayIndex + ttlDays,
    );
    state.v61.reservations.insert(0, res);
    pruneExpired(state);
    return res;
  }

  static void releaseByKey(WorldState state, String actionKey) {
    for (final r in state.v61.reservations) {
      if (r.isActive && r.actionKey == actionKey) r.status = 'released';
    }
  }

  static void consumeByKey(WorldState state, String actionKey) {
    for (final r in state.v61.reservations) {
      if (r.isActive && r.actionKey == actionKey) r.status = 'consumed';
    }
  }
}
