/// Unified Company entity used identically by the player and every AI rival.
/// Guarantees every rival operates under the exact same accounting, debt,
/// valuation, and bankruptcy rules as the player.
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import 'enums.dart';
import 'finance.dart';

class CompanyEntity {
  CompanyEntity({
    required this.id,
    required this.name,
    required this.kind,
    required this.strategy,
    required this.homeMarketId,
    required this.isPlayer,
    required this.ledger,
    this.reputation = 40.0,
    this.aggression = 0.65,
    this.weeklyOverheadM = 0.8,
    this.ownedCinemaScreens = 0,
    this.fixedAssetValueM = 20.0,
    this.marketShareBo = 0.0,
    this.marketShareOtt = 0.0,
    this.leadershipName = 'Executive Board',
    this.leadershipTenureYears = 1,
    this.strategyChangesCount = 0,
    this.bankrupt = false,
    this.acquiredByCompanyId = '',
    this.weeksInDistress = 0,
    this.contentCommitmentsM = 0.0,
    this.contentLiabilitiesM = 0.0,
    this.languages = const ['English'],
    this.ytdBoxOfficeM = 0.0,
    this.lifetimeBoxOfficeM = 0.0,
    this.awardsCount = 0,
    this.boardApproval = 65.0,
    EquityState? equity,
    List<LoanRecord>? loans,
    List<BondRecord>? bonds,
    List<ReceivableItem>? receivables,
    List<CapitalizedContentAsset>? contentAssets,
    this.parentCompanyId = '',
    this.divisionId = '',
    Map<String, int>? facilities,
    Map<String, int>? expansions,
  })  : equity = equity ?? EquityState(),
        loans = List.of(loans ?? const []),
        bonds = List.of(bonds ?? const []),
        receivables = List.of(receivables ?? const []),
        contentAssets = List.of(contentAssets ?? const []),
        facilities = Map.of(facilities ?? const {}),
        expansions = Map.of(expansions ?? const {});

  final String id;
  String name;
  CompanyKind kind;
  RivalStrategy strategy;
  String homeMarketId;
  final bool isPlayer;
  final CompanyLedger ledger;

  double reputation; // 5..100
  double aggression; // 0..1
  double weeklyOverheadM;
  int ownedCinemaScreens;
  double fixedAssetValueM;
  double marketShareBo;
  double marketShareOtt;
  String leadershipName;
  int leadershipTenureYears;
  int strategyChangesCount;
  bool bankrupt;
  String acquiredByCompanyId;
  int weeksInDistress;
  double contentCommitmentsM;
  double contentLiabilitiesM;
  List<String> languages;
  double ytdBoxOfficeM;
  double lifetimeBoxOfficeM;
  int awardsCount;
  double boardApproval;

  /// Corporate group linkage (v60). Empty = independent / parent company.
  String parentCompanyId;
  String divisionId; // e.g. 'games', 'social', 'cinema', 'ott'

  final EquityState equity;
  final List<LoanRecord> loans;
  final List<BondRecord> bonds;
  final List<ReceivableItem> receivables;
  final List<CapitalizedContentAsset> contentAssets;
  final Map<String, int> facilities; // e.g., soundstage, vfx_lab, post_house, marketing_unit
  final Map<String, int> expansions; // ExpansionType.id -> level 0..5

  bool get isActive => !bankrupt && acquiredByCompanyId.isEmpty;

  double get cashM => ledger.cash;

  double get totalLoansM => SimMath.round2(
      loans.where((l) => !l.isRepaid).fold(0.0, (s, l) => s + l.balanceM));

  double get totalBondsM => SimMath.round2(
      bonds.where((b) => !b.redeemed).fold(0.0, (s, b) => s + b.faceValueM));

  double get totalDebtM => SimMath.round2(totalLoansM + totalBondsM);

  double get accountsReceivableM => SimMath.round2(
      receivables.where((r) => !r.settled).fold(0.0, (s, r) => s + r.amountM));

  double get capitalizedContentValueM => SimMath.round2(
      contentAssets.where((a) => !a.fullyAmortized).fold(0.0, (s, a) => s + a.remainingBookValueM));

  BalanceSheetSnapshot balanceSheet() => BalanceSheetSnapshot(
        cashM: cashM,
        accountsReceivableM: accountsReceivableM,
        contentAssetsM: capitalizedContentValueM,
        fixedAssetsM: SimMath.round2(fixedAssetValueM + ownedCinemaScreens * 0.08),
        loansM: totalLoansM,
        bondsM: totalBondsM,
        contractCommitmentsM: SimMath.round2(contentCommitmentsM),
        contentLiabilitiesM: SimMath.round2(contentLiabilitiesM),
      );

  /// Credit rating derived strictly from debt/equity and profitability.
  String get creditRating {
    final bs = balanceSheet();
    final netDebt = totalDebtM - cashM;
    final eq = bs.equityM;
    if (bankrupt) return 'D';
    if (netDebt <= 0 && eq > 100) return 'AAA';
    if (eq <= 0) return 'CCC';
    final ratio = netDebt / eq;
    if (ratio < 0.25) return 'AA';
    if (ratio < 0.55) return 'A';
    if (ratio < 1.0) return 'BBB';
    if (ratio < 1.7) return 'BB';
    if (ratio < 2.5) return 'B';
    return 'CCC';
  }

  /// Dynamic borrowing ceiling used identically for player & rivals.
  double get creditLimitM {
    final bs = balanceSheet();
    return SimMath.round2(
        (60.0 + reputation * 1.8 + bs.fixedAssetsM * 0.45 + bs.contentAssetsM * 0.35 + equity.marketCapM * 0.15)
            .clamp(40.0, 6000.0));
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'n': name,
        'k': kind.id,
        'st': strategy.id,
        'hm': homeMarketId,
        'pl': isPlayer,
        'led': ledger.toJson(),
        'rep': reputation,
        'agg': aggression,
        'oh': weeklyOverheadM,
        'scr': ownedCinemaScreens,
        'fix': fixedAssetValueM,
        'boS': marketShareBo,
        'ottS': marketShareOtt,
        'lead': leadershipName,
        'ten': leadershipTenureYears,
        'sc': strategyChangesCount,
        'bk': bankrupt,
        'acq': acquiredByCompanyId,
        'wd': weeksInDistress,
        'cc': contentCommitmentsM,
        'cl': contentLiabilitiesM,
        'lang': languages,
        'ytd': ytdBoxOfficeM,
        'life': lifetimeBoxOfficeM,
        'aw': awardsCount,
        'brd': boardApproval,
        'par': parentCompanyId,
        'div': divisionId,
        'eq': equity.toJson(),
        'loans': loans.map((l) => l.toJson()).toList(),
        'bonds': bonds.map((b) => b.toJson()).toList(),
        'ar': receivables.map((r) => r.toJson()).toList(),
        'ca': contentAssets.map((a) => a.toJson()).toList(),
        'fac': facilities,
        'exp': expansions,
      };

  factory CompanyEntity.fromJson(Map<String, dynamic> j) {
    final loansRaw = j['loans'] is List ? j['loans'] as List<dynamic> : const <dynamic>[];
    final bondsRaw = j['bonds'] is List ? j['bonds'] as List<dynamic> : const <dynamic>[];
    final arRaw = j['ar'] is List ? j['ar'] as List<dynamic> : const <dynamic>[];
    final caRaw = j['ca'] is List ? j['ca'] as List<dynamic> : const <dynamic>[];
    final facRaw = j['fac'] is Map ? j['fac'] as Map<dynamic, dynamic> : const <dynamic, dynamic>{};
    final expRaw = j['exp'] is Map ? j['exp'] as Map<dynamic, dynamic> : const <dynamic, dynamic>{};
    return CompanyEntity(
      id: j['id'] is String ? j['id'] as String : 'player',
      name: j['n'] is String ? j['n'] as String : 'Studio',
      kind: CompanyKind.fromId(j['k'] is String ? j['k'] as String : 'studio'),
      strategy: RivalStrategy.fromId(j['st'] is String ? j['st'] as String : 'blockbuster'),
      homeMarketId: j['hm'] is String ? j['hm'] as String : 'us_ca',
      isPlayer: j['pl'] == true,
      ledger: j['led'] is Map
          ? CompanyLedger.fromJson((j['led'] as Map<dynamic, dynamic>)
              .map((k, v) => MapEntry(k.toString(), v)))
          : CompanyLedger(initialCash: 50),
      reputation: SimMath.clamp(j['rep'] is num ? (j['rep'] as num).toDouble() : 40, 5, 100),
      aggression: SimMath.clamp(j['agg'] is num ? (j['agg'] as num).toDouble() : 0.65, 0, 1),
      weeklyOverheadM: j['oh'] is num ? (j['oh'] as num).toDouble() : 0.8,
      ownedCinemaScreens: j['scr'] is num ? (j['scr'] as num).toInt() : 0,
      fixedAssetValueM: j['fix'] is num ? (j['fix'] as num).toDouble() : 20,
      marketShareBo: j['boS'] is num ? (j['boS'] as num).toDouble() : 0,
      marketShareOtt: j['ottS'] is num ? (j['ottS'] as num).toDouble() : 0,
      leadershipName: j['lead'] is String ? j['lead'] as String : 'Executive Board',
      leadershipTenureYears: j['ten'] is num ? (j['ten'] as num).toInt() : 1,
      strategyChangesCount: j['sc'] is num ? (j['sc'] as num).toInt() : 0,
      bankrupt: j['bk'] == true,
      acquiredByCompanyId: j['acq'] is String ? j['acq'] as String : '',
      weeksInDistress: j['wd'] is num ? (j['wd'] as num).toInt() : 0,
      contentCommitmentsM: j['cc'] is num ? (j['cc'] as num).toDouble() : 0,
      contentLiabilitiesM: j['cl'] is num ? (j['cl'] as num).toDouble() : 0,
      languages: j['lang'] is List ? (j['lang'] as List).whereType<String>().toList() : const ['English'],
      ytdBoxOfficeM: j['ytd'] is num ? (j['ytd'] as num).toDouble() : 0,
      lifetimeBoxOfficeM: j['life'] is num ? (j['life'] as num).toDouble() : 0,
      awardsCount: j['aw'] is num ? (j['aw'] as num).toInt() : 0,
      boardApproval: SimMath.clamp(j['brd'] is num ? (j['brd'] as num).toDouble() : 65, 0, 100),
      parentCompanyId: j['par'] is String ? j['par'] as String : '',
      divisionId: j['div'] is String ? j['div'] as String : '',
      equity: j['eq'] is Map
          ? EquityState.fromJson((j['eq'] as Map<dynamic, dynamic>)
              .map((k, v) => MapEntry(k.toString(), v)))
          : EquityState(),
      loans: loansRaw.whereType<Map<dynamic, dynamic>>().map((m) => LoanRecord.fromJson(m.map((k, v) => MapEntry(k.toString(), v)))).toList(),
      bonds: bondsRaw.whereType<Map<dynamic, dynamic>>().map((m) => BondRecord.fromJson(m.map((k, v) => MapEntry(k.toString(), v)))).toList(),
      receivables: arRaw.whereType<Map<dynamic, dynamic>>().map((m) => ReceivableItem.fromJson(m.map((k, v) => MapEntry(k.toString(), v)))).toList(),
      contentAssets: caRaw.whereType<Map<dynamic, dynamic>>().map((m) => CapitalizedContentAsset.fromJson(m.map((k, v) => MapEntry(k.toString(), v)))).toList(),
      facilities: facRaw.map((k, v) => MapEntry(k.toString(), v is num ? v.toInt() : 0)),
      expansions: expRaw.map((k, v) => MapEntry(k.toString(), v is num ? v.toInt() : 0)),
    );
  }
}
