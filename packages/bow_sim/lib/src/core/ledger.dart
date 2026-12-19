/// Central transaction ledger & encapsulated cash account.
///
/// Every dollar of cash for any company (player or rival) moves ONLY through
/// [CompanyLedger.earn] / [CompanyLedger.spend]. Direct mutation of cash is
/// impossible because [_cash] is library-private.
///
/// Idempotency keys (`idempotencyKey`) guarantee that repeated ticks or
/// accidental double-calls can never book duplicate payments.
library;

import 'math_utils.dart';

enum BusinessDivision { movie, ott, games, social, cinema, corporate, expansion }

enum TxCategory {
  // Movie division revenue
  theatricalDomestic('theatrical_dom', BusinessDivision.movie, false),
  theatricalIntl('theatrical_intl', BusinessDivision.movie, false),
  presales('presales', BusinessDivision.movie, false),
  pay1Rights('pay1_rights', BusinessDivision.movie, false),
  pay2Rights('pay2_rights', BusinessDivision.movie, false),
  pvod('pvod', BusinessDivision.movie, false),
  physicalMedia('physical_media', BusinessDivision.movie, false),
  syndication('syndication', BusinessDivision.movie, false),
  formatRights('format_rights', BusinessDivision.movie, false),
  festivalPrize('festival_prize', BusinessDivision.movie, false),
  awardsBonus('awards_bonus', BusinessDivision.movie, false),
  taxIncentive('tax_incentive', BusinessDivision.movie, false),
  coFinance('co_finance', BusinessDivision.movie, false),
  insuranceClaim('insurance_claim', BusinessDivision.movie, false),
  ipLicensingIn('ip_licensing_in', BusinessDivision.movie, false),

  // Movie division expenses
  development('development', BusinessDivision.movie, false),
  talentFee('talent_fee', BusinessDivision.movie, false),
  production('production', BusinessDivision.movie, false),
  postProduction('post_production', BusinessDivision.movie, false),
  marketing('marketing', BusinessDivision.movie, false),
  distribution('distribution', BusinessDivision.movie, false),
  profitParticipation('profit_participation', BusinessDivision.movie, false),
  insurance('insurance', BusinessDivision.movie, false),
  reshoots('reshoots', BusinessDivision.movie, false),
  awardsCampaign('awards_campaign', BusinessDivision.movie, false),
  ipAcquisition('ip_acquisition', BusinessDivision.movie, false),

  // OTT division revenue
  ottSubscriptions('ott_subscriptions', BusinessDivision.ott, false),
  ottAds('ott_ads', BusinessDivision.ott, false),
  ottPpvTvod('ott_ppv_tvod', BusinessDivision.ott, false),
  ottBundles('ott_bundles', BusinessDivision.ott, false),
  seriesLicensing('series_licensing', BusinessDivision.ott, false),
  catalogLicensingOut('catalog_licensing_out', BusinessDivision.ott, false),

  // OTT division expenses
  ottTech('ott_tech', BusinessDivision.ott, false),
  ottBandwidth('ott_bandwidth', BusinessDivision.ott, false),
  ottMarketing('ott_marketing', BusinessDivision.ott, false),
  ottContentLicenseIn('ott_license_in', BusinessDivision.ott, false),
  seriesProduction('series_production', BusinessDivision.ott, false),
  ottOperations('ott_operations', BusinessDivision.ott, false),

  // Corporate & accounting
  overhead('overhead', BusinessDivision.corporate, false),
  interest('interest', BusinessDivision.corporate, false),
  prCrisis('pr_crisis', BusinessDivision.corporate, false),
  facilities('facilities', BusinessDivision.corporate, false),
  facilityUpkeep('facility_upkeep', BusinessDivision.corporate, false),
  acquisition('acquisition', BusinessDivision.corporate, true),
  divestiture('divestiture', BusinessDivision.corporate, true),
  amortization('amortization', BusinessDivision.corporate, false),
  corporateTax('corporate_tax', BusinessDivision.corporate, false),
  talentResiduals('talent_residuals', BusinessDivision.movie, false),
  restructuring('restructuring', BusinessDivision.corporate, true),
  otherOperating('other_operating', BusinessDivision.corporate, false),

  // Financing / balance sheet (excluded from operating net!)
  loanProceeds('loan_proceeds', BusinessDivision.corporate, true),
  loanRepayment('loan_repayment', BusinessDivision.corporate, true),
  bondProceeds('bond_proceeds', BusinessDivision.corporate, true),
  bondRepayment('bond_repayment', BusinessDivision.corporate, true),
  equityIssuance('equity_issuance', BusinessDivision.corporate, true),
  shareBuyback('share_buyback', BusinessDivision.corporate, true),
  dividend('dividend', BusinessDivision.corporate, true),

  // Game development & publishing division
  gameSales('game_sales', BusinessDivision.games, false),
  gameMicrotransactions('game_mtx', BusinessDivision.games, false),
  gameDlc('game_dlc', BusinessDivision.games, false),
  gameSubscriptions('game_subs', BusinessDivision.games, false),
  gameLicensingOut('game_licensing', BusinessDivision.games, false),

  gameDevelopment('game_dev', BusinessDivision.games, false),
  gameMarketing('game_marketing', BusinessDivision.games, false),
  gamePlatformFees('game_platform_fees', BusinessDivision.games, false),
  gameServerCosts('game_servers', BusinessDivision.games, false),
  gamePublishing('game_publishing', BusinessDivision.games, false),
  gameRoyalties('game_royalties', BusinessDivision.games, false),
  gameStudioPayroll('game_payroll', BusinessDivision.games, false),

  // Social platform division
  socialAds('social_ads', BusinessDivision.social, false),
  socialSubscriptions('social_subs', BusinessDivision.social, false),
  socialCreatorRevenue('social_creator_rev', BusinessDivision.social, false),
  socialLicensing('social_licensing', BusinessDivision.social, false),

  socialInfra('social_infra', BusinessDivision.social, false),
  socialModeration('social_moderation', BusinessDivision.social, false),
  socialCreatorPayouts('social_payouts', BusinessDivision.social, false),
  socialMarketing('social_marketing', BusinessDivision.social, false),
  socialProduct('social_product', BusinessDivision.social, false),

  // Cinema exhibition division
  cinemaExhibition('cinema_exhibition', BusinessDivision.cinema, false),
  cinemaConcessions('cinema_concessions', BusinessDivision.cinema, false),
  cinemaAdvertising('cinema_advertising', BusinessDivision.cinema, false),

  cinemaOperations('cinema_ops', BusinessDivision.cinema, false),
  cinemaMaintenance('cinema_maintenance', BusinessDivision.cinema, false),
  cinemaBooking('cinema_booking', BusinessDivision.cinema, false),

  // Intercompany / internal transfers — balance-sheet only so consolidated
  // statements never book the same dollar twice.
  intercompanyLicense('intercompany_license', BusinessDivision.corporate, true),
  intercompanyServices('intercompany_services', BusinessDivision.corporate, true),
  subsidiaryCapital('subsidiary_capital', BusinessDivision.corporate, true),

  // Optional expansion businesses (kept separate from Movie & OTT!)
  expansionRevenue('expansion_rev', BusinessDivision.expansion, false),
  expansionExpense('expansion_exp', BusinessDivision.expansion, false),
  expansionCapex('expansion_capex', BusinessDivision.expansion, true);

  const TxCategory(this.id, this.division, this.isBalanceSheet);
  final String id;
  final BusinessDivision division;
  final bool isBalanceSheet;

  static TxCategory fromId(String id) {
    for (final c in values) {
      if (c.id == id) return c;
    }
    return TxCategory.otherOperating;
  }
}

class LedgerPeriodSnapshot {
  LedgerPeriodSnapshot({
    required this.periodLabel,
    required this.endDay,
    required Map<String, double> byCategory,
    required this.closingCash,
  }) : byCategory = Map.of(byCategory);

  final String periodLabel;
  final int endDay;
  final Map<String, double> byCategory;
  final double closingCash;

  double get movieRevenue => _sumDiv(BusinessDivision.movie, positiveOnly: true);
  double get movieExpense => _sumDiv(BusinessDivision.movie, positiveOnly: false);
  double get movieOperatingNet => SimMath.round2(movieRevenue + movieExpense);

  double get ottRevenue => _sumDiv(BusinessDivision.ott, positiveOnly: true);
  double get ottExpense => _sumDiv(BusinessDivision.ott, positiveOnly: false);
  double get ottOperatingNet => SimMath.round2(ottRevenue + ottExpense);

  double get expansionNet => SimMath.round2(
      _sumDiv(BusinessDivision.expansion, positiveOnly: true) +
          _sumDiv(BusinessDivision.expansion, positiveOnly: false));

  double get corporateOperatingNet {
    var total = 0.0;
    byCategory.forEach((id, amt) {
      final cat = TxCategory.fromId(id);
      if (cat.division == BusinessDivision.corporate && !cat.isBalanceSheet) {
        total += amt;
      }
    });
    return SimMath.round2(total);
  }

  /// Consolidated operating profit (excludes balance-sheet / financing items).
  double get operatingProfit {
    var total = 0.0;
    byCategory.forEach((id, amt) {
      final cat = TxCategory.fromId(id);
      if (!cat.isBalanceSheet && cat != TxCategory.amortization) {
        total += amt;
      }
    });
    return SimMath.round2(total);
  }

  /// Net income including non-cash amortization / interest.
  double get netProfit {
    var total = 0.0;
    byCategory.forEach((id, amt) {
      final cat = TxCategory.fromId(id);
      if (!cat.isBalanceSheet) total += amt;
    });
    return SimMath.round2(total);
  }

  double get financingFlow {
    var total = 0.0;
    byCategory.forEach((id, amt) {
      final cat = TxCategory.fromId(id);
      if (cat.isBalanceSheet) total += amt;
    });
    return SimMath.round2(total);
  }

  double get totalRevenue {
    var total = 0.0;
    byCategory.forEach((id, amt) {
      final cat = TxCategory.fromId(id);
      if (!cat.isBalanceSheet && amt > 0) total += amt;
    });
    return SimMath.round2(total);
  }

  double get totalExpenses {
    var total = 0.0;
    byCategory.forEach((id, amt) {
      final cat = TxCategory.fromId(id);
      if (!cat.isBalanceSheet && amt < 0) total += amt;
    });
    return SimMath.round2(total);
  }

  double _sumDiv(BusinessDivision div, {required bool positiveOnly}) {
    var s = 0.0;
    byCategory.forEach((id, amt) {
      final cat = TxCategory.fromId(id);
      if (cat.division == div && !cat.isBalanceSheet) {
        if (positiveOnly && amt > 0) s += amt;
        if (!positiveOnly && amt < 0) s += amt;
      }
    });
    return SimMath.round2(s);
  }

  Map<String, dynamic> toJson() => {
        'p': periodLabel,
        'd': endDay,
        'c': byCategory,
        'cash': closingCash,
      };

  factory LedgerPeriodSnapshot.fromJson(Map<String, dynamic> j) {
    final raw = j['c'] is Map ? j['c'] as Map<dynamic, dynamic> : const <dynamic, dynamic>{};
    final cats = <String, double>{};
    raw.forEach((k, v) {
      if (v is num && v.isFinite) cats[k.toString()] = SimMath.round4(v.toDouble());
    });
    return LedgerPeriodSnapshot(
      periodLabel: j['p'] is String ? j['p'] as String : '',
      endDay: j['d'] is num ? (j['d'] as num).toInt() : 0,
      byCategory: cats,
      closingCash: j['cash'] is num ? SimMath.round2((j['cash'] as num).toDouble()) : 0.0,
    );
  }
}

class CompanyLedger {
  CompanyLedger({
    required double initialCash,
    this.maxWeeklyHistory = 52,
    this.maxMonthlyHistory = 36,
    this.maxQuarterlyHistory = 20,
    this.maxAnnualHistory = 50,
    this.maxIdempotencyKeys = 2000,
    Map<String, double>? weekTx,
    Map<String, double>? monthTx,
    Map<String, double>? quarterTx,
    Map<String, double>? yearTx,
    List<LedgerPeriodSnapshot>? weeklyHistory,
    List<LedgerPeriodSnapshot>? monthlyHistory,
    List<LedgerPeriodSnapshot>? quarterlyHistory,
    List<LedgerPeriodSnapshot>? annualHistory,
    List<String>? recentKeys,
    int duplicateBlocked = 0,
  })  : _cash = SimMath.round4(SimMath.finiteOr(initialCash, 0.0)),
        _weekTx = Map.of(weekTx ?? const {}),
        _monthTx = Map.of(monthTx ?? const {}),
        _quarterTx = Map.of(quarterTx ?? const {}),
        _yearTx = Map.of(yearTx ?? const {}),
        weeklyHistory = List.of(weeklyHistory ?? const []),
        monthlyHistory = List.of(monthlyHistory ?? const []),
        quarterlyHistory = List.of(quarterlyHistory ?? const []),
        annualHistory = List.of(annualHistory ?? const []),
        _recentKeys = List.of(recentKeys ?? const []),
        _keySet = Set.of(recentKeys ?? const []),
        _duplicateBlocked = duplicateBlocked;

  double _cash;
  final int maxWeeklyHistory;
  final int maxMonthlyHistory;
  final int maxQuarterlyHistory;
  final int maxAnnualHistory;
  final int maxIdempotencyKeys;

  final Map<String, double> _weekTx;
  final Map<String, double> _monthTx;
  final Map<String, double> _quarterTx;
  final Map<String, double> _yearTx;

  final List<LedgerPeriodSnapshot> weeklyHistory;
  final List<LedgerPeriodSnapshot> monthlyHistory;
  final List<LedgerPeriodSnapshot> quarterlyHistory;
  final List<LedgerPeriodSnapshot> annualHistory;

  final List<String> _recentKeys;
  final Set<String> _keySet;
  int _duplicateBlocked;

  double get cash => SimMath.round2(_cash);
  double get rawCash => _cash;
  int get duplicateBlockedCount => _duplicateBlocked;

  Map<String, double> get currentWeekTx => Map.unmodifiable(_weekTx);
  Map<String, double> get currentMonthTx => Map.unmodifiable(_monthTx);
  Map<String, double> get currentQuarterTx => Map.unmodifiable(_quarterTx);
  Map<String, double> get currentYearTx => Map.unmodifiable(_yearTx);

  double get currentWeekOperatingNet => _operatingNet(_weekTx);
  double get currentMonthOperatingNet => _operatingNet(_monthTx);
  double get currentQuarterOperatingNet => _operatingNet(_quarterTx);

  /// Books positive cash inflow through the single central writer.
  /// Returns `false` if rejected (non-finite, <=0, or duplicate key).
  bool earn(
    TxCategory category,
    double amount, {
    String? idempotencyKey,
  }) {
    if (!amount.isFinite || amount <= 0) return false;
    final rounded = SimMath.round4(amount);
    if (rounded <= 0) return false;
    if (idempotencyKey != null && !_claimKey(idempotencyKey)) {
      _duplicateBlocked++;
      return false;
    }
    _cash = SimMath.round4(_cash + rounded);
    _addToBuckets(category.id, rounded);
    return true;
  }

  /// Books negative cash outflow through the single central writer.
  /// Returns `false` if rejected (non-finite, <=0, or duplicate key).
  bool spend(
    TxCategory category,
    double amount, {
    String? idempotencyKey,
  }) {
    if (!amount.isFinite || amount <= 0) return false;
    final rounded = SimMath.round4(amount);
    if (rounded <= 0) return false;
    if (idempotencyKey != null && !_claimKey(idempotencyKey)) {
      _duplicateBlocked++;
      return false;
    }
    _cash = SimMath.round4(_cash - rounded);
    _addToBuckets(category.id, -rounded);
    return true;
  }

  /// Records a non-cash accounting entry (e.g., content amortization) into
  /// period P&L statements without altering actual cash balance.
  void recordNonCash(TxCategory category, double signedAmount, {String? idempotencyKey}) {
    if (!signedAmount.isFinite || signedAmount == 0) return;
    if (idempotencyKey != null && !_claimKey(idempotencyKey)) {
      _duplicateBlocked++;
      return;
    }
    _addToBuckets(category.id, SimMath.round4(signedAmount));
  }

  void _addToBuckets(String key, double delta) {
    _weekTx[key] = SimMath.round4((_weekTx[key] ?? 0.0) + delta);
    _monthTx[key] = SimMath.round4((_monthTx[key] ?? 0.0) + delta);
    _quarterTx[key] = SimMath.round4((_quarterTx[key] ?? 0.0) + delta);
    _yearTx[key] = SimMath.round4((_yearTx[key] ?? 0.0) + delta);
  }

  bool _claimKey(String key) {
    if (_keySet.contains(key)) return false;
    _keySet.add(key);
    _recentKeys.add(key);
    if (_recentKeys.length > maxIdempotencyKeys) {
      final oldest = _recentKeys.removeAt(0);
      _keySet.remove(oldest);
    }
    return true;
  }

  bool hasAppliedKey(String key) => _keySet.contains(key);

  LedgerPeriodSnapshot closeWeek(String label, int endDay) {
    final snap = LedgerPeriodSnapshot(
      periodLabel: label,
      endDay: endDay,
      byCategory: _weekTx,
      closingCash: cash,
    );
    weeklyHistory.add(snap);
    if (weeklyHistory.length > maxWeeklyHistory) {
      weeklyHistory.removeAt(0);
    }
    _weekTx.clear();
    return snap;
  }

  LedgerPeriodSnapshot closeMonth(String label, int endDay) {
    final snap = LedgerPeriodSnapshot(
      periodLabel: label,
      endDay: endDay,
      byCategory: _monthTx,
      closingCash: cash,
    );
    monthlyHistory.add(snap);
    if (monthlyHistory.length > maxMonthlyHistory) {
      monthlyHistory.removeAt(0);
    }
    _monthTx.clear();
    return snap;
  }

  LedgerPeriodSnapshot closeQuarter(String label, int endDay) {
    final snap = LedgerPeriodSnapshot(
      periodLabel: label,
      endDay: endDay,
      byCategory: _quarterTx,
      closingCash: cash,
    );
    quarterlyHistory.add(snap);
    if (quarterlyHistory.length > maxQuarterlyHistory) {
      quarterlyHistory.removeAt(0);
    }
    _quarterTx.clear();
    return snap;
  }

  LedgerPeriodSnapshot closeYear(String label, int endDay) {
    final snap = LedgerPeriodSnapshot(
      periodLabel: label,
      endDay: endDay,
      byCategory: _yearTx,
      closingCash: cash,
    );
    annualHistory.add(snap);
    if (annualHistory.length > maxAnnualHistory) {
      annualHistory.removeAt(0);
    }
    _yearTx.clear();
    return snap;
  }

  static double _operatingNet(Map<String, double> tx) {
    var total = 0.0;
    tx.forEach((id, amt) {
      final cat = TxCategory.fromId(id);
      if (!cat.isBalanceSheet && amt.isFinite) total += amt;
    });
    return SimMath.round2(total);
  }

  Map<String, dynamic> toJson() => {
        'cash': _cash,
        'weekTx': _weekTx,
        'monthTx': _monthTx,
        'quarterTx': _quarterTx,
        'yearTx': _yearTx,
        'wHist': weeklyHistory.map((e) => e.toJson()).toList(),
        'mHist': monthlyHistory.map((e) => e.toJson()).toList(),
        'qHist': quarterlyHistory.map((e) => e.toJson()).toList(),
        'yHist': annualHistory.map((e) => e.toJson()).toList(),
        'keys': _recentKeys,
        'dupBlocked': _duplicateBlocked,
      };

  static Map<String, double> _decodeMap(dynamic v) {
    if (v is! Map) return {};
    final out = <String, double>{};
    v.forEach((k, val) {
      if (val is num && val.isFinite) {
        out[k.toString()] = SimMath.round4(val.toDouble());
      }
    });
    return out;
  }

  static List<LedgerPeriodSnapshot> _decodeSnaps(dynamic v) {
    if (v is! List) return [];
    return v
        .whereType<Map<dynamic, dynamic>>()
        .map((m) => LedgerPeriodSnapshot.fromJson(
            m.map((k, val) => MapEntry(k.toString(), val))))
        .toList();
  }

  factory CompanyLedger.fromJson(Map<String, dynamic> j) => CompanyLedger(
        initialCash:
            j['cash'] is num ? (j['cash'] as num).toDouble() : 0.0,
        weekTx: _decodeMap(j['weekTx']),
        monthTx: _decodeMap(j['monthTx']),
        quarterTx: _decodeMap(j['quarterTx']),
        yearTx: _decodeMap(j['yearTx']),
        weeklyHistory: _decodeSnaps(j['wHist']),
        monthlyHistory: _decodeSnaps(j['mHist']),
        quarterlyHistory: _decodeSnaps(j['qHist']),
        annualHistory: _decodeSnaps(j['yHist']),
        recentKeys: j['keys'] is List
            ? (j['keys'] as List).map((e) => e.toString()).toList()
            : const [],
        duplicateBlocked: j['dupBlocked'] is num
            ? (j['dupBlocked'] as num).toInt()
            : 0,
      );
}
