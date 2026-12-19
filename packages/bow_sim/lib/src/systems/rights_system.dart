/// Content ownership ledger, licensing contract enforcement, automatic expiry
/// removal, renewals, and active competitive Rights Marketplace auctions.
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../models/content_lifecycle_models.dart';
import '../models/enums.dart';
import '../models/rights.dart';
import '../models/world_state.dart';

class RightsSystem {
  RightsSystem._();

  /// Returns true if granting [scope] over [territories] from [startDay]..[expiryDay]
  /// conflicts with an existing active exclusive contract for [titleId].
  static bool hasExclusivityConflict({
    required WorldState state,
    required int titleId,
    required RightsScope scope,
    required List<String> territories,
    required int startDay,
    required int expiryDay,
    int ignoreContractId = 0,
  }) {
    for (final existing in state.contracts) {
      if (!existing.active || existing.titleId != titleId) continue;
      if (existing.id == ignoreContractId) continue;
      if (!existing.overlapsTerritories(territories)) continue;
      if (!existing.overlapsTime(startDay, expiryDay)) continue;
      // Conflict if either existing OR new grant is exclusive!
      if (existing.isExclusive || scope.isExclusive) {
        return true;
      }
    }
    return false;
  }

  /// Grants or licenses a title onto a platform with strict exclusivity checking.
  static SimResult<LicenseContract> executeLicense({
    required WorldState state,
    required int titleId,
    required int licenseePlatformId,
    required RightsScope scope,
    required List<String> territories,
    required int durationDays, // 0 = permanent
    required double feeUpfrontM,
    double revSharePct = 0.0,
    bool autoRenew = false,
  }) {
    final title = state.titleById(titleId);
    final plat = state.platformById(licenseePlatformId);
    if (title == null || plat == null) {
      return const SimResult.failure('Title or platform not found.');
    }
    final seller = state.companyById(title.ownerCompanyId);
    final buyer = state.companyById(plat.ownerCompanyId);
    if (seller == null || buyer == null || !buyer.isActive) {
      return const SimResult.failure('Invalid buyer or seller company.');
    }

    final startDay = state.calendar.dayIndex;
    final expiryDay = durationDays <= 0 ? 0 : startDay + durationDays;

    // Reject duplicate active license on the same platform for overlapping dates/territories
    final duplicate = state.contracts.any((c) =>
        c.active &&
        c.titleId == titleId &&
        c.licenseePlatformId == plat.id &&
        c.overlapsTerritories(territories) &&
        c.overlapsTime(startDay, expiryDay) &&
        c.scope == scope);
    if (duplicate) {
      return const SimResult.failure('Duplicate active license already exists on this platform.');
    }

    if (hasExclusivityConflict(
      state: state,
      titleId: titleId,
      scope: scope,
      territories: territories,
      startDay: startDay,
      expiryDay: expiryDay,
    )) {
      return const SimResult.failure(
          'Exclusive rights conflict with an existing contract in those territories.');
    }

    final isInternal = seller.id == buyer.id;
    // Reject unauthorized ownership transfer attempts
    if (scope == RightsScope.permanentOwnership && !isInternal && title.ownerCompanyId != seller.id) {
      return const SimResult.failure('Unauthorized ownership transfer rejected.');
    }
    final normTerr = territories.isEmpty ? const ['ALL'] : List.of(territories);
    if (!title.availableTerritories.contains('ALL') &&
        !normTerr.contains('ALL') &&
        normTerr.any((t) => !title.availableTerritories.contains(t))) {
      return const SimResult.failure('Title is not cleared for all selected territories.');
    }
    if (!isInternal) {
      if (buyer.isPlayer && !state.sandboxMode && buyer.cashM < feeUpfrontM) {
        return SimResult.failure(
            'Need ${SimMath.formatMoney(feeUpfrontM)} to acquire license.');
      }
      if (feeUpfrontM > 0) {
        final paid = buyer.ledger.spend(
          TxCategory.ottContentLicenseIn,
          feeUpfrontM,
          idempotencyKey: 'lic_buy_${titleId}_${plat.id}_$startDay',
        );
        if (!paid) {
          return const SimResult.failure('A license transaction for this title already ran today.');
        }
        seller.ledger.earn(
          TxCategory.catalogLicensingOut,
          feeUpfrontM,
          idempotencyKey: 'lic_sell_${titleId}_${plat.id}_$startDay',
        );
      }
    }

    // Permanent ownership transfer updates underlying movie/series too!
    if (scope == RightsScope.permanentOwnership && !isInternal) {
      title.ownerCompanyId = buyer.id;
      if (title.sourceMovieId > 0) {
        final m = state.movieById(title.sourceMovieId);
        if (m != null) m.ownerCompanyId = buyer.id;
      }
      if (title.sourceSeriesId > 0) {
        final s = state.seriesById(title.sourceSeriesId);
        if (s != null) s.ownerCompanyId = buyer.id;
      }
    }

    final contract = LicenseContract(
      id: state.ids.next(),
      titleId: titleId,
      licensorCompanyId: seller.id,
      licenseePlatformId: plat.id,
      licenseeCompanyId: buyer.id,
      scope: scope,
      territories: territories.isEmpty ? const ['ALL'] : List.of(territories),
      startDay: startDay,
      expiryDay: expiryDay,
      feeUpfrontM: feeUpfrontM,
      revSharePct: SimMath.clamp(revSharePct, 0.0, 0.45),
      autoRenew: autoRenew,
    );
    state.contracts.add(contract);

    // Boost platform catalog freshness only if title is actually delivered
    if (title.isDelivered) {
      title.productionOrAcqCostM = SimMath.round2(title.productionOrAcqCostM + feeUpfrontM);
      if (!isInternal && feeUpfrontM > 0) {
        title.licensingIncomeM = SimMath.round2(title.licensingIncomeM + feeUpfrontM);
      }
      plat.catalogFreshness = SimMath.clamp(plat.catalogFreshness + (title.quality / 1400.0), 0.12, 1.0);
    }

    return SimResult.success(
      contract,
      '${plat.name} licensed "${title.title}" (${scope.label}).',
    );
  }

  /// Explicitly renews an existing non-permanent contract for +365 days.
  static SimResult<LicenseContract> renewContract(
    WorldState state, {
    required int contractId,
    int extraDays = 365,
  }) {
    final matches = state.contracts.where((c) => c.id == contractId).toList();
    if (matches.isEmpty) return const SimResult.failure('Contract not found.');
    final c = matches.first;
    if (c.expiryDay <= 0) return const SimResult.failure('Permanent ownership never expires.');
    final buyer = state.companyById(c.licenseeCompanyId);
    final seller = state.companyById(c.licensorCompanyId);
    final title = state.titleById(c.titleId);
    if (buyer == null || seller == null || title == null || !seller.isActive) {
      return const SimResult.failure('Invalid contract parties.');
    }
    final baseDay = c.expiryDay > state.calendar.dayIndex ? c.expiryDay : state.calendar.dayIndex;
    final newExpiry = baseDay + extraDays.clamp(90, 1095);
    if (hasExclusivityConflict(
      state: state,
      titleId: c.titleId,
      scope: c.scope,
      territories: c.territories,
      startDay: state.calendar.dayIndex,
      expiryDay: newExpiry,
      ignoreContractId: c.id,
    )) {
      return const SimResult.failure('Cannot renew: exclusive rights now conflict with another license.');
    }
    final isInternal = buyer.id == seller.id;
    final fee = isInternal ? 0.0 : SimMath.round2((title.catalogValueM * 0.35).clamp(0.5, 90.0));
    if (!isInternal && buyer.isPlayer && !state.sandboxMode && buyer.cashM < fee) {
      return SimResult.failure('Renewal requires ${SimMath.formatMoney(fee)}.');
    }
    if (!isInternal && fee > 0) {
      buyer.ledger.spend(TxCategory.ottContentLicenseIn, fee, idempotencyKey: 'ren_m_${c.id}_${c.renewalCount + 1}');
      seller.ledger.earn(TxCategory.catalogLicensingOut, fee, idempotencyKey: 'ren_ms_${c.id}_${c.renewalCount + 1}');
    }
    c.expiryDay = newExpiry;
    c.active = true;
    c.renewalCount++;
    return SimResult.success(c, 'Renewed "${title.title}" (+$extraDays days).');
  }

  /// Opens a competitive auction where rival streaming platforms bid for rights.
  static SimResult<RightsAuction> openAuction(
    WorldState state, {
    required int titleId,
    required RightsScope scope,
    required List<String> territories,
    required int durationDays,
    double? reservePriceM,
    int auctionDays = 10,
  }) {
    final title = state.titleById(titleId);
    if (title == null) return const SimResult.failure('Title not found.');
    if (state.auctions.any((a) => !a.resolved && a.titleId == titleId)) {
      return const SimResult.failure('An open auction already exists for this title.');
    }
    final startDay = state.calendar.dayIndex;
    final expiryDay = durationDays <= 0 ? 0 : startDay + durationDays;
    if (hasExclusivityConflict(
      state: state,
      titleId: titleId,
      scope: scope,
      territories: territories,
      startDay: startDay,
      expiryDay: expiryDay,
    )) {
      return const SimResult.failure('Cannot auction: conflicting exclusive rights already active.');
    }

    final fair = fairRightsValueM(
      titleValueM: title.catalogValueM,
      audienceDemand: title.audienceDemand,
      scope: scope,
      durationDays: durationDays,
    );
    final reserve = reservePriceM ?? SimMath.round2(fair * 0.78);
    final auction = RightsAuction(
      id: state.ids.next(),
      titleId: titleId,
      sellerCompanyId: title.ownerCompanyId,
      scope: scope,
      territories: territories.isEmpty ? const ['ALL'] : List.of(territories),
      durationDays: durationDays,
      reservePriceM: reserve,
      createdDay: startDay,
      closesDay: startDay + auctionDays.clamp(3, 30),
    );

    // Generate immediate rival AI opening bids based on finances & needs!
    for (final plat in state.platforms) {
      if (!plat.active || plat.ownerCompanyId == title.ownerCompanyId) continue;
      final bidder = state.companyById(plat.ownerCompanyId);
      if (bidder == null || !bidder.isActive || bidder.isPlayer) continue;
      if (bidder.cashM < reserve * 1.15) continue;
      // Strategic fit: prestige wants high quality, mass/ad wants high demand
      var mult = 0.85 + state.rng.nextDouble() * 0.45;
      if (plat.brandIdentity == 'prestige' && title.quality >= 75) mult += 0.25;
      if (plat.brandIdentity == 'mass_market' && title.audienceDemand >= 65) mult += 0.22;
      if (plat.brandIdentity == 'family' && (title.genreId == 'animation' || title.genreId == 'family')) {
        mult += 0.30;
      }
      final offer = SimMath.round2((fair * mult).clamp(reserve * 0.7, bidder.cashM * 0.45));
      if (offer >= reserve * 0.85) {
        auction.bids.add(AuctionBid(
          bidderCompanyId: bidder.id,
          bidderPlatformId: plat.id,
          bidderName: plat.name,
          offerM: offer,
          revSharePct: scope == RightsScope.firstWindow ? 0.08 : 0.0,
        ));
      }
    }

    state.auctions.add(auction);
    return SimResult.success(auction, 'Opened rights auction for "${title.title}" (${auction.bids.length} rival bids).');
  }

  /// Player places a bid inside an active marketplace auction.
  static SimResult<RightsAuction> placeBid(
    WorldState state, {
    required int auctionId,
    required int platformId,
    required double offerM,
  }) {
    final auc = state.auctions.where((a) => a.id == auctionId && !a.resolved).toList();
    if (auc.isEmpty) return const SimResult.failure('Auction closed or missing.');
    final auction = auc.first;
    final plat = state.platformById(platformId);
    if (plat == null) return const SimResult.failure('Platform not found.');
    final comp = state.companyById(plat.ownerCompanyId);
    if (comp == null || comp.id == auction.sellerCompanyId) {
      return const SimResult.failure('Seller cannot bid on its own auction.');
    }
    if (comp.isPlayer && !state.sandboxMode && comp.cashM < offerM) {
      return const SimResult.failure('Insufficient funds for this bid.');
    }
    final high = auction.highestBid?.offerM ?? auction.reservePriceM;
    if (auction.bids.isNotEmpty && offerM <= high) {
      return SimResult.failure('Bid must beat ${SimMath.formatMoney(high)}.');
    }
    if (auction.bids.isEmpty && offerM < auction.reservePriceM * 0.8) {
      return SimResult.failure('Opening bid must meet minimum reserve (${SimMath.formatMoney(auction.reservePriceM * 0.8)}).');
    }
    auction.bids.add(AuctionBid(
      bidderCompanyId: comp.id,
      bidderPlatformId: plat.id,
      bidderName: plat.name,
      offerM: SimMath.round2(offerM),
      revSharePct: 0.05,
    ));
    return SimResult.success(auction, 'Bid ${SimMath.formatMoney(offerM)} submitted.');
  }

  /// Accepts highest bid immediately (or auto-resolves on closesDay).
  static SimResult<LicenseContract> resolveAuction(WorldState state, int auctionId) {
    final matches = state.auctions.where((a) => a.id == auctionId && !a.resolved).toList();
    if (matches.isEmpty) return const SimResult.failure('Auction already closed.');
    final auction = matches.first;
    auction.resolved = true;
    final best = auction.highestBid;
    if (best == null || best.offerM < auction.reservePriceM * 0.8) {
      return const SimResult.failure('No qualifying bid met reserve.');
    }
    final res = executeLicense(
      state: state,
      titleId: auction.titleId,
      licenseePlatformId: best.bidderPlatformId,
      scope: auction.scope,
      territories: auction.territories,
      durationDays: auction.durationDays,
      feeUpfrontM: best.offerM,
      revSharePct: best.revSharePct,
    );
    if (res.ok) {
      final t = state.titleById(auction.titleId);
      state.emitNews(
        category: NewsCategory.subscriptionWar,
        headline: '${best.bidderName} wins rights to "${t?.title ?? 'title'}"',
        detail: '${auction.scope.label} deal closed at ${SimMath.formatMoney(best.offerM)}.',
        sourceEntityType: 'title',
        sourceEntityId: '${auction.titleId}',
      );
    }
    return res;
  }

  /// Daily check: remove expired licenses unless renewed, and settle closed auctions.
  static void tickDaily(WorldState state) {
    final today = state.calendar.dayIndex;

    // 1. Contract expiry check
    for (final c in state.contracts) {
      if (!c.active || c.expiryDay <= 0 || c.expiryDay > today) continue;
      if (c.autoRenew && c.licensorCompanyId != c.licenseeCompanyId) {
        final buyer = state.companyById(c.licenseeCompanyId);
        final seller = state.companyById(c.licensorCompanyId);
        final title = state.titleById(c.titleId);
        final renewFee = SimMath.round2((title?.catalogValueM ?? 3.0) * 0.35);
        final conflict = hasExclusivityConflict(
          state: state,
          titleId: c.titleId,
          scope: c.scope,
          territories: c.territories,
          startDay: today,
          expiryDay: today + 365,
          ignoreContractId: c.id,
        );
        if (!conflict && buyer != null && seller != null && seller.isActive && buyer.isActive && buyer.cashM >= renewFee) {
          buyer.ledger.spend(TxCategory.ottContentLicenseIn, renewFee, idempotencyKey: 'ren_${c.id}_$today');
          seller.ledger.earn(TxCategory.catalogLicensingOut, renewFee, idempotencyKey: 'ren_s_${c.id}_$today');
          c.expiryDay = today + 365;
          c.renewalCount++;
          continue;
        }
      }
      // Remove title automatically from platform upon expiry!
      c.active = false;
      final plat = state.platformById(c.licenseePlatformId);
      final title = state.titleById(c.titleId);
      if (plat != null && title != null && plat.ownerCompanyId == state.playerCompanyId) {
        state.emitNews(
          category: NewsCategory.streamingMilestone,
          headline: 'License expired: "${title.title}" left ${plat.name}',
          detail: 'Renew rights in the marketplace to bring this title back.',
          sourceEntityType: 'ott',
          sourceEntityId: '${plat.id}',
        );
      }
    }

    // 2. Resolve closed auctions
    for (final a in state.auctions) {
      if (!a.resolved && a.closesDay <= today) {
        resolveAuction(state, a.id);
      }
    }
    if (state.auctions.length > 60) {
      state.auctions.removeWhere((a) => a.resolved && today - a.closesDay > 30);
    }
  }

  /// Active delivered & unexpired titles available on [platformId] right now.
  static List<ContentTitle> activeCatalogForPlatform(WorldState state, int platformId) {
    final today = state.calendar.dayIndex;
    final ids = <int>{};
    for (final c in state.contracts) {
      if (c.active &&
          c.licenseePlatformId == platformId &&
          c.startDay <= today &&
          (c.expiryDay <= 0 || c.expiryDay > today)) {
        ids.add(c.titleId);
      }
    }
    return ids
        .map(state.titleById)
        .whereType<ContentTitle>()
        .where((t) => t.isDelivered)
        .toList();
  }

  /// Unreleased film pre-buy deal (§15): locks first-window / exclusive streaming
  /// rights on a real movie still in production before delivery!
  static SimResult<LicenseContract> executePreBuyDeal(
    WorldState state, {
    required int movieId,
    required int licenseePlatformId,
    required List<String> territories,
    required int durationDays,
    required double preBuyFeeM,
    bool exclusive = true,
  }) {
    final m = state.movieById(movieId);
    final plat = state.platformById(licenseePlatformId);
    if (m == null || plat == null || !plat.active) {
      return const SimResult.failure('Movie or platform unavailable.');
    }
    if (m.phase == ProductionPhase.released || m.phase == ProductionPhase.cancelled) {
      return const SimResult.failure('Pre-buy deals only apply to unreleased active productions.');
    }
    final seller = state.companyById(m.ownerCompanyId);
    final buyer = state.companyById(plat.ownerCompanyId);
    if (seller == null || buyer == null || seller.id == buyer.id) {
      return const SimResult.failure('Select a third-party production for a pre-buy deal.');
    }
    final fee = SimMath.round2(preBuyFeeM.clamp(0.5, 280.0));
    if (buyer.isPlayer && !state.sandboxMode && buyer.cashM < fee) {
      return SimResult.failure('Pre-buy requires ${SimMath.formatMoney(fee)}.');
    }

    final existing = state.titles.where((t) => t.sourceMovieId == m.id).toList();
    final ct = existing.isNotEmpty
        ? existing.first
        : ContentTitle(
            id: state.ids.next(),
            title: m.title,
            contentType: m.genreId == 'documentary'
                ? ContentType.documentary
                : (m.genreId == 'animation' ? ContentType.animation : ContentType.movie),
            ownerCompanyId: seller.id,
            productionCompanyId: seller.id,
            releaseDay: state.calendar.dayIndex + 90,
            genreId: m.genreId,
            language: m.language,
            availableTerritories: List.of(territories.isEmpty ? const ['ALL'] : territories),
            quality: m.scriptQuality,
            audienceDemand: 55,
            catalogValueM: SimMath.round2(m.budgetM * 0.45),
            isOriginal: false,
            sourceMovieId: m.id,
            isDelivered: false,
            runtimeHours: 2.0,
          );
    if (existing.isEmpty) state.registerTitle(ct);

    final startDay = state.calendar.dayIndex + (m.preWeeks + m.shootWeeks + m.postWeeks) * 7;
    final expDay = durationDays <= 0 ? 0 : startDay + durationDays;
    final scope = exclusive ? RightsScope.preBuy : RightsScope.nonExclusive;
    if (hasExclusivityConflict(
      state: state,
      titleId: ct.id,
      scope: scope,
      territories: territories,
      startDay: startDay,
      expiryDay: expDay,
    )) {
      return const SimResult.failure('Conflicting exclusive rights already exist for this movie.');
    }
    buyer.ledger.spend(TxCategory.ottContentLicenseIn, fee, idempotencyKey: 'prebuy_${m.id}_${plat.id}');
    seller.ledger.earn(TxCategory.presales, fee, idempotencyKey: 'prebuy_s_${m.id}_${plat.id}');
    m.presalesReceivedM = SimMath.round2(m.presalesReceivedM + fee);
    ct.productionOrAcqCostM = SimMath.round2(ct.productionOrAcqCostM + fee);

    final lc = LicenseContract(
      id: state.ids.next(),
      titleId: ct.id,
      licensorCompanyId: seller.id,
      licenseePlatformId: plat.id,
      licenseeCompanyId: buyer.id,
      scope: scope,
      territories: territories.isEmpty ? const ['ALL'] : List.of(territories),
      startDay: startDay,
      expiryDay: expDay,
      feeUpfrontM: fee,
    );
    state.contracts.add(lc);
    return SimResult.success(lc, 'Signed pre-buy for "${m.title}" (${SimMath.formatMoney(fee)}).');
  }

  /// Co-production contract sharing budget & future backend/territory rights (§15).
  static SimResult<FirstLookDeal> signFirstLookDeal(
    WorldState state, {
    required String studioCompanyId,
    required int platformId,
    double annualRetainerM = 3.0,
    int durationDays = 730,
  }) {
    final studio = state.companyById(studioCompanyId);
    final plat = state.platformById(platformId);
    if (studio == null || plat == null || !plat.active || studio.id == plat.ownerCompanyId) {
      return const SimResult.failure('Select a valid external studio and active platform.');
    }
    final buyer = state.companyById(plat.ownerCompanyId)!;
    final ret = SimMath.round2(annualRetainerM.clamp(0.5, 40.0));
    if (buyer.isPlayer && !state.sandboxMode && buyer.cashM < ret) {
      return SimResult.failure('First-look retainer requires ${SimMath.formatMoney(ret)}.');
    }
    final id = state.ids.next();
    buyer.ledger.spend(TxCategory.ottContentLicenseIn, ret, idempotencyKey: 'fl_buy_$id');
    studio.ledger.earn(TxCategory.catalogLicensingOut, ret, idempotencyKey: 'fl_sell_$id');
    final deal = FirstLookDeal(
      id: id,
      studioCompanyId: studio.id,
      platformId: plat.id,
      annualRetainerM: ret,
      expiryDay: state.calendar.dayIndex + durationDays.clamp(180, 1825),
    );
    state.firstLookDeals.add(deal);
    return SimResult.success(deal, 'Signed First-Look agreement with ${studio.name} (${SimMath.formatMoney(ret)}).');
  }

  /// Signs a multi-picture Pay-1 output deal between a studio and an OTT platform.
  static SimResult<OutputDeal> signOutputDeal(
    WorldState state, {
    required String studioCompanyId,
    required int platformId,
    int titleCount = 4,
    double feeMultiplier = 1.15,
    int durationDays = 1095,
  }) {
    final studio = state.companyById(studioCompanyId);
    final plat = state.platformById(platformId);
    if (studio == null || plat == null || !plat.active) {
      return const SimResult.failure('Studio or platform unavailable.');
    }
    final deal = OutputDeal(
      id: state.ids.next(),
      studioCompanyId: studio.id,
      platformId: plat.id,
      titlesRemaining: titleCount.clamp(1, 12),
      fixedMult: SimMath.clamp(feeMultiplier, 0.9, 1.5),
      expiryDay: state.calendar.dayIndex + durationDays.clamp(365, 2190),
    );
    state.outputDeals.add(deal);
    return SimResult.success(deal, 'Signed ${deal.titlesRemaining}-title output deal with ${plat.name} (${deal.fixedMult.toStringAsFixed(2)}× Pay-1).');
  }

  /// Consumes one slot of an active OutputDeal for a movie's Pay-1 settlement.
  static OutputDeal? activeOutputDealFor(WorldState state, String studioCompanyId) {
    final today = state.calendar.dayIndex;
    for (final d in state.outputDeals) {
      if (d.active &&
          d.studioCompanyId == studioCompanyId &&
          d.titlesRemaining > 0 &&
          d.expiryDay >= today) {
        return d;
      }
    }
    return null;
  }

  /// Licenses a discounted multi-title catalog package in a single transaction,
  /// skipping only titles with conflicting exclusive rights.
  static SimResult<int> licenseCatalogBundle(
    WorldState state, {
    required int licenseePlatformId,
    required String sellerCompanyId,
    int maxTitles = 6,
    int durationDays = 365,
    double discount = 0.22,
  }) {
    final plat = state.platformById(licenseePlatformId);
    if (plat == null) return const SimResult.failure('Platform not found.');
    final candidates = state.titles
        .where((t) =>
            t.ownerCompanyId == sellerCompanyId &&
            !state.contracts.any((c) => c.active && c.titleId == t.id && c.licenseePlatformId == plat.id) &&
            !hasExclusivityConflict(
              state: state,
              titleId: t.id,
              scope: RightsScope.nonExclusive,
              territories: const ['ALL'],
              startDay: state.calendar.dayIndex,
              expiryDay: state.calendar.dayIndex + durationDays,
            ))
        .take(maxTitles.clamp(2, 12))
        .toList();
    if (candidates.isEmpty) {
      return const SimResult.failure('No eligible titles available from that catalog.');
    }
    var signedCount = 0;
    var totalPaid = 0.0;
    for (final t in candidates) {
      final rawFee = fairRightsValueM(
        titleValueM: t.catalogValueM,
        audienceDemand: t.audienceDemand,
        scope: RightsScope.nonExclusive,
        durationDays: durationDays,
      );
      final discounted = SimMath.round2(rawFee * (1.0 - discount.clamp(0.0, 0.45)));
      final res = executeLicense(
        state: state,
        titleId: t.id,
        licenseePlatformId: plat.id,
        scope: RightsScope.nonExclusive,
        territories: const ['ALL'],
        durationDays: durationDays,
        feeUpfrontM: discounted,
      );
      if (res.ok) {
        signedCount++;
        totalPaid += discounted;
      }
    }
    if (signedCount == 0) {
      return const SimResult.failure('Insufficient funds or rights conflict.');
    }
    return SimResult.success(
      signedCount,
      'Licensed $signedCount-title bundle for ${SimMath.formatMoney(totalPaid)} (${(discount * 100).round()}% off).',
    );
  }

  static double fairRightsValueM({
    required double titleValueM,
    required double audienceDemand,
    required RightsScope scope,
    required int durationDays,
  }) {
    final durMult = durationDays <= 0 ? 2.6 : SimMath.clamp(durationDays / 365.0, 0.25, 2.5);
    final scopeMult = switch (scope) {
      RightsScope.exclusiveWorldwide => 1.45,
      RightsScope.permanentOwnership => 2.25,
      RightsScope.firstWindow => 1.18,
      RightsScope.regional => 0.65,
      RightsScope.nonExclusive => 0.42,
      RightsScope.preBuy => 1.32,
      RightsScope.outputDeal => 1.25,
      RightsScope.multiPicture => 1.12,
      RightsScope.limitedTime => 0.62,
      RightsScope.catalogPack => 0.55,
    };
    return SimMath.round2(
      SimMath.clamp(titleValueM * (0.55 + audienceDemand / 125.0) * durMult * scopeMult, 0.4, 420.0),
    );
  }
}
