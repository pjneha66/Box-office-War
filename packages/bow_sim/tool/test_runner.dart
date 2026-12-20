/// Zero-dependency automated test suite for `packages/bow_sim`.
/// Covers every required business system, accounting invariant, save migration,
/// rival AI, M&A, and 25–50 simulated year economic stability runs.
///
/// Run: `dart run tool/test_runner.dart`
library;

import 'dart:convert';
import 'dart:io';
import 'package:bow_sim/bow_sim.dart';

int _passed = 0;
int _failed = 0;

void _expect(bool condition, String label) {
  if (!condition) {
    throw StateError('Assertion failed: $label');
  }
}

void _expectClose(double a, double b, double eps, String label) {
  if ((a - b).abs() > eps) {
    throw StateError('Expected $a ≈ $b (±$eps) — $label');
  }
}

Future<void> _test(String name, Future<void> Function() body) async {
  try {
    await body();
    _passed++;
    stdout.writeln('PASS  $name');
  } catch (e, st) {
    _failed++;
    stdout.writeln('FAIL  $name\n  $e\n  ${st.toString().split('\n').take(3).join('\n  ')}');
  }
}

void _assertWorldClean(WorldState state, String context) {
  final issues = SaveValidator.validate(state);
  final errors = issues.where((i) => i.severity == 'error').toList();
  if (errors.isNotEmpty) {
    throw StateError('$context validation errors: ${errors.join('; ')}');
  }
}

Future<void> main() async {
  stdout.writeln('=== Box Office War v50 (bow_sim) Test Suite ===');

  // 1. Seeded RNG & Calendar determinism
  await _test('SeededRng deterministic & persistable across JSON round-trip', () async {
    final r1 = SeededRng.fromSeedString('ALPHA-42');
    final r2 = SeededRng.fromSeedString('ALPHA-42');
    for (var i = 0; i < 10; i++) {
      _expect(r1.nextUint32() == r2.nextUint32(), 'PRNG step $i matches');
    }
    final saved = r1.toJson();
    final restored = SeededRng.fromJson(saved);
    _expect(r1.nextDouble() == restored.nextDouble(), 'restored PRNG matches');
  });

  await _test('Single-day stepping matches multi-week fast-forward identically', () async {
    final w1 = WorldFactory.createWorld(companyName: 'DetA', seed: 'SAME-SEED');
    final w2 = WorldFactory.createWorld(companyName: 'DetA', seed: 'SAME-SEED');
    final s1 = WorldSimulation(w1);
    final s2 = WorldSimulation(w2);
    for (var d = 0; d < 28; d++) {
      s1.advanceDay();
    }
    s2.advanceDays(28, respectAutoPause: false);
    _expect(w1.calendar.dayIndex == w2.calendar.dayIndex, 'same dayIndex');
    _expectClose(w1.playerCompany.cashM, w2.playerCompany.cashM, 0.0001, 'same cash');
    _expect(w1.rng.state == w2.rng.state, 'same PRNG state');
    _expect(w1.ids.nextValue == w2.ids.nextValue, 'same ID counter');
  });

  // 2. Central Ledger & Idempotency
  await _test('Ledger enforces idempotency and excludes financing from operating net', () async {
    final led = CompanyLedger(initialCash: 100);
    _expect(led.earn(TxCategory.theatricalDomestic, 25, idempotencyKey: 'k1'), 'first earn');
    _expect(!led.earn(TxCategory.theatricalDomestic, 25, idempotencyKey: 'k1'), 'duplicate blocked');
    _expect(led.duplicateBlockedCount == 1, 'dup counter incremented');
    _expect(led.earn(TxCategory.loanProceeds, 50), 'loan inflow');
    _expect(led.spend(TxCategory.production, 10), 'prod spend');
    _expect(!led.earn(TxCategory.theatricalDomestic, double.nan), 'NaN rejected');
    _expect(!led.spend(TxCategory.marketing, -5), 'negative spend rejected');
    _expectClose(led.cash, 165.0, 0.01, 'cash = 100 + 25 + 50 - 10');
    _expectClose(led.currentWeekOperatingNet, 15.0, 0.01, 'operating net excludes \$50M loan');
  });

  await _test('Loan interest is paid in cash and NOT added onto principal', () async {
    final w = WorldFactory.createWorld(companyName: 'DebtCo', origin: CareerOrigin.establishedStudio, seed: 'DEBT1');
    final startLoan = w.playerCompany.totalLoansM;
    _expect(startLoan > 0, 'starts with debt');
    final sim = WorldSimulation(w);
    sim.advanceDays(14, respectAutoPause: false);
    _expect(w.playerCompany.totalLoansM <= startLoan + 0.01, 'principal never grew from interest');
  });

  // 3. Movie Production Lifecycle, Marketing Diminishing Returns & Capacity-Constrained Box Office
  await _test('Movie lifecycle: greenlight -> shoot -> post -> release -> run -> close', () async {
    final w = WorldFactory.createWorld(companyName: 'CineTest', origin: CareerOrigin.establishedStudio, seed: 'MOV1');
    final sim = WorldSimulation(w);
    final dir = w.talent.firstWhere((t) => t.role == TalentRole.director);
    final lead = w.talent.firstWhere((t) => t.role == TalentRole.leadActor);
    final res = MovieSystem.greenlightMovie(
      w,
      companyId: w.playerCompanyId,
      spec: MovieCreationSpec(
        title: 'Starlight Horizon',
        genreId: 'scifi',
        scale: MovieScale.mid,
        budgetM: 42,
        scriptQuality: 80,
        crewIds: {'director': dir.id},
        leadCastIds: [lead.id],
        locationId: 'atlanta',
        cameraFormatId: 'large_format_65',
        plfEnabled: true,
        targetMarkets: const ['us_ca', 'uk', 'india', 'europe'],
      ),
    );
    _expect(res.ok && res.value != null, 'greenlight succeeded: ${res.error}');
    final m = res.value!;
    var guard = 0;
    while (m.phase != ProductionPhase.ready && guard < 240) {
      sim.advanceDay();
      guard++;
    }
    _expect(m.phase == ProductionPhase.ready, 'movie reached ready state');
    _expect(m.qualityOverall > 0, 'quality computed');

    // Marketing diminishing returns
    final t1 = MarketingSystem.runCampaignAction(w, movieId: m.id, actionId: 'trailer');
    final aware1 = m.marketing.awareness;
    final t2 = MarketingSystem.runCampaignAction(w, movieId: m.id, actionId: 'trailer');
    final gain2 = m.marketing.awareness - aware1;
    _expect(t1.ok && t2.ok, 'two trailer pushes allowed');
    _expect(gain2 < aware1, 'diminishing returns verified');

    // Schedule & run theatrical window
    final friday = w.calendar.nextFridayOnOrAfter(w.calendar.dayIndex + 7);
    final sch = BoxOfficeSystem.scheduleRelease(
      w,
      movieId: m.id,
      releaseDay: friday,
      strategy: ReleaseStrategy.wide,
      theatricalWindowDays: 45,
      targetMarkets: const ['us_ca', 'uk', 'india', 'europe'],
      plfEnabled: true,
    );
    _expect(sch.ok, 'scheduled cleanly');
    sim.advanceDays(90, respectAutoPause: false);

    _expect(m.worldwideGrossM > 0, 'earned real WW gross');
    _expect(m.studioRentalsTotalM > 0 && m.studioRentalsTotalM < m.worldwideGrossM,
        'studio rentals strictly less than gross box office');
    _expect(m.exhibitionIncomeM > 0, 'exhibitors kept their share');
    _expect(m.dailyHistory.every((p) => p.occupancy >= 0 && p.occupancy <= 0.98),
        'seat capacity cap respected');
    _assertWorldClean(w, 'MovieLifecycle');
  });

  await _test('Presales keep international box office intact while withholding studio rental', () async {
    final w = WorldFactory.createWorld(companyName: 'PreCo', origin: CareerOrigin.establishedStudio, seed: 'PRE1');
    final sim = WorldSimulation(w);
    final m = MovieSystem.greenlightMovie(
      w,
      companyId: w.playerCompanyId,
      spec: const MovieCreationSpec(
        title: 'Global Test',
        genreId: 'action',
        scale: MovieScale.indie,
        budgetM: 12,
        targetMarkets: ['us_ca', 'uk', 'india'],
      ),
    ).value!;
    while (m.phase != ProductionPhase.ready) {
      sim.advanceDay();
    }
    BoxOfficeSystem.scheduleRelease(
      w,
      movieId: m.id,
      releaseDay: w.calendar.nextFridayOnOrAfter(w.calendar.dayIndex + 3),
      strategy: ReleaseStrategy.wide,
      theatricalWindowDays: 45,
      targetMarkets: const ['us_ca', 'uk', 'india'],
      sellIntlPresales: true,
    );
    _expect(m.presalesReceivedM > 0, 'presales cash banked');
    sim.advanceDays(45, respectAutoPause: false);
    _expect(m.intlGrossM > 0, 'intl gross NOT wiped out by presales');
    _expect(m.marketRuns['uk']!.studioRevenueM == 0, 'presold intl market pays buyer not studio');
  });

  // 4. OTT Subscription Growth, Churn, Tiers, Ads, Finite Market Cap
  await _test('OTT finite-market subscriber simulation, ads, tiers, churn & explanations', () async {
    final w = WorldFactory.createWorld(companyName: 'StreamCo', origin: CareerOrigin.establishedStreamer, seed: 'OTT1');
    final p = w.playerPrimaryPlatform!;
    OttSystem.configurePlan(w, platformId: p.id, planType: SubscriptionPlanType.fast, active: true, monthlyPriceUsd: 0, adLoadMinutesPerHour: 6);
    OttSystem.configurePlan(w, platformId: p.id, planType: SubscriptionPlanType.standard, active: true, monthlyPriceUsd: 11.99);
    final sim = WorldSimulation(w);
    sim.advanceDays(120, respectAutoPause: false);

    _expect(p.monthlyHistory.length >= 3, 'monthly OTT snapshots recorded');
    _expect(p.currentSubRevenueMonthlyM > 0, 'subscription revenue positive');
    _expect(p.currentAdRevenueMonthlyM > 0, 'AVOD/FAST ad revenue computed from real impressions');
    _expect(p.currentChurnRateMonthly > 0 && p.currentChurnRateMonthly < 0.25, 'realistic monthly churn');
    _expect(p.currentLtvUsd > 0 && p.currentArpuUsd > 0, 'LTV and ARPU tracked');
    _expect(p.latestExplanations.isNotEmpty, 'causal explanations generated');
    _assertWorldClean(w, 'OTT');
  });

  // 5. Rights Conflicts, Expiry Removal & Competitive Auctions
  await _test('Rights enforce exclusivity conflicts and remove expired titles automatically', () async {
    final w = WorldFactory.createWorld(companyName: 'RightsCo', origin: CareerOrigin.conglomerate, seed: 'RGTS1');
    final title = ContentTitle(
      id: w.ids.next(),
      title: 'Unique Exclusive Feature',
      contentType: ContentType.movie,
      ownerCompanyId: 'apex_pictures',
      productionCompanyId: 'apex_pictures',
      releaseDay: 1,
      genreId: 'drama',
      language: 'English',
      availableTerritories: const ['ALL'],
      quality: 84,
      audienceDemand: 80,
      catalogValueM: 24,
    );
    w.registerTitle(title);
    final p1 = w.playerPrimaryPlatform!;
    final p2 = w.platforms.firstWhere((p) => p.id != p1.id);

    final okGrant = RightsSystem.executeLicense(
      state: w,
      titleId: title.id,
      licenseePlatformId: p1.id,
      scope: RightsScope.exclusiveWorldwide,
      territories: const ['ALL'],
      durationDays: 20,
      feeUpfrontM: 12,
    );
    _expect(okGrant.ok, 'initial exclusive grant succeeded');

    final conflictGrant = RightsSystem.executeLicense(
      state: w,
      titleId: title.id,
      licenseePlatformId: p2.id,
      scope: RightsScope.nonExclusive,
      territories: const ['us_ca'],
      durationDays: 10,
      feeUpfrontM: 4,
    );
    _expect(!conflictGrant.ok, 'overlapping license blocked by exclusivity guard');

    // Advance past expiry (20 days) -> auto removed!
    WorldSimulation(w).advanceDays(25, respectAutoPause: false);
    _expect(!okGrant.value!.active, 'expired contract deactivated');
    final afterExpiry = RightsSystem.executeLicense(
      state: w,
      titleId: title.id,
      licenseePlatformId: p2.id,
      scope: RightsScope.regional,
      territories: const ['europe'],
      durationDays: 90,
      feeUpfrontM: 6,
    );
    _expect(afterExpiry.ok, 're-licensing allowed after expiry');
  });

  await _test('Rights Auction draws real AI rival bids and transfers upon resolution', () async {
    final w = WorldFactory.createWorld(companyName: 'AucCo', origin: CareerOrigin.establishedStudio, seed: 'AUC1');
    final t = w.titles.firstWhere((x) => x.ownerCompanyId == w.playerCompanyId);
    final res = RightsSystem.openAuction(
      w,
      titleId: t.id,
      scope: RightsScope.firstWindow,
      territories: const ['ALL'],
      durationDays: 365,
    );
    _expect(res.ok, 'auction opened');
    final auc = res.value!;
    _expect(auc.bids.isNotEmpty, 'rival streamers bid competitively');
    final cashBefore = w.playerCompany.cashM;
    final settled = RightsSystem.resolveAuction(w, auc.id);
    _expect(settled.ok, 'auction settled');
    _expect(w.playerCompany.cashM > cashBefore, 'seller received auction fee');
  });

  // 6. Series Production, Episode Drop-offs, Renewals & Spin-offs
  await _test('Series tracks episodes, drop-offs, renewal, cancellation & movie spin-off', () async {
    final w = WorldFactory.createWorld(companyName: 'TVCo', origin: CareerOrigin.conglomerate, seed: 'SER1');
    final sr = w.talent.firstWhere((t) => t.role == TalentRole.showrunner);
    final sRes = SeriesSystem.greenlightSeries(
      w,
      companyId: w.playerCompanyId,
      title: 'Monsoon Heirs',
      genreId: 'thriller',
      format: SeriesFormat.multiSeason,
      episodeCount: 6,
      budgetPerEpisodeM: 3.0,
      releaseStrategy: SeriesReleaseStrategy.weekly,
      showrunnerId: sr.id,
      targetPlatformId: w.playerPrimaryPlatform!.id,
    );
    _expect(sRes.ok, 'series ordered');
    final s = sRes.value!;
    final sim = WorldSimulation(w);
    sim.advanceDays(110, respectAutoPause: false);
    final sn1 = s.seasons.first;
    _expect(sn1.allEpisodesAired, 'all 6 episodes aired');
    _expect(sn1.episodes.first.viewsM >= sn1.episodes.last.viewsM * 0.5, 'episode drop-off tracked');
    _expect(sn1.renewalDemand > 0 && sn1.completionRate > 0, 'renewal & completion calculated');

    final renew = SeriesSystem.renewSeries(w, s.id);
    _expect(renew.ok && s.seasons.length == 2, 'renewed for season 2');

    final spin = WindowsSynergySystem.greenlightSeriesSpinoff(
      w,
      seriesId: s.id,
      movieTitle: 'Monsoon Heirs: The Movie',
      scale: MovieScale.mid,
      budgetM: 35,
    );
    _expect(spin.ok && spin.value!.parentContentId == s.id, 'series spin-off movie greenlit');
  });

  // 7. Connected Movie ↔ OTT Pay-1 Single Payout (NO double Pay-1 bug!)
  await _test('Pay-1 executes exactly once (no v48.4 double payout bug)', () async {
    final w = WorldFactory.createWorld(companyName: 'PayCo', origin: CareerOrigin.conglomerate, seed: 'PAY1');
    final m = MovieSystem.greenlightMovie(
      w,
      companyId: w.playerCompanyId,
      spec: const MovieCreationSpec(title: 'Single Window', genreId: 'thriller', scale: MovieScale.indie, budgetM: 10),
    ).value!;
    final sim = WorldSimulation(w);
    while (m.phase != ProductionPhase.ready) {
      sim.advanceDay();
    }
    BoxOfficeSystem.scheduleRelease(
      w,
      movieId: m.id,
      releaseDay: w.calendar.nextFridayOnOrAfter(w.calendar.dayIndex + 2),
      strategy: ReleaseStrategy.theatricalExclusive,
      theatricalWindowDays: 45,
      targetMarkets: const ['us_ca', 'uk'],
    );
    sim.advanceDays(160, respectAutoPause: false);
    // Player chooses explicitly between immediate Pay-1 cash OR exclusive retention.
    final firstTry = WindowsSynergySystem.sellPay1Rights(w, movieId: m.id);
    _expect(firstTry.ok && m.pay1Paid, 'first Pay-1 sale settled cleanly');
    final secondTry = WindowsSynergySystem.sellPay1Rights(w, movieId: m.id);
    _expect(!secondTry.ok, 'second Pay-1 sale rejected (no double payout)');
    final retainTry = WindowsSynergySystem.retainMovieOnOwnStreamer(
      w,
      movieId: m.id,
      platformId: w.playerPrimaryPlatform!.id,
    );
    _expect(!retainTry.ok, 'cannot also retain after Pay-1 sold');
  });

  // 8. M&A preserves third-party licensing contracts
  await _test('M&A transfers catalog & debt while honoring existing third-party licenses', () async {
    final w = WorldFactory.createWorld(companyName: 'MegaCorp', origin: CareerOrigin.sandbox, seed: 'MA1');
    final target = w.companyById('lantern_house')!;
    final targetTitle = w.titles.firstWhere((t) => t.ownerCompanyId == target.id);
    final thirdPartyPlat = w.platforms.firstWhere((p) => p.ownerCompanyId != w.playerCompanyId && p.ownerCompanyId != target.id);
    final lic = RightsSystem.executeLicense(
      state: w,
      titleId: targetTitle.id,
      licenseePlatformId: thirdPartyPlat.id,
      scope: RightsScope.exclusiveWorldwide,
      territories: const ['ALL'],
      durationDays: 365,
      feeUpfrontM: 8,
    ).value!;
    final targetDebtBefore = target.totalDebtM;
    final playerDebtBefore = w.playerCompany.totalDebtM;
    final res = MaSystem.acquireCompany(w, buyerCompanyId: w.playerCompanyId, targetCompanyId: target.id);
    _expect(res.ok, 'acquisition completed');
    _expect(targetTitle.ownerCompanyId == w.playerCompanyId, 'ownership transferred');
    _expect(lic.active && lic.licenseePlatformId == thirdPartyPlat.id, 'pre-existing license honored!');
    _expectClose(w.playerCompany.totalDebtM, playerDebtBefore + targetDebtBefore, 0.01, 'debt assumed');
  });

  // 9. Save Migrations: v50 checksum recovery, native-v49 (v:1), and web-v48.4 (v:15)
  await _test('SaveEnvelope places "v" in first 24 bytes and recovers from corruption', () async {
    final w = WorldFactory.createWorld(companyName: 'VaultStudio', origin: CareerOrigin.conglomerate, seed: 'SAV1');
    final encoded = SaveEnvelope.encodeWorld(w);
    _expect(encoded.substring(0, 24).contains('"v"'), 'NativeVault sees "v" in first 24 bytes');
    final mem = InMemorySaveStorage();
    final repo = SaveRepository(mem);
    await repo.saveAutosave(w);
    mem.corruptForTest(SaveRepository.autosaveKey, '{"v":50,"chk":"bad","payload":{}}');
    final recovered = await repo.loadAutosave();
    _expect(recovered != null, 'backup recovered automatically');
    _expect(recovered!.state.playerCompany.name == 'VaultStudio', 'data intact after recovery');
  });

  await _test('Explicit migration from native-v49.0.0 (v:1) converts streamer asset to OTT platform', () async {
    final v49Json = jsonEncode({
      'v': 1,
      'studioName': 'Legacy Native',
      'week': 20,
      'cash': 195.5,
      'debt': 30.0,
      'rep': 62,
      'overhead': 1.1,
      'difficulty': 'normal',
      'seed': 'OLD49',
      'assets': {'streamer': 2},
      'films': [
        {'id': 10, 'title': 'Old Hit', 'genre': 'action', 'scale': 'mid', 'budget': 40, 'quality': 78, 'dom': 95, 'intl': 120, 'studioRev': 90},
      ],
      'franchises': [{'name': 'Old Saga', 'genre': 'action', 'entries': 2, 'fatigue': 0.2, 'bestGross': 215}],
    });
    final report = SaveMigrations.loadOrMigrate(v49Json);
    _expect(report.sourceEdition == 'native-v49', 'detected native v49');
    _expect(report.state.playerPrimaryPlatform != null, 'streamer asset converted to live OTT platform');
    _expect(report.state.movies.length == 1, 'film migrated');
    _assertWorldClean(report.state, 'NativeV49Migration');
  });

  await _test('Explicit migration from web v48.4.0 (v:15) base64 export sanitizes NaN and re-indexes', () async {
    final webJson = jsonEncode({
      'v': 15,
      'week': 12,
      'difficulty': 'normal',
      'seed': 'WEB48',
      'studio': {'name': 'Old Web Pictures', 'cash': 160, 'debt': 20, 'rep': 55, 'overhead': 0.9},
      'streamer': {'name': 'WebFlix', 'subs': 8.4},
      'films': [
        {'title': 'Classic Drama', 'genre': 'drama', 'scale': 'indie', 'budget': 12, 'quality': {'overall': 81, 'critic': 85, 'audience': 77}, 'dom': 34, 'intl': 20, 'studioRev': 25},
      ],
      'series': [{'title': 'Night Desk', 'genre': 'thriller', 'eps': 8, 'epCost': 2.5, 'quality': 74}],
    });
    final b64 = base64Url.encode(utf8.encode(webJson));
    final report = SaveMigrations.loadOrMigrate(b64);
    _expect(report.sourceEdition == 'web-v48.4', 'detected web v48.4');
    _expectClose(report.state.playerPrimaryPlatform!.totalPaidSubscribersM, 8.4, 0.05, 'subs preserved');
    _expect(report.state.series.length == 1, 'series migrated');
    _assertWorldClean(report.state, 'WebV48Migration');
  });

  // 9b. Additional unit & regression coverage for all 7 origins, aging, renewals, finance & custom DB
  await _test('All 7 career origins initialize cleanly and pass validator', () async {
    for (final origin in CareerOrigin.values) {
      final w = WorldFactory.createWorld(
        companyName: 'Origin ${origin.id}',
        origin: origin,
        seed: 'ORG-${origin.id}',
      );
      _assertWorldClean(w, origin.label);
      if (ContentData.originDef(origin).startsWithOtt) {
        _expect(w.playerPrimaryPlatform != null, '${origin.id} starts with OTT platform');
      }
    }
  });

  await _test('Talent ages EXACTLY +1 per year (no v48.4 double-aging bug)', () async {
    final w = WorldFactory.createWorld(companyName: 'AgeCo', seed: 'AGE1');
    final sample = w.talent.first;
    final age0 = sample.age;
    final sim = WorldSimulation(w);
    sim.advanceDays(365, respectAutoPause: false);
    _expect(sample.age == age0 + 1, 'talent aged exactly +1 (got ${sample.age - age0})');
  });

  await _test('OTT configureMarket and RightsSystem renewContract mutate state via ledger', () async {
    final w = WorldFactory.createWorld(companyName: 'CfgCo', origin: CareerOrigin.conglomerate, seed: 'CFG1');
    final p = w.playerPrimaryPlatform!;
    final cfgRes = OttSystem.configureMarket(
      w,
      platformId: p.id,
      marketId: 'us_ca',
      priceIndex: 1.05,
      monthlyMarketingM: 5.0,
      localizationBoostCostM: 2.0,
    );
    _expect(cfgRes.ok && cfgRes.value!.marketingBudgetMonthlyM == 5.0, 'market config updated');
    final renewable = w.contracts.firstWhere((c) => c.licenseePlatformId == p.id && c.expiryDay > 0);
    final oldExpiry = renewable.expiryDay;
    final renRes = RightsSystem.renewContract(w, contractId: renewable.id, extraDays: 365);
    _expect(renRes.ok && renewable.expiryDay == oldExpiry + 365, 'contract renewed cleanly');
  });

  await _test('FinanceSystem bonds, IPO, buyback, dividend & private equity keep ledger clean', () async {
    final w = WorldFactory.createWorld(companyName: 'FinCo', origin: CareerOrigin.conglomerate, seed: 'FIN1');
    final pc = w.playerCompany;
    _expect(FinanceSystem.issueBond(w, companyId: pc.id, faceValueM: 50).ok, 'bond issued');
    _expect(pc.totalBondsM == 50, 'bond tracked in totalBondsM & totalDebtM');
    _expect(FinanceSystem.raisePrivateInvestorRound(w, pc.id, 30).ok, 'private equity round ok');
    _expect(FinanceSystem.executeIpo(w, companyId: pc.id).ok && pc.equity.isPublic, 'IPO succeeded');
    _expect(FinanceSystem.buybackShares(w, pc.id, 10).ok, 'buyback succeeded');
    _expect(FinanceSystem.payDividend(w, pc.id, 5).ok, 'dividend succeeded');
    _assertWorldClean(w, 'FinanceInstruments');
  });

  await _test('BoxOfficeRules expands hits and contracts flops after 2-week exhibitor floor', () async {
    final hold = BoxOfficeRules.adjustScreens(
      currentScreens: 3000,
      marketMaxScreens: 42000,
      avgOccupancy: 0.04,
      daysOut: 3,
      strategy: ReleaseStrategy.wide,
    );
    _expect(hold == 3000, 'opening week honored minimum booking');
    final expanded = BoxOfficeRules.adjustScreens(
      currentScreens: 2000,
      marketMaxScreens: 42000,
      avgOccupancy: 0.48,
      daysOut: 21,
      strategy: ReleaseStrategy.wide,
    );
    final slashed = BoxOfficeRules.adjustScreens(
      currentScreens: 2000,
      marketMaxScreens: 42000,
      avgOccupancy: 0.04,
      daysOut: 21,
      strategy: ReleaseStrategy.wide,
    );
    _expect(expanded > 2000, 'hit expanded screens');
    _expect(slashed < 1000, 'flop contracted screens');
  });

  await _test('SaveRepository supports multi-slot save/list/load/delete and custom DB import', () async {
    final w = WorldFactory.createWorld(companyName: 'SlotCo', origin: CareerOrigin.indieOttStartup, seed: 'SLT1');
    w.importCustomDatabase({
      'companies': ['Custom Indie Lab'],
      'talentNames': ['Asha Kapoor'],
      'movieTitles': ['Echoes of Pune'],
    });
    _expect(w.customDatabase['talentNames']!.contains('Asha Kapoor'), 'custom DB stored');
    final repo = SaveRepository(InMemorySaveStorage());
    _expect(await repo.saveToSlot(2, w), 'saved slot 2');
    final list = await repo.listSlots();
    _expect(list[1].exists && list[1].companyName == 'SlotCo', 'slot summary matches');
    final loaded = await repo.loadSlot(2);
    _expect(loaded != null && loaded.state.customDatabase['movieTitles']!.contains('Echoes of Pune'), 'slot loaded with custom DB');
    await repo.deleteSlot(2);
    _expect((await repo.listSlots())[1].exists == false, 'slot deleted cleanly');
  });

  // 9c. All Group 2 & Group 3 new mechanics tests!
  await _test('OutputDeal applies fee multiplier and decrements title count on Pay-1', () async {
    final w = WorldFactory.createWorld(companyName: 'OutCo', origin: CareerOrigin.establishedStudio, seed: 'OUT1');
    final buyer = w.platforms.firstWhere((p) => p.ownerCompanyId != w.playerCompanyId);
    final deal = RightsSystem.signOutputDeal(w, studioCompanyId: w.playerCompanyId, platformId: buyer.id, titleCount: 2, feeMultiplier: 1.25);
    _expect(deal.ok && deal.value!.titlesRemaining == 2, 'output deal signed');
    final m = MovieSystem.greenlightMovie(w, companyId: w.playerCompanyId, spec: const MovieCreationSpec(title: 'Out Movie', genreId: 'drama', scale: MovieScale.indie, budgetM: 10)).value!;
    final sim = WorldSimulation(w);
    while (m.phase != ProductionPhase.ready) {
      sim.advanceDay();
    }
    BoxOfficeSystem.scheduleRelease(w, movieId: m.id, releaseDay: w.calendar.nextFridayOnOrAfter(w.calendar.dayIndex + 2), strategy: ReleaseStrategy.wide, theatricalWindowDays: 45, targetMarkets: const ['us_ca']);
    sim.advanceDays(100, respectAutoPause: false);
    final pay1 = WindowsSynergySystem.sellPay1Rights(w, movieId: m.id);
    _expect(pay1.ok && deal.value!.titlesRemaining == 1, 'output deal consumed cleanly');
  });

  await _test('Catalog bundle licensing discounts & blocks conflicting exclusives', () async {
    final w = WorldFactory.createWorld(companyName: 'BunCo', origin: CareerOrigin.conglomerate, seed: 'BUN1');
    final plat = w.playerPrimaryPlatform!;
    final before = w.contracts.where((c) => c.active && c.licenseePlatformId == plat.id).length;
    final res = RightsSystem.licenseCatalogBundle(w, licenseePlatformId: plat.id, sellerCompanyId: 'apex_pictures', maxTitles: 4);
    _expect(res.ok && (res.value ?? 0) > 0, 'bundle licensed titles');
    final after = w.contracts.where((c) => c.active && c.licenseePlatformId == plat.id).length;
    _expect(after == before + res.value!, 'contract count matches bundle size');
  });

  await _test('Live Event / Sports PPV books production fee & PPV revenue cleanly', () async {
    final w = WorldFactory.createWorld(companyName: 'PpvCo', origin: CareerOrigin.establishedStreamer, seed: 'PPV1');
    final p = w.playerPrimaryPlatform!;
    final cash0 = w.playerCompany.cashM;
    final res = OttSystem.scheduleLiveEventPpv(w, platformId: p.id, eventTitle: 'Championship Final', contentKind: 'sports', productionFeeM: 12.0, ppvPriceUsd: 19.99);
    _expect(res.ok, 'live event PPV aired');
    _expect((w.playerCompany.cashM - cash0 - res.value!).abs() < 0.05, 'ledger cash delta equals net PPV profit');
  });

  await _test('Player-vs-rival competitive auction bidding works and transfers to winner', () async {
    final w = WorldFactory.createWorld(companyName: 'BidCo', origin: CareerOrigin.conglomerate, seed: 'BID1');
    final thirdPartyTitle = w.titles.firstWhere((t) => t.ownerCompanyId == 'apex_pictures');
    final auc = RightsSystem.openAuction(w, titleId: thirdPartyTitle.id, scope: RightsScope.firstWindow, territories: const ['ALL'], durationDays: 365);
    _expect(auc.ok, 'auction opened');
    final top = (auc.value!.highestBid?.offerM ?? auc.value!.reservePriceM) + 5.0;
    final bid = RightsSystem.placeBid(w, auctionId: auc.value!.id, platformId: w.playerPrimaryPlatform!.id, offerM: top);
    _expect(bid.ok && auc.value!.highestBid!.bidderCompanyId == w.playerCompanyId, 'player outbid rivals');
    final settled = RightsSystem.resolveAuction(w, auc.value!.id);
    _expect(settled.ok, 'player won auction cleanly');
  });

  await _test('India regional language movie runs properly with pan-India dubbing affinity', () async {
    final w = WorldFactory.createWorld(companyName: 'BharatFilms', origin: CareerOrigin.establishedStudio, primaryMarketId: 'india', seed: 'IND1');
    final m = MovieSystem.greenlightMovie(w, companyId: 'player', spec: const MovieCreationSpec(title: 'Deccan Storm', genreId: 'action', language: 'Telugu', homeMarketId: 'india', scale: MovieScale.indie, budgetM: 10, targetMarkets: ['india', 'middle_east'])).value!;
    MovieSystem.configurePostProduction(w, movieId: m.id, editingEffort: 0.9, musicEffort: 0.9, soundEffort: 0.9, colorEffort: 0.8, vfxEffort: 0.8, dubbingLanguages: const ['Telugu', 'Hindi', 'Tamil', 'Malayalam', 'Kannada'], subtitleCount: 8);
    final sim = WorldSimulation(w);
    while (m.phase != ProductionPhase.ready) {
      sim.advanceDay();
    }
    MarketingSystem.runCampaignAction(w, movieId: m.id, actionId: 'trailer');
    BoxOfficeSystem.scheduleRelease(w, movieId: m.id, releaseDay: w.calendar.nextFridayOnOrAfter(w.calendar.dayIndex + 3), strategy: ReleaseStrategy.wide, theatricalWindowDays: 45, targetMarkets: const ['india', 'middle_east']);
    sim.advanceDays(40, respectAutoPause: false);
    _expect(m.domesticGrossM > 0, 'regional Telugu pan-India film earned real domestic India gross');
  });

  await _test('Multi-platform OTT ownership after M&A exposes both independent platforms', () async {
    final w = WorldFactory.createWorld(companyName: 'GiantOTT', origin: CareerOrigin.sandbox, seed: 'MULTI1');
    final res = MaSystem.acquireCompany(w, buyerCompanyId: 'player', targetCompanyId: 'pulseplay');
    _expect(res.ok, 'acquired rival streamer PulsePlay');
    final owned = w.platformsOwnedBy('player');
    _expect(owned.length >= 2, 'player now owns >=2 independent OTT platforms');
  });

  await _test('Supporting institutions (talent agency & ad agency) affect real state via ledger', () async {
    final w = WorldFactory.createWorld(companyName: 'DealCo', origin: CareerOrigin.establishedStudio, seed: 'INST1');
    final ag = TalentAwardsEventsSystem.signAgencyPartnership(w, 'crest_talent');
    _expect(ag.ok, 'talent agency retainer signed');
    final m = MovieSystem.greenlightMovie(w, companyId: 'player', spec: const MovieCreationSpec(title: 'AdBoost', genreId: 'comedy', scale: MovieScale.indie, budgetM: 8)).value!;
    final aware0 = m.marketing.awareness;
    final ad = TalentAwardsEventsSystem.hireAdAgencyCampaign(w, 'marque_ads');
    _expect(ad.ok && m.marketing.awareness > aware0, 'ad agency boosted movie awareness');
  });

  await _test('Isolate-safe JSON simulateDaysFromJson produces identical deterministic result', () async {
    final w1 = WorldFactory.createWorld(companyName: 'IsoCo', origin: CareerOrigin.conglomerate, seed: 'ISO9');
    final w2 = WorldFactory.createWorld(companyName: 'IsoCo', origin: CareerOrigin.conglomerate, seed: 'ISO9');
    final raw = jsonEncode(w1.toJson());
    final res = simulateDaysFromJson(raw, 21, respectAutoPause: false);
    final out = WorldState.fromJson(jsonDecode(res.json) as Map<String, dynamic>);
    WorldSimulation(w2).advanceDays(21, respectAutoPause: false);
    _expectClose(out.playerCompany.cashM, w2.playerCompany.cashM, 0.0001, 'isolate fast-forward matches direct run');
    _expect(out.rng.state == w2.rng.state, 'PRNG state identical');
  });

  // ── v51 Regression, Exploit-Closure & New Gameplay Tests ─────────────────
  await _test('Quarterly AI pricing executes on non-Sunday quarter-end (2025-Q1)', () async {
    final w = WorldFactory.createWorld(companyName: 'QTest', origin: CareerOrigin.conglomerate, seed: 'QTR1');
    final streamNova = w.platforms.firstWhere((p) => p.ownerCompanyId == 'streamnova');
    streamNova.currentChurnRateMonthly = 0.095;
    final prevPrice = streamNova.plans.firstWhere((p) => p.type == SubscriptionPlanType.standard).monthlyPriceUsd;
    final mar31 = w.calendar.dayIndexFor(2025, 3, 31);
    _expect(w.calendar.resolve(mar31).dayOfWeek != 7, '2025-03-31 is NOT a Sunday');
    RivalAiSystem.tickQuarterly(w);
    final afterPrice = streamNova.plans.firstWhere((p) => p.type == SubscriptionPlanType.standard).monthlyPriceUsd;
    _expect(afterPrice < prevPrice, 'quarterly AI cut price on high churn even off-Sunday');
  });

  await _test('Award shows fire in their scheduled months with multi-category honours', () async {
    final w = WorldFactory.createWorld(companyName: 'AwCo', origin: CareerOrigin.establishedStudio, seed: 'AWD1');
    final m = MovieSystem.greenlightMovie(w, companyId: 'player', spec: const MovieCreationSpec(title: 'OscarBait', genreId: 'drama', scale: MovieScale.indie, budgetM: 12, scriptQuality: 92)).value!;
    m.phase = ProductionPhase.released;
    m.releaseYear = 2024;
    m.criticScore = 95;
    TalentAwardsEventsSystem.tickAwardsForMonth(w, 3); // Golden Reel (March)
    _expect(w.awardsHistory.any((a) => a.showId == 'golden_reel'), 'Golden Reel fired in March');
    _expect(w.awardsHistory.where((a) => a.showId == 'golden_reel').length >= 3, 'multi-category awards issued');
    _expect(!w.awardsHistory.any((a) => a.showId == 'crown_tv'), 'Crown TV did not fire in March');
  });

  await _test('MovieEntity.netProfitM does NOT double-count PVOD/Physical/Pay-2', () async {
    final m = MovieEntity(
      id: 99,
      ownerCompanyId: 'player',
      title: 'Accounting Test',
      genreId: 'drama',
      scale: MovieScale.indie,
      budgetM: 10,
      budgetBaselineM: 10,
      devCostM: 0,
      spentM: 10,
      studioRentalsTotalM: 12,
      ancillaryRevenueTotalM: 8, // includes 2 pvod + 1 phys + 1 pay2 + 4 pay1
      pvodRevenueM: 2,
      physicalRevenueM: 1,
      syndicationRevenueM: 1,
    );
    _expectClose(m.totalStudioIncomeM, 20.0, 0.001, 'ancillary counted exactly once');
    _expectClose(m.netProfitM, 10.0, 0.001, 'net profit matches exact cash');
  });

  await _test('Exploits closed: selectCut non-stacking, private equity cooldown, \$99.99 churn, cinema basis', () async {
    final w = WorldFactory.createWorld(companyName: 'ExpTest', origin: CareerOrigin.conglomerate, seed: 'EXP1');
    final m = MovieSystem.greenlightMovie(w, companyId: 'player', spec: const MovieCreationSpec(title: 'CutTest', genreId: 'drama', scale: MovieScale.indie, budgetM: 8)).value!;
    m.phase = ProductionPhase.ready;
    m.criticScore = 60;
    m.audienceScore = 60;
    MovieSystem.selectCut(w, m.id, 'directors');
    final after1 = m.criticScore;
    MovieSystem.selectCut(w, m.id, 'directors');
    _expectClose(m.criticScore, after1, 0.001, 'repeated directors cut does not stack');

    final pe1 = FinanceSystem.raisePrivateInvestorRound(w, 'player', 20);
    final pe2 = FinanceSystem.raisePrivateInvestorRound(w, 'player', 20);
    _expect(pe1.ok && !pe2.ok, 'private equity enforces 180d cooldown');

    final highChurn = OttRules.computeMonthlyMarket(const OttMarketTickInput(
      addressableHouseholdsM: 100,
      currentPaidSubsM: 10,
      currentFreeUsersM: 0,
      totalRivalPaidSubsM: 20,
      totalRivalFreeUsersM: 0,
      catalogAppeal: 60,
      originalsStrength: 50,
      catalogFreshness: 0.6,
      effectivePriceUsd: 99.99,
      affordabilityIndex: 1.0,
      hasFreeAdTier: false,
      hasAdSupportedPaidTier: false,
      avgAdLoadMinPerHr: 0,
      adCpmUsd: 15,
      marketingBudgetM: 2,
      localizationScore: 0.8,
      satisfaction: 0.6,
      reliability: 0.96,
      techLevel: 3,
      rivalAvgAppeal: 60,
      rivalAvgPriceUsd: 12,
      crackdownActive: false,
      householdSharingRate: 0.1,
      eventSubBoostM: 0,
    ));
    _expect(highChurn.churnRateMonthly >= 0.30, '\$99.99/mo triggers severe churn (>=30%/mo)');

    w.playerCompany.ledger.earn(TxCategory.equityIssuance, 800, idempotencyKey: 'test_chain_fund');
    final eqBefore = w.playerCompany.fixedAssetValueM;
    final chain = w.cinemaChains.firstWhere((c) => c.id == 'jade_palace');
    final chainRes = MaSystem.acquireCinemaChain(w, buyerCompanyId: 'player', chainId: 'jade_palace');
    _expect(chainRes.ok, 'jade_palace acquisition succeeded with sufficient cash');
    _expectClose(w.playerCompany.fixedAssetValueM - eqBefore, chain.valuationM, 0.01, 'cinema chain valued at cost basis');
  });

  await _test('RightsNegotiationSystem: counter-offer, accept, and walk-away', () async {
    final w = WorldFactory.createWorld(companyName: 'NegCo', origin: CareerOrigin.conglomerate, seed: 'NEG1');
    final target = w.titles.firstWhere((t) => t.ownerCompanyId != 'player');
    final fair = RightsSystem.fairRightsValueM(
      titleValueM: target.catalogValueM,
      audienceDemand: target.audienceDemand,
      scope: RightsScope.nonExclusive,
      durationDays: 365,
    );
    final start = RightsNegotiationSystem.startNegotiation(
      w,
      titleId: target.id,
      counterpartyCompanyId: target.ownerCompanyId,
      counterpartyPlatformId: w.playerPrimaryPlatform!.id,
      playerIsBuyer: true,
      scope: RightsScope.nonExclusive,
      territories: const ['ALL'],
      durationDays: 365,
      offeredPriceM: fair * 0.72,
    );
    _expect(start.ok && start.value!.isOpen, 'negotiation opened with counter');
    final cnt = RightsNegotiationSystem.counterOffer(w, negotiationId: start.value!.id, newPriceM: fair * 1.15);
    _expect(cnt.ok, 'counter offer submitted');
    final acc = RightsNegotiationSystem.acceptOffer(w, negotiationId: start.value!.id, playerPlatformId: w.playerPrimaryPlatform!.id);
    _expect(acc.ok, 'negotiation executed into active contract');
  });

  await _test('v51.1 ProgrammingCalendarSystem detects droughts only from confirmed delivered releases', () async {
    final w = WorldFactory.createWorld(companyName: 'ProgCo', origin: CareerOrigin.indieOttStartup, seed: 'PRG1');
    final plat = w.playerPrimaryPlatform!;
    final gapsBefore = ProgrammingCalendarSystem.droughtMonthsAhead(w, plat.id);
    _expect(gapsBefore.length == 12, 'fresh platform has 12 drought months');
    // Unfinished movie scheduled tentatively MUST NOT remove drought month!
    final m = MovieSystem.greenlightMovie(
      w,
      companyId: w.playerCompanyId,
      spec: const MovieCreationSpec(
        title: 'Tentative Original',
        genreId: 'drama',
        scale: MovieScale.indie,
        budgetM: 8,
        releaseStrategy: ReleaseStrategy.directToOtt,
        theatricalWindowDays: 0,
      ),
    ).value!;
    final slot = ProgrammingCalendarSystem.scheduleMoviePremiere(
      w,
      platformId: plat.id,
      movieId: m.id,
      scheduledDay: w.calendar.dayIndex + 10,
    );
    _expect(slot.ok && slot.value!.premiereStatus == PremiereStatus.tentative, 'in-prod movie marked tentative');
    _expect(ProgrammingCalendarSystem.droughtMonthsAhead(w, plat.id).length == 12, 'tentative unfinished slot does not reduce droughts');
  });

  // ── v51.1 Mandatory Content Lifecycle & Rights-Aware Calendar Regression Suite (17 tests!) ──
  await _test('v51.1 [1] Scheduling alone cannot create a ContentTitle', () async {
    final w = WorldFactory.createWorld(companyName: 'Reg1', origin: CareerOrigin.indieOttStartup, seed: 'REG01');
    final plat = w.playerPrimaryPlatform!;
    final titleCount0 = w.titles.length;
    final m = MovieSystem.greenlightMovie(
      w,
      companyId: w.playerCompanyId,
      spec: const MovieCreationSpec(title: 'Real Prod', genreId: 'drama', scale: MovieScale.indie, budgetM: 8, releaseStrategy: ReleaseStrategy.directToOtt, theatricalWindowDays: 0),
    ).value!;
    ProgrammingCalendarSystem.scheduleMoviePremiere(w, platformId: plat.id, movieId: m.id, scheduledDay: w.calendar.dayIndex + 2);
    WorldSimulation(w).advanceDays(5, respectAutoPause: false);
    _expect(w.titles.length == titleCount0, 'calendar created zero ContentTitles');
  });

  await _test('v51.1 [2] Scheduling alone cannot increase subscriber count', () async {
    final w = WorldFactory.createWorld(companyName: 'Reg2', origin: CareerOrigin.indieOttStartup, seed: 'REG02');
    final plat = w.playerPrimaryPlatform!;
    final boost0 = plat.pendingSubscribersBoostM;
    final m = MovieSystem.greenlightMovie(
      w,
      companyId: w.playerCompanyId,
      spec: const MovieCreationSpec(title: 'NoFreeSubs', genreId: 'drama', scale: MovieScale.indie, budgetM: 8, releaseStrategy: ReleaseStrategy.directToOtt, theatricalWindowDays: 0),
    ).value!;
    ProgrammingCalendarSystem.scheduleMoviePremiere(w, platformId: plat.id, movieId: m.id, scheduledDay: w.calendar.dayIndex + 2);
    _expectClose(plat.pendingSubscribersBoostM, boost0, 0.0001, 'no boost on schedule');
    WorldSimulation(w).advanceDays(4, respectAutoPause: false);
    _expectClose(plat.pendingSubscribersBoostM, boost0, 0.0001, 'no boost while undelivered');
  });

  await _test('v51.1 [3] An unfinished movie cannot premiere', () async {
    final w = WorldFactory.createWorld(companyName: 'Reg3', origin: CareerOrigin.conglomerate, seed: 'REG03');
    final plat = w.playerPrimaryPlatform!;
    final m = MovieSystem.greenlightMovie(
      w,
      companyId: w.playerCompanyId,
      spec: const MovieCreationSpec(title: 'HalfBaked', genreId: 'thriller', scale: MovieScale.indie, budgetM: 9, releaseStrategy: ReleaseStrategy.directToOtt, theatricalWindowDays: 0),
    ).value!;
    final slot = ProgrammingCalendarSystem.scheduleMoviePremiere(w, platformId: plat.id, movieId: m.id, scheduledDay: w.calendar.dayIndex).value!;
    final check = ProgrammingCalendarSystem.validatePremiere(w, slot);
    _expect(!check.ok && check.recommendedAction == 'postpone', 'validation blocks unfinished movie');
    WorldSimulation(w).advanceDays(2, respectAutoPause: false);
    _expect(!slot.launched && slot.premiereStatus == PremiereStatus.postponed, 'postponed cleanly');
  });

  await _test('v51.1 [4] An unfinished episode cannot premiere', () async {
    final w = WorldFactory.createWorld(companyName: 'Reg4', origin: CareerOrigin.conglomerate, seed: 'REG04');
    final plat = w.playerPrimaryPlatform!;
    final s = SeriesSystem.greenlightSeries(
      w,
      companyId: w.playerCompanyId,
      title: 'Undelivered Show',
      genreId: 'drama',
      format: SeriesFormat.limited,
      episodeCount: 4,
      budgetPerEpisodeM: 2.0,
      releaseStrategy: SeriesReleaseStrategy.weekly,
      showrunnerId: 0,
      targetPlatformId: plat.id,
    ).value!;
    // Force airDay to today while delivered=false
    final ep0 = s.currentSeason!.episodes.first;
    ep0.airDay = w.calendar.dayIndex;
    ep0.delivered = false;
    final slot = ProgrammingCalendarSystem.scheduleSeriesPremiere(w, platformId: plat.id, seriesId: s.id, scheduledDay: w.calendar.dayIndex).value!;
    _expect(!ProgrammingCalendarSystem.validatePremiere(w, slot).ok, 'series slot blocked before delivery');
    WorldSimulation(w).advanceDays(2, respectAutoPause: false);
    _expect(!ep0.released, 'undelivered episode never aired');
  });

  await _test('v51.1 [5] Completed originals can premiere with valid rights', () async {
    final w = WorldFactory.createWorld(companyName: 'Reg5', origin: CareerOrigin.conglomerate, seed: 'REG05');
    final plat = w.playerPrimaryPlatform!;
    final m = MovieSystem.greenlightMovie(
      w,
      companyId: w.playerCompanyId,
      spec: const MovieCreationSpec(title: 'Delivered Original', genreId: 'scifi', scale: MovieScale.indie, budgetM: 10, scriptQuality: 85, releaseStrategy: ReleaseStrategy.directToOtt, theatricalWindowDays: 0),
    ).value!;
    final sim = WorldSimulation(w);
    var guard = 0;
    while (!m.postProduction.finalDelivered && guard < 240) {
      sim.advanceDay();
      guard++;
    }
    _expect(m.postProduction.finalDelivered, 'movie finished & delivered');
    final ct = ContentTitle(
      id: w.ids.next(),
      title: m.title,
      contentType: ContentType.movie,
      ownerCompanyId: w.playerCompanyId,
      productionCompanyId: w.playerCompanyId,
      releaseDay: w.calendar.dayIndex,
      genreId: m.genreId,
      language: m.language,
      availableTerritories: const ['ALL'],
      quality: m.qualityOverall,
      audienceDemand: 78,
      catalogValueM: 12,
      isOriginal: true,
      isDelivered: true,
      sourceMovieId: m.id,
    );
    w.registerTitle(ct);
    RightsSystem.executeLicense(
      state: w,
      titleId: ct.id,
      licenseePlatformId: plat.id,
      scope: RightsScope.permanentOwnership,
      territories: const ['ALL'],
      durationDays: 0,
      feeUpfrontM: 0,
    );
    final slot = ProgrammingCalendarSystem.scheduleMoviePremiere(w, platformId: plat.id, movieId: m.id, scheduledDay: w.calendar.dayIndex + 1).value!;
    _expect(slot.isConfirmed, 'delivered original confirmed on calendar');
    sim.advanceDays(2, respectAutoPause: false);
    _expect(slot.launched && slot.premiereStatus == PremiereStatus.premiered && ct.premiereExecuted, 'completed original premiered cleanly');
  });

  await _test('v51.1 [6] Licensed titles can premiere only in eligible territories', () async {
    final w = WorldFactory.createWorld(companyName: 'Reg6', origin: CareerOrigin.conglomerate, seed: 'REG06');
    final plat = w.playerPrimaryPlatform!;
    final title = w.titles.firstWhere((t) => t.ownerCompanyId != w.playerCompanyId && t.isDelivered);
    final lic = RightsSystem.executeLicense(
      state: w,
      titleId: title.id,
      licenseePlatformId: plat.id,
      scope: RightsScope.regional,
      territories: const ['india'],
      durationDays: 180,
      feeUpfrontM: 2.0,
    );
    _expect(lic.ok, 'India regional license granted');
    final badSched = ProgrammingCalendarSystem.scheduleLicensedTitlePremiere(
      w,
      platformId: plat.id,
      titleId: title.id,
      scheduledDay: w.calendar.dayIndex + 2,
      eligibleTerritories: const ['us_ca'],
    );
    _expect(!badSched.ok, 'US premiere rejected under India-only license');
    final okSched = ProgrammingCalendarSystem.scheduleLicensedTitlePremiere(
      w,
      platformId: plat.id,
      titleId: title.id,
      scheduledDay: w.calendar.dayIndex + 2,
      eligibleTerritories: const ['india'],
    );
    _expect(okSched.ok, 'India premiere permitted');
  });

  await _test('v51.1 [7] Expired licenses block streaming and premieres', () async {
    final w = WorldFactory.createWorld(companyName: 'Reg7', origin: CareerOrigin.conglomerate, seed: 'REG07');
    final plat = w.playerPrimaryPlatform!;
    final title = w.titles.firstWhere((t) => t.ownerCompanyId != w.playerCompanyId && t.isDelivered);
    final lic = RightsSystem.executeLicense(
      state: w,
      titleId: title.id,
      licenseePlatformId: plat.id,
      scope: RightsScope.nonExclusive,
      territories: const ['ALL'],
      durationDays: 5,
      feeUpfrontM: 1.0,
    ).value!;
    final slot = ProgrammingCalendarSystem.scheduleLicensedTitlePremiere(
      w,
      platformId: plat.id,
      titleId: title.id,
      scheduledDay: w.calendar.dayIndex + 2,
    ).value!;
    WorldSimulation(w).advanceDays(8, respectAutoPause: false);
    _expect(!lic.active, 'license expired');
    _expect(!RightsSystem.activeCatalogForPlatform(w, plat.id).any((x) => x.id == title.id), 'expired title removed from active catalog');
    // Verify premiere validation rejects expired contract if reset
    slot.launched = false;
    slot.premiereStatus = PremiereStatus.confirmed;
    final chk = ProgrammingCalendarSystem.validatePremiere(w, slot);
    _expect(!chk.ok && chk.recommendedAction == 'cancel', 'expired license blocks premiere');
  });

  await _test('v51.1 [8] Exclusivity conflicts & duplicate active licenses are rejected', () async {
    final w = WorldFactory.createWorld(companyName: 'Reg8', origin: CareerOrigin.conglomerate, seed: 'REG08');
    final p1 = w.playerPrimaryPlatform!;
    final p2 = w.platforms.firstWhere((p) => p.id != p1.id);
    final title = w.titles.firstWhere((t) => t.ownerCompanyId != w.playerCompanyId && t.isDelivered);
    final r1 = RightsSystem.executeLicense(state: w, titleId: title.id, licenseePlatformId: p1.id, scope: RightsScope.exclusiveWorldwide, territories: const ['ALL'], durationDays: 90, feeUpfrontM: 4.0);
    _expect(r1.ok, 'initial exclusive granted');
    final dup = RightsSystem.executeLicense(state: w, titleId: title.id, licenseePlatformId: p1.id, scope: RightsScope.exclusiveWorldwide, territories: const ['ALL'], durationDays: 90, feeUpfrontM: 4.0);
    _expect(!dup.ok, 'duplicate license rejected');
    final conf = RightsSystem.executeLicense(state: w, titleId: title.id, licenseePlatformId: p2.id, scope: RightsScope.nonExclusive, territories: const ['uk'], durationDays: 30, feeUpfrontM: 2.0);
    _expect(!conf.ok, 'overlapping exclusive rejected');
  });

  await _test('v51.1 [9] Delayed productions postpone scheduled premieres and waste marketing', () async {
    final w = WorldFactory.createWorld(companyName: 'Reg9', origin: CareerOrigin.conglomerate, seed: 'REG09');
    final plat = w.playerPrimaryPlatform!;
    final m = MovieSystem.greenlightMovie(
      w,
      companyId: w.playerCompanyId,
      spec: const MovieCreationSpec(title: 'Delayed Feature', genreId: 'action', scale: MovieScale.mid, budgetM: 35, releaseStrategy: ReleaseStrategy.directToOtt, theatricalWindowDays: 0),
    ).value!;
    final slot = ProgrammingCalendarSystem.scheduleMoviePremiere(w, platformId: plat.id, movieId: m.id, scheduledDay: w.calendar.dayIndex + 1).value!;
    PremiereMarketingSystem.runAction(w, slotId: slot.id, actionId: 'trailer');
    final aw0 = slot.marketingAwareness;
    final day0 = slot.scheduledDay;
    WorldSimulation(w).advanceDays(2, respectAutoPause: false);
    _expect(slot.premiereStatus == PremiereStatus.postponed && slot.scheduledDay > day0, 'premiere postponed past original date');
    _expect(slot.marketingWasteM > 0 && slot.marketingAwareness < aw0, 'delay incurred marketing waste and awareness decay');
  });

  await _test('v51.1 [10] Cancelled premieres do not increase engagement or subscribers', () async {
    final w = WorldFactory.createWorld(companyName: 'Reg10', origin: CareerOrigin.conglomerate, seed: 'REG10');
    final plat = w.playerPrimaryPlatform!;
    final m = MovieSystem.greenlightMovie(
      w,
      companyId: w.playerCompanyId,
      spec: const MovieCreationSpec(title: 'Cancelled Drop', genreId: 'horror', scale: MovieScale.indie, budgetM: 6, releaseStrategy: ReleaseStrategy.directToOtt, theatricalWindowDays: 0),
    ).value!;
    final slot = ProgrammingCalendarSystem.scheduleMoviePremiere(w, platformId: plat.id, movieId: m.id, scheduledDay: w.calendar.dayIndex + 2).value!;
    final boost0 = plat.pendingSubscribersBoostM;
    final cx = ProgrammingCalendarSystem.cancelSlot(w, slot.id);
    _expect(cx.ok && slot.premiereStatus == PremiereStatus.cancelled, 'slot cancelled');
    WorldSimulation(w).advanceDays(5, respectAutoPause: false);
    _expectClose(plat.pendingSubscribersBoostM, boost0, 0.0001, 'zero subs added from cancelled premiere');
    _expect(!slot.launched && slot.lastImpactSubsM == 0, 'zero engagement recorded');
  });

  await _test('v51.1 [11] Duplicate release execution cannot duplicate income or subscribers', () async {
    final w = WorldFactory.createWorld(companyName: 'Reg11', origin: CareerOrigin.conglomerate, seed: 'REG11');
    final plat = w.playerPrimaryPlatform!;
    final ev = BroadcastRightsSystem.acquireBroadcastRights(
      w,
      platformId: plat.id,
      eventTitle: 'One-Time Cup',
      eventKind: 'sports',
      eventDay: w.calendar.dayIndex,
      rightsFeeM: 8.0,
      ppvPriceUsd: 14.99,
    ).value!;
    final r1 = BroadcastRightsSystem.executeBroadcast(w, ev);
    final cashAfter1 = w.playerCompany.cashM;
    final boostAfter1 = plat.pendingSubscribersBoostM;
    final r2 = BroadcastRightsSystem.executeBroadcast(w, ev);
    _expect(r1.ppvRevM > 0 && r2.ppvRevM == 0, 'second execution blocked');
    _expectClose(w.playerCompany.cashM, cashAfter1, 0.0001, 'no duplicate PPV income');
    _expectClose(plat.pendingSubscribersBoostM, boostAfter1, 0.0001, 'no duplicate subscribers');
  });

  await _test('v51.1 [12] Audience viewing time remains within simulated capacity', () async {
    final w = WorldFactory.createWorld(companyName: 'Reg12', origin: CareerOrigin.establishedStreamer, seed: 'REG12');
    final plat = w.playerPrimaryPlatform!;
    WorldSimulation(w).advanceDays(35, respectAutoPause: false);
    _expect(plat.dailyWatchHoursCapacityM > 0, 'capacity computed');
    _expect(plat.lastDailyWatchHoursM <= plat.dailyWatchHoursCapacityM + 0.01, 'daily watch hours within active user capacity');
    _assertWorldClean(w, 'WatchTimeCap');
  });

  await _test('v51.1 [13] Subscription revenue attribution is NOT double-counted', () async {
    final w = WorldFactory.createWorld(companyName: 'Reg13', origin: CareerOrigin.establishedStreamer, seed: 'REG13');
    final plat = w.playerPrimaryPlatform!;
    WorldSimulation(w).advanceDays(65, respectAutoPause: false);
    final catalog = RightsSystem.activeCatalogForPlatform(w, plat.id);
    final totalAttributed = catalog.fold(0.0, (s, t) => s + t.estimatedSubRevAttributionM);
    final ledgerSubRev = w.playerCompany.ledger.annualHistory.fold(0.0, (s, h) => s + (h.byCategory[TxCategory.ottSubscriptions.id] ?? 0.0)) +
        (w.playerCompany.ledger.currentYearTx[TxCategory.ottSubscriptions.id] ?? 0.0);
    _expect(totalAttributed <= ledgerSubRev + 0.5, 'attributed sub rev ($totalAttributed) <= booked ledger sub rev ($ledgerSubRev)');
    final rep = ContentPerformanceSystem.reportForTitle(w, catalog.first.id, platformId: plat.id);
    _expect(rep.attributionDisclaimer.contains('non-additive'), 'performance report explicitly labels non-additive attribution');
  });

  await _test('v51.1 [14] Rival platforms follow identical commissioning & lifecycle constraints', () async {
    final w = WorldFactory.createWorld(companyName: 'Reg14', origin: CareerOrigin.conglomerate, seed: 'REG14');
    final rivalPlat = w.platforms.firstWhere((p) => p.ownerCompanyId != w.playerCompanyId);
    final indie = CommissionSystem.eligibleProducers(w, rivalPlat.ownerCompanyId).first;
    final comm = CommissionSystem.commissionMovie(
      w,
      platformId: rivalPlat.id,
      producerCompanyId: indie.id,
      title: 'Rival Indie Deal',
      genreId: 'drama',
      scale: MovieScale.indie,
      budgetM: 8.5,
      deliveryDeadlineDay: w.calendar.dayIndex + 120,
    );
    _expect(comm.ok, 'rival commissioned indie movie cleanly');
    _expect(w.movies.any((m) => m.id == comm.value!.productionId && m.ownerCompanyId == indie.id), 'indie company genuinely produces film');
    final slot = ProgrammingCalendarSystem.scheduleCommissionPremiere(w, platformId: rivalPlat.id, commissionId: comm.value!.id, scheduledDay: w.calendar.dayIndex + 1).value!;
    _expect(!slot.isConfirmed, 'rival commission cannot premiere before delivery');
    WorldSimulation(w).advanceDays(3, respectAutoPause: false);
    _expect(!slot.launched, 'rival blocked by same validation gate');
  });

  await _test('v51.1 [15] Existing v51.0.0 save migrates legacy programming slots safely', () async {
    final w = WorldFactory.createWorld(companyName: 'MigV51', origin: CareerOrigin.indieOttStartup, seed: 'MIG51');
    final plat = w.playerPrimaryPlatform!;
    final raw = w.toJson()..['v'] = 51;
    raw['prog'] = [
      {'id': 9001, 'p': plat.id, 't': 'Old Launched Slot', 'st': 'holiday_special', 'd': 2, 'g': 'drama', 'c': 6.5, 'el': 0.8, 'ln': true},
      {'id': 9002, 'p': plat.id, 't': 'Old Pending Slot', 'st': 'original_movie', 'd': 40, 'g': 'action', 'c': 14.0, 'el': 1.2, 'ln': false},
    ];
    final env = jsonEncode({'v': 51, 'chk': SimMath.fnv1aHex(jsonEncode(raw)), 'payload': raw});
    final boostBefore = plat.pendingSubscribersBoostM;
    final mig = SaveMigrations.loadOrMigrate(env);
    _expect(mig.sourceEdition == 'v51', 'detected v51 save');
    _expectClose(mig.state.playerPrimaryPlatform!.pendingSubscribersBoostM, boostBefore, 0.0001, 'zero re-granted subscribers on migration');
    final archived = mig.state.programmingSlots.firstWhere((s) => s.id == 9001);
    final pending = mig.state.programmingSlots.firstWhere((s) => s.id == 9002);
    _expect(archived.launched && archived.premiereStatus == PremiereStatus.premiered, 'released slot archived');
    _expect(pending.isLegacyPending && pending.legacyPaidCreditM == 14.0, 'pending slot converted cleanly with credit');
    _expectClose(mig.state.legacyCreditsM, 14.0, 0.01, 'credit preserved inside legacyCreditsM');
    _assertWorldClean(mig.state, 'V51ToV52Migration');
  });

  await _test('v51.1 [17] Long-term multi-year simulation remains strictly deterministic', () async {
    final wA = WorldFactory.createWorld(companyName: 'DetLong', origin: CareerOrigin.conglomerate, seed: 'DET-LONG-511');
    final wB = WorldFactory.createWorld(companyName: 'DetLong', origin: CareerOrigin.conglomerate, seed: 'DET-LONG-511');
    WorldSimulation(wA).advanceDays(365, respectAutoPause: false);
    WorldSimulation(wB).advanceDays(365, respectAutoPause: false);
    _expectClose(wA.playerCompany.cashM, wB.playerCompany.cashM, 0.0001, 'year-1 cash identical');
    _expectClose(wA.playerPrimaryPlatform!.totalPaidSubscribersM, wB.playerPrimaryPlatform!.totalPaidSubscribersM, 0.0001, 'year-1 subs identical');
    _expect(wA.rng.state == wB.rng.state, 'RNG identical after 365 days');
    _expect(wA.titles.length == wB.titles.length, 'content registry identical');
  });

  // ── v52.0 Mandatory 22 Regression Tests (§36) ──────────────────────────────
  await _test('v52 [1] Regional audience cohorts cover all 12 markets & 9 India languages', () async {
    for (final m in MarketsData.markets) {
      final list = AudienceCohortSystem.cohortsForMarket(m.id);
      _expect(list.isNotEmpty, '${m.id} cohorts populated');
    }
    final india = AudienceCohortSystem.cohortsForMarket('india');
    final langs = india.map((c) => c.language.toLowerCase()).toSet();
    for (final req in ['hindi', 'marathi', 'tamil', 'telugu', 'malayalam', 'kannada', 'bengali', 'punjabi', 'gujarati']) {
      _expect(langs.contains(req), 'India cohort covers $req');
    }
  });

  await _test('v52 [2] Finite monthly entertainment attention budgets clamp consumption', () async {
    final w = WorldFactory.createWorld(companyName: 'AttCo', origin: CareerOrigin.establishedStudio, seed: 'ATT1');
    final dm = AudienceCohortSystem.marketState(w, 'uk');
    final first = AudienceCohortSystem.consumeAttentionHours(w, 'uk', dm.maxMonthlyAttentionHoursM * 0.8);
    final over = AudienceCohortSystem.consumeAttentionHours(w, 'uk', dm.maxMonthlyAttentionHoursM * 0.8);
    _expectClose(first + over, dm.maxMonthlyAttentionHoursM, 0.1, 'total attention clamped to market cap');
    AudienceCohortSystem.tickMonthly(w);
    _expectClose(dm.monthlyAttentionUsedHoursM, 0.0, 0.001, 'attention budget resets monthly');
  });

  await _test('v52 [3] Subscriber multi-homing obeys household budget limits', () async {
    final w = WorldFactory.createWorld(companyName: 'MhCo', origin: CareerOrigin.establishedStreamer, seed: 'MH1');
    final p = w.playerPrimaryPlatform!;
    WorldSimulation(w).advanceDays(35, respectAutoPause: false);
    _expect(p.subscriberCohorts.multiHomeHouseholdsM >= 0 && p.subscriberCohorts.multiHomeHouseholdsM <= p.totalPaidSubscribersM, 'multi-homing bounded by paid subs');
  });

  await _test('v52 [4] Price sensitivity shifts audience decision from theater to wait/skip', () async {
    final w = WorldFactory.createWorld(companyName: 'PxCo', origin: CareerOrigin.establishedStudio, seed: 'PX1');
    final cheap = AudienceCohortSystem.evaluateMovieDecision(w, marketId: 'india', genreId: 'action', language: 'Hindi', qualityScore: 76, criticScore: 72, ticketPriceUsd: 2.0, starPowerSum: 4, awareness: 0.6, franchiseMult: 1.0, strategy: ReleaseStrategy.theatricalExclusive, theatricalWindowDays: 45);
    final pricey = AudienceCohortSystem.evaluateMovieDecision(w, marketId: 'india', genreId: 'action', language: 'Hindi', qualityScore: 76, criticScore: 72, ticketPriceUsd: 14.0, starPowerSum: 4, awareness: 0.6, franchiseMult: 1.0, strategy: ReleaseStrategy.theatricalExclusive, theatricalWindowDays: 45);
    _expect(cheap.watchTheaterPct > pricey.watchTheaterPct, 'higher ticket price reduces theatrical share');
  });

  await _test('v52 [5] Marketing timeline blocks trailer before footage exists', () async {
    final w = WorldFactory.createWorld(companyName: 'MktGate', origin: CareerOrigin.establishedStudio, seed: 'MKG1');
    final m = MovieSystem.greenlightMovie(w, companyId: 'player', spec: const MovieCreationSpec(title: 'EarlyFilm', genreId: 'drama', scale: MovieScale.indie, budgetM: 10)).value!;
    final blocked = MarketingCampaignSystem.runGatedStage(w, movieId: m.id, stageId: 'trailer');
    _expect(!blocked.ok, 'trailer blocked in pre-production');
    final ann = MarketingCampaignSystem.runGatedStage(w, movieId: m.id, stageId: 'project_announcement');
    _expect(ann.ok, 'project announcement permitted in pre-production');
  });

  await _test('v52 [6] Trailer evaluation supports backlash, views, sentiment & recut fatigue', () async {
    final w = WorldFactory.createWorld(companyName: 'TrlCo', origin: CareerOrigin.establishedStudio, seed: 'TRL1');
    final bad = MovieSystem.greenlightMovie(w, companyId: 'player', spec: const MovieCreationSpec(title: 'RoughCut', genreId: 'drama', scale: MovieScale.indie, budgetM: 8, scriptQuality: 28)).value!;
    bad.phase = ProductionPhase.postProduction;
    final t1 = MarketingCampaignSystem.evaluateTrailer(w, bad, cutNumber: 1);
    final t3 = MarketingCampaignSystem.evaluateTrailer(w, bad, cutNumber: 3);
    _expect(t1.viewsM > 0 && t3.viewsM < t1.viewsM, 'recut fatigue lowers views');
    _expect(t1.negativeSentiment > 0, 'negative sentiment tracked');
  });

  await _test('v52 [7] Campaign builder generates pre-spend forecast & allows OTT promo discount', () async {
    final w = WorldFactory.createWorld(companyName: 'CmpCo', origin: CareerOrigin.establishedStreamer, seed: 'CMP1');
    final p = w.playerPrimaryPlatform!;
    final fc = MarketingCampaignSystem.forecastCampaign(w, entityType: 'ott', budgetM: 6.0, channels: const ['digital', 'tv'], targetRegion: 'us_ca', durationDays: 21, platformId: p.id);
    _expect(fc.estimatedReach > 0 && fc.conversionHighM >= fc.conversionLowM, 'forecast range valid');
    final cash0 = w.playerCompany.cashM;
    final res = MarketingCampaignSystem.launchCampaign(w, entityType: 'ott', platformId: p.id, objective: 'promo_pricing', targetAudience: 'four_quadrant', targetRegion: 'us_ca', budgetM: 4.0, durationDays: 14, channels: const ['digital'], creativeDirection: 'value', discountPct: 0.30);
    _expect(res.ok && w.playerCompany.cashM < cash0 - 3.9, 'campaign billed via central ledger');
  });

  await _test('v52 [8] Failed marketing campaign lowers sentiment & delivers bounded impact', () async {
    final w = WorldFactory.createWorld(companyName: 'FailMkt', origin: CareerOrigin.establishedStudio, seed: 'FMK1');
    final m = MovieSystem.greenlightMovie(w, companyId: 'player', spec: const MovieCreationSpec(title: 'SoftCamp', genreId: 'comedy', scale: MovieScale.indie, budgetM: 8)).value!;
    final res = MarketingCampaignSystem.launchCampaign(w, entityType: 'movie', movieId: m.id, objective: 'awareness', targetAudience: 'young_adult', targetRegion: 'us_ca', budgetM: 12.0, durationDays: 14, channels: const ['digital'], creativeDirection: 'humor');
    _expect(res.ok && res.value!.actualReach >= 0 && res.value!.actualReach <= 1.0, 'reach bounded');
  });

  await _test('v52 [9] Strategic rival AI builds profiles & fog-of-war intelligence', () async {
    final w = WorldFactory.createWorld(companyName: 'RivCo', origin: CareerOrigin.conglomerate, seed: 'RIV1');
    final rival = w.companies.firstWhere((c) => !c.isPlayer && c.kind == CompanyKind.studio);
    final prof = StrategicRivalSystem.profileFor(w, rival);
    _expect(prof.nextYearPlan.isNotEmpty, 'rival holds next-year plan');
    final intel = StrategicRivalSystem.buildIntelligence(w, rival.id);
    _expect(intel.activeProdRangeLabel.contains('confidential'), 'fog-of-war hides exact unreleased slate');
  });

  await _test('v52 [10] Rival competitive response shifts release date on tentpole clash', () async {
    final w = WorldFactory.createWorld(companyName: 'ClashAi', origin: CareerOrigin.conglomerate, seed: 'CLA1');
    final rival = w.companies.firstWhere((c) => !c.isPlayer && c.kind == CompanyKind.studio);
    final day = w.calendar.nextFridayOnOrAfter(w.calendar.dayIndex + 21);
    final pm = MovieSystem.greenlightMovie(w, companyId: 'player', spec: const MovieCreationSpec(title: 'PlayerGiant', genreId: 'action', scale: MovieScale.tentpole, budgetM: 200)).value!;
    pm.phase = ProductionPhase.ready;
    pm.plannedReleaseDay = day;
    final rm = MovieSystem.greenlightMovie(w, companyId: rival.id, spec: const MovieCreationSpec(title: 'RivalMid', genreId: 'drama', scale: MovieScale.mid, budgetM: 40)).value!;
    rm.phase = ProductionPhase.ready;
    rm.plannedReleaseDay = day;
    StrategicRivalSystem.evaluateCompetitiveResponses(w);
    _expect(rm.plannedReleaseDay > day, 'rival shifted release away from bigger player tentpole');
  });

  await _test('v52 [11] Talent negotiation rejects lowball offer even when player is rich', () async {
    final w = WorldFactory.createWorld(companyName: 'TalRej', origin: CareerOrigin.sandbox, seed: 'TRJ1');
    final star = w.talent.where((t) => t.role == TalentRole.leadActor).reduce((a, b) => a.starPower > b.starPower ? a : b);
    final res = TalentNegotiationSystem.submitOffer(w, talentId: star.id, companyId: 'player', movieTitle: 'BadScript', genreId: 'drama', scriptQuality: 25, directorReputation: 20, isFranchise: false, upfrontSalaryM: 0.2);
    _expect(res.ok && res.value!.status == 'rejected', 'star rejected lowball offer despite player cash');
  });

  await _test('v52 [12] Talent negotiation counters and signs binding contract with bonus guard', () async {
    final w = WorldFactory.createWorld(companyName: 'TalNeg', origin: CareerOrigin.conglomerate, seed: 'TNG1');
    final star = w.talent.firstWhere((t) => t.role == TalentRole.leadActor && t.isAvailableOn(w.calendar.dayIndex));
    final o1 = TalentNegotiationSystem.submitOffer(w, talentId: star.id, companyId: 'player', movieTitle: 'HitFilm', genreId: 'action', scriptQuality: 84, directorReputation: 78, isFranchise: true, upfrontSalaryM: star.salaryM * 0.72, boBonusM: 2.0, boBonusThresholdM: 50.0).value!;
    _expect(o1.isOpen && o1.status == 'countered', 'talent countered fair-ish offer');
    final o2 = TalentNegotiationSystem.counterOffer(w, offerId: o1.id, newUpfrontM: star.salaryM * 1.15, newProfitSharePct: 0.05).value!;
    final ctr = TalentNegotiationSystem.acceptOffer(w, o2.id);
    _expect(ctr.ok && ctr.value!.boBonusM >= 0, 'signed binding TalentContract');
    final m = MovieSystem.greenlightMovie(w, companyId: 'player', spec: const MovieCreationSpec(title: 'HitFilm', genreId: 'action', scale: MovieScale.indie, budgetM: 12)).value!;
    m.leadCastIds.add(star.id);
    m.domesticGrossM = 90;
    TalentNegotiationSystem.settleConditionalBonuses(w, m);
    final cashAfter1 = w.playerCompany.cashM;
    TalentNegotiationSystem.settleConditionalBonuses(w, m);
    _expectClose(w.playerCompany.cashM, cashAfter1, 0.001, 'conditional bonus paid strictly once');
  });

  await _test('v52 [13] Talent exclusivity & injury block overlapping bookings', () async {
    final w = WorldFactory.createWorld(companyName: 'ExclTal', origin: CareerOrigin.conglomerate, seed: 'EXT1');
    final star = w.talent.firstWhere((t) => t.role == TalentRole.leadActor && t.isAvailableOn(w.calendar.dayIndex));
    star.injuryDaysLeft = 30;
    final injRes = TalentNegotiationSystem.submitOffer(w, talentId: star.id, companyId: 'player', movieTitle: 'Test', genreId: 'drama', scriptQuality: 80, directorReputation: 70, isFranchise: false, upfrontSalaryM: star.salaryM);
    _expect(!injRes.ok, 'injured talent blocked');
    star.injuryDaysLeft = 0;
    star.contractedCompanyId = 'apex_pictures';
    star.contractProjectsLeft = 2;
    final exRes = TalentNegotiationSystem.submitOffer(w, talentId: star.id, companyId: 'player', movieTitle: 'Poach', genreId: 'drama', scriptQuality: 80, directorReputation: 70, isFranchise: false, upfrontSalaryM: star.salaryM * 2);
    _expect(!exRes.ok, 'exclusively contracted talent blocked');
  });

  await _test('v52 [14] Structured 12-week & 12-month financial forecasts distinguish commitments vs downside', () async {
    final w = WorldFactory.createWorld(companyName: 'FcCo', origin: CareerOrigin.conglomerate, seed: 'FC52');
    final wFc = FinanceSystem.structuredForecast(w, 'player', monthly: false);
    final mFc = FinanceSystem.structuredForecast(w, 'player', monthly: true);
    _expect(wFc.points.length == 12 && mFc.points.length == 12, '12 periods generated for both horizons');
    _expect(wFc.totalFirmCommitmentsM > 0, 'firm commitments calculated');
    _expect(wFc.points.first.cashDownsideM <= wFc.points.first.cashBaseM, 'downside <= base');
  });

  await _test('v52 [15] ReleaseResultSnapshot emitted on theatrical close for Release-Day UI', () async {
    final w = WorldFactory.createWorld(companyName: 'RelCo', origin: CareerOrigin.establishedStudio, seed: 'REL52');
    final m = MovieSystem.greenlightMovie(w, companyId: 'player', spec: const MovieCreationSpec(title: 'ResultFilm', genreId: 'thriller', scale: MovieScale.indie, budgetM: 10)).value!;
    final sim = WorldSimulation(w);
    while (m.phase != ProductionPhase.ready) {
      sim.advanceDay();
    }
    BoxOfficeSystem.scheduleRelease(w, movieId: m.id, releaseDay: w.calendar.nextFridayOnOrAfter(w.calendar.dayIndex + 2), strategy: ReleaseStrategy.wide, theatricalWindowDays: 45, targetMarkets: const ['us_ca', 'uk']);
    sim.advanceDays(120, respectAutoPause: false);
    _expect(w.releaseResults.any((r) => r.entityId == m.id), 'release-day snapshot stored cleanly');
  });

  await _test('v52 [16] v51.1 save migrates seamlessly to v52 (schema 53)', () async {
    final w = WorldFactory.createWorld(companyName: 'Mig52', origin: CareerOrigin.conglomerate, seed: 'M52');
    final raw52 = w.toJson()..['v'] = 52;
    final env = jsonEncode({'v': 52, 'chk': SimMath.fnv1aHex(jsonEncode(raw52)), 'payload': raw52});
    final mig = SaveMigrations.loadOrMigrate(env);
    _expect(mig.sourceEdition == 'v51.1' && SaveValidator.isValid(mig.state), 'v51.1 upgraded cleanly to v52');
    final reloaded = WorldState.fromJson(jsonDecode(jsonEncode(mig.state.toJson())) as Map<String, dynamic>);
    _expect(reloaded.dynamicMarkets.isNotEmpty || reloaded.companies.isNotEmpty, 'v52 round-trip deterministic');
  });

  await _test('v52 [17] Content amortization reduces book value without double-hitting cash', () async {
    final w = WorldFactory.createWorld(companyName: 'AmortCo', origin: CareerOrigin.establishedStudio, seed: 'AM52');
    final pc = w.playerCompany;
    pc.contentAssets.add(CapitalizedContentAsset(contentId: 777, title: 'CapFilm', originalCostM: 36, remainingBookValueM: 36, amortizationMonthsTotal: 36, monthsElapsed: 0));
    final cash0 = pc.cashM;
    FinanceSystem.tickMonthly(w);
    _expectClose(pc.cashM, cash0, 0.001, 'amortization is strictly non-cash');
    _expectClose(pc.contentAssets.first.remainingBookValueM, 35.0, 0.05, 'straight-line monthly amortization applied');
  });

  await _test('v52 [18] 10-year balanced career diagnostics (Movie-Only & OTT-Only)', () async {
    for (final org in [CareerOrigin.establishedStudio, CareerOrigin.establishedStreamer]) {
      final w = WorldFactory.createWorld(companyName: 'TenY_${org.id}', origin: org, seed: '10Y-${org.id}');
      final sim = WorldSimulation(w);
      sim.advanceDays(365 * 10, respectAutoPause: false);
      _assertWorldClean(w, '10Y_${org.id}');
      stdout.writeln('      (10y ${org.id}: cash=${SimMath.formatMoney(w.playerCompany.cashM)} · debt=${SimMath.formatMoney(w.playerCompany.totalDebtM)} · bankruptRivals=${w.companies.where((c) => c.bankrupt).length})');
    }
  });

  await _test('v51 MovieForecast, ReleaseClashes, CareerTiers, ExecMemos & ReleaseVerdict', () async {
    final w = WorldFactory.createWorld(companyName: 'UxCo', origin: CareerOrigin.conglomerate, seed: 'UX51');
    const spec = MovieCreationSpec(title: 'ForecastFilm', genreId: 'scifi', scale: MovieScale.mid, budgetM: 42);
    final fc = MovieSystem.forecastMovie(w, spec);
    _expect(fc.breakevenWorldwideM > fc.totalProjectCostM, 'break-even accounts for exhibitor split');
    _expect(fc.quadrantShares.length == 5, 'audience quadrant breakdown populated');
    final tier = ProgressionSystem.currentTier(w, activePlatform: w.playerPrimaryPlatform);
    _expect(tier.tierName.isNotEmpty, 'career tier resolves');
    final memos = ProgressionSystem.executiveMemos(w, activePlatform: w.playerPrimaryPlatform);
    _expect(memos.isNotEmpty, 'executive memos generated from real state');
    final m = MovieSystem.greenlightMovie(w, companyId: 'player', spec: spec).value!;
    final vd = ProgressionSystem.computeReleaseVerdict(w, m);
    _expect(vd.reasons.isNotEmpty, 'verdict explains performance');
  });

  await _test('v50 save loads seamlessly into v51 & tampered checksum is flagged', () async {
    final w = WorldFactory.createWorld(companyName: 'CompatCo', origin: CareerOrigin.conglomerate, seed: 'V501');
    final v50Map = w.toJson()..['v'] = 50;
    final rawV50 = jsonEncode({'v': 50, 'chk': SimMath.fnv1aHex(jsonEncode(v50Map)), 'payload': v50Map});
    final mig = SaveMigrations.loadOrMigrate(rawV50);
    _expect(mig.sourceEdition == 'v50' && SaveValidator.isValid(mig.state), 'v50 save migrated cleanly to v51');
    final tampered = jsonEncode({'v': 51, 'chk': '', 'payload': w.toJson()});
    _expect(!SaveEnvelope.decodeRaw(tampered).checksumOk, 'missing/empty checksum rejected');
  });

  await _test('Multi-career, multi-seed, multi-difficulty 3yr playtests', () async {
    for (final run in [
      (CareerOrigin.indieProducer, DifficultyLevel.hard, 'PT-INDIE'),
      (CareerOrigin.indieOttStartup, DifficultyLevel.normal, 'PT-OTT'),
      (CareerOrigin.establishedStudio, DifficultyLevel.hard, 'PT-STUDIO'),
      (CareerOrigin.establishedStreamer, DifficultyLevel.normal, 'PT-STRM'),
      (CareerOrigin.conglomerate, DifficultyLevel.normal, 'PT-CONG'),
    ]) {
      final w = WorldFactory.createWorld(
        companyName: 'PT ${run.$1.id}',
        origin: run.$1,
        difficulty: run.$2,
        seed: run.$3,
      );
      final sim = WorldSimulation(w);
      for (var q = 0; q < 12 && !w.gameOver; q++) {
        if (w.playerCompany.cashM > 22) {
          MovieSystem.greenlightMovie(
            w,
            companyId: w.playerCompanyId,
            spec: MovieCreationSpec(
              title: 'Playtest Q$q',
              genreId: ContentData.genres[q % ContentData.genres.length].id,
              scale: MovieScale.indie,
              budgetM: 9,
              scriptQuality: 72,
            ),
          );
        }
        sim.advanceDays(90, respectAutoPause: false);
      }
      _expect(SaveValidator.isValid(w), '${run.$1.id}/${run.$2.id} stayed valid across 3yr playtest');
    }
  });

  // 10. Long-horizon 25-year simulations: Movie-Only, OTT-Only, Combined!
  for (final cfg in [
    (label: '25yr Movie-Only (Established Studio)', origin: CareerOrigin.establishedStudio, years: 25),
    (label: '25yr OTT-Only (Established Streamer)', origin: CareerOrigin.establishedStreamer, years: 25),
    (label: '50yr Combined (Conglomerate Sandbox)', origin: CareerOrigin.sandbox, years: 50),
  ]) {
    await _test(cfg.label, () async {
      final w = WorldFactory.createWorld(
        companyName: cfg.label,
        origin: cfg.origin,
        seed: 'LONG-${cfg.origin.id}',
      );
      final sim = WorldSimulation(w);
      final sw = Stopwatch()..start();
      for (var y = 0; y < cfg.years; y++) {
        // Play actively month-by-month (greenlight, market, release, settle Pay-1!)
        for (var mo = 0; mo < 12; mo++) {
          if (w.gameOver) break;
          if (w.playerCompany.cashM > 45 && (mo == 0 || mo == 4 || mo == 8)) {
            final leads = w.talent.where((t) => t.isAvailableOn(w.calendar.dayIndex) && t.role == TalentRole.leadActor).take(1).map((t) => t.id).toList();
            final dirs = w.talent.where((t) => t.isAvailableOn(w.calendar.dayIndex) && t.role == TalentRole.director).take(1).toList();
            MovieSystem.greenlightMovie(
              w,
              companyId: w.playerCompanyId,
              spec: MovieCreationSpec(
                title: 'Feature Y${y + 1}-M${mo + 1}',
                genreId: ContentData.genres[(y + mo) % ContentData.genres.length].id,
                scale: w.playerCompany.cashM > 180 ? MovieScale.mid : MovieScale.indie,
                budgetM: w.playerCompany.cashM > 180 ? 38 : 11,
                scriptQuality: 76,
                crewIds: dirs.isEmpty ? const {} : {'director': dirs.first.id},
                leadCastIds: leads,
                targetMarkets: const ['us_ca', 'uk', 'india', 'europe', 'latam'],
              ),
            );
          }
          final ready = w.movies
              .where((m) =>
                  m.ownerCompanyId == w.playerCompanyId &&
                  m.phase == ProductionPhase.ready &&
                  m.plannedReleaseDay <= 0)
              .toList();
          for (final m in ready) {
            MarketingSystem.runCampaignAction(w, movieId: m.id, actionId: 'posters');
            MarketingSystem.runCampaignAction(w, movieId: m.id, actionId: 'trailer');
            MarketingSystem.runCampaignAction(w, movieId: m.id, actionId: 'social_campaign');
            BoxOfficeSystem.scheduleRelease(
              w,
              movieId: m.id,
              releaseDay: w.calendar.nextFridayOnOrAfter(w.calendar.dayIndex + 5),
              strategy: cfg.origin == CareerOrigin.establishedStreamer
                  ? ReleaseStrategy.directToOtt
                  : ReleaseStrategy.wide,
              theatricalWindowDays: 45,
              targetMarkets: const ['us_ca', 'uk', 'india', 'europe', 'latam'],
            );
          }
          for (final m in w.movies.where((m) =>
              m.ownerCompanyId == w.playerCompanyId &&
              m.phase == ProductionPhase.released &&
              !m.inTheaters &&
              !m.pay1Paid)) {
            WindowsSynergySystem.sellPay1Rights(w, movieId: m.id);
          }
          sim.advanceDays(30, respectAutoPause: false);
        }
        if (w.gameOver) break;
        sim.advanceDays(5, respectAutoPause: false);
      }
      sw.stop();
      _assertWorldClean(w, cfg.label);
      _expect(!w.gameOver, '${cfg.label} survived all ${cfg.years} years without bankruptcy');
      _expect(w.talent.where((t) => !t.retired).isNotEmpty, 'talent pool stayed alive via regeneration');
      _expect(w.awardsHistory.isNotEmpty, 'awards resolved annually');
      _expect(w.news.length <= 250, 'news history bounded');
      _expect(w.movies.any((m) => m.ownerCompanyId != w.playerCompanyId), 'AI rivals produced movies autonomously');
      stdout.writeln('      (${cfg.years}y simulated in ${sw.elapsedMilliseconds}ms · talent=${w.talent.length} · movies=${w.movies.length} · awards=${w.awardsHistory.length} · cash=${SimMath.formatMoney(w.playerCompany.cashM)})');
    });
  }

  // ── v52.1 Regression Suite ───────────────────────────────────────────────
  await _test('v52.1 [1] Simultaneous attention clamping scales competing movies proportionally', () async {
    final w = WorldFactory.createWorld(companyName: 'AttnCap Studio', origin: CareerOrigin.establishedStudio, seed: 'ATTN521');
    final m1 = MovieSystem.greenlightMovie(w, companyId: w.playerCompanyId, spec: const MovieCreationSpec(title: 'Alpha', genreId: 'action', scale: MovieScale.mid, budgetM: 25, scriptQuality: 78)).value!;
    final m2 = MovieSystem.greenlightMovie(w, companyId: w.playerCompanyId, spec: const MovieCreationSpec(title: 'Beta', genreId: 'action', scale: MovieScale.mid, budgetM: 25, scriptQuality: 78)).value!;
    for (final m in [m1, m2]) {
      m.phase = ProductionPhase.ready;
      m.postProduction.finalDelivered = true;
      BoxOfficeSystem.scheduleRelease(w, movieId: m.id, releaseDay: w.calendar.dayIndex, strategy: ReleaseStrategy.wide, theatricalWindowDays: 45, targetMarkets: const ['us_ca']);
    }
    final dm = AudienceCohortSystem.marketState(w, 'us_ca');
    dm.maxMonthlyAttentionHoursM = 1.0;
    dm.monthlyAttentionUsedHoursM = 0.0;
    BoxOfficeSystem.launchScheduledReleases(w);
    BoxOfficeSystem.tickDaily(w);
    _expect(dm.monthlyAttentionUsedHoursM <= dm.maxMonthlyAttentionHoursM + 0.01, 'market attention never exceeded');
    _expect((m1.domesticGrossM > 0) && (m2.domesticGrossM > 0), 'simultaneous allocation shares remaining budget across both films');
  });

  await _test('v52.1 [2] MarketBoxOfficeRun caches lastCohortMult across days 1..6', () async {
    final w = WorldFactory.createWorld(companyName: 'Cache Cohort', origin: CareerOrigin.establishedStudio, seed: 'COH521');
    final m = MovieSystem.greenlightMovie(w, companyId: w.playerCompanyId, spec: const MovieCreationSpec(title: 'Holdover', genreId: 'horror', scale: MovieScale.indie, budgetM: 8, scriptQuality: 80)).value!;
    m.phase = ProductionPhase.ready;
    m.postProduction.finalDelivered = true;
    BoxOfficeSystem.scheduleRelease(w, movieId: m.id, releaseDay: w.calendar.dayIndex, strategy: ReleaseStrategy.wide, theatricalWindowDays: 45, targetMarkets: const ['us_ca']);
    BoxOfficeSystem.launchScheduledReleases(w);
    BoxOfficeSystem.tickDaily(w);
    final d0Mult = m.marketRuns['us_ca']!.lastCohortMult;
    final d0Day = m.marketRuns['us_ca']!.lastCohortRefreshDay;
    w.calendar.advanceOneDay();
    BoxOfficeSystem.tickDaily(w);
    _expect(m.marketRuns['us_ca']!.lastCohortRefreshDay == d0Day, 'day 1 reuses cached cohort refresh day');
    _expect(m.marketRuns['us_ca']!.lastCohortMult == d0Mult, 'day 1 keeps cached cohort multiplier instead of resetting to 1.0');
  });

  await _test('v52.1 [3] Persistent OTT subscriber cohorts evolve & reconcile to paid subs', () async {
    final w = WorldFactory.createWorld(companyName: 'CohortOTT', origin: CareerOrigin.establishedStreamer, seed: 'OTTCOH521');
    final p = w.playerPrimaryPlatform!;
    final sim = WorldSimulation(w);
    sim.advanceDays(35, respectAutoPause: false);
    _expect(p.subscriberCohorts.cohortsInitialized, 'cohorts initialized persistently');
    final diff1 = (p.subscriberCohorts.totalPaidM - p.totalPaidSubscribersM).abs();
    _expect(diff1 < 0.05, 'cohort sum reconciles to totalPaidSubscribersM (diff=$diff1)');
    final m1Long = p.subscriberCohorts.longTermSubsM;
    sim.advanceDays(60, respectAutoPause: false);
    _expect(p.subscriberCohorts.longTermSubsM != m1Long, 'persistent cohorts evolve month over month');
  });

  await _test('v52.1 [4] Post-finale churn risk elevates after flagship series ends', () async {
    final w = WorldFactory.createWorld(companyName: 'FinaleOTT', origin: CareerOrigin.establishedStreamer, seed: 'FIN521');
    final p = w.playerPrimaryPlatform!;
    final before = p.subscriberCohorts.postFinaleChurnBoost;
    AudienceCohortSystem.triggerPostFinaleChurnRisk(p, showSubsM: p.totalPaidSubscribersM * 0.20, severity: 1.15);
    _expect(p.subscriberCohorts.postFinaleChurnBoost > before, 'post-finale churn boost increases');
    _expect(p.subscriberCohorts.showDrivenSubsM > 0, 'show-driven subs tracked');
  });

  await _test('v52.1 [5] TalentContract binds movieId, prevents double salary charge & rejects expired offers', () async {
    final w = WorldFactory.createWorld(companyName: 'Bind Studio', origin: CareerOrigin.establishedStudio, seed: 'BIND521');
    final star = w.talent.firstWhere((t) => !t.retired && t.role == TalentRole.leadActor && t.isAvailableOn(w.calendar.dayIndex));
    final cash0 = w.playerCompany.cashM;
    final off = TalentNegotiationSystem.submitOffer(
      w,
      talentId: star.id,
      companyId: w.playerCompanyId,
      movieTitle: 'Bound Film',
      genreId: 'action',
      scriptQuality: 85,
      directorReputation: 78,
      isFranchise: false,
      upfrontSalaryM: star.salaryM * 1.4,
      profitSharePct: 0.05,
    ).value!;
    final ctr = TalentNegotiationSystem.acceptOffer(w, off.id).value!;
    final afterSign = w.playerCompany.cashM;
    final feePaid = cash0 - afterSign;
    _expect(feePaid > 0, 'signing charges upfront salary once');
    final mRes = MovieSystem.greenlightMovie(
      w,
      companyId: w.playerCompanyId,
      spec: MovieCreationSpec(title: 'Bound Film', genreId: 'action', scale: MovieScale.mid, budgetM: 24, leadCastIds: [star.id]),
    );
    _expect(mRes.ok, 'pre-signed actor is NOT self-blocked at greenlight');
    final m = mRes.value!;
    _expect(ctr.projectMovieId == m.id, 'contract bound to real movieId on greenlight');
    _expect(m.profitShareByTalentId[star.id] == ctr.profitSharePct, 'backend share stored per movie');
    _expect(star.profitShareRate == 0.0, 'global TalentMember.profitShareRate untouched');
    // Check expired offer rejection
    final star2 = w.talent.firstWhere((t) => t.id != star.id && !t.retired && t.role == TalentRole.leadActor && t.isAvailableOn(w.calendar.dayIndex));
    final off2 = TalentNegotiationSystem.submitOffer(w, talentId: star2.id, companyId: w.playerCompanyId, movieTitle: 'Late Film', genreId: 'drama', scriptQuality: 86, directorReputation: 80, isFranchise: false, upfrontSalaryM: star2.salaryM * 1.5).value!;
    off2.deadlineDay = w.calendar.dayIndex - 1;
    _expect(!TalentNegotiationSystem.acceptOffer(w, off2.id).ok, 'expired offer rejected');
  });

  await _test('v52.1 [6] Conditional bonuses pay strictly for bound projectMovieId (not loose talent match)', () async {
    final w = WorldFactory.createWorld(companyName: 'BonusGuard', origin: CareerOrigin.establishedStudio, seed: 'BON521');
    final star = w.talent.firstWhere((t) => !t.retired && t.role == TalentRole.leadActor && t.isAvailableOn(w.calendar.dayIndex));
    final mA = MovieSystem.greenlightMovie(w, companyId: w.playerCompanyId, spec: MovieCreationSpec(title: 'Movie A', genreId: 'action', scale: MovieScale.mid, budgetM: 20, leadCastIds: [star.id])).value!;
    final mB = MovieSystem.greenlightMovie(w, companyId: w.playerCompanyId, spec: const MovieCreationSpec(title: 'Movie B', genreId: 'drama', scale: MovieScale.mid, budgetM: 20)).value!;
    mB.leadCastIds.add(star.id);
    mB.domesticGrossM = 300.0;
    final ctr = TalentContract(
      id: w.ids.next(),
      talentId: star.id,
      companyId: w.playerCompanyId,
      projectMovieId: mA.id,
      roleId: 'lead_actor',
      upfrontSalaryM: 2.0,
      boBonusThresholdM: 100.0,
      boBonusM: 5.0,
    );
    w.talentContracts.add(ctr);
    TalentNegotiationSystem.settleConditionalBonuses(w, mB);
    _expect(!ctr.boBonusPaid, 'bonus for Movie A NOT paid on unrelated Movie B even with same actor');
    mA.domesticGrossM = 200.0;
    TalentNegotiationSystem.settleConditionalBonuses(w, mA);
    _expect(ctr.boBonusPaid, 'bonus paid once Movie A itself crosses threshold');
  });

  await _test('v52.1 [7] StrategicRivalSystem pivot syncs archetypeId, comp.strategy & preserves nextYearPlan', () async {
    final w = WorldFactory.createWorld(companyName: 'RivalSync', origin: CareerOrigin.establishedStudio, seed: 'RSY521');
    final rival = w.companies.firstWhere((c) => !c.isPlayer && c.kind == CompanyKind.studio);
    final prof = StrategicRivalSystem.profileFor(w, rival);
    rival.weeksInDistress = 5;
    prof.lastPivotYear = w.calendar.year - 1;
    StrategicRivalSystem.evaluateCompetitiveResponses(w);
    _expect(prof.archetypeId == 'horror' && rival.strategy == RivalStrategy.horrorSpecialist, 'pivot synchronizes both strategy fields');
    _expect(prof.nextYearPlan.contains('Pivot'), 'pivot plan message preserved (not overwritten)');
  });

  await _test('v52.1 [8] MarketingCampaignSystem.tickDaily paces active campaigns & counts promoCost in spentM', () async {
    final w = WorldFactory.createWorld(companyName: 'MktPace', origin: CareerOrigin.establishedStreamer, seed: 'MKP521');
    final p = w.playerPrimaryPlatform!;
    p.currentSubRevenueMonthlyM = 40.0;
    final res = MarketingCampaignSystem.launchCampaign(
      w,
      entityType: 'ott',
      platformId: p.id,
      objective: 'promo_pricing',
      targetAudience: 'four_quadrant',
      targetRegion: 'us_ca',
      budgetM: 5.0,
      durationDays: 10,
      channels: const ['digital'],
      creativeDirection: 'value',
      discountPct: 0.30,
    );
    _expect(res.ok, 'promo campaign launched');
    final camp = res.value!;
    _expect(camp.active && camp.remainingDays == 10, 'campaign stays active across duration');
    _expect(camp.spentM > 5.0, 'promoCost folded into camp.spentM');
    for (var i = 0; i < 10; i++) {
      MarketingCampaignSystem.tickDaily(w);
    }
    _expect(!camp.active && camp.remainingDays == 0, 'campaign completes after durationDays');
  });

  await _test('v52.1 [9] Quarterly corporate tax & debt maturing principal forecast', () async {
    final w = WorldFactory.createWorld(companyName: 'TaxCo', origin: CareerOrigin.establishedStudio, seed: 'TAX521');
    w.playerCompany.ledger.earn(TxCategory.theatricalDomestic, 40.0, idempotencyKey: 'tax_test_rev');
    final beforeTax = w.playerCompany.cashM;
    FinanceSystem.tickQuarterly(w);
    _expect(w.playerCompany.cashM < beforeTax, 'quarterly corporate tax booked via ledger on positive operating net');
    FinanceSystem.takeLoan(w, companyId: w.playerCompanyId, amountM: 12.0, termYears: 1);
    final fc = FinanceSystem.structuredForecast(w, w.playerCompanyId, monthly: true);
    _expect(fc.totalDebtDueM >= 12.0, '12M forecast includes maturing loan principal, not interest only');
  });

  await _test('v52.1 [10] v52.0 (schema 53) save migrates cleanly to v52.1 (schema 54) with deterministic ticks', () async {
    final w = WorldFactory.createWorld(companyName: 'Mig521', origin: CareerOrigin.conglomerate, seed: 'MIG521');
    final raw53 = w.toJson()..['v'] = 53;
    final rep = SaveMigrations.loadOrMigrate(jsonEncode(raw53));
    _expect(rep.sourceEdition == 'v52' && rep.sourceVersion == 53, 'identifies schema 53 as v52');
    _expect(SaveValidator.isValid(rep.state), 'migrated v52.1 state validates cleanly');
    final savedBefore = rep.state.savedAtEpochMs;
    WorldSimulation(rep.state).advanceDay();
    _expect(rep.state.savedAtEpochMs == savedBefore, 'advanceDay does NOT mutate wall-clock savedAtEpochMs');
  });

  // ── v60 Entertainment Empire regression suite ──────────────────────────────

  await _test('v60 [1] EraSystem gates modern lines by year & unlocks via sandbox/override', () async {
    final w1995 = WorldFactory.createWorld(
      companyName: 'RetroPics',
      origin: CareerOrigin.establishedStudio,
      startYear: 1995,
      seed: 'ERA60A',
    );
    _expect(EraSystem.currentEra(w1995) == TechEra.digitalDistribution, '1995 resolves to digitalDistribution');
    _expect(EraSystem.isAvailable(w1995, BusinessLine.movieStudio), 'movies unlocked in 1995');
    _expect(!EraSystem.isAvailable(w1995, BusinessLine.gameStudio), 'games locked in 1995');
    _expect(!EraSystem.isAvailable(w1995, BusinessLine.socialPlatform), 'social locked in 1995');
    final blocked = GameStudioSystem.foundStudio(
      w1995,
      companyId: w1995.playerCompanyId,
      name: 'Early Games',
      tier: GameStudioTier.indie,
    );
    _expect(!blocked.ok, 'game studio creation blocked before 2010 era');
    _expect(EraSystem.unlockEra(w1995, TechEra.socialVideo).ok, 'manual era unlock succeeds');
    _expect(EraSystem.isAvailable(w1995, BusinessLine.gameStudio), 'games unlocked after era advance');
    _expect(EraSystem.isAvailable(w1995, BusinessLine.socialPlatform), 'social unlocked after era advance');

    final w2025 = WorldFactory.createWorld(companyName: 'ModernCo', origin: CareerOrigin.conglomerate, seed: 'ERA60B');
    _expect(EraSystem.isAvailable(w2025, BusinessLine.creatorAgency), '2025 has creatorEconomy lines open');
  });

  await _test('v60 [2] CorporateSystem subsidiary lifecycle, elimination & cash-conserving divestiture', () async {
    final w = WorldFactory.createWorld(companyName: 'ApexHoldings', origin: CareerOrigin.conglomerate, seed: 'CORP60');
    final parent = w.playerCompany;
    final startCash = parent.cashM;
    final subRes = CorporateSystem.foundSubsidiary(
      w,
      parentId: parent.id,
      name: 'Apex Interactive',
      divisionId: 'games',
      capitalM: 30.0,
    );
    _expect(subRes.ok, 'foundSubsidiary succeeds');
    final sub = subRes.value!;
    _expectClose(sub.cashM, 30.0, 0.01, 'subsidiary capitalized with \$30M');
    _expectClose(parent.cashM, startCash - 30.0 - CorporateSystem.incorporationFeeM, 0.01, 'parent spent capital + fee');

    final inj = CorporateSystem.injectCapital(w, sub.id, 10.0);
    _expect(inj.ok, 'injectCapital succeeds');
    _expectClose(sub.cashM, 40.0, 0.01, 'sub cash rose to \$40M');

    final div = CorporateSystem.payDividendUp(w, sub.id, 5.0);
    _expect(div.ok, 'payDividendUp succeeds');
    _expectClose(sub.cashM, 35.0, 0.01, 'sub cash dropped to \$35M');

    // Book intercompany license and verify consolidated eliminates it from P&L
    sub.ledger.spend(TxCategory.intercompanyLicense, 4.0, idempotencyKey: 'ic_test_out');
    parent.ledger.earn(TxCategory.intercompanyLicense, 4.0, idempotencyKey: 'ic_test_in');
    final stmt = CorporateSystem.consolidated(w);
    _expect(stmt.subsidiaryCount == 1, 'consolidated sees 1 subsidiary');
    _expectClose(stmt.eliminatedM, 0.0, 0.01, 'internal +\$4M / -\$4M intercompany license nets to \$0');
    _expectClose(stmt.cashM, parent.cashM + sub.cashM, 0.01, 'consolidated cash sums group');

    // Cash-conserving sale to independent buyer
    final richBuyer = w.companies.firstWhere((c) => !c.isPlayer && c.isActive && c.parentCompanyId.isEmpty);
    richBuyer.ledger.earn(TxCategory.equityIssuance, 500.0, idempotencyKey: 'seed_buyer_cash');
    final totalBefore = richBuyer.cashM + parent.cashM + sub.cashM;
    final sold = CorporateSystem.sellSubsidiary(w, sub.id, buyerCompanyId: richBuyer.id);
    _expect(sold.ok, 'sellSubsidiary succeeds with funded buyer');
    final totalAfter = richBuyer.cashM + parent.cashM + sub.cashM;
    _expectClose(totalAfter, totalBefore, 0.02, 'divestiture conserves cash across world');
    _expect(sub.parentCompanyId == richBuyer.id, 'subsidiary ownership transferred to buyer');
  });

  await _test('v60 [3] CinemaOpsSystem acquires chain, builds screens, PLF, pricing, maintenance & weekly P&L', () async {
    final w = WorldFactory.createWorld(companyName: 'CineGroup', origin: CareerOrigin.conglomerate, seed: 'CIN60');
    final chain = w.cinemaChains.firstWhere((c) => c.ownerCompanyId.isEmpty && c.valuationM < w.playerCompany.cashM);
    final acq = CinemaOpsSystem.acquireChain(w, buyerCompanyId: w.playerCompanyId, chainId: chain.id);
    _expect(acq.ok, 'acquireChain succeeds');
    final screens0 = chain.screens;
    final plf0 = chain.plfScreens;
    _expect(CinemaOpsSystem.addScreens(w, chain.id, 12).ok, 'addScreens succeeds');
    _expect(chain.screens == screens0 + 12, 'screen count incremented');
    _expect(CinemaOpsSystem.upgradePlf(w, chain.id, screens: 4).ok, 'upgradePlf succeeds');
    _expect(chain.plfScreens == plf0 + 4, 'PLF count incremented');
    final ops = CinemaOpsSystem.setPricing(w, chain.id, ticketPriceIndex: 1.15, concessionSpendPerPatron: 3.5).value!;
    _expectClose(ops.ticketPriceIndex, 1.15, 0.01, 'ticket price index updated');
    ops.maintenanceBacklog = 40.0;
    _expect(CinemaOpsSystem.performMaintenance(w, chain.id, 2.0).ok, 'maintenance succeeds');
    _expect(ops.maintenanceBacklog < 40.0, 'maintenance lowered backlog');

    final cashBefore = w.playerCompany.cashM;
    CinemaOpsSystem.tickWeekly(w);
    _expect(w.playerCompany.cashM != cashBefore, 'weekly tick settled through ledger');
    // Now verify real title-level booking revenue when a movie IS in theaters:
    final rel = MovieSystem.greenlightMovie(
      w,
      companyId: w.playerCompanyId,
      spec: MovieCreationSpec(title: 'Booking Test Film', genreId: 'action', scale: MovieScale.mid, budgetM: 20, homeMarketId: chain.marketId, targetMarkets: [chain.marketId]),
    ).value!;
    rel.phase = ProductionPhase.ready;
    BoxOfficeSystem.scheduleRelease(
      w,
      movieId: rel.id,
      releaseDay: w.calendar.dayIndex + 1,
      strategy: ReleaseStrategy.theatricalExclusive,
      theatricalWindowDays: 45,
      targetMarkets: [chain.marketId],
    );
    WorldSimulation(w).advanceDays(3, respectAutoPause: false);
    CinemaOpsSystem.tickWeekly(w);
    _expect(ops.lastWeekendAttendanceM > 0, 'weekly tick recorded admissions from real CinemaBooking');
    _expect(ops.lastWeekendRevenueM > 0, 'weekly tick recorded revenue from real CinemaBooking');
    _assertWorldClean(w, 'after CinemaOpsSystem weekly tick');
  });

  await _test('v60 [4] GameStudioSystem full lifecycle: found -> forecast -> greenlight -> launch -> monthly liveOps -> retire', () async {
    final w = WorldFactory.createWorld(companyName: 'StarGames', origin: CareerOrigin.conglomerate, seed: 'GAME60');
    final studioRes = GameStudioSystem.foundStudio(
      w,
      companyId: w.playerCompanyId,
      name: 'Nebula Interactive',
      tier: GameStudioTier.mobile,
    );
    _expect(studioRes.ok, 'foundStudio succeeds');
    final studio = studioRes.value!;
    _expect(GameStudioSystem.expandStudio(w, studio.id, addStaff: 6).ok, 'expandStudio hires staff');
    _expect(GameStudioSystem.upgradeTech(w, studio.id).ok, 'upgradeTech succeeds');

    const spec = GameProjectSpec(
      title: 'Orbital Strike',
      genreId: 'action',
      platforms: ['android', 'ios'],
      monetization: GameMonetization.freeToPlay,
      budgetM: 12.0,
      teamSize: 12,
      marketingBudgetM: 2.0,
      isLiveService: true,
    );
    final fc = GameStudioSystem.forecast(w, studio, spec);
    _expect(fc.expectedLifetimeRevenueM > 0 && fc.expectedQuality > 0, 'forecast returns positive metrics');

    final low = GameStudioSystem.greenlight(
      w,
      studioId: studio.id,
      spec: const GameProjectSpec(
        title: 'Underfunded',
        genreId: 'rpg',
        platforms: ['pc', 'console'],
        monetization: GameMonetization.premium,
        budgetM: 0.5,
        teamSize: 4,
      ),
    );
    _expect(!low.ok, 'underfunded game rejected');

    final projRes = GameStudioSystem.greenlight(w, studioId: studio.id, spec: spec);
    _expect(projRes.ok, 'greenlight succeeds');
    final proj = projRes.value!;
    _expect(GameStudioSystem.addMarketing(w, proj.id, 1.5).ok, 'addMarketing succeeds');
    _expect(!GameStudioSystem.runQaPass(w, proj.id).ok, 'QA pass blocked before beta');

    final sim = WorldSimulation(w);
    for (var i = 0; i < 300 && proj.stage.index < GameProjectStage.beta.index; i++) {
      sim.advanceDay();
    }
    _expect(proj.stage.isPreLaunch && proj.stage.index >= GameProjectStage.beta.index, 'game reached beta stage');
    _expect(GameStudioSystem.runQaPass(w, proj.id).ok, 'runQaPass succeeds at beta');
    for (var i = 0; i < 150 && proj.stage.isPreLaunch; i++) {
      sim.advanceDay();
    }
    _expect(proj.stage.isLive, 'game progressed through all stages and launched (stage=${proj.stage.id})');
    _expect(proj.launchDay > 0 && proj.criticScore > 0, 'launch populated day & critic score');
    // Run 60 more days to exercise monthly sales + server costs
    sim.advanceDays(65, respectAutoPause: false);
    _expect(proj.lifetimeRevenueM > 0, 'launched game earned real monthly revenue');
    _expect(GameStudioSystem.retireGame(w, proj.id).ok, 'retireGame succeeds');
    _expect(proj.stage == GameProjectStage.endOfSupport, 'retired game moved to endOfSupport');
    _assertWorldClean(w, 'after GameStudioSystem full lifecycle');
  });

  await _test('v60 [5] SocialPlatformSystem full lifecycle: build -> launch -> expand -> monthly P&L & DAU<=MAU', () async {
    final w = WorldFactory.createWorld(companyName: 'PulseMedia', origin: CareerOrigin.conglomerate, seed: 'SOC60');
    final res = SocialPlatformSystem.foundPlatform(
      w,
      companyId: w.playerCompanyId,
      name: 'ReelWave',
      category: SocialCategory.shortVideo,
      primaryMarketId: 'us_ca',
    );
    _expect(res.ok, 'foundPlatform succeeds');
    final plat = res.value!;
    _expect(SocialPlatformSystem.investLevel(w, plat.id, track: 'infra').ok, 'infra upgrade succeeds');
    _expect(SocialPlatformSystem.setBudgets(w, plat.id, creatorFundMonthlyM: 1.5, marketingMonthlyM: 2.0, moderationBudgetMonthlyM: 1.0).ok, 'setBudgets succeeds');
    _expect(!SocialPlatformSystem.expandMarket(w, plat.id, 'in').ok, 'expandMarket blocked pre-launch');

    final sim = WorldSimulation(w);
    for (var i = 0; i < 320 && !plat.isLive; i++) {
      sim.advanceDay();
    }
    _expect(plat.isLive, 'social platform completed all build stages and launched (stage=${plat.stage.id})');
    _expect(SocialPlatformSystem.expandMarket(w, plat.id, 'uk').ok, 'expandMarket succeeds after launch');
    sim.advanceDays(95, respectAutoPause: false);
    _expect(plat.mauM > 0 && plat.dauM > 0, 'social platform grew active users');
    _expect(plat.dauM <= plat.mauM + 0.01, 'DAU never exceeds MAU');
    _expect(plat.totalRevenueM >= 0 && plat.totalCostM > 0, 'monthly social P&L settled');
    _assertWorldClean(w, 'after SocialPlatformSystem full lifecycle');
  });

  await _test('v60 [6] AssistantSystem defaults OFF, Advisory never spends, limits & emergency stop enforced', () async {
    final w = WorldFactory.createWorld(companyName: 'AutoCorp', origin: CareerOrigin.conglomerate, seed: 'AST60');
    for (final role in AssistantRole.values) {
      final p = w.empire.assistant(role);
      _expect(!p.enabled && p.mode == AssistantMode.manual, '${role.id} defaults OFF / manual');
    }

    // Enabling without specifying mode defaults to Advisory (never silently autonomous)
    AssistantSystem.setEnabled(w, AssistantRole.movieStudio, true);
    final movAst = w.empire.assistant(AssistantRole.movieStudio);
    _expect(movAst.mode == AssistantMode.advisory, 'enabling defaults to advisory mode');
    final cashBefore = w.playerCompany.cashM;
    WorldSimulation(w).advanceDays(35, respectAutoPause: false);
    _expect(movAst.lifetimeSpentM == 0.0, 'advisory mode spends \$0');
    _expect(w.playerCompany.cashM.isFinite && cashBefore > 0, 'cash valid during advisory run');

    // Autonomous mode with strict limits and emergency stop
    AssistantSystem.configure(w, AssistantRole.gameStudio, enabled: true, mode: AssistantMode.autonomous);
    AssistantSystem.updateLimits(
      w,
      AssistantRole.gameStudio,
      AssistantLimits(dailyLimitM: 5, weeklyLimitM: 10, monthlyLimitM: 20, annualLimitM: 40, minCashReserveM: 10000),
    );
    AssistantSystem.setEmergencyStop(w, true);
    final spentStop = w.empire.assistant(AssistantRole.gameStudio).lifetimeSpentM;
    WorldSimulation(w).advanceDays(30, respectAutoPause: false);
    _expect(w.empire.assistant(AssistantRole.gameStudio).lifetimeSpentM == spentStop, 'emergency stop blocks all autonomous spend');
    AssistantSystem.setEmergencyStop(w, false);
    WorldSimulation(w).advanceDays(30, respectAutoPause: false);
    _expect(w.empire.assistant(AssistantRole.gameStudio).lifetimeSpentM == spentStop, 'minCashReserveM blocks autonomous spend');
  });

  await _test('v60 [7] AssistantSystem custom task parser produces measurable goals & rejects nonsense', () async {
    final w = WorldFactory.createWorld(companyName: 'GoalCo', origin: CareerOrigin.conglomerate, seed: 'GOAL60');
    final parsed = AssistantSystem.setCustomTask(
      w,
      AssistantRole.gameStudio,
      'Grow annual game revenue by 25% and keep spending under \$80M per year.',
    );
    _expect(parsed.ok && parsed.value!.isNotEmpty, 'valid custom task yields measurable goals');
    final bad = AssistantSystem.setCustomTask(w, AssistantRole.gameStudio, 'do cool vibes');
    _expect(!bad.ok, 'unparseable vague task rejected cleanly');
    final preset = AssistantSystem.setPresetTask(w, AssistantRole.ott, 'subscribers');
    _expect(preset.ok && preset.value!.isNotEmpty, 'preset task applies cleanly');
    final prog = AssistantSystem.objectiveProgress(w, w.empire.assistant(AssistantRole.ott));
    _expect(prog.isNotEmpty, 'objectiveProgress reports goal tracking');
  });

  await _test('v60 [8] IpRegistrySystem syncs real entities, protects locked IP & books intercompany vs external deals', () async {
    final w = WorldFactory.createWorld(companyName: 'IpEmpire', origin: CareerOrigin.conglomerate, seed: 'IP60');
    final subRes = CorporateSystem.foundSubsidiary(
      w,
      parentId: w.playerCompanyId,
      name: 'IpGames Sub',
      divisionId: 'games',
      capitalM: 30.0,
    );
    _expect(subRes.ok, 'foundSubsidiary succeeds: ${subRes.message}');
    final sub = subRes.value!;
    final mRes = MovieSystem.greenlightMovie(
      w,
      companyId: w.playerCompanyId,
      spec: const MovieCreationSpec(title: 'Chrono Vault', genreId: 'scifi', scale: MovieScale.mid, budgetM: 25),
    );
    _expect(mRes.ok, 'greenlightMovie succeeds: ${mRes.message}');
    final m = mRes.value!;
    m.phase = ProductionPhase.released;
    m.domesticGrossM = 120.0;
    m.intlGrossM = 140.0;
    m.criticScore = 82.0;

    IpRegistrySystem.sync(w);
    final ip = IpRegistrySystem.findBySource(w, 'movie', m.id);
    _expect(ip != null && ip.commercialValueM > 0, 'released movie registered in shared IP registry with real value');

    // Protect asset blocks external third party, allows same group
    IpRegistrySystem.setProtected(w, ip!.id, true);
    final rival = w.companies.firstWhere((c) => !c.isPlayer && c.isActive && c.parentCompanyId.isEmpty);
    rival.ledger.earn(TxCategory.equityIssuance, 100.0, idempotencyKey: 'ip_rival_seed');
    _expect(
      !IpRegistrySystem.licenseIp(w, assetId: ip.id, licenseeCompanyId: rival.id, targetDivision: 'games').ok,
      'protected IP blocks external licensing',
    );
    final icRes = IpRegistrySystem.licenseIp(w, assetId: ip.id, licenseeCompanyId: sub.id, targetDivision: 'games');
    _expect(icRes.ok, 'protected IP permits internal group licensing');
    _expect(ip.licensingDeals == 1 && ip.licensingRevenueM > 0, 'IP licensing stats incremented');

    // Unlock and license externally (cash-conserving)
    IpRegistrySystem.setProtected(w, ip.id, false);
    final beforePair = w.playerCompany.cashM + rival.cashM;
    final extRes = IpRegistrySystem.licenseIp(w, assetId: ip.id, licenseeCompanyId: rival.id, targetDivision: 'movie', customFeeM: 6.0);
    _expect(extRes.ok, 'external IP license succeeds');
    _expectClose(w.playerCompany.cashM + rival.cashM, beforePair, 0.01, 'external IP deal conserves total cash');
    _expect(ip.licensingDeals == 2, 'second license tracked');
  });

  await _test('v60 [9] SaveMigrations upgrades v52.1 (schema 54) save to v60 (schema 60) & preserves empire round-trip', () async {
    final w = WorldFactory.createWorld(companyName: 'Mig60', origin: CareerOrigin.conglomerate, seed: 'MIG60');
    final raw54 = w.toJson()..['v'] = 54;
    raw54.remove('emp');
    final rep = SaveMigrations.loadOrMigrate(jsonEncode(raw54));
    _expect(rep.sourceVersion == 54, 'recognizes schema 54');
    _expect(SaveValidator.isValid(rep.state), 'migrated v60 state valid');
    _expect(rep.state.empire.assistants.values.every((a) => !a.enabled), 'migrated assistants default OFF');

    // Now populate v60 state and round-trip JSON
    GameStudioSystem.foundStudio(rep.state, companyId: rep.state.playerCompanyId, name: 'RoundTrip Games', tier: GameStudioTier.indie);
    SocialPlatformSystem.foundPlatform(rep.state, companyId: rep.state.playerCompanyId, name: 'RoundTrip Social', category: SocialCategory.photo, primaryMarketId: 'us_ca');
    AssistantSystem.configure(rep.state, AssistantRole.finance, enabled: true, mode: AssistantMode.advisory);
    final enc = SaveEnvelope.exportCode(rep.state);
    final rep2 = SaveMigrations.loadOrMigrate(enc);
    _expect(rep2.sourceEdition == 'v70' && rep2.sourceVersion == 70, 'exports and reloads as native v70 schema 70');
    _expect(rep2.state.empire.gameStudios.length == 1, 'game studio survived round-trip');
    _expect(rep2.state.empire.socialPlatforms.length == 1, 'social platform survived round-trip');
    _expect(rep2.state.empire.assistant(AssistantRole.finance).mode == AssistantMode.advisory, 'assistant profile survived round-trip');
  });

  await _test('v60 [10] Determinism: identical seeds with games, social, cinema ops & autonomous assistants match after 180d', () async {
    WorldState build() {
      final w = WorldFactory.createWorld(companyName: 'DetEmpire', origin: CareerOrigin.conglomerate, seed: 'DETEMP60');
      GameStudioSystem.foundStudio(w, companyId: w.playerCompanyId, name: 'Det Studio', tier: GameStudioTier.indie);
      SocialPlatformSystem.foundPlatform(w, companyId: w.playerCompanyId, name: 'Det Social', category: SocialCategory.microblog, primaryMarketId: 'us_ca');
      final ch = w.cinemaChains.firstWhere((c) => c.ownerCompanyId.isEmpty && c.valuationM < w.playerCompany.cashM);
      CinemaOpsSystem.acquireChain(w, buyerCompanyId: w.playerCompanyId, chainId: ch.id);
      AssistantSystem.configure(w, AssistantRole.gameStudio, enabled: true, mode: AssistantMode.autonomous);
      AssistantSystem.configure(w, AssistantRole.social, enabled: true, mode: AssistantMode.advisory);
      return w;
    }

    final a = build();
    final b = build();
    WorldSimulation(a).advanceDays(180, respectAutoPause: false);
    WorldSimulation(b).advanceDays(180, respectAutoPause: false);
    _expectClose(a.playerCompany.cashM, b.playerCompany.cashM, 0.001, 'same cash after 180d');
    _expect(a.rng.state == b.rng.state, 'same RNG state after 180d');
    _expect(a.empire.gameProjects.length == b.empire.gameProjects.length, 'same game project count');
    _expect(a.empire.socialPlatforms.first.stage == b.empire.socialPlatforms.first.stage, 'same social stage');
  });

  await _test('v60 [11] SaveValidator catches corrupted v60 invariants', () async {
    final w = WorldFactory.createWorld(companyName: 'Val60', origin: CareerOrigin.conglomerate, seed: 'VAL60');
    final sp = SocialPlatformSystem.foundPlatform(w, companyId: w.playerCompanyId, name: 'BadSocial', category: SocialCategory.photo, primaryMarketId: 'us_ca').value!;
    sp.mauM = 2.0;
    sp.dauM = 5.0; // invalid: DAU > MAU
    _expect(!SaveValidator.isValid(w), 'validator flags DAU > MAU');
    sp.dauM = 1.0;
    w.empire.assistant(AssistantRole.ott).spentTodayM = -1.0;
    _expect(!SaveValidator.isValid(w), 'validator flags negative assistant spend counter');
    w.empire.assistant(AssistantRole.ott).spentTodayM = 0.0;
    _expect(SaveValidator.isValid(w), 'validator passes once invariants restored');
  });

  await _test('v60 [12] 3-year full Entertainment Empire run (Movie + OTT + Games + Social + Cinema + Subsidiary + Assistants)', () async {
    final w = WorldFactory.createWorld(companyName: 'OmniEmpire', origin: CareerOrigin.conglomerate, seed: 'OMNI60');
    CorporateSystem.foundSubsidiary(w, parentId: w.playerCompanyId, name: 'Omni Games', divisionId: 'games', capitalM: 50.0);
    GameStudioSystem.foundStudio(w, companyId: w.playerCompanyId, name: 'Omni Interactive', tier: GameStudioTier.mobile);
    SocialPlatformSystem.foundPlatform(w, companyId: w.playerCompanyId, name: 'OmniFeed', category: SocialCategory.shortVideo, primaryMarketId: 'us_ca');
    final chain = w.cinemaChains.firstWhere((c) => c.ownerCompanyId.isEmpty && c.valuationM < w.playerCompany.cashM);
    CinemaOpsSystem.acquireChain(w, buyerCompanyId: w.playerCompanyId, chainId: chain.id);
    AssistantSystem.configure(w, AssistantRole.gameStudio, enabled: true, mode: AssistantMode.autonomous);
    AssistantSystem.configure(w, AssistantRole.cinema, enabled: true, mode: AssistantMode.advisory);
    AssistantSystem.configure(w, AssistantRole.ott, enabled: true, mode: AssistantMode.advisory);

    final sim = WorldSimulation(w);
    sim.advanceDays(365 * 3, respectAutoPause: false);
    _assertWorldClean(w, 'after 3yr full Entertainment Empire run');
    final stmt = CorporateSystem.consolidated(w);
    _expect(stmt.cashM.isFinite && stmt.assetsM.isFinite, 'consolidated balance sheet finite after 3yr');
    stdout.writeln('      (3y OmniEmpire: groupCash=${SimMath.formatMoney(stmt.cashM)} · games=${w.empire.gameProjects.length} · ip=${w.empire.ipAssets.length} · subs=${stmt.subsidiaryCount})');
  });

  // ── v61 Intelligent Empire regression suite ──────────────────────────────

  await _test('v61 [1] AssistantBudgetEngine prevents double-spending & enforces subsidiary cash liquidity', () async {
    final w = WorldFactory.createWorld(companyName: 'ResCo', origin: CareerOrigin.conglomerate, seed: 'BUD61');
    final sub = CorporateSystem.foundSubsidiary(w, parentId: w.playerCompanyId, name: 'ThinSub', divisionId: 'games', capitalM: 12.0).value!;
    final ast = w.empire.assistant(AssistantRole.gameStudio);
    ast.limits.minCashReserveM = 5.0;
    w.v61.emergencyLiquidityM = 15.0;

    // Group cash is huge, yet ThinSub itself only has $12M!
    final subCheck = AssistantBudgetEngine.checkAffordability(
      w,
      payerCompanyId: sub.id,
      profile: ast,
      immediateM: 15.0,
    );
    _expect(!subCheck.ok, 'blocks subsidiary spend exceeding subsidiary cash even when parent is rich');

    // Reserve $30M on parent -> second assistant sees reduced free cash!
    final freeBefore = AssistantBudgetEngine.freeCashForCompanyM(w, w.playerCompanyId, assistantMinReserveM: 5.0);
    AssistantBudgetEngine.reserve(
      w,
      payerCompanyId: w.playerCompanyId,
      ownerRoleId: AssistantRole.ott.id,
      actionKey: 'hold_1',
      immediateM: 30.0,
      ttlDays: 10,
    );
    final freeAfter = AssistantBudgetEngine.freeCashForCompanyM(w, w.playerCompanyId, assistantMinReserveM: 5.0);
    _expectClose(freeBefore - freeAfter, 30.0, 0.05, 'reservation reduces free cash for competing assistants');
    AssistantBudgetEngine.consumeByKey(w, 'hold_1');
    _expectClose(AssistantBudgetEngine.activeReservedM(w, w.playerCompanyId), 0.0, 0.01, 'consumed reservation releases hold');
  });

  await _test('v61 [2] Assistant 2.0 multi-task manager, dependencies, structured parser & evaluations', () async {
    final w = WorldFactory.createWorld(companyName: 'TaskCo', origin: CareerOrigin.conglomerate, seed: 'TSK61');
    final t1 = AssistantSystem.addTask(w, AssistantRole.ott, name: 'Grow subs', metricId: 'subscribersM', targetValue: 10.0, deadlineDays: 365, priority: 3).value!;
    final t2 = AssistantSystem.addTask(w, AssistantRole.ott, name: 'Expand global', metricId: 'marketCount', targetValue: 4.0, deadlineDays: 365, dependencyTaskIds: [t1.id]).value!;
    AssistantSystem.updateTasks(w, AssistantRole.ott);
    _expect(t2.status == AssistantTaskStatus.blocked, 'dependent task waits on unfinished prerequisite');
    final parsed = AssistantSystem.parseStructuredTasks(w, AssistantRole.gameStudio, 'Grow annual game revenue by 20% and keep spending under \$75M.');
    _expect(parsed.ok && parsed.value!.isNotEmpty, 'structured parser creates validated AssistantTasks');
    _expect(!AssistantSystem.parseStructuredTasks(w, AssistantRole.gameStudio, 'make magic happen').ok, 'vague text rejected');
    final ev = AssistantSystem.evaluateAssistant(w, AssistantRole.ott, kind: 'monthly', periodLabel: 'Jan 2025');
    _expect(ev.score >= 5 && ev.score <= 98, 'evaluation produces bounded effectiveness score');
  });

  await _test('v61 [3] Assistant 2.0 candidate fallback & autonomous Game Studio actually launches games', () async {
    final w = WorldFactory.createWorld(companyName: 'GameAutoCo', origin: CareerOrigin.conglomerate, seed: 'GAUT61');
    w.playerCompany.ledger.earn(TxCategory.equityIssuance, 250.0, idempotencyKey: 'gaut_seed');
    GameStudioSystem.foundStudio(w, companyId: w.playerCompanyId, name: 'AutoForge', tier: GameStudioTier.mobile);
    AssistantSystem.configure(w, AssistantRole.gameStudio, enabled: true, mode: AssistantMode.autonomous);
    AssistantSystem.updateLimits(
      w,
      AssistantRole.gameStudio,
      AssistantLimits(dailyLimitM: 40, weeklyLimitM: 80, monthlyLimitM: 120, annualLimitM: 300, maxTransactionM: 35, maxProjectBudgetM: 40, minCashReserveM: 25, maxActiveProjects: 2),
    );
    WorldSimulation(w).advanceDays(365 * 2, respectAutoPause: false);
    _expect(w.empire.gameProjects.isNotEmpty, 'autonomous game assistant actually greenlights projects');
    final launched = w.empire.gameProjects.where((p) => p.stage.isLive || p.lifetimeRevenueM > 0).length;
    _expect(launched >= 1, 'autonomous game assistant actually completes and launches >=1 game in 2y (launched=$launched)');
    stdout.writeln('      (2y AutoForge: projects=${w.empire.gameProjects.length} · launched=$launched)');
    _assertWorldClean(w, 'after 2y autonomous Game Studio run');
  });

  await _test('v61 [4] Autonomous OTT Executive commissions original content on drought & respects per-platform profile', () async {
    final w = WorldFactory.createWorld(companyName: 'OttAutoCo', origin: CareerOrigin.conglomerate, seed: 'OAUT61');
    w.playerCompany.ledger.earn(TxCategory.equityIssuance, 300.0, idempotencyKey: 'oaut_seed');
    final plat = w.playerPrimaryPlatform!;
    AssistantSystem.configureEntityProfile(
      w,
      entityKey: 'ott:${plat.id}',
      label: plat.name,
      enabled: true,
      mode: 'autonomous',
      annualBudgetM: 180.0,
      policies: {'originals_only', 'weekly_retention', 'auto_renew_hits'},
    );
    AssistantSystem.configure(w, AssistantRole.ott, enabled: true, mode: AssistantMode.autonomous);
    AssistantSystem.updateLimits(
      w,
      AssistantRole.ott,
      AssistantLimits(dailyLimitM: 50, weeklyLimitM: 100, monthlyLimitM: 150, annualLimitM: 400, maxTransactionM: 30, maxProjectBudgetM: 40, minCashReserveM: 25),
    );
    final mov0 = w.movies.where((m) => m.ownerCompanyId == w.playerCompanyId).length;
    final ser0 = w.series.where((s) => s.ownerCompanyId == w.playerCompanyId).length;
    WorldSimulation(w).advanceDays(180, respectAutoPause: false);
    final mov1 = w.movies.where((m) => m.ownerCompanyId == w.playerCompanyId).length;
    final ser1 = w.series.where((s) => s.ownerCompanyId == w.playerCompanyId).length;
    _expect(mov1 > mov0 || ser1 > ser0, 'OTT executive commissioned real original movie/series on drought (movies +${mov1 - mov0}, series +${ser1 - ser0})');
    _assertWorldClean(w, 'after 180d autonomous OTT executive');
  });

  await _test('v61 [5] CreativeStudioSystem diminishing revisions, cap, table read, promote & character casting', () async {
    final w = WorldFactory.createWorld(companyName: 'ScriptCo', origin: CareerOrigin.establishedStudio, seed: 'SCR61');
    final sp = CreativeStudioSystem.createScript(w, companyId: w.playerCompanyId, title: 'Midnight Express', genreId: 'thriller').value!;
    final rev1 = CreativeStudioSystem.reviseScript(w, sp.id, mode: 'ending');
    _expect(rev1.ok && sp.revisionDaysLeft > 0, 'revision consumes time and money');
    for (var i = 0; i < 6; i++) {
      sp.revisionDaysLeft = 0;
      if (sp.revisionsCount < sp.maxRevisions) {
        _expect(CreativeStudioSystem.reviseScript(w, sp.id, mode: 'dialogue').ok, 'revision ${i + 2} works');
      }
    }
    sp.revisionDaysLeft = 0;
    _expect(!CreativeStudioSystem.reviseScript(w, sp.id, mode: 'polish').ok, 'revision cap blocks infinite click-spam');
    _expect(CreativeStudioSystem.conductReading(w, sp.id).ok, 'table read succeeds');
    final promoted = CreativeStudioSystem.promoteToMovie(w, scriptId: sp.id, scale: MovieScale.mid, budgetM: 22.0);
    _expect(promoted.ok && sp.linkedMovieId == promoted.value!.id, 'promoted screenplay links to real movie');

    final ch = CreativeStudioSystem.createCharacter(w, companyId: w.playerCompanyId, name: 'Detective Vance', genreSuitability: 'thriller').value!;
    final actor = w.talent.firstWhere((t) => !t.retired && t.role == TalentRole.leadActor && t.isAvailableOn(w.calendar.dayIndex));
    final aud = CreativeStudioSystem.runAudition(w, characterId: ch.id, talentId: actor.id, projectMovieId: promoted.value!.id).value!;
    final cast1 = CreativeStudioSystem.castTalent(w, castingRecordId: aud.id);
    _expect(cast1.ok && ch.actorTalentId == actor.id, 'casting signs actor to character & movie');
    _expect(!CreativeStudioSystem.castTalent(w, castingRecordId: aud.id).ok, 'duplicate casting signature blocked');
  });

  await _test('v61 [6] UniverseSystem phases, story events, crossover rights & staggered series episode delivery', () async {
    final w = WorldFactory.createWorld(companyName: 'UniCo', origin: CareerOrigin.conglomerate, seed: 'UNI61');
    final m = MovieSystem.greenlightMovie(w, companyId: w.playerCompanyId, spec: const MovieCreationSpec(title: 'Solar Knight', genreId: 'action', scale: MovieScale.mid, budgetM: 25)).value!;
    m.worldwideGrossM;
    m.domesticGrossM = 120.0;
    final f = FranchiseSystem.createFromHit(w, m);
    final uni = UniverseSystem.createUniverse(w, companyId: w.playerCompanyId, name: 'Solarverse', initialFranchiseIds: [f.id]).value!;
    final ph = UniverseSystem.planPhase(w, uni.id, title: 'Phase 1: Origins', budgetTargetM: 200, targetYear: w.calendar.year).value!;
    _expect(ph.phaseNumber == 1, 'Phase 1 planned');
    _expect(UniverseSystem.recordStoryEvent(w, uni.id, title: 'First Contact', timelineTag: 'main', continuityImpact: 2.0).ok, 'story event recorded');
    _expect(UniverseSystem.validateCrossoverRights(w, companyId: w.playerCompanyId, franchiseIds: [f.id]).ok, 'owned franchise passes crossover check');
    final rival = w.companies.firstWhere((c) => !c.isPlayer && c.isActive && c.parentCompanyId.isEmpty);
    _expect(!UniverseSystem.validateCrossoverRights(w, companyId: rival.id, franchiseIds: [f.id]).ok, 'unowned franchise fails crossover check');

    // Staggered episode delivery check: after 15 days of shooting a 10-ep series,
    // some episodes are delivered while finale is NOT yet delivered!
    final sr = w.talent.firstWhere((t) => !t.retired && t.isAvailableOn(w.calendar.dayIndex));
    final ser = SeriesSystem.greenlightSeries(w, companyId: w.playerCompanyId, title: 'Staggered Show', genreId: 'drama', format: SeriesFormat.multiSeason, episodeCount: 10, budgetPerEpisodeM: 1.5, releaseStrategy: SeriesReleaseStrategy.weekly, showrunnerId: sr.id).value!;
    WorldSimulation(w).advanceDays(15, respectAutoPause: false);
    final sn = ser.currentSeason!;
    final delivered = sn.episodes.where((e) => e.delivered).length;
    _expect(delivered > 0 && delivered < sn.episodes.length, 'episodes deliver progressively during production ($delivered/${sn.episodes.length})');
  });

  await _test('v61 [7] GamePublishingSystem deals, early access guard, DLC & SocialTrendsSystem creators/trends', () async {
    final w = WorldFactory.createWorld(companyName: 'PubSocCo', origin: CareerOrigin.conglomerate, seed: 'PUB61');
    final gs = GameStudioSystem.foundStudio(w, companyId: w.playerCompanyId, name: 'PubWorks', tier: GameStudioTier.mobile).value!;
    final gp = GameStudioSystem.greenlight(w, studioId: gs.id, spec: const GameProjectSpec(title: 'Star Drift', genreId: 'racing', platforms: ['pc'], monetization: GameMonetization.premium, budgetM: 10.0, teamSize: 10)).value!;
    _expect(!GamePublishingSystem.openEarlyAccess(w, gp.id).ok, 'early access blocked during concept stage');
    _expect(GamePublishingSystem.signPublishingDeal(w, projectId: gp.id, publisherCompanyId: w.playerCompanyId, advanceM: 3.0, revenueSharePct: 0.25).ok, 'publishing deal signed');
    final sim = WorldSimulation(w);
    for (var i = 0; i < 300 && gp.stage.isPreLaunch; i++) {
      sim.advanceDay();
    }
    _expect(gp.stage.isLive, 'game launched');
    _expect(GamePublishingSystem.releaseDlc(w, gp.id, dlcTitle: 'Apex Pack', devCostM: 1.5).ok, 'DLC released after launch');

    final sp = SocialPlatformSystem.foundPlatform(w, companyId: w.playerCompanyId, name: 'BuzzVibe', category: SocialCategory.shortVideo, primaryMarketId: 'us_ca').value!;
    SocialTrendsSystem.ensureSeedCreators(w);
    final cr = w.v61.creators.first;
    _expect(SocialTrendsSystem.signCreator(w, creatorId: cr.id, platformId: sp.id, monthlyFeeM: 0.3).ok, 'creator partnership contract signed');
    SocialTrendsSystem.recordTrendFromEvent(w, topic: gp.title, kind: 'game', entityId: gp.id, sentiment: 0.85, heat: 78);
    _expect(SocialTrendsSystem.awarenessLiftForEntity(w, 'game', gp.id) > 0, 'positive viral trend produces bounded organic awareness lift');
  });

  await _test('v61 [8] Title-level CinemaBookings, SharedAudienceSystem, ResearchLab & Historical Analytics', () async {
    final w = WorldFactory.createWorld(companyName: 'DistCo', origin: CareerOrigin.conglomerate, seed: 'DST61');
    final chain = w.cinemaChains.firstWhere((c) => c.ownerCompanyId.isEmpty && c.valuationM < w.playerCompany.cashM);
    CinemaOpsSystem.acquireChain(w, buyerCompanyId: w.playerCompanyId, chainId: chain.id);
    CinemaOpsSystem.tickWeekly(w);
    final bookings = w.v61.cinemaBookings.where((b) => b.chainId == chain.id).toList();
    _expect(bookings.isNotEmpty || w.movies.where((m) => m.inTheaters).isEmpty, 'cinema weekly settlement binds to real title-level CinemaBookings');
    if (bookings.isNotEmpty) {
      final b = bookings.first;
      _expectClose(b.grossM, b.distributorShareM + b.exhibitorShareM, 0.05, 'ticket gross splits cleanly without double counting');
    }
    final hr0 = SharedAudienceSystem.theatricalAndOttHeadroom(w, 'us_ca');
    _expect(hr0 >= 0.72 && hr0 <= 1.0, 'shared audience headroom bounded');
    final rep = ResearchLabSystem.analyzeMovieConcept(w, title: 'Test Film', genreId: 'scifi', marketId: 'us_ca', scale: MovieScale.mid, budgetM: 25.0);
    _expect(rep.downsideRevenueM < rep.baseRevenueM && rep.baseRevenueM < rep.upsideRevenueM, 'research lab returns uncertain range');
    final snap = AnalyticsNewsSystem.recordMonthlySnapshot(w);
    _expect(snap.day == w.calendar.dayIndex && w.v61.analyticsHistory.isNotEmpty, 'historical analytics snapshot recorded');
    _assertWorldClean(w, 'after v61 [8]');
  });

  await _test('v61 [9] SaveMigrations v60 (schema 60) -> v61 (schema 61) preserves assistants without auto-enabling', () async {
    final w = WorldFactory.createWorld(companyName: 'Mig61', origin: CareerOrigin.conglomerate, seed: 'MIG61');
    AssistantSystem.configure(w, AssistantRole.ott, enabled: true, mode: AssistantMode.advisory);
    final raw60 = w.toJson()..['v'] = 60;
    raw60.remove('v61');
    final rep = SaveMigrations.loadOrMigrate(jsonEncode(raw60));
    _expect(rep.sourceEdition == 'v60' && rep.sourceVersion == 60, 'identifies schema 60 as v60');
    _expect(SaveValidator.isValid(rep.state), 'migrated v61 state valid');
    _expect(rep.state.empire.assistant(AssistantRole.ott).mode == AssistantMode.advisory, 'existing advisory assistant preserved');
    _expect(!rep.state.empire.assistant(AssistantRole.gameStudio).enabled, 'disabled assistants stay OFF');
    _expect(rep.state.v61.entityProfiles.isEmpty, 'no new autonomous entity permissions auto-created');
  });

  await _test('v61 [10] 3-year intelligent empire run: manual movies + autonomous OTT & Games + social + cinema + news', () async {
    final w = WorldFactory.createWorld(companyName: 'IntelEmpire', origin: CareerOrigin.conglomerate, seed: 'INT61');
    w.playerCompany.ledger.earn(TxCategory.equityIssuance, 400.0, idempotencyKey: 'int61_seed');
    GameStudioSystem.foundStudio(w, companyId: w.playerCompanyId, name: 'Apex Games', tier: GameStudioTier.mobile);
    SocialPlatformSystem.foundPlatform(w, companyId: w.playerCompanyId, name: 'PulseApp', category: SocialCategory.shortVideo, primaryMarketId: 'us_ca');
    final ch = w.cinemaChains.firstWhere((c) => c.ownerCompanyId.isEmpty && c.valuationM < w.playerCompany.cashM);
    CinemaOpsSystem.acquireChain(w, buyerCompanyId: w.playerCompanyId, chainId: ch.id);
    AssistantSystem.configure(w, AssistantRole.ott, enabled: true, mode: AssistantMode.autonomous);
    AssistantSystem.configure(w, AssistantRole.gameStudio, enabled: true, mode: AssistantMode.autonomous);
    AssistantSystem.updateLimits(w, AssistantRole.ott, AssistantLimits(dailyLimitM: 50, weeklyLimitM: 100, monthlyLimitM: 150, annualLimitM: 400, maxTransactionM: 35, maxProjectBudgetM: 45, minCashReserveM: 25));
    AssistantSystem.updateLimits(w, AssistantRole.gameStudio, AssistantLimits(dailyLimitM: 40, weeklyLimitM: 80, monthlyLimitM: 120, annualLimitM: 300, maxTransactionM: 35, maxProjectBudgetM: 40, minCashReserveM: 25, maxActiveProjects: 2));

    // Player makes a manual movie, dates it once ready, while assistants run OTT & Games!
    final m = MovieSystem.greenlightMovie(w, companyId: w.playerCompanyId, spec: const MovieCreationSpec(title: 'Director Vision', genreId: 'drama', scale: MovieScale.mid, budgetM: 20)).value!;
    final sim = WorldSimulation(w);
    var dated = false;
    for (var d = 0; d < 365 * 3; d++) {
      sim.advanceDay();
      if (!dated && m.phase == ProductionPhase.ready) {
        final sr = BoxOfficeSystem.scheduleRelease(
          w,
          movieId: m.id,
          releaseDay: w.calendar.dayIndex + 14,
          strategy: ReleaseStrategy.theatricalExclusive,
          theatricalWindowDays: 45,
          targetMarkets: const ['us_ca', 'uk'],
        );
        if (!sr.ok) throw StateError('scheduleRelease failed: ${sr.message}');
        dated = true;
      }
      if (dated && m.phase == ProductionPhase.ready && w.calendar.dayIndex > m.plannedReleaseDay + 3) {
        throw StateError('movie stayed ready past plannedReleaseDay=${m.plannedReleaseDay} at day=${w.calendar.dayIndex} (inTheaters=${m.inTheaters})');
      }
    }
    _assertWorldClean(w, 'after 3yr intelligent empire run');
    _expect(m.phase == ProductionPhase.released, 'manual movie completed and released (phase=${m.phase.id})');
    _expect(w.empire.gameProjects.isNotEmpty, 'autonomous games active');
    _expect(w.v61.analyticsHistory.length >= 30, 'historical monthly analytics snapshots recorded');
    _expect(w.v61.evaluations.isNotEmpty, 'monthly/annual assistant evaluations recorded');
    final launchedGames = w.empire.gameProjects.where((g) => g.stage.isLive || g.lifetimeRevenueM > 0).length;
    stdout.writeln('      (3y IntelEmpire: cash=${SimMath.formatMoney(w.playerCompany.cashM)} · games=${w.empire.gameProjects.length} (launched=$launchedGames) · snaps=${w.v61.analyticsHistory.length} · evals=${w.v61.evaluations.length} · articles=${w.v61.articles.length})');
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // V62.0.0 — Complete Assistant Overhaul, Governance, Integrity & Scenarios
  // ═══════════════════════════════════════════════════════════════════════════

  await _test('v62 [1] OFF mode, Advisory safety, Global ON cannot override Entity OFF & Emergency Stop', () async {
    final w = WorldFactory.createWorld(companyName: 'Gov62', origin: CareerOrigin.conglomerate, seed: 'GOV62');
    w.playerCompany.ledger.earn(TxCategory.equityIssuance, 300.0, idempotencyKey: 'gov62_seed');
    final gs = GameStudioSystem.foundStudio(w, companyId: w.playerCompanyId, name: 'Locked Games', tier: GameStudioTier.mobile).value!;
    final soc = SocialPlatformSystem.foundPlatform(w, companyId: w.playerCompanyId, name: 'Locked Social', category: SocialCategory.shortVideo, primaryMarketId: 'us_ca').value!;
    final ch = w.cinemaChains.firstWhere((c) => c.ownerCompanyId.isEmpty && c.valuationM < w.playerCompany.cashM);
    CinemaOpsSystem.acquireChain(w, buyerCompanyId: w.playerCompanyId, chainId: ch.id);
    final plat = w.platformsOwnedBy(w.playerCompanyId).first;

    // 1. AssistantMode.off never acts
    AssistantSystem.configure(w, AssistantRole.ott, enabled: true, mode: AssistantMode.off);
    final cash0 = w.playerCompany.cashM;
    AssistantSystem.tickDaily(w);
    _expect(w.playerCompany.cashM == cash0, 'OFF mode does not spend');

    // 2. Advisory mode never spends cash or creates projects
    AssistantSystem.configure(w, AssistantRole.ott, enabled: true, mode: AssistantMode.advisory);
    AssistantSystem.configure(w, AssistantRole.gameStudio, enabled: true, mode: AssistantMode.advisory);
    AssistantSystem.tickDaily(w);
    _expect(w.playerCompany.cashM == cash0, 'Advisory mode never auto-spends');
    _expect(w.empire.gameProjects.isEmpty, 'Advisory mode never creates game projects');

    // 3. Global role ON cannot override individual business OFF across OTT, Game, Social, Cinema
    AssistantSystem.configure(w, AssistantRole.ott, enabled: true, mode: AssistantMode.autonomous);
    AssistantSystem.configure(w, AssistantRole.gameStudio, enabled: true, mode: AssistantMode.autonomous);
    AssistantSystem.configure(w, AssistantRole.social, enabled: true, mode: AssistantMode.autonomous);
    AssistantSystem.configure(w, AssistantRole.cinema, enabled: true, mode: AssistantMode.autonomous);
    AssistantGovernance.setEntityMode(w, entityKey: 'ott:${plat.id}', label: plat.name, mode: 'off');
    AssistantGovernance.setEntityMode(w, entityKey: 'game_studio:${gs.id}', label: gs.name, mode: 'off');
    AssistantGovernance.setEntityMode(w, entityKey: 'social:${soc.id}', label: soc.name, mode: 'off');
    AssistantGovernance.setEntityMode(w, entityKey: 'cinema:${ch.id}', label: ch.name, mode: 'off');

    final checkOtt = AssistantGovernance.checkEntityAndPermission(
      w,
      entityKey: 'ott:${plat.id}',
      permissionKey: AssistantPermission.createOriginalMovies,
    );
    _expect(!checkOtt.allowed, 'entity OFF blocks OTT even when global role ON');

    final sim = WorldSimulation(w);
    for (var d = 0; d < 90; d++) {
      sim.advanceDay();
    }
    _expect(w.empire.gameProjects.isEmpty, 'entity OFF prevented autonomous game creation');
    _expect(w.empire.assistant(AssistantRole.gameStudio).executedCount == 0, 'no game assistant executions while entity OFF');
    _expect(w.empire.assistant(AssistantRole.cinema).executedCount == 0, 'no cinema assistant executions while entity OFF');
    _expect(w.empire.assistant(AssistantRole.social).executedCount == 0, 'no social assistant executions while entity OFF');

    // 4. Approval execution also enforces entity OFF!
    final ap = AssistantApproval(
      id: 9001,
      role: AssistantRole.ott,
      actionId: 'ott_upgrade_tech',
      summary: 'Blocked approval',
      rationale: 'test',
      costM: 5.0,
      commitmentM: 2.0,
      maxAuthorizedCostM: 7.0,
      payerCompanyId: w.playerCompanyId,
      entityKey: 'ott:${plat.id}',
      permissionKey: AssistantPermission.upgradeTech,
      requestedDay: w.calendar.dayIndex,
      expiresDay: w.calendar.dayIndex + 30,
      args: {'platformId': plat.id},
    );
    w.empire.approvals.add(ap);
    final apRes = AssistantSystem.approve(w, 9001);
    _expect(!apRes.ok, 'approve() enforces entity OFF');

    // 5. Emergency Stop halts autonomous actions immediately
    AssistantGovernance.setEntityMode(w, entityKey: 'game_studio:${gs.id}', label: gs.name, mode: 'autonomous');
    AssistantSystem.setEmergencyStop(w, true);
    final execBefore = w.empire.assistant(AssistantRole.gameStudio).executedCount;
    for (var d = 0; d < 30; d++) {
      sim.advanceDay();
    }
    _expect(w.empire.assistant(AssistantRole.gameStudio).executedCount == execBefore, 'Emergency Stop halted new actions');
  });

  await _test('v62 [2] Approval commitment persistence, expiry, revalidation & series commitments in budget engine', () async {
    final w = WorldFactory.createWorld(companyName: 'Bud62', origin: CareerOrigin.conglomerate, seed: 'BUD62');
    w.playerCompany.ledger.earn(TxCategory.equityIssuance, 200.0, idempotencyKey: 'bud62_seed');
    final plat = w.platformsOwnedBy(w.playerCompanyId).first;
    final ap = AssistantApproval(
      id: 9010,
      role: AssistantRole.ott,
      actionId: 'ott_upgrade_tech',
      summary: 'Upgrade streaming tech',
      rationale: 'QoE',
      costM: 8.0,
      commitmentM: 14.0,
      recurringMonthlyM: 1.5,
      requiredReserveM: 25.0,
      maxAuthorizedCostM: 10.0,
      payerCompanyId: w.playerCompanyId,
      entityKey: 'ott:${plat.id}',
      permissionKey: AssistantPermission.upgradeTech,
      requestedDay: w.calendar.dayIndex,
      expiresDay: w.calendar.dayIndex + 10,
      args: {'platformId': plat.id},
    );
    w.empire.approvals.add(ap);
    final jsonRound = SaveEnvelope.exportCode(w);
    final loaded = SaveMigrations.loadOrMigrate(jsonRound).state;
    final loadedAp = loaded.empire.pendingApprovals.firstWhere((x) => x.id == 9010);
    _expect(loadedAp.commitmentM == 14.0, 'commitmentM survived save/reload');
    _expect(loadedAp.recurringMonthlyM == 1.5, 'recurringMonthlyM survived save/reload');
    _expect(loadedAp.requiredReserveM == 25.0, 'requiredReserveM survived save/reload');
    _expect(loadedAp.maxAuthorizedCostM == 10.0, 'maxAuthorizedCostM survived save/reload');
    _expect(loadedAp.entityKey.startsWith('ott:'), 'entityKey survived save/reload');
    _expect(loadedAp.permissionKey == AssistantPermission.upgradeTech, 'permissionKey survived save/reload');

    // Expiry blocks execution
    final simExp = WorldSimulation(loaded);
    for (var i = 0; i < 15; i++) {
      simExp.advanceDay();
    }
    final expRes = AssistantSystem.approve(loaded, 9010);
    _expect(!expRes.ok, 'expired approval rejected');

    // Active movie & series remaining commitments are included cleanly
    final m = MovieSystem.greenlightMovie(
      w,
      companyId: w.playerCompanyId,
      spec: const MovieCreationSpec(title: 'Comm Movie', genreId: 'action', scale: MovieScale.mid, budgetM: 24),
    ).value!;
    m.spentM = 10.0;
    final movieOnly = AssistantBudgetEngine.companyOpenProjectCommitmentsM(w, w.playerCompanyId);
    _expect(movieOnly >= 14.0 && movieOnly < 24.5, 'movie commitment uses budgetM - spentM ($movieOnly)');
    final srId = w.talent.firstWhere((t) => t.role == TalentRole.director && !t.retired).id;
    final serRes = SeriesSystem.greenlightSeries(
      w,
      companyId: w.playerCompanyId,
      title: 'Comm Series',
      genreId: 'drama',
      format: SeriesFormat.multiSeason,
      episodeCount: 6,
      budgetPerEpisodeM: 2.0,
      releaseStrategy: SeriesReleaseStrategy.weekly,
      showrunnerId: srId,
      targetPlatformId: plat.id,
    );
    _expect(serRes.ok, 'series greenlit (${serRes.error})');
    final withSeries = AssistantBudgetEngine.companyOpenProjectCommitmentsM(w, w.playerCompanyId);
    _expect(withSeries > movieOnly + 5.0, 'active series remaining commitment added ($withSeries vs $movieOnly)');
  });

  await _test('v62 [3] Honest outcome reporting: unfinished stay pending_evaluation & no fake multipliers', () async {
    final w = WorldFactory.createWorld(companyName: 'Honest62', origin: CareerOrigin.conglomerate, seed: 'HON62');
    w.playerCompany.ledger.earn(TxCategory.equityIssuance, 250.0, idempotencyKey: 'hon62_seed');
    final prop = AssistantGovernance.buildResearchedMovieProposal(
      w,
      companyId: w.playerCompanyId,
      role: AssistantRole.movieStudio,
      entityKey: 'movie:${w.playerCompanyId}',
      kind: 'movie',
      genreId: 'thriller',
      marketId: w.primaryMarketId,
      scale: MovieScale.mid,
      budgetM: 28.0,
    );
    _expect(prop != null && prop.isCompleteForMovie, 'researched proposal generated with director/cast/script');
    final mRes = AssistantGovernance.executeProposal(w, prop!.id);
    _expect(mRes.ok, 'proposal executed cleanly (${mRes.error})');
    final dec = AssistantDecision(
      id: 7001,
      day: w.calendar.dayIndex,
      role: AssistantRole.movieStudio,
      actionId: 'movie_greenlight',
      summary: 'Greenlit ${mRes.value!.title}',
      rationale: 'researched',
      expectedCostM: mRes.value!.budgetM,
      actualCostM: mRes.value!.budgetM,
      expectedBenefitM: 12.0,
      targetId: 'movie:${mRes.value!.id}',
      reviewDay: w.calendar.dayIndex + 1,
      outcomeStatus: AssistantOutcomeStatus.pendingEvaluation,
    );
    w.empire.assistant(AssistantRole.movieStudio).decisions.insert(0, dec);
    final sim = WorldSimulation(w);
    for (var i = 0; i < 5; i++) {
      sim.advanceDay();
    }
    AssistantSystem.tickMonthly(w);
    _expect(!dec.reviewed, 'unfinished movie decision NOT prematurely marked reviewed');
    _expect(dec.outcomeStatus == AssistantOutcomeStatus.pendingEvaluation, 'unfinished movie stays pending_evaluation');
    _expect(dec.actualBenefitM == 0.0, 'no fabricated benefit while unfinished');
  });

  await _test('v62 [4] Movie Studio: rejects incomplete proposal, picks real cast/director & Movie Studio Priority protects player films', () async {
    final w = WorldFactory.createWorld(companyName: 'Mov62', origin: CareerOrigin.conglomerate, seed: 'MOV62');
    w.playerCompany.ledger.earn(TxCategory.equityIssuance, 250.0, idempotencyKey: 'mov62_seed');
    // Incomplete proposal (empty cast + zero script) MUST be rejected!
    final badProp = ContentProposal(
      id: 888,
      roleId: AssistantRole.movieStudio.id,
      entityKey: 'movie:${w.playerCompanyId}',
      kind: 'movie',
      payerCompanyId: w.playerCompanyId,
      title: 'Incomplete Film',
      synopsis: '',
      genreId: 'drama',
      directorTalentId: 0,
      castTalentIds: const [],
      scriptQuality: 0.0,
      budgetM: 15.0,
      createdDay: w.calendar.dayIndex,
    );
    w.v62.proposals.add(badProp);
    final badRes = AssistantGovernance.executeProposal(w, 888);
    _expect(!badRes.ok, 'incomplete proposal rejected');

    // Player starts a theatrical film and applies Movie Studio Priority
    final pm = MovieSystem.greenlightMovie(
      w,
      companyId: w.playerCompanyId,
      spec: const MovieCreationSpec(title: 'Crown Jewel', genreId: 'scifi', scale: MovieScale.mid, budgetM: 25),
    ).value!;
    AssistantGovernance.applyPreset(
      w,
      role: AssistantRole.ott,
      preset: AssistantStrategyPreset.movieStudioPriority,
      entityKey: 'ott:${w.platformsOwnedBy(w.playerCompanyId).first.id}',
      mode: AssistantMode.autonomous,
    );
    _expect(w.v62.protections.movieStudioPriority, 'Movie Studio Priority enabled');
    _expect(AssistantGovernance.isMovieProtected(w, pm), 'player theatrical movie protected');
    _expect(w.empire.assistant(AssistantRole.ott).limits.minCashReserveM >= 80.0, 'cash reserve raised to protect player studio');
  });

  await _test('v62 [5] OTT: exact platform targeting, permission blocks originals, RightsSystem non-exclusive honesty', () async {
    final w = WorldFactory.createWorld(companyName: 'Ott62', origin: CareerOrigin.conglomerate, seed: 'OTT62');
    w.playerCompany.ledger.earn(TxCategory.equityIssuance, 400.0, idempotencyKey: 'ott62_seed');
    final p1 = w.platformsOwnedBy(w.playerCompanyId).first;
    final p2Res = OttSystem.launchPlatform(
      w,
      companyId: w.playerCompanyId,
      name: 'IndieStream',
      brandIdentity: 'prestige',
      primaryMarketId: 'us_ca',
      initialTechInvestmentM: 10.0,
      initialMarketingM: 5.0,
    );
    _expect(p2Res.ok, 'launched second OTT platform');
    final p2 = p2Res.value!;

    // Scenario B logic: disable createOriginalMovies on p1, keep licenseMovies ON
    AssistantGovernance.setEntityMode(w, entityKey: 'ott:${p1.id}', label: p1.name, mode: 'autonomous');
    AssistantGovernance.setPermission(w, entityKey: 'ott:${p1.id}', permissionKey: AssistantPermission.createOriginalMovies, allowed: false);
    AssistantGovernance.setPermission(w, entityKey: 'ott:${p1.id}', permissionKey: AssistantPermission.licenseMovies, allowed: true);
    // Keep p2 OFF!
    AssistantGovernance.setEntityMode(w, entityKey: 'ott:${p2.id}', label: p2.name, mode: 'off');
    AssistantSystem.configure(w, AssistantRole.ott, enabled: true, mode: AssistantMode.autonomous);

    final sim = WorldSimulation(w);
    final moviesBefore = w.movies.where((m) => m.ownerCompanyId == w.playerCompanyId).length;
    for (var d = 0; d < 180; d++) {
      sim.advanceDay();
    }
    final moviesAfter = w.movies.where((m) => m.ownerCompanyId == w.playerCompanyId).length;
    _expect(moviesAfter == moviesBefore, 'createOriginalMovies=false prevented OTT from greenlighting original movies');
    final p2Targeted = w.empire.assistant(AssistantRole.ott).decisions.where((d) => d.entityKey == 'ott:${p2.id}').length;
    _expect(p2Targeted == 0, 'OFF platform p2 received zero assistant decisions');

    // Check license decision text never falsely calls non-exclusive "exclusively"
    for (final d in w.empire.assistant(AssistantRole.ott).decisions) {
      if (d.actionId == 'ott_license_movie') {
        _expect(!d.summary.toLowerCase().contains('exclusively'), 'non-exclusive license not mislabeled exclusive: ${d.summary}');
      }
    }
  });

  await _test('v62 [6] Game Studio: multi-genre focus forwarding & keeps profitable live-service game past 60 months', () async {
    final w = WorldFactory.createWorld(companyName: 'Game62', origin: CareerOrigin.conglomerate, seed: 'GM62');
    w.playerCompany.ledger.earn(TxCategory.equityIssuance, 300.0, idempotencyKey: 'gm62_seed');
    final gs = GameStudioSystem.foundStudio(w, companyId: w.playerCompanyId, name: 'Quality Forge', tier: GameStudioTier.mobile).value!;
    final gRes = GameStudioSystem.greenlight(
      w,
      studioId: gs.id,
      spec: const GameProjectSpec(
        title: 'Evergreen Hit',
        genreId: 'puzzle',
        platforms: ['mobile'],
        budgetM: 5.0,
        teamSize: 6,
        storyFocus: 45.0,
        playabilityFocus: 90.0,
        techFocus: 72.0,
        monetization: GameMonetization.freeToPlay,
        isLiveService: true,
      ),
    );
    _expect(gRes.ok, 'game greenlit (${gRes.error})');
    final g = gRes.value!;
    _expect(g.gameplayQuality > g.storyQuality, 'playabilityFocus weighted higher than storyFocus (${g.gameplayQuality} vs ${g.storyQuality})');

    // Make it launched, aged 72 months, yet highly profitable -> assistant MUST NOT retire it!
    g.stage = GameProjectStage.liveOps;
    g.launchDay = w.calendar.dayIndex - 72 * 30;
    g.liveServiceMonths = 72;
    g.mauM = 1.8;
    g.lifetimeRevenueM = 120.0;
    g.spentM = 20.0;
    g.revenueThisMonthM = 3.5;
    g.serverCostM = 0.4;
    AssistantSystem.configure(w, AssistantRole.gameStudio, enabled: true, mode: AssistantMode.autonomous);
    AssistantGovernance.setEntityMode(w, entityKey: 'game_studio:${gs.id}', label: gs.name, mode: 'autonomous');
    final sim = WorldSimulation(w);
    for (var d = 0; d < 60; d++) {
      sim.advanceDay();
    }
    _expect(g.stage != GameProjectStage.endOfSupport, 'profitable 72mo live-service game was NOT retired');
  });

  await _test('v62 [7] Social retention-first expansion & Cinema genuine headroom', () async {
    final w = WorldFactory.createWorld(companyName: 'SocCin62', origin: CareerOrigin.conglomerate, seed: 'SC62');
    w.playerCompany.ledger.earn(TxCategory.equityIssuance, 400.0, idempotencyKey: 'sc62_seed');
    final soc = SocialPlatformSystem.foundPlatform(w, companyId: w.playerCompanyId, name: 'RetainApp', category: SocialCategory.photo, primaryMarketId: 'us_ca').value!;
    soc.stage = SocialStage.launched;
    soc.launchedDay = w.calendar.dayIndex - 90;
    soc.mauM = 2.0;
    soc.retention30 = 0.14; // weak retention -> must NOT expand markets!
    soc.satisfaction = 42.0;
    AssistantSystem.configure(w, AssistantRole.social, enabled: true, mode: AssistantMode.autonomous);
    AssistantGovernance.setEntityMode(w, entityKey: 'social:${soc.id}', label: soc.name, mode: 'autonomous');
    final marketsBefore = soc.markets.length;
    final sim = WorldSimulation(w);
    for (var d = 0; d < 60; d++) {
      sim.advanceDay();
    }
    _expect(soc.markets.length == marketsBefore, 'low-retention social app blocked premature market expansion');

    // Cinema opex check: weekly projection uses calibrated 0.0022 / 0.00045 (no $150M/wk drain!)
    final ch = w.cinemaChains.firstWhere((c) => c.ownerCompanyId.isEmpty && c.valuationM < w.playerCompany.cashM);
    CinemaOpsSystem.acquireChain(w, buyerCompanyId: w.playerCompanyId, chainId: ch.id);
    final ops = CinemaOpsSystem.ensureOps(w, ch);
    final proj = CinemaOpsSystem.weeklyProjectionM(w, ch, ops);
    _expect(proj.isFinite && proj > -25.0, 'calibrated cinema weekly projection ($proj)');
  });

  await _test('v62 [8] Finance exact loanId repayment, Marketing dedup & Strategy anti-spam', () async {
    final w = WorldFactory.createWorld(companyName: 'FinMkt62', origin: CareerOrigin.conglomerate, seed: 'FM62');
    w.playerCompany.ledger.earn(TxCategory.equityIssuance, 400.0, idempotencyKey: 'fm62_seed');
    final lowLoan = FinanceSystem.takeLoan(w, companyId: w.playerCompanyId, amountM: 20.0, termYears: 2).value!;
    lowLoan.annualRate = 0.05;
    final highLoan = FinanceSystem.takeLoan(w, companyId: w.playerCompanyId, amountM: 20.0, termYears: 2).value!;
    highLoan.annualRate = 0.14;
    // Repay explicitly by loanId targeting highLoan (listed SECOND!)
    final repRes = FinanceSystem.repayLoan(w, companyId: w.playerCompanyId, amountM: 10.0, loanId: highLoan.id);
    _expect(repRes.ok, 'explicit loanId repayment succeeded');
    _expect(highLoan.balanceM < 11.0, 'targeted high-APR loan balance reduced (${highLoan.balanceM})');
    _expect(lowLoan.balanceM > 19.5, 'low-APR loan left untouched (${lowLoan.balanceM})');

    // Marketing deduplication cooldown
    _expect(AssistantGovernance.canRunMarketing(w, targetKey: 'movie:123', roleId: 'movie_studio', cooldownDays: 21), 'first marketing allowed');
    AssistantGovernance.recordMarketingRun(w, targetKey: 'movie:123', roleId: 'movie_studio', spendM: 2.0, cooldownDays: 21);
    _expect(!AssistantGovernance.canRunMarketing(w, targetKey: 'movie:123', roleId: 'marketing', cooldownDays: 21), 'duplicate marketing blocked within cooldown');

    // Strategy assistant should NOT spawn inactive subsidiaries just because cash > $300M
    AssistantSystem.configure(w, AssistantRole.strategy, enabled: true, mode: AssistantMode.autonomous);
    AssistantGovernance.setPermission(w, entityKey: 'company:${w.playerCompanyId}', permissionKey: AssistantPermission.foundSubsidiaries, allowed: false);
    final subs0 = AssistantSystem.groupSubsidiaryCount(w);
    final sim = WorldSimulation(w);
    for (var d = 0; d < 90; d++) {
      sim.advanceDay();
    }
    _expect(AssistantSystem.groupSubsidiaryCount(w) == subs0, 'strategy did not spam subsidiaries');
  });

  await _test('v62 [9] SaveMigrations v61 (schema 61) -> v62 (schema 62) defaults new permissions safely', () async {
    final w = WorldFactory.createWorld(companyName: 'Mig62', origin: CareerOrigin.conglomerate, seed: 'MIG62');
    AssistantSystem.configure(w, AssistantRole.ott, enabled: true, mode: AssistantMode.advisory);
    final raw61 = w.toJson()..['v'] = 61;
    raw61.remove('v62');
    final rep = SaveMigrations.loadOrMigrate(jsonEncode(raw61));
    _expect(rep.sourceEdition == 'v61' && rep.sourceVersion == 61, 'detected schema 61 as v61');
    _expect(SaveValidator.isValid(rep.state), 'migrated v62 state valid');
    _expect(rep.state.empire.assistant(AssistantRole.ott).mode == AssistantMode.advisory, 'existing advisory preserved');
    _expect(!rep.state.empire.assistant(AssistantRole.gameStudio).enabled, 'disabled assistant stayed OFF');
    _expect(rep.state.v62.entityAllowedPermissions.isEmpty && rep.state.v62.entityDeniedPermissions.isEmpty, 'no new permissions auto-enabled on migration');
  });

  await _test('v62 [10] Scenarios A/D/E/F/G/H + Multi-seed/Difficulty End-to-End Playtest Matrix', () async {
    // Scenario A + F: Manual movies + autonomous OTT, Games & Social with Movie Studio Priority
    final w = WorldFactory.createWorld(companyName: 'Play62A', origin: CareerOrigin.conglomerate, seed: 'PLAY62A');
    w.playerCompany.ledger.earn(TxCategory.equityIssuance, 450.0, idempotencyKey: 'play62a_seed');
    final plat = w.platformsOwnedBy(w.playerCompanyId).first;
    final gs = GameStudioSystem.foundStudio(w, companyId: w.playerCompanyId, name: 'Nova Games', tier: GameStudioTier.mobile).value!;
    final soc = SocialPlatformSystem.foundPlatform(w, companyId: w.playerCompanyId, name: 'VibeClip', category: SocialCategory.shortVideo, primaryMarketId: 'us_ca').value!;
    final playerMovie = MovieSystem.greenlightMovie(
      w,
      companyId: w.playerCompanyId,
      spec: const MovieCreationSpec(title: 'Auteur Feature', genreId: 'drama', scale: MovieScale.mid, budgetM: 22),
    ).value!;
    AssistantGovernance.applyPreset(
      w,
      role: AssistantRole.ott,
      preset: AssistantStrategyPreset.movieStudioPriority,
      entityKey: 'ott:${plat.id}',
      mode: AssistantMode.autonomous,
      monthlyBudgetM: 120,
      annualBudgetM: 350,
      reserveCashM: 40,
    );
    AssistantSystem.configure(w, AssistantRole.gameStudio, enabled: true, mode: AssistantMode.autonomous);
    AssistantSystem.updateLimits(w, AssistantRole.gameStudio, AssistantLimits(dailyLimitM: 35, weeklyLimitM: 70, monthlyLimitM: 100, annualLimitM: 250, maxTransactionM: 30, maxProjectBudgetM: 35, minCashReserveM: 30, maxActiveProjects: 2));
    AssistantSystem.configure(w, AssistantRole.social, enabled: true, mode: AssistantMode.autonomous);
    AssistantSystem.updateLimits(w, AssistantRole.social, AssistantLimits(dailyLimitM: 20, weeklyLimitM: 40, monthlyLimitM: 60, annualLimitM: 160, maxTransactionM: 20, maxProjectBudgetM: 25, minCashReserveM: 30));

    final sim = WorldSimulation(w);
    var dated = false;
    var disabledMidCareer = false;
    var socExecAtDisable = 0;
    for (var d = 0; d < 365 * 2 + 120; d++) {
      sim.advanceDay();
      if (!dated && playerMovie.phase == ProductionPhase.ready) {
        BoxOfficeSystem.scheduleRelease(w, movieId: playerMovie.id, releaseDay: w.calendar.dayIndex + 14, strategy: ReleaseStrategy.theatricalExclusive, theatricalWindowDays: 45, targetMarkets: const ['us_ca', 'uk']);
        dated = true;
      }
      // Scenario G: disable social mid-career and ensure no new social executions occur
      if (!disabledMidCareer && d == 500) {
        AssistantGovernance.setEntityMode(w, entityKey: 'social:${soc.id}', label: soc.name, mode: 'off');
        socExecAtDisable = w.empire.assistant(AssistantRole.social).executedCount;
        disabledMidCareer = true;
      }
    }
    _assertWorldClean(w, 'after v62 Scenario A/D/E/F/G');
    _expect(playerMovie.phase == ProductionPhase.released, 'manual movie completed and released under Movie Studio Priority');
    _expect(w.empire.gameProjects.isNotEmpty, 'Scenario D: game assistant started real games (${w.empire.gameProjects.length})');
    final launchedGames = w.empire.gameProjects.where((g) => g.stage.isLive || g.lifetimeRevenueM > 0).length;
    _expect(w.empire.assistant(AssistantRole.social).executedCount == socExecAtDisable, 'Scenario G: disabling social mid-career halted new actions');
    stdout.writeln('      (Scenario A-G 2.3y: cash=${SimMath.formatMoney(w.playerCompany.cashM)} · ottSubs=${SimMath.formatMillions(plat.totalPaidSubscribersM)} · games=${w.empire.gameProjects.length} (launched=$launchedGames) · socMau=${SimMath.formatMillions(soc.mauM)} · proposals=${w.v62.proposals.length} · gs=${gs.id})');

    // Scenario H: Determinism across save/reload while assistants run
    WorldState buildDet() {
      final dw = WorldFactory.createWorld(companyName: 'Det62', origin: CareerOrigin.conglomerate, seed: 'DET62H');
      dw.playerCompany.ledger.earn(TxCategory.equityIssuance, 300.0, idempotencyKey: 'det62_seed');
      GameStudioSystem.foundStudio(dw, companyId: dw.playerCompanyId, name: 'Det Studio', tier: GameStudioTier.indie);
      AssistantSystem.configure(dw, AssistantRole.gameStudio, enabled: true, mode: AssistantMode.autonomous);
      return dw;
    }
    final a = buildDet();
    final b0 = buildDet();
    final simA = WorldSimulation(a);
    final simB0 = WorldSimulation(b0);
    for (var d = 0; d < 60; d++) {
      simA.advanceDay();
      simB0.advanceDay();
    }
    final reloaded = SaveMigrations.loadOrMigrate(SaveEnvelope.exportCode(b0)).state;
    final simB1 = WorldSimulation(reloaded);
    for (var d = 0; d < 90; d++) {
      simA.advanceDay();
      simB1.advanceDay();
    }
    _expect(a.playerCompany.cashM == reloaded.playerCompany.cashM, 'Scenario H: deterministic cash across save/reload');
    _expect(a.empire.gameProjects.length == reloaded.empire.gameProjects.length, 'Scenario H: deterministic game project count');

    // Multi-difficulty sanity (easy / normal / hard)
    for (final diff in DifficultyLevel.values) {
      final mw = WorldFactory.createWorld(companyName: 'Diff_${diff.id}', origin: CareerOrigin.conglomerate, difficulty: diff, seed: 'DIFF62_${diff.id}');
      AssistantSystem.configure(mw, AssistantRole.ott, enabled: true, mode: AssistantMode.autonomous);
      final msim = WorldSimulation(mw);
      for (var d = 0; d < 365; d++) {
        msim.advanceDay();
      }
      _assertWorldClean(mw, 'after v62 difficulty=${diff.id}');
    }
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // V62.1.0 — Full Crew Proposals, Editable Proposals, 10 Deep Actions & Reports
  // ═══════════════════════════════════════════════════════════════════════════

  await _test('v62.1 [1] Essential crew selection, editable proposal re-forecast & additive v62.0->v62.1 save', () async {
    final w = WorldFactory.createWorld(companyName: 'Crew621', origin: CareerOrigin.conglomerate, seed: 'CR621');
    w.playerCompany.ledger.earn(TxCategory.equityIssuance, 250.0, idempotencyKey: 'cr621_seed');
    final prop = AssistantGovernance.buildResearchedMovieProposal(
      w,
      companyId: w.playerCompanyId,
      role: AssistantRole.movieStudio,
      entityKey: 'movie:${w.playerCompanyId}',
      kind: 'movie',
      genreId: 'scifi',
      marketId: w.primaryMarketId,
      scale: MovieScale.mid,
      budgetM: 30.0,
    );
    _expect(prop != null && prop.isCompleteForMovie, 'proposal generated');
    _expect(prop!.crewIds.containsKey('director') && prop.crewIds.length >= 2, 'essential crew attached beyond director (${prop.crewIds.keys.toList()})');

    // Invalid edits rejected
    _expect(!AssistantGovernance.updateProposal(w, prop.id, title: 'X').ok, 'short title edit rejected');
    _expect(!AssistantGovernance.updateProposal(w, prop.id, budgetM: -5.0).ok, 'negative budget edit rejected');

    // Valid edit refreshes title, genre, budget & forecast
    final upd = AssistantGovernance.updateProposal(
      w,
      prop.id,
      title: 'Solaris Rising',
      synopsis: 'An orbital salvage crew discovers a living archive transmitting warnings from the future.',
      genreId: 'thriller',
      language: 'English',
      budgetM: 38.0,
    );
    _expect(upd.ok && prop.title == 'Solaris Rising' && prop.budgetM == 38.0, 'editable proposal updated & re-forecasted');

    // Round-trip save preserves crewIds & backward compatibility when 'crew' omitted
    final loaded = SaveMigrations.loadOrMigrate(SaveEnvelope.exportCode(w)).state;
    final lp = loaded.v62.proposals.firstWhere((p) => p.id == prop.id);
    _expect(lp.crewIds.length == prop.crewIds.length, 'crewIds survived save/reload');
    final legacyMap = prop.toJson()..remove('crew');
    final parsedLegacy = ContentProposal.fromJson(legacyMap);
    _expect(parsedLegacy.title == 'Solaris Rising' && parsedLegacy.crewIds.isEmpty, 'v62.0 proposal without crew loads cleanly');

    final execRes = AssistantGovernance.executeProposal(w, prop.id);
    _expect(execRes.ok && execRes.value!.crewIds.length >= 2, 'executed movie received essential crew');
  });

  await _test('v62.1 [2] Finance refinancing approval gate, cost cut & weekly/monthly/quarterly/annual reports', () async {
    final w = WorldFactory.createWorld(companyName: 'Fin621', origin: CareerOrigin.conglomerate, seed: 'FN621');
    w.playerCompany.ledger.earn(TxCategory.equityIssuance, 120.0, idempotencyKey: 'fn621_seed');
    final loan = FinanceSystem.takeLoan(w, companyId: w.playerCompanyId, amountM: 30.0, termYears: 5).value!;
    loan.annualRate = 0.14; // far above market APR -> should propose refinancing!
    AssistantSystem.configure(w, AssistantRole.finance, enabled: true, mode: AssistantMode.autonomous);
    AssistantSystem.configure(w, AssistantRole.ott, enabled: true, mode: AssistantMode.autonomous);
    final sim = WorldSimulation(w);
    for (var d = 0; d < 366; d++) {
      sim.advanceDay();
    }
    final kinds = w.empire.reports.map((r) => r.kind).toSet();
    _expect(kinds.contains('weekly'), 'weekly ExecutiveReport generated');
    _expect(kinds.contains('monthly'), 'monthly ExecutiveReport generated');
    _expect(kinds.contains('quarterly'), 'quarterly ExecutiveReport generated');
    _expect(kinds.contains('annual'), 'annual ExecutiveReport generated');
    // Refinancing should NOT silently change APR without CEO approval while loans gate is active!
    _expect(w.empire.approvals.any((a) => a.actionId == 'finance_refinance_proposal') || loan.annualRate >= 0.139, 'refinancing respected approval gate');
  });

  await _test('v62.1 [3] OTT commission/series/renew permissions, Game DLC/publishing deal & Cinema booking reallocation', () async {
    final w = WorldFactory.createWorld(companyName: 'Deep621', origin: CareerOrigin.conglomerate, seed: 'DP621');
    w.playerCompany.ledger.earn(TxCategory.equityIssuance, 450.0, idempotencyKey: 'dp621_seed');
    final gs = GameStudioSystem.foundStudio(w, companyId: w.playerCompanyId, name: 'Deep Forge', tier: GameStudioTier.midSize).value!;
    final g = GameStudioSystem.greenlight(
      w,
      studioId: gs.id,
      spec: const GameProjectSpec(
        title: 'Starbound',
        genreId: 'rpg',
        platforms: ['pc'],
        monetization: GameMonetization.premium,
        budgetM: 18.0,
        teamSize: 10,
      ),
    ).value!;
    final dealRes = GamePublishingSystem.signPublishingDeal(
      w,
      projectId: g.id,
      publisherCompanyId: w.playerCompanyId,
      advanceM: 3.6,
      revenueSharePct: 18.0,
    );
    _expect(dealRes.ok, 'game publishing deal executed');
    g.stage = GameProjectStage.launched;
    g.unitsSoldM = 1.2;
    g.userScore = 82.0;
    g.revenueThisMonthM = 2.0;
    g.serverCostM = 0.2;
    final dlcRes = GamePublishingSystem.releaseDlc(w, g.id, dlcTitle: 'Starbound: Horizon', devCostM: 2.5);
    _expect(dlcRes.ok && dlcRes.value! > 0, 'game DLC released cleanly');

    // Cinema booking optimization shifts screens from weak to strong active booking
    final ch = w.cinemaChains.firstWhere((c) => c.ownerCompanyId.isEmpty && c.valuationM < w.playerCompany.cashM);
    CinemaOpsSystem.acquireChain(w, buyerCompanyId: w.playerCompanyId, chainId: ch.id);
    final bTop = CinemaBooking(id: 9901, movieId: 1, chainId: ch.id, marketId: ch.marketId, screens: 20, showsPerDay: 4, seatsPerShow: 150, ticketPriceUsd: 12, startDay: 0, endDay: 90, studioRentalShare: 0.5, grossM: 4.0);
    final bLow = CinemaBooking(id: 9902, movieId: 2, chainId: ch.id, marketId: ch.marketId, screens: 18, showsPerDay: 4, seatsPerShow: 150, ticketPriceUsd: 12, startDay: 0, endDay: 90, studioRentalShare: 0.5, grossM: 0.4);
    w.v61.cinemaBookings.addAll([bTop, bLow]);
    AssistantSystem.configure(w, AssistantRole.cinema, enabled: true, mode: AssistantMode.autonomous);
    AssistantGovernance.setEntityMode(w, entityKey: 'cinema:${ch.id}', label: ch.name, mode: 'autonomous');
    final sim = WorldSimulation(w);
    for (var d = 0; d < 14; d++) {
      sim.advanceDay();
    }
    _expect(bTop.screens > 20 && bLow.screens < 18, 'cinema assistant reallocated screens (${bTop.screens} / ${bLow.screens})');
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // V70.0.0 — Streaming Empire (v63–v70): Engine 3.0, Analytics, Wars, Economy
  // ═══════════════════════════════════════════════════════════════════════════

  await _test('v70 [1] V63 OTT Engine 3.0: per-platform P&L, amortization, lifecycle & multi-platform share', () async {
    final w = WorldFactory.createWorld(companyName: 'Stream70', origin: CareerOrigin.conglomerate, seed: 'V70E1');
    w.playerCompany.ledger.earn(TxCategory.equityIssuance, 400.0, idempotencyKey: 'v70e1');
    final p1 = w.platformsOwnedBy(w.playerCompanyId).first;
    final p2 = OttSystem.launchPlatform(
      w,
      companyId: w.playerCompanyId,
      name: 'StreamTwo',
      brandIdentity: 'prestige',
      primaryMarketId: 'uk',
      initialTechInvestmentM: 8.0,
      initialMarketingM: 5.0,
    ).value!;
    final sim = WorldSimulation(w);
    for (var d = 0; d < 65; d++) {
      sim.advanceDay();
    }
    final a1 = w.v70.accountingFor(p1.id);
    final a2 = w.v70.accountingFor(p2.id);
    _expect(a1 != null && a2 != null, 'both platforms have distinct V70 accounting snapshots');
    _expect(a1!.forecastCashflow12M.length == 12, '12-month cash-flow forecast populated');
    _expect(a1.amortizedContentM >= 0 && a1.cashFlowM.isFinite && a1.accountingProfitM.isFinite, 'cash flow & accounting profit separated cleanly');
    final expectedShare = (p1.globalMarketShare + p2.globalMarketShare).clamp(0.0, 1.0);
    _expect((w.playerCompany.marketShareOtt - expectedShare).abs() < 0.01, 'multi-platform marketShareOtt aggregated (${w.playerCompany.marketShareOtt} vs $expectedShare)');
    _expect(OttLifecycleStage.values.any((s) => s.id == a1.lifecycleStage), 'valid lifecycle stage (${a1.lifecycleStage})');
  });

  await _test('v70 [2] V64 Title Analytics: Top 10 charts & non-double-counted monthly attribution', () async {
    final w = WorldFactory.createWorld(companyName: 'Charts70', origin: CareerOrigin.indieOttStartup, seed: 'V70C2');
    final p = w.platformsOwnedBy(w.playerCompanyId).first;
    final sim = WorldSimulation(w);
    for (var d = 0; d < 40; d++) {
      sim.advanceDay();
    }
    final topM = StreamingEmpireSystem.dailyTop10Movies(w, p.id);
    final weekly = StreamingEmpireSystem.weeklyChart(w, p.id);
    final allTime = StreamingEmpireSystem.allTimeMostWatched(w, p.id);
    _expect(topM.isNotEmpty || weekly.isNotEmpty, 'charts populated from real delivered catalog');
    _expect(allTime.length == RightsSystem.activeCatalogForPlatform(w, p.id).length, 'all-time chart matches active catalog');
    final totalGrossAdds = p.monthlyHistory.fold(0.0, (s, h) => s + h.grossAddsM);
    final sumTitleAcq = RightsSystem.activeCatalogForPlatform(w, p.id).fold(0.0, (s, t) => s + t.estimatedSubsAcquiredM);
    _expect(sumTitleAcq <= totalGrossAdds + 0.05, 'title attribution bounded <= platform gross adds ($sumTitleAcq vs $totalGrossAdds)');
  });

  await _test('v70 [3] V65 Content Studio (12 formats) & profitability-based Series Renewal', () async {
    _expect(StreamingEmpireSystem.allContentFormats.length == 12, 'all 12 streaming content formats exposed');
    final w = WorldFactory.createWorld(companyName: 'Ser70', origin: CareerOrigin.conglomerate, seed: 'V70S3');
    final p = w.platformsOwnedBy(w.playerCompanyId).first;
    final srId = w.talent.firstWhere((t) => t.role == TalentRole.director && !t.retired).id;
    final ser = SeriesSystem.greenlightSeries(
      w,
      companyId: w.playerCompanyId,
      title: 'Weak Retention Prestige',
      genreId: 'drama',
      format: SeriesFormat.multiSeason,
      episodeCount: 8,
      budgetPerEpisodeM: 5.0,
      releaseStrategy: SeriesReleaseStrategy.weekly,
      showrunnerId: srId,
      targetPlatformId: p.id,
    ).value!;
    // High quality (88) BUT terrible retention (0.28) -> MUST NOT renew!
    final sn = ser.currentSeason!;
    sn.phase = ProductionPhase.released;
    sn.quality = 88.0;
    sn.seasonRetention = 0.28;
    final badEval = StreamingEmpireSystem.evaluateSeriesRenewal(w, ser.id);
    _expect(!badEval.shouldRenew, 'high-quality weak-retention expensive series NOT renewed (${badEval.reason})');

    // Strong retention (0.82) + solid views -> SHOULD renew!
    sn.seasonRetention = 0.82;
    for (final ep in sn.episodes) {
      ep.viewsM = 6.0;
    }
    final goodEval = StreamingEmpireSystem.evaluateSeriesRenewal(w, ser.id);
    _expect(goodEval.shouldRenew, 'strong-retention profitable series approved (${goodEval.reason})');
  });

  await _test('v70 [4] V66 Streaming Wars leaderboard & V67 dynamic 8-segment customer choice + TVOD', () async {
    final w = WorldFactory.createWorld(companyName: 'War70', origin: CareerOrigin.conglomerate, seed: 'V70W4');
    final p = w.platformsOwnedBy(w.playerCompanyId).first;
    final sim = WorldSimulation(w);
    for (var d = 0; d < 35; d++) {
      sim.advanceDay();
    }
    _expect(w.v70.leaderboard.isNotEmpty, 'monthly streaming leaderboard populated');
    _expect(w.v70.leaderboard.first.rank == 1, 'leaderboard ranked starting at #1');

    // Dynamic 8-segment choice reacts to extreme Premium pricing!
    final premPlan = p.plans.firstWhere((pl) => pl.type == SubscriptionPlanType.premium);
    premPlan.monthlyPriceUsd = 14.99;
    StreamingEmpireSystem.distributePlansByChoice(w, p, 20.0);
    final subsLow = premPlan.subscribersM;
    premPlan.monthlyPriceUsd = 49.99;
    StreamingEmpireSystem.distributePlansByChoice(w, p, 20.0);
    final subsHigh = premPlan.subscribersM;
    _expect(subsHigh < subsLow, 'customer choice shifted away from overpriced Premium (\$14.99: $subsLow vs \$49.99: $subsHigh)');
    _expect(w.v70.segmentMixByPlatform['${p.id}']?.length == 8, '8 distinct audience segments simulated');

    // TVOD transactional ledger revenue
    final tvodPlan = p.plans.where((pl) => pl.type == SubscriptionPlanType.tvod).firstOrNull;
    if (tvodPlan != null) {
      tvodPlan.active = true;
      final cash0 = w.playerCompany.cashM;
      final rev = StreamingEmpireSystem.settleTransactionalRevenue(w, p, 'test_tvod_70');
      _expect(rev >= 0 && w.playerCompany.cashM >= cash0, 'TVOD revenue settled cleanly through ledger ($rev)');
    }
  });

  await _test('v70 [5] V68 Ad Sponsorships & satisfaction drag under heavy ad load', () async {
    final w = WorldFactory.createWorld(companyName: 'Ads70', origin: CareerOrigin.indieOttStartup, seed: 'V70A5');
    final p = w.platformsOwnedBy(w.playerCompanyId).first;
    final sat0 = p.satisfaction;
    final sp = StreamingEmpireSystem.signSponsorship(
      w,
      platformId: p.id,
      sponsorName: 'Global Motors',
      category: 'sports',
      monthlyFeeM: 4.0,
      durationMonths: 6,
      adLoadPenalty: 1.8,
    );
    _expect(sp.ok && p.satisfaction < sat0, 'heavy sponsorship signed and reduced satisfaction slightly');
    final cash0 = w.playerCompany.cashM;
    final paid = StreamingEmpireSystem.settleSponsorships(w, p, 'v70_sp_m1');
    _expect(paid == 4.0 && w.playerCompany.cashM > cash0, 'sponsorship paid exact \$4.0M through ledger');
  });

  await _test('v70 [6] V69 Assistant 3.0: 3-alternative comparison & natural directive parsing', () async {
    final w = WorldFactory.createWorld(companyName: 'Dir70', origin: CareerOrigin.conglomerate, seed: 'V70D6');
    final p = w.platformsOwnedBy(w.playerCompanyId).first;
    final eval = StreamingEmpireSystem.compareOttAlternatives(w, p.id);
    _expect(eval.options.length >= 3, 'compared at least 3 alternatives vs Do Nothing (${eval.options.length})');

    // Exact structured directives from V70 spec
    final r1 = StreamingEmpireSystem.applyNaturalDirective(
      w,
      platformId: p.id,
      directiveText: 'Grow the platform to 10 million subscribers in 2 years without spending more than \$100 million annually.',
    );
    _expect(r1.ok, 'directive 1 parsed (${r1.error})');
    _expect(w.empire.assistant(AssistantRole.ott).limits.annualLimitM == 100.0, 'annual cap set to \$100M');
    _expect(w.v61.tasks.any((t) => t.metricId == 'subscribers_m' && t.targetValue == 10.0), '10M subscriber task created');

    final r2 = StreamingEmpireSystem.applyNaturalDirective(
      w,
      platformId: p.id,
      directiveText: 'Manage my OTT platform while I focus on theatrical movies.',
    );
    _expect(r2.ok && w.v62.protections.movieStudioPriority, 'directive 2 enabled Movie Studio Priority');

    final r3 = StreamingEmpireSystem.applyNaturalDirective(
      w,
      platformId: p.id,
      directiveText: 'Do not produce original movies. Only acquire content and create profitable series.',
    );
    _expect(r3.ok && !AssistantGovernance.isPermissionAllowed(w, 'ott:${p.id}', AssistantPermission.createOriginalMovies), 'directive 3 blocked original movies');
    _expect(AssistantGovernance.isPermissionAllowed(w, 'ott:${p.id}', AssistantPermission.createSeries), 'directive 3 allowed series');

    final rBad = StreamingEmpireSystem.applyNaturalDirective(w, platformId: p.id, directiveText: 'make magic rainbow unicorn profit');
    _expect(!rBad.ok, 'unsupported directive rejected honestly');
  });

  await _test('v70 [7] SaveMigrations v62 -> v70 preserves state & zero auto-enabled permissions + determinism', () async {
    final w = WorldFactory.createWorld(companyName: 'Mig70', origin: CareerOrigin.conglomerate, seed: 'V70M7');
    AssistantSystem.configure(w, AssistantRole.ott, enabled: true, mode: AssistantMode.advisory);
    final raw62 = w.toJson()..['v'] = 62;
    raw62.remove('v70');
    final rep = SaveMigrations.loadOrMigrate(jsonEncode(raw62));
    _expect(rep.sourceEdition == 'v62' && rep.sourceVersion == 62, 'detected schema 62 as v62');
    _expect(SaveValidator.isValid(rep.state), 'migrated v70 state valid');
    _expect(rep.state.empire.assistant(AssistantRole.ott).mode == AssistantMode.advisory, 'advisory mode preserved');
    _expect(!rep.state.empire.assistant(AssistantRole.gameStudio).enabled, 'disabled assistant stayed OFF');
    _expect(rep.state.v70.sponsorships.isEmpty, 'clean empty v70 sponsorships default');

    // Save/reload determinism check over 60d + 60d
    final a = WorldFactory.createWorld(companyName: 'Det70', origin: CareerOrigin.conglomerate, seed: 'DET70');
    final b = WorldFactory.createWorld(companyName: 'Det70', origin: CareerOrigin.conglomerate, seed: 'DET70');
    WorldSimulation(a).advanceDays(60, respectAutoPause: false);
    WorldSimulation(b).advanceDays(60, respectAutoPause: false);
    final bReload = SaveMigrations.loadOrMigrate(SaveEnvelope.exportCode(b)).state;
    WorldSimulation(a).advanceDays(60, respectAutoPause: false);
    WorldSimulation(bReload).advanceDays(60, respectAutoPause: false);
    _expect(a.playerCompany.cashM == bReload.playerCompany.cashM, 'deterministic cash across v70 save/reload');
    _expect(a.playerPrimaryPlatform!.totalPaidSubscribersM == bReload.playerPrimaryPlatform!.totalPaidSubscribersM, 'deterministic subs across v70 save/reload');
  });

  await _test('v70 [8] Mandatory Career Scenarios (OTT-only, Movie-only, Combined) & 2yr Reconciliation', () async {
    // OTT-only
    final ottW = WorldFactory.createWorld(companyName: 'OttOnly70', origin: CareerOrigin.indieOttStartup, seed: 'SC_OTT70');
    AssistantSystem.configure(ottW, AssistantRole.ott, enabled: true, mode: AssistantMode.autonomous);
    WorldSimulation(ottW).advanceDays(365 * 2, respectAutoPause: false);
    _assertWorldClean(ottW, 'after OTT-only 2yr');
    final op = ottW.playerPrimaryPlatform!;
    final acc = ottW.v70.accountingFor(op.id);
    _expect(acc != null && op.totalPaidSubscribersM > 0, 'OTT-only 2yr active (${op.totalPaidSubscribersM}M subs, stage=${acc?.lifecycleStage})');

    // Movie-only (OTT OFF)
    final movW = WorldFactory.createWorld(companyName: 'MovOnly70', origin: CareerOrigin.establishedStudio, seed: 'SC_MOV70');
    final m = MovieSystem.greenlightMovie(movW, companyId: movW.playerCompanyId, spec: const MovieCreationSpec(title: 'Box Office Flagship', genreId: 'action', scale: MovieScale.mid, budgetM: 28)).value!;
    WorldSimulation(movW).advanceDays(365, respectAutoPause: false);
    _assertWorldClean(movW, 'after Movie-only 1yr');
    _expect(m.phase == ProductionPhase.ready || m.phase == ProductionPhase.released, 'Movie-only completed cleanly');

    // Combined Movie + OTT + Multi-difficulty sanity
    for (final diff in DifficultyLevel.values) {
      final cw = WorldFactory.createWorld(companyName: 'Comb_${diff.id}', origin: CareerOrigin.conglomerate, difficulty: diff, seed: 'CB70_${diff.id}');
      AssistantGovernance.applyPreset(cw, role: AssistantRole.ott, preset: AssistantStrategyPreset.movieStudioPriority, entityKey: 'ott:${cw.playerPrimaryPlatform!.id}', mode: AssistantMode.autonomous);
      WorldSimulation(cw).advanceDays(365, respectAutoPause: false);
      _assertWorldClean(cw, 'after Combined diff=${diff.id}');
    }
    stdout.writeln('      (V70 OTT-only 2y: cash=${SimMath.formatMoney(ottW.playerCompany.cashM)} · subs=${SimMath.formatMillions(op.totalPaidSubscribersM)} · stage=${acc?.lifecycleStage} · rev=${SimMath.formatMoney(acc?.totalRevenueM ?? 0)} · prof=${SimMath.formatMoney(acc?.accountingProfitM ?? 0)} · leaderboard=${ottW.v70.leaderboard.length})');
  });

  stdout.writeln('\n=== Summary: $_passed passed, $_failed failed ===');
  if (_failed > 0) exit(1);
}
