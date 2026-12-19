/// Corporate accounting, debt instruments, equity, amortization, and balance
/// sheet models. Keeps loans, bonds, AR, liabilities, and equity explicit.
library;

import '../core/math_utils.dart';

class LoanRecord {
  LoanRecord({
    required this.id,
    required this.lenderName,
    required this.principalM,
    required this.balanceM,
    required this.annualRate,
    required this.startDay,
    required this.maturityDay,
  });

  final int id;
  final String lenderName;
  final double principalM;
  double balanceM;
  final double annualRate; // e.g. 0.065 = 6.5% APR
  final int startDay;
  final int maturityDay;

  bool get isRepaid => balanceM <= 0.001;

  Map<String, dynamic> toJson() => {
        'id': id,
        'lender': lenderName,
        'prin': principalM,
        'bal': balanceM,
        'rate': annualRate,
        'start': startDay,
        'mat': maturityDay,
      };

  factory LoanRecord.fromJson(Map<String, dynamic> j) => LoanRecord(
        id: j['id'] is num ? (j['id'] as num).toInt() : 0,
        lenderName: j['lender'] is String ? j['lender'] as String : 'Meridian Media Bank',
        principalM: j['prin'] is num ? (j['prin'] as num).toDouble() : 0,
        balanceM: j['bal'] is num ? (j['bal'] as num).toDouble() : 0,
        annualRate: j['rate'] is num ? (j['rate'] as num).toDouble() : 0.07,
        startDay: j['start'] is num ? (j['start'] as num).toInt() : 1,
        maturityDay: j['mat'] is num ? (j['mat'] as num).toInt() : 365,
      );
}

class BondRecord {
  BondRecord({
    required this.id,
    required this.faceValueM,
    required this.couponRateAnnual,
    required this.creditRating,
    required this.issueDay,
    required this.maturityDay,
    this.redeemed = false,
  });

  final int id;
  final double faceValueM;
  final double couponRateAnnual;
  final String creditRating; // AAA..CCC
  final int issueDay;
  final int maturityDay;
  bool redeemed;

  double get weeklyCouponM => SimMath.round4(faceValueM * couponRateAnnual / 52.0);

  Map<String, dynamic> toJson() => {
        'id': id,
        'face': faceValueM,
        'cpn': couponRateAnnual,
        'rat': creditRating,
        'iss': issueDay,
        'mat': maturityDay,
        'red': redeemed,
      };

  factory BondRecord.fromJson(Map<String, dynamic> j) => BondRecord(
        id: j['id'] is num ? (j['id'] as num).toInt() : 0,
        faceValueM: j['face'] is num ? (j['face'] as num).toDouble() : 0,
        couponRateAnnual: j['cpn'] is num ? (j['cpn'] as num).toDouble() : 0.06,
        creditRating: j['rat'] is String ? j['rat'] as String : 'BBB',
        issueDay: j['iss'] is num ? (j['iss'] as num).toInt() : 1,
        maturityDay: j['mat'] is num ? (j['mat'] as num).toInt() : 730,
        redeemed: j['red'] == true,
      );
}

class ReceivableItem {
  ReceivableItem({
    required this.id,
    required this.label,
    required this.amountM,
    required this.dueDay,
    required this.categoryId,
    this.settled = false,
  });

  final int id;
  final String label;
  final double amountM;
  final int dueDay;
  final String categoryId;
  bool settled;

  Map<String, dynamic> toJson() => {
        'id': id,
        'lbl': label,
        'amt': amountM,
        'due': dueDay,
        'cat': categoryId,
        'set': settled,
      };

  factory ReceivableItem.fromJson(Map<String, dynamic> j) => ReceivableItem(
        id: j['id'] is num ? (j['id'] as num).toInt() : 0,
        label: j['lbl'] is String ? j['lbl'] as String : '',
        amountM: j['amt'] is num ? (j['amt'] as num).toDouble() : 0,
        dueDay: j['due'] is num ? (j['due'] as num).toInt() : 1,
        categoryId: j['cat'] is String ? j['cat'] as String : 'other_operating',
        settled: j['set'] == true,
      );
}

class EquityState {
  EquityState({
    this.isPublic = false,
    this.sharesTotalM = 100.0,
    this.founderOwnership = 1.0, // 0..1
    this.sharePrice = 0.0,
    this.prevSharePrice = 0.0,
    this.dividendPerShareQuarterly = 0.0,
    this.investorCount = 0,
    List<double>? priceHistory,
  }) : priceHistory = List.of(priceHistory ?? const []);

  bool isPublic;
  double sharesTotalM;
  double founderOwnership;
  double sharePrice;
  double prevSharePrice;
  double dividendPerShareQuarterly;
  int investorCount;
  final List<double> priceHistory;

  double get marketCapM => isPublic ? SimMath.round2(sharesTotalM * sharePrice) : 0.0;

  Map<String, dynamic> toJson() => {
        'pub': isPublic,
        'sh': sharesTotalM,
        'own': founderOwnership,
        'px': sharePrice,
        'ppx': prevSharePrice,
        'div': dividendPerShareQuarterly,
        'inv': investorCount,
        'hist': priceHistory,
      };

  factory EquityState.fromJson(Map<String, dynamic> j) => EquityState(
        isPublic: j['pub'] == true,
        sharesTotalM: j['sh'] is num ? (j['sh'] as num).toDouble() : 100.0,
        founderOwnership: SimMath.clamp(
            j['own'] is num ? (j['own'] as num).toDouble() : 1.0, 0.0, 1.0),
        sharePrice: j['px'] is num ? (j['px'] as num).toDouble() : 0.0,
        prevSharePrice: j['ppx'] is num ? (j['ppx'] as num).toDouble() : 0.0,
        dividendPerShareQuarterly:
            j['div'] is num ? (j['div'] as num).toDouble() : 0.0,
        investorCount: j['inv'] is num ? (j['inv'] as num).toInt() : 0,
        priceHistory: j['hist'] is List
            ? (j['hist'] as List).whereType<num>().map((e) => e.toDouble()).toList()
            : const [],
      );
}

class CapitalizedContentAsset {
  CapitalizedContentAsset({
    required this.contentId,
    required this.title,
    required this.originalCostM,
    required this.remainingBookValueM,
    required this.amortizationMonthsTotal,
    required this.monthsElapsed,
  });

  final int contentId;
  final String title;
  final double originalCostM;
  double remainingBookValueM;
  final int amortizationMonthsTotal;
  int monthsElapsed;

  bool get fullyAmortized => remainingBookValueM <= 0.01;

  Map<String, dynamic> toJson() => {
        'id': contentId,
        't': title,
        'orig': originalCostM,
        'rem': remainingBookValueM,
        'tot': amortizationMonthsTotal,
        'el': monthsElapsed,
      };

  factory CapitalizedContentAsset.fromJson(Map<String, dynamic> j) =>
      CapitalizedContentAsset(
        contentId: j['id'] is num ? (j['id'] as num).toInt() : 0,
        title: j['t'] is String ? j['t'] as String : '',
        originalCostM: j['orig'] is num ? (j['orig'] as num).toDouble() : 0,
        remainingBookValueM: j['rem'] is num ? (j['rem'] as num).toDouble() : 0,
        amortizationMonthsTotal:
            j['tot'] is num ? (j['tot'] as num).toInt() : 36,
        monthsElapsed: j['el'] is num ? (j['el'] as num).toInt() : 0,
      );
}

class BalanceSheetSnapshot {
  const BalanceSheetSnapshot({
    required this.cashM,
    required this.accountsReceivableM,
    required this.contentAssetsM,
    required this.fixedAssetsM,
    required this.loansM,
    required this.bondsM,
    required this.contractCommitmentsM,
    required this.contentLiabilitiesM,
  });

  final double cashM;
  final double accountsReceivableM;
  final double contentAssetsM;
  final double fixedAssetsM;
  final double loansM;
  final double bondsM;
  final double contractCommitmentsM;
  final double contentLiabilitiesM;

  double get totalAssetsM =>
      SimMath.round2(cashM + accountsReceivableM + contentAssetsM + fixedAssetsM);
  double get totalDebtM => SimMath.round2(loansM + bondsM);
  double get totalLiabilitiesM =>
      SimMath.round2(totalDebtM + contractCommitmentsM + contentLiabilitiesM);
  double get equityM => SimMath.round2(totalAssetsM - totalLiabilitiesM);
}
