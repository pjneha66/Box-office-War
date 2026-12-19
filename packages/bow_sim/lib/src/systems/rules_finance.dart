/// Pure corporate valuation, credit pricing, amortization, M&A pricing, and
/// cashflow forecasting rules shared by player, rivals, and finance UI.
library;

import '../core/math_utils.dart';
import '../models/company.dart';
import '../models/ott.dart';

class FinanceRules {
  FinanceRules._();

  /// Interest rate spread above base macro rate by credit rating.
  static double creditSpreadFor(String rating) => switch (rating) {
        'AAA' => 0.008,
        'AA' => 0.013,
        'A' => 0.019,
        'BBB' => 0.028,
        'BB' => 0.042,
        'B' => 0.062,
        'CCC' => 0.095,
        _ => 0.120,
      };

  /// Annual loan/bond APR for a company under current macro rate.
  static double borrowingApr(CompanyEntity company, double baseRate) =>
      SimMath.round4(SimMath.clamp(
          baseRate + creditSpreadFor(company.creditRating), 0.02, 0.24));

  /// Straight-line monthly content amortization expense (non-cash accounting).
  static double monthlyAmortization(double originalCostM, int totalMonths) {
    final m = totalMonths < 6 ? 6 : totalMonths;
    return SimMath.round4(originalCostM / m);
  }

  /// Enterprise value estimate ($M) combining studio operating earnings,
  /// balance-sheet net equity, owned screens, library, and OTT subscriber value.
  static double companyValuationM({
    required CompanyEntity company,
    required List<OttPlatform> ownedPlatforms,
  }) {
    final bs = company.balanceSheet();
    // Trailing annualized operating profit from last up to 12 monthly snapshots.
    final hist = company.ledger.monthlyHistory;
    final sample = hist.length > 12 ? hist.sublist(hist.length - 12) : hist;
    final annOpProfit = sample.isEmpty
        ? company.ledger.currentMonthOperatingNet * 12.0
        : (sample.fold(0.0, (s, e) => s + e.operatingProfit) / sample.length) * 12.0;

    final earningsValue = (annOpProfit * 9.5).clamp(0.0, 25000.0);
    final assetFloor = bs.fixedAssetsM + bs.contentAssetsM + company.cashM * 0.9;
    final ottValue = ownedPlatforms.fold(0.0, (s, p) {
      // Industry rule of thumb: ~$45–$140 per paid sub depending on ARPU & churn.
      final perSub = SimMath.clamp(
          p.currentArpuUsd * 12.0 * (1.1 - p.currentChurnRateMonthly * 6.0),
          12.0,
          165.0);
      return s + p.totalPaidSubscribersM * perSub;
    });
    final brandValue = company.reputation * 2.2;
    final grossEv = (earningsValue > assetFloor ? earningsValue * 0.65 + assetFloor * 0.35 : assetFloor) +
        ottValue +
        brandValue;
    return SimMath.round2(SimMath.clamp(grossEv - company.totalDebtM * 0.45, 5.0, 80000.0));
  }

  /// Acquisition offer price including control premium.
  static double acquisitionPriceM({
    required double enterpriseValueM,
    required double debtAssumedM,
    double controlPremium = 0.18,
  }) {
    final raw = enterpriseValueM * (1.0 + controlPremium) - debtAssumedM * 0.5;
    return SimMath.round2(SimMath.clamp(raw, 2.0, 100000.0));
  }

  /// One-time integration cost when merging acquired operations.
  static double integrationCostM(double purchasePriceM) =>
      SimMath.round2(SimMath.clamp(purchasePriceM * 0.08, 1.0, 180.0));
}
