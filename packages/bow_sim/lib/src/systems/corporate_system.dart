/// v60 corporate group management: separately managed subsidiaries, capital
/// allocation, dividends, divestitures and consolidated (eliminated) accounts.
///
/// Every subsidiary is a real [CompanyEntity] with its own ledger, debt,
/// assets and financial statements, so it obeys exactly the same accounting
/// rules as the parent and every AI rival. Intercompany transfers are booked
/// through balance-sheet categories and therefore never appear twice in the
/// consolidated P&L.
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../models/company.dart';
import '../models/enums.dart';
import '../models/world_state.dart';

class ConsolidatedStatement {
  ConsolidatedStatement({
    required this.periodLabel,
    required this.cashM,
    required this.debtM,
    required this.assetsM,
    required this.liabilitiesM,
    required this.revenueM,
    required this.expensesM,
    required this.netProfitM,
    required this.movieNetM,
    required this.ottNetM,
    required this.gamesNetM,
    required this.socialNetM,
    required this.cinemaNetM,
    required this.corporateNetM,
    required this.eliminatedM,
    required this.subsidiaryCount,
  });

  final String periodLabel;
  final double cashM;
  final double debtM;
  final double assetsM;
  final double liabilitiesM;
  final double revenueM;
  final double expensesM;
  final double netProfitM;
  final double movieNetM;
  final double ottNetM;
  final double gamesNetM;
  final double socialNetM;
  final double cinemaNetM;
  final double corporateNetM;
  final double eliminatedM;
  final int subsidiaryCount;

  double get operatingMargin => revenueM.abs() < 0.0001 ? 0 : netProfitM / revenueM;
}

class CorporateSystem {
  CorporateSystem._();

  static const double incorporationFeeM = 1.5;

  static List<CompanyEntity> subsidiariesOf(WorldState state, String parentId) =>
      state.companies
          .where((c) => c.parentCompanyId == parentId && !c.bankrupt)
          .toList();

  static List<CompanyEntity> playerSubsidiaries(WorldState state) =>
      subsidiariesOf(state, state.playerCompanyId);

  /// Creates a wholly-owned, separately managed subsidiary.
  static SimResult<CompanyEntity> foundSubsidiary(
    WorldState state, {
    required String parentId,
    required String name,
    required String divisionId,
    required double capitalM,
    CompanyKind kind = CompanyKind.studio,
  }) {
    final parent = state.companyById(parentId);
    if (parent == null || !parent.isActive) {
      return const SimResult.failure('Parent company is not active.');
    }
    final clean = name.trim();
    if (clean.length < 2) return const SimResult.failure('Enter a subsidiary name.');
    final capital = SimMath.round2(SimMath.clamp(capitalM, 0.0, 5000.0));
    final total = SimMath.round2(capital + incorporationFeeM);
    if (parent.cashM < total) {
      return SimResult.failure('Subsidiary needs ${SimMath.formatMoney(total)} including fees.');
    }
    final key = 'sub_found_${parent.id}_${clean.toLowerCase()}_${state.calendar.dayIndex}';
    if (!parent.ledger.spend(TxCategory.subsidiaryCapital, capital, idempotencyKey: '${key}_cap')) {
      return const SimResult.failure('A subsidiary with this name was already incorporated today.');
    }
    parent.ledger.spend(TxCategory.otherOperating, incorporationFeeM, idempotencyKey: '${key}_fee');

    final sub = CompanyEntity(
      id: 'sub_${state.ids.next()}',
      name: clean,
      kind: kind,
      strategy: RivalStrategy.blockbuster,
      homeMarketId: parent.homeMarketId,
      isPlayer: false,
      ledger: CompanyLedger(initialCash: capital),
      reputation: parent.reputation * 0.85,
      aggression: 0.5,
      weeklyOverheadM: SimMath.round2(0.25 + capital * 0.004),
      fixedAssetValueM: SimMath.round2(capital * 0.35),
      leadershipName: 'Appointed Division Head',
      languages: List.of(parent.languages),
      parentCompanyId: parent.id,
      divisionId: divisionId,
    );
    state.registerCompany(sub);
    state.emitNews(
      category: NewsCategory.acquisition,
      headline: '${parent.name} incorporates $clean',
      detail: 'New ${divisionId.isEmpty ? 'corporate' : divisionId} subsidiary capitalized with '
          '${SimMath.formatMoney(capital)}.',
      sourceEntityType: 'company',
      sourceEntityId: sub.id,
      priority: 'important',
    );
    return SimResult.success(sub, 'Incorporated $clean.');
  }

  /// Injects additional capital from parent to subsidiary (balance-sheet only).
  static SimResult<double> injectCapital(
    WorldState state,
    String subsidiaryId,
    double amountM,
  ) {
    final sub = state.companyById(subsidiaryId);
    if (sub == null) return const SimResult.failure('Subsidiary not found.');
    final parent = state.companyById(sub.parentCompanyId);
    if (parent == null) return const SimResult.failure('Parent company not found.');
    final amount = SimMath.round2(SimMath.clamp(amountM, 0.1, 5000.0));
    if (parent.cashM < amount) {
      return SimResult.failure('Parent needs ${SimMath.formatMoney(amount)}.');
    }
    final key = 'sub_cap_${sub.id}_${state.calendar.dayIndex}_${(amount * 100).round()}';
    if (!parent.ledger.spend(TxCategory.subsidiaryCapital, amount, idempotencyKey: '${key}_out')) {
      return const SimResult.failure('Capital injection already booked today.');
    }
    sub.ledger.earn(TxCategory.subsidiaryCapital, amount, idempotencyKey: '${key}_in');
    return SimResult.success(amount, 'Injected ${SimMath.formatMoney(amount)} into ${sub.name}.');
  }

  /// Subsidiary pays a dividend up to its parent (no double-counted income).
  static SimResult<double> payDividendUp(
    WorldState state,
    String subsidiaryId,
    double amountM,
  ) {
    final sub = state.companyById(subsidiaryId);
    if (sub == null) return const SimResult.failure('Subsidiary not found.');
    final parent = state.companyById(sub.parentCompanyId);
    if (parent == null) return const SimResult.failure('Parent company not found.');
    final reserve = SimMath.round2(2.0 + sub.totalDebtM * 0.15);
    final rawPayable = sub.cashM - reserve;
    final maxPayable = rawPayable < 0.0 ? 0.0 : rawPayable;
    final amount = SimMath.round2(SimMath.clamp(amountM, 0.0, maxPayable));
    if (amount <= 0.01) return const SimResult.failure('Subsidiary cannot pay a dividend right now.');
    final key = 'sub_div_${sub.id}_${state.calendar.dayIndex}_${(amount * 100).round()}';
    if (!sub.ledger.spend(TxCategory.dividend, amount, idempotencyKey: '${key}_out')) {
      return const SimResult.failure('Dividend already booked today.');
    }
    parent.ledger.earn(TxCategory.dividend, amount, idempotencyKey: '${key}_in');
    return SimResult.success(amount, '${sub.name} paid ${SimMath.formatMoney(amount)} to ${parent.name}.');
  }

  /// Estimated standalone value of a subsidiary (cash + assets − debt).
  static double valuationM(CompanyEntity c) {
    final bs = c.balanceSheet();
    final value = c.cashM + bs.fixedAssetsM + bs.contentAssetsM + bs.accountsReceivableM - c.totalDebtM;
    return SimMath.round2(value < 0.0 ? 0.0 : value);
  }

  /// Sells a subsidiary to an independent buyer on the open market.
  ///
  /// The buyer pays the parent from its own ledger, so the transaction is
  /// strictly cash-conserving across the world: no new money is created. If
  /// [buyerCompanyId] is omitted the richest eligible independent company that
  /// can fund the standalone valuation is selected deterministically.
  static SimResult<double> sellSubsidiary(
    WorldState state,
    String subsidiaryId, {
    String? buyerCompanyId,
  }) {
    final sub = state.companyById(subsidiaryId);
    if (sub == null) return const SimResult.failure('Subsidiary not found.');
    final parent = state.companyById(sub.parentCompanyId);
    if (parent == null) return const SimResult.failure('Parent company not found.');
    if (sub.bankrupt) return const SimResult.failure('Bankrupt subsidiaries cannot be sold.');
    if (sub.id == state.playerCompanyId) {
      return const SimResult.failure('The parent group cannot be sold.');
    }
    final price = valuationM(sub);
    if (price <= 0.01) {
      return const SimResult.failure('Subsidiary has no positive standalone value to sell.');
    }

    CompanyEntity? buyer;
    if (buyerCompanyId != null && buyerCompanyId.isNotEmpty) {
      final cand = state.companyById(buyerCompanyId);
      final eligible = cand != null &&
          cand.isActive &&
          cand.id != parent.id &&
          cand.id != sub.id &&
          cand.parentCompanyId != parent.id;
      if (!eligible) {
        return const SimResult.failure('Buyer must be an independent active company.');
      }
      buyer = cand;
    } else {
      final candidates = state.companies
          .where((c) =>
              c.isActive &&
              c.id != parent.id &&
              c.id != sub.id &&
              c.id != state.playerCompanyId &&
              c.parentCompanyId.isEmpty &&
              c.cashM >= price)
          .toList()
        ..sort((a, b) => b.cashM.compareTo(a.cashM));
      if (candidates.isEmpty) {
        return SimResult.failure(
            'No independent buyer can fund the ${SimMath.formatMoney(price)} asking price.');
      }
      buyer = candidates.first;
    }
    if (buyer.cashM < price) {
      return SimResult.failure(
          '${buyer.name} needs ${SimMath.formatMoney(price)} to acquire ${sub.name}.');
    }

    final key = 'sub_sale_${sub.id}_${state.calendar.dayIndex}';
    if (buyer.ledger.hasAppliedKey('${key}_buy') ||
        parent.ledger.hasAppliedKey('${key}_sell')) {
      return const SimResult.failure('Sale already booked.');
    }
    if (!buyer.ledger.spend(TxCategory.acquisition, price, idempotencyKey: '${key}_buy')) {
      return const SimResult.failure('Buyer could not fund the acquisition.');
    }
    if (!parent.ledger.earn(TxCategory.divestiture, price, idempotencyKey: '${key}_sell')) {
      // Refund the buyer if the seller side could not be claimed (defensive).
      buyer.ledger.earn(TxCategory.divestiture, price, idempotencyKey: '${key}_refund');
      return const SimResult.failure('Sale could not be booked.');
    }
    final oldParentName = parent.name;
    sub.parentCompanyId = buyer.id;
    sub.acquiredByCompanyId = buyer.id;
    state.emitNews(
      category: NewsCategory.acquisition,
      headline: '$oldParentName divests ${sub.name} to ${buyer.name}',
      detail: 'Sold for ${SimMath.formatMoney(price)}; ${sub.name} becomes a subsidiary of ${buyer.name}.',
      sourceEntityType: 'company',
      sourceEntityId: sub.id,
    );
    return SimResult.success(price, 'Divested ${sub.name} to ${buyer.name} for ${SimMath.formatMoney(price)}.');
  }

  /// Consolidated parent-company statement (intercompany flows eliminated).
  static ConsolidatedStatement consolidated(WorldState state, {String? parentId}) {
    final pid = parentId ?? state.playerCompanyId;
    final parent = state.companyById(pid);
    final group = <CompanyEntity>[
      if (parent != null) parent,
      ...subsidiariesOf(state, pid),
    ];

    var cash = 0.0, debt = 0.0, assets = 0.0, liabilities = 0.0;
    var revenue = 0.0, expenses = 0.0, net = 0.0, eliminated = 0.0;
    var movieNet = 0.0, ottNet = 0.0, gamesNet = 0.0, socialNet = 0.0, cinemaNet = 0.0, corpNet = 0.0;

    for (final c in group) {
      final bs = c.balanceSheet();
      cash += c.cashM;
      debt += c.totalDebtM;
      assets += bs.totalAssetsM;
      liabilities += bs.totalLiabilitiesM;
      c.ledger.currentMonthTx.forEach((id, amt) {
        final cat = TxCategory.fromId(id);
        if (cat.isBalanceSheet) {
          if (cat == TxCategory.intercompanyLicense || cat == TxCategory.intercompanyServices) {
            eliminated += amt;
          }
          return;
        }
        if (amt > 0) revenue += amt;
        if (amt < 0) expenses += amt;
        net += amt;
        switch (cat.division) {
          case BusinessDivision.movie:
            movieNet += amt;
          case BusinessDivision.ott:
            ottNet += amt;
          case BusinessDivision.games:
            gamesNet += amt;
          case BusinessDivision.social:
            socialNet += amt;
          case BusinessDivision.cinema:
            cinemaNet += amt;
          case BusinessDivision.corporate:
            corpNet += amt;
          case BusinessDivision.expansion:
            corpNet += amt;
        }
      });
    }

    return ConsolidatedStatement(
      periodLabel: '${state.calendar.current.monthName} ${state.calendar.year}',
      cashM: SimMath.round2(cash),
      debtM: SimMath.round2(debt),
      assetsM: SimMath.round2(assets),
      liabilitiesM: SimMath.round2(liabilities),
      revenueM: SimMath.round2(revenue),
      expensesM: SimMath.round2(expenses),
      netProfitM: SimMath.round2(net),
      movieNetM: SimMath.round2(movieNet),
      ottNetM: SimMath.round2(ottNet),
      gamesNetM: SimMath.round2(gamesNet),
      socialNetM: SimMath.round2(socialNet),
      cinemaNetM: SimMath.round2(cinemaNet),
      corporateNetM: SimMath.round2(corpNet),
      eliminatedM: SimMath.round2(eliminated),
      subsidiaryCount: group.length - 1,
    );
  }
}
