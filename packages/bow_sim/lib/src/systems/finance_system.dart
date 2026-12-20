/// Corporate finance engine: loans, bonds, equity/IPO, share buybacks,
/// dividends, restructuring/bankruptcy, amortization, and unified forecasting.
///
/// Bugs fixed vs legacy editions:
/// - Interest is PAID in cash via ledger — NEVER capitalized onto principal!
/// - Negative cash automatically draws a short-term loan via `TxCategory.loanProceeds`.
/// - Bonds & loans BOTH count toward totalDebt, credit rating, and insolvency.
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../models/enums.dart';
import '../models/finance.dart';
import '../models/v52_models.dart';
import '../models/world_state.dart';
import 'rules_finance.dart';

class FinanceSystem {
  FinanceSystem._();

  static SimResult<LoanRecord> takeLoan(
    WorldState state, {
    required String companyId,
    required double amountM,
    int termYears = 5,
  }) {
    final comp = state.companyById(companyId);
    if (comp == null || !comp.isActive) return const SimResult.failure('Company not active.');
    final amt = SimMath.round2(amountM);
    if (amt <= 0.5) return const SimResult.failure('Minimum loan is \$0.5M.');
    if (comp.isPlayer && !state.sandboxMode && comp.totalDebtM + amt > comp.creditLimitM * 1.15) {
      return SimResult.failure(
          'Credit limit (${SimMath.formatMoney(comp.creditLimitM)}) exceeded.');
    }
    final apr = FinanceRules.borrowingApr(comp, state.economy.baseInterestRate);
    final loan = LoanRecord(
      id: state.ids.next(),
      lenderName: 'Meridian Media Bank',
      principalM: amt,
      balanceM: amt,
      annualRate: apr,
      startDay: state.calendar.dayIndex,
      maturityDay: state.calendar.dayIndex + termYears.clamp(1, 10) * 365,
    );
    comp.loans.add(loan);
    comp.ledger.earn(TxCategory.loanProceeds, amt, idempotencyKey: 'loan_${loan.id}');
    return SimResult.success(loan, 'Borrowed ${SimMath.formatMoney(amt)} at ${(apr * 100).toStringAsFixed(1)}% APR.');
  }

  static SimResult<double> repayLoan(
    WorldState state, {
    required String companyId,
    required double amountM,
    int loanId = 0,
  }) {
    final comp = state.companyById(companyId);
    if (comp == null) return const SimResult.failure('Company not found.');
    var remaining = SimMath.round2(amountM.clamp(0.0, comp.cashM.clamp(0.0, 100000.0)));
    if (remaining <= 0.05) return const SimResult.failure('Insufficient cash to repay debt.');
    var paid = 0.0;
    if (loanId > 0) {
      final target = comp.loans.where((l) => l.id == loanId && !l.isRepaid).firstOrNull;
      if (target == null) return const SimResult.failure('Selected loan not found or already repaid.');
      final pay = remaining < target.balanceM ? remaining : target.balanceM;
      target.balanceM = SimMath.round2(target.balanceM - pay);
      paid = SimMath.round2(pay);
    } else {
      for (final loan in comp.loans) {
        if (loan.isRepaid || remaining <= 0) continue;
        final pay = remaining < loan.balanceM ? remaining : loan.balanceM;
        loan.balanceM = SimMath.round2(loan.balanceM - pay);
        remaining = SimMath.round2(remaining - pay);
        paid = SimMath.round2(paid + pay);
      }
    }
    comp.loans.removeWhere((l) => l.isRepaid);
    if (paid <= 0) return const SimResult.failure('No active loans to repay.');
    comp.ledger.spend(TxCategory.loanRepayment, paid);
    return SimResult.success(
      paid,
      loanId > 0
          ? 'Repaid ${SimMath.formatMoney(paid)} on loan #$loanId.'
          : 'Repaid ${SimMath.formatMoney(paid)} of loan principal.',
    );
  }

  static SimResult<BondRecord> issueBond(
    WorldState state, {
    required String companyId,
    required double faceValueM,
    int termYears = 4,
  }) {
    final comp = state.companyById(companyId);
    if (comp == null || !comp.isActive) return const SimResult.failure('Company not active.');
    final activeBonds = comp.bonds.where((b) => !b.redeemed).length;
    if (activeBonds >= 5) return const SimResult.failure('Maximum 5 active bond series reached.');
    final face = SimMath.round2(faceValueM.clamp(10.0, 600.0));
    if (!state.sandboxMode && comp.totalDebtM + face > comp.creditLimitM * 1.25) {
      return SimResult.failure(
          'Credit limit (${SimMath.formatMoney(comp.creditLimitM)}) prevents issuing ${SimMath.formatMoney(face)} bond.');
    }
    if (comp.creditRating == 'CCC' || comp.creditRating == 'D') {
      return const SimResult.failure('Bond market closed to CCC/D rated issuers.');
    }
    final coupon = FinanceRules.borrowingApr(comp, state.economy.baseInterestRate) - 0.004;
    final bond = BondRecord(
      id: state.ids.next(),
      faceValueM: face,
      couponRateAnnual: SimMath.clamp(coupon, 0.025, 0.18),
      creditRating: comp.creditRating,
      issueDay: state.calendar.dayIndex,
      maturityDay: state.calendar.dayIndex + termYears.clamp(2, 10) * 365,
    );
    comp.bonds.add(bond);
    comp.ledger.earn(TxCategory.bondProceeds, face, idempotencyKey: 'bond_${bond.id}');
    return SimResult.success(bond, 'Issued ${SimMath.formatMoney(face)} ${bond.creditRating} bond at ${(bond.couponRateAnnual * 100).toStringAsFixed(1)}%.');
  }

  static SimResult<double> executeIpo(WorldState state, {required String companyId}) {
    final comp = state.companyById(companyId);
    if (comp == null || comp.equity.isPublic) {
      return const SimResult.failure('Company is already public or unavailable.');
    }
    if (comp.reputation < 48) {
      return const SimResult.failure('IPO requires at least 48 company reputation.');
    }
    final val = FinanceRules.companyValuationM(
      company: comp,
      ownedPlatforms: state.platformsOwnedBy(comp.id),
    );
    final floatShares = 25.0; // 25% sold to public
    final totalShares = 100.0;
    final raiseM = SimMath.round2((val * 0.25).clamp(25.0, 4000.0));
    comp.equity
      ..isPublic = true
      ..sharesTotalM = totalShares
      ..founderOwnership = 0.75
      ..sharePrice = SimMath.round2(val / totalShares)
      ..prevSharePrice = SimMath.round2(val / totalShares);
    comp.equity.priceHistory.add(comp.equity.sharePrice);
    comp.ledger.earn(TxCategory.equityIssuance, raiseM, idempotencyKey: 'ipo_${comp.id}');
    state.emitNews(
      category: NewsCategory.acquisition,
      headline: '${comp.name} goes public in ${SimMath.formatMoney(raiseM)} IPO',
      detail: 'Opened at \$${comp.equity.sharePrice.toStringAsFixed(2)}/share (${floatShares.toInt()}% public float).',
      sourceEntityType: 'company',
      sourceEntityId: comp.id,
      priority: 'important',
    );
    return SimResult.success(raiseM, 'IPO completed! Raised ${SimMath.formatMoney(raiseM)}.');
  }

  static SimResult<double> buybackShares(WorldState state, String companyId, double budgetM) {
    final comp = state.companyById(companyId);
    if (comp == null || !comp.equity.isPublic) {
      return const SimResult.failure('Company must be public to buy back shares.');
    }
    if (comp.cashM < budgetM || budgetM < 2.0) {
      return const SimResult.failure('Need sufficient cash (min \$2.0M) for buyback.');
    }
    final sharesBought = (budgetM / (comp.equity.sharePrice * 1.05))
        .clamp(0.0, comp.equity.sharesTotalM * 0.15);
    final buyFrac = sharesBought / comp.equity.sharesTotalM;
    comp.equity.sharesTotalM = SimMath.round2((comp.equity.sharesTotalM - sharesBought).clamp(20.0, 1000.0));
    comp.equity.sharePrice = SimMath.round2(comp.equity.sharePrice * (1.0 + buyFrac * 0.75));
    comp.ledger.spend(TxCategory.shareBuyback, budgetM);
    return SimResult.success(budgetM, 'Bought back ${sharesBought.toStringAsFixed(2)}M shares.');
  }

  static SimResult<double> payDividend(WorldState state, String companyId, double totalPayoutM) {
    final comp = state.companyById(companyId);
    if (comp == null || !comp.equity.isPublic) {
      return const SimResult.failure('Only public companies pay dividends.');
    }
    if (comp.cashM < totalPayoutM || totalPayoutM < 1.0) {
      return const SimResult.failure('Need sufficient cash (min \$1.0M) for dividend.');
    }
    comp.ledger.spend(TxCategory.dividend, totalPayoutM);
    comp.boardApproval = SimMath.clamp(comp.boardApproval + 4.0, 0, 100);
    return SimResult.success(totalPayoutM, 'Distributed ${SimMath.formatMoney(totalPayoutM)} dividend.');
  }

  /// Raises private equity investment (cooldown + ownership floor prevents unlimited minting!).
  static SimResult<double> raisePrivateInvestorRound(WorldState state, String companyId, double targetM) {
    final comp = state.companyById(companyId);
    if (comp == null || !comp.isActive) return const SimResult.failure('Company not active.');
    if (!state.sandboxMode && comp.equity.founderOwnership <= 0.25) {
      return const SimResult.failure('Founder stake at 25% floor — no further private dilution available.');
    }
    if (!state.sandboxMode && state.calendar.dayIndex - state.lastPrivateRoundDay < 180) {
      final wait = 180 - (state.calendar.dayIndex - state.lastPrivateRoundDay);
      return SimResult.failure('Investors need a cooling period ($wait days remaining).');
    }
    final maxAppetite = SimMath.round2((comp.reputation * 2.2 + 25.0).clamp(25.0, 220.0));
    final amount = SimMath.round2(targetM.clamp(5.0, maxAppetite));
    comp.equity.investorCount++;
    comp.equity.founderOwnership = SimMath.round4((comp.equity.founderOwnership * 0.90).clamp(0.25, 1.0));
    state.lastPrivateRoundDay = state.calendar.dayIndex;
    comp.ledger.earn(TxCategory.equityIssuance, amount, idempotencyKey: 'pe_${comp.id}_${state.calendar.dayIndex}');
    return SimResult.success(amount, 'Raised ${SimMath.formatMoney(amount)} investor equity (10% dilution).');
  }

  /// Weekly corporate tick: overhead, interest (NO double-count!), bond maturity,
  /// auto credit-line coverage via ledger, and bankruptcy / restructuring.
  static void tickWeekly(WorldState state) {
    final day = state.calendar.dayIndex;
    final wIdx = state.calendar.weekIndex;
    for (final comp in state.companies) {
      if (!comp.isActive) continue;

      // 1. Corporate overhead
      final oh = SimMath.round2(comp.weeklyOverheadM * state.difficulty.costMult);
      comp.ledger.spend(TxCategory.overhead, oh, idempotencyKey: 'oh_${comp.id}_w$wIdx');

      // 1b. Modest back-catalog residual & syndication annuity (net of 12% guild/talent residuals!)
      final libVal = state.titles
          .where((t) => t.ownerCompanyId == comp.id)
          .fold(0.0, (s, t) => s + t.catalogValueM);
      if (libVal > 0.5) {
        final annuity = SimMath.round2(
          (libVal * 0.00028 / state.difficulty.costMult).clamp(0.02, 0.95),
        );
        if (comp.ledger.earn(TxCategory.syndication, annuity, idempotencyKey: 'lib_${comp.id}_w$wIdx')) {
          final residuals = SimMath.round2(annuity * 0.12);
          if (residuals > 0.005) {
            comp.ledger.spend(TxCategory.talentResiduals, residuals, idempotencyKey: 'res_${comp.id}_w$wIdx');
          }
        }
      }

      var distressedThisWeek = false;
      // 2. Loan interest paid cleanly in cash (NOT added onto principal!)
      for (final loan in comp.loans) {
        if (loan.isRepaid) continue;
        final weeklyInt = SimMath.round4(loan.balanceM * loan.annualRate / 52.0);
        if (weeklyInt > 0) {
          comp.ledger.spend(TxCategory.interest, weeklyInt, idempotencyKey: 'li_${loan.id}_w$wIdx');
        }
        if (day >= loan.maturityDay) {
          if (comp.cashM >= loan.balanceM) {
            final pay = loan.balanceM;
            loan.balanceM = 0;
            comp.ledger.spend(TxCategory.loanRepayment, pay, idempotencyKey: 'lm_${loan.id}');
          } else {
            // Forced refinancing at +2.5% penalty APR + distress tick!
            loan.annualRate = SimMath.clamp(loan.annualRate + 0.025, 0.05, 0.24);
            loan.maturityDay = day + 365;
            if (!distressedThisWeek) {
              comp.weeksInDistress++;
              distressedThisWeek = true;
            }
          }
        }
      }
      comp.loans.removeWhere((l) => l.isRepaid);

      // 3. Bond coupons & maturity
      for (final bond in comp.bonds) {
        if (bond.redeemed) continue;
        comp.ledger.spend(TxCategory.interest, bond.weeklyCouponM, idempotencyKey: 'bc_${bond.id}_w$wIdx');
        if (day >= bond.maturityDay) {
          bond.redeemed = true;
          comp.ledger.spend(TxCategory.bondRepayment, bond.faceValueM, idempotencyKey: 'bm_${bond.id}');
        }
      }

      // 4. Settle due accounts receivable
      for (final ar in comp.receivables) {
        if (!ar.settled && ar.dueDay <= day) {
          ar.settled = true;
          comp.ledger.earn(TxCategory.fromId(ar.categoryId), ar.amountM, idempotencyKey: 'ar_${ar.id}');
        }
      }
      comp.receivables.removeWhere((r) => r.settled);

      // 5. Never mutate cash directly — if negative, draw an emergency credit-line loan!
      if (comp.cashM < 0) {
        final deficit = SimMath.round2(-comp.cashM + 0.5);
        final loan = LoanRecord(
          id: state.ids.next(),
          lenderName: 'Emergency Revolving Credit',
          principalM: deficit,
          balanceM: deficit,
          annualRate: 0.115,
          startDay: day,
          maturityDay: day + 365 * 2,
        );
        comp.loans.add(loan);
        comp.ledger.earn(TxCategory.loanProceeds, deficit, idempotencyKey: 'revolver_${comp.id}_w$wIdx');
      }

      // 6. Insolvency / Bankruptcy check (player & rivals follow identical rules!)
      if (comp.isPlayer && state.sandboxMode) {
        comp.weeksInDistress = 0;
        continue;
      }
      final netDebt = comp.totalDebtM - comp.cashM;
      if (netDebt > comp.creditLimitM * 1.25) {
        if (!distressedThisWeek) comp.weeksInDistress++;
        if (comp.weeksInDistress == 4 && comp.isPlayer) {
          state.emitNews(
            category: NewsCategory.financialCrisis,
            headline: 'Liquidity warning: ${comp.name} near insolvency',
            detail: 'Net debt (${SimMath.formatMoney(netDebt)}) exceeds credit ceiling (${SimMath.formatMoney(comp.creditLimitM)}).',
            sourceEntityType: 'company',
            sourceEntityId: comp.id,
            priority: 'important',
          );
        }
        if (comp.weeksInDistress >= 10) {
          comp.bankrupt = true;
          state.emitNews(
            category: NewsCategory.bankruptcy,
            headline: '${comp.name} files for bankruptcy',
            detail: 'Excessive debt (${SimMath.formatMoney(comp.totalDebtM)}) exhausted restructuring options.',
            sourceEntityType: 'company',
            sourceEntityId: comp.id,
            priority: 'important',
          );
          if (comp.isPlayer) {
            state.gameOver = true;
            state.gameOverTitle = 'Chapter 11 Insolvency';
            state.gameOverReason = '${comp.name} stayed beyond its credit ceiling for 10 weeks.';
          }
        }
      } else {
        comp.weeksInDistress = 0;
      }
    }
  }

  /// Quarterly corporate income tax booked cleanly via the central ledger.
  /// Taxes only positive quarterly operating profit (losses owe zero tax).
  static void tickQuarterly(WorldState state) {
    final qKey = '${state.calendar.year}_q${state.calendar.current.quarter}';
    for (final comp in state.companies) {
      if (!comp.isActive) continue;
      final qNet = comp.ledger.currentQuarterOperatingNet;
      if (qNet > 2.0) {
        final tax = SimMath.round2(qNet * 0.18);
        if (tax > 0.05) {
          comp.ledger.spend(
            TxCategory.corporateTax,
            tax,
            idempotencyKey: 'ctax_${comp.id}_$qKey',
          );
        }
      }
    }
  }

  /// Monthly non-cash content amortization & public stock re-pricing.
  static void tickMonthly(WorldState state) {
    final mIdx = '${state.calendar.year}_${state.calendar.current.month}';
    for (final comp in state.companies) {
      if (!comp.isActive) continue;
      for (final asset in comp.contentAssets) {
        if (asset.fullyAmortized) continue;
        final amort = FinanceRules.monthlyAmortization(
          asset.originalCostM,
          asset.amortizationMonthsTotal,
        ).clamp(0.0, asset.remainingBookValueM);
        asset.remainingBookValueM = SimMath.round4(asset.remainingBookValueM - amort);
        asset.monthsElapsed++;
        comp.ledger.recordNonCash(
          TxCategory.amortization,
          -amort,
          idempotencyKey: 'am_${asset.contentId}_$mIdx',
        );
      }
      comp.contentAssets.removeWhere((a) => a.fullyAmortized);

      if (comp.equity.isPublic) {
        final fairVal = FinanceRules.companyValuationM(
          company: comp,
          ownedPlatforms: state.platformsOwnedBy(comp.id),
        );
        final targetPx = SimMath.clamp(fairVal / comp.equity.sharesTotalM, 0.5, 999.0);
        comp.equity.prevSharePrice = comp.equity.sharePrice;
        comp.equity.sharePrice = SimMath.round2(
          SimMath.clamp(
            comp.equity.sharePrice + (targetPx - comp.equity.sharePrice) * 0.25 + state.rng.gauss(stdDev: 0.2),
            0.5,
            1999.0,
          ),
        );
        comp.equity.priceHistory.add(comp.equity.sharePrice);
        if (comp.equity.priceHistory.length > 60) comp.equity.priceHistory.removeAt(0);
      }
    }
  }

  /// Forward 12-week consolidated cashflow forecast incorporating scheduled
  /// production burn, corporate overhead, debt interest, theatrical run rate,
  /// and active OTT monthly profitability.
  static List<double> cashflowForecast12Weeks(WorldState state, String companyId) {
    final comp = state.companyById(companyId);
    if (comp == null) return const [];
    final out = <double>[comp.cashM];
    var cash = comp.cashM;
    final weeklyOh = comp.weeklyOverheadM * state.difficulty.costMult;
    final weeklyDebt = comp.loans.fold(0.0, (s, l) => s + l.balanceM * l.annualRate / 52.0) +
        comp.bonds.where((b) => !b.redeemed).fold(0.0, (s, b) => s + b.weeklyCouponM);
    final ottWeekly = state.platformsOwnedBy(companyId).fold(0.0, (s, p) => s + p.currentOperatingProfitMonthlyM / 4.33);
    final activeMovies = state.movies.where((m) =>
        m.ownerCompanyId == companyId &&
        (m.phase == ProductionPhase.preProduction ||
            m.phase == ProductionPhase.shooting ||
            m.phase == ProductionPhase.postProduction)).toList();
    final weeklyProd = activeMovies.fold(0.0, (s, m) {
      final share = m.phase == ProductionPhase.shooting ? 0.66 : (m.phase == ProductionPhase.postProduction ? 0.22 : 0.12);
      final weeks = (m.phase == ProductionPhase.shooting ? m.shootWeeks : (m.phase == ProductionPhase.postProduction ? m.postWeeks : m.preWeeks)).clamp(1, 30);
      return s + m.budgetBaselineM * share / weeks;
    });
    final runningTheatrical = state.movies
        .where((m) => m.ownerCompanyId == companyId && m.inTheaters)
        .fold(0.0, (s, m) => s + (m.studioRentalsTotalM > 0 ? m.studioRentalsTotalM * 0.22 : m.budgetM * 0.12));

    for (var w = 1; w <= 12; w++) {
      final decay = SimMath.powSafe(0.76, w - 1);
      final net = ottWeekly + runningTheatrical * decay - weeklyOh - weeklyDebt - (w <= 8 ? weeklyProd : 0);
      cash = SimMath.round2(cash + net);
      out.add(cash);
    }
    return out;
  }

  /// Structured 12-week or 12-month financial forecast separating firm
  /// contractual commitments from uncertain theatrical/OTT revenue ranges and
  /// downside stress cash reserves (Phase 6).
  static StructuredFinancialForecast structuredForecast(
    WorldState state,
    String companyId, {
    required bool monthly, // false = 12 weeks, true = 12 months
  }) {
    final comp = state.companyById(companyId);
    if (comp == null) {
      return const StructuredFinancialForecast(
        horizonLabel: 'N/A',
        points: [],
        totalFirmCommitmentsM: 0,
        totalDebtDueM: 0,
        downsideMinCashM: 0,
        warningSummary: 'Company not found.',
      );
    }
    final mult = monthly ? 4.33 : 1.0;
    final ohPer = SimMath.round2(comp.weeklyOverheadM * state.difficulty.costMult * mult);
    final debtIntPer = SimMath.round2(
      (comp.loans.fold(0.0, (s, l) => s + l.balanceM * l.annualRate / 52.0) +
              comp.bonds.where((b) => !b.redeemed).fold(0.0, (s, b) => s + b.weeklyCouponM)) *
          mult,
    );
    final openCommM = state.commissions
        .where((cm) => cm.commissioningCompanyId == companyId && !cm.isDelivered && !cm.isCancelled)
        .fold(0.0, (s, cm) => s + (cm.totalBudgetM - cm.paidSoFarM));
    final licPer = SimMath.round2(openCommM / (monthly ? 6.0 : 12.0));
    final mktPer = SimMath.round2(
      state.platformsOwnedBy(companyId).fold(0.0, (s, p) => s + p.monthlyMarketingBudgetM) / (monthly ? 1.0 : 4.33),
    );
    final ottBase = state.platformsOwnedBy(companyId).fold(
      0.0,
      (s, p) => s + p.currentSubRevenueMonthlyM + p.currentAdRevenueMonthlyM,
    ) / (monthly ? 1.0 : 4.33);
    final ottCostBase = state.platformsOwnedBy(companyId).fold(
      0.0,
      (s, p) => s + (p.currentSubRevenueMonthlyM + p.currentAdRevenueMonthlyM - p.currentOperatingProfitMonthlyM),
    ) / (monthly ? 1.0 : 4.33);
    final prodPer = state.movies
        .where((m) =>
            m.ownerCompanyId == companyId &&
            (m.phase == ProductionPhase.preProduction ||
                m.phase == ProductionPhase.shooting ||
                m.phase == ProductionPhase.postProduction))
        .fold(0.0, (s, m) {
          final w = (m.shootWeeks + m.postWeeks).clamp(4, 30);
          return s + (m.budgetBaselineM / w) * mult;
        });
    final thRun = state.movies
        .where((m) => m.ownerCompanyId == companyId && m.inTheaters)
        .fold(0.0, (s, m) => s + (m.studioRentalsTotalM > 0 ? m.studioRentalsTotalM * 0.16 : m.budgetM * 0.10)) *
        (monthly ? 2.1 : 1.0);

    var cashBase = comp.cashM;
    var cashDown = comp.cashM;
    var totalFirm = 0.0;
    var totalDebt = 0.0;
    var minDown = cashDown;
    final pts = <ForecastPeriodPoint>[];
    final baseDay = state.calendar.dayIndex;

    for (var i = 1; i <= 12; i++) {
      final winStart = monthly ? baseDay + (((i - 1) * 365) ~/ 12) : baseDay + (i - 1) * 7;
      final winEnd = monthly ? baseDay + ((i * 365) ~/ 12) : baseDay + i * 7;
      final maturingPrincipal = comp.loans
              .where((l) => !l.isRepaid && l.maturityDay > winStart && l.maturityDay <= winEnd)
              .fold(0.0, (s, l) => s + l.balanceM) +
          comp.bonds
              .where((b) => !b.redeemed && b.maturityDay > winStart && b.maturityDay <= winEnd)
              .fold(0.0, (s, b) => s + b.faceValueM);
      final debtThisPeriod = SimMath.round2(debtIntPer + maturingPrincipal);

      final decay = SimMath.powSafe(monthly ? 0.58 : 0.78, i - 1);
      final prodThis = i <= (monthly ? 4 : 8) ? prodPer : 0.0;
      final firm = SimMath.round2(ohPer + debtThisPeriod + prodThis + licPer + mktPer + (ottCostBase * 0.65));
      final thLow = SimMath.round2(thRun * decay * 0.55);
      final thHigh = SimMath.round2(thRun * decay * 1.45);
      final ottLow = SimMath.round2(ottBase * 0.80);
      final ottHigh = SimMath.round2(ottBase * 1.22);

      final midRev = (thLow + thHigh) * 0.5 + (ottLow + ottHigh) * 0.5;
      cashBase = SimMath.round2(cashBase + midRev - firm);
      cashDown = SimMath.round2(cashDown + thLow + ottLow - firm * 1.08);
      if (cashDown < minDown) minDown = cashDown;
      totalFirm += firm;
      totalDebt += debtThisPeriod;

      pts.add(ForecastPeriodPoint(
        label: monthly ? 'M+$i' : 'W+$i',
        cashBaseM: cashBase,
        cashDownsideM: cashDown,
        firmCommitmentsM: firm,
        debtRepaymentsM: debtThisPeriod,
        licensingObligationsM: licPer,
        marketingObligationsM: mktPer,
        theatricalLowM: thLow,
        theatricalHighM: thHigh,
        ottLowM: ottLow,
        ottHighM: ottHigh,
      ));
    }

    final warn = minDown < 0
        ? 'Downside stress shows liquidity gap (${SimMath.formatMoney(minDown)}). Secure financing or trim commitments.'
        : (minDown < ohPer * 3
            ? 'Thin liquidity buffer in downside scenario (${SimMath.formatMoney(minDown)}).'
            : 'Healthy projected liquidity across committed & downside cases.');

    return StructuredFinancialForecast(
      horizonLabel: monthly ? '12-Month Outlook' : '12-Week Outlook',
      points: pts,
      totalFirmCommitmentsM: SimMath.round2(totalFirm),
      totalDebtDueM: SimMath.round2(totalDebt),
      downsideMinCashM: SimMath.round2(minDown),
      warningSummary: warn,
    );
  }
}
