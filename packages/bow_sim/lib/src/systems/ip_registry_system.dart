/// v60 Shared IP Registry & Cross-Division Licensing System.
///
/// Tracks franchises, released movies, active series and live games owned across
/// the entertainment empire. Commercial valuations are derived strictly from
/// real recorded performance (gross, revenue, scores, fanbase) with zero
/// fabricated metrics. Intercompany licenses book balance-sheet-only
/// [TxCategory.intercompanyLicense] entries eliminated in consolidation; third-
/// party deals book revenue and expense through the company ledger.
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../models/company.dart';
import '../models/empire_models.dart';
import '../models/enums.dart';
import '../models/world_state.dart';

class IpRegistrySystem {
  IpRegistrySystem._();

  static const int maxRegisteredAssets = 180;

  static IpAsset? assetById(WorldState state, int assetId) {
    for (final a in state.empire.ipAssets) {
      if (a.id == assetId) return a;
    }
    return null;
  }

  static IpAsset? findBySource(WorldState state, String kind, int sourceId) {
    for (final a in state.empire.ipAssets) {
      if (a.kind == kind && a.sourceId == sourceId) return a;
    }
    return null;
  }

  static bool _isSameGroup(WorldState state, String companyA, String companyB) {
    if (companyA == companyB) return true;
    final a = state.companyById(companyA);
    final b = state.companyById(companyB);
    if (a == null || b == null) return false;
    final rootA = a.parentCompanyId.isEmpty ? a.id : a.parentCompanyId;
    final rootB = b.parentCompanyId.isEmpty ? b.id : b.parentCompanyId;
    return rootA == rootB;
  }

  static List<CompanyEntity> groupCompanies(WorldState state, String parentId) {
    final parent = state.companyById(parentId);
    return [
      if (parent != null) parent,
      ...state.companies.where((c) => c.parentCompanyId == parentId),
    ];
  }

  static List<IpAsset> ownedByGroup(WorldState state, String parentId) {
    final ids = groupCompanies(state, parentId).map((c) => c.id).toSet();
    return state.empire.ipAssets.where((a) => ids.contains(a.ownerCompanyId)).toList()
      ..sort((a, b) => b.commercialValueM.compareTo(a.commercialValueM));
  }

  static double totalGroupIpValueM(WorldState state, String parentId) => SimMath.round2(
        ownedByGroup(state, parentId).fold(0.0, (s, a) => s + a.commercialValueM),
      );

  /// Synchronizes `state.empire.ipAssets` deterministically from real entities.
  /// Preserves licensing history, `protectedAsset` flags, and creation days.
  static void sync(WorldState state) {
    final today = state.calendar.dayIndex;
    final playerIds = groupCompanies(state, state.playerCompanyId).map((c) => c.id).toSet();
    final existing = <String, IpAsset>{};
    for (final a in state.empire.ipAssets) {
      existing['${a.kind}:${a.sourceId}'] = a;
    }

    void upsert({
      required String kind,
      required int sourceId,
      required String name,
      required String ownerCompanyId,
      required int franchiseId,
      required double valueM,
      required int createdDay,
      required int visualSeed,
    }) {
      if (sourceId <= 0 || ownerCompanyId.isEmpty) return;
      final key = '$kind:$sourceId';
      final prev = existing[key];
      final cleanVal = SimMath.round2(valueM < 0 ? 0.0 : valueM);
      if (prev != null) {
        prev.name = name;
        prev.ownerCompanyId = ownerCompanyId;
        prev.franchiseId = franchiseId;
        prev.commercialValueM = cleanVal;
        if (prev.visualSeed == 0) prev.visualSeed = visualSeed;
      } else {
        final created = IpAsset(
          id: state.ids.next(),
          name: name,
          ownerCompanyId: ownerCompanyId,
          kind: kind,
          sourceId: sourceId,
          franchiseId: franchiseId,
          commercialValueM: cleanVal,
          createdDay: createdDay > 0 ? createdDay : today,
          visualSeed: visualSeed,
        );
        existing[key] = created;
      }
    }

    // 1. Franchises & shared universes
    for (final f in state.franchises) {
      final value = SimMath.round2(
        f.commercialValueM +
            f.totalGrossM * 0.14 +
            (f.fanbaseScore / 100.0) * (f.isSharedUniverse ? 35.0 : 12.0),
      );
      upsert(
        kind: 'franchise',
        sourceId: f.id,
        name: f.name,
        ownerCompanyId: f.ownerCompanyId,
        franchiseId: f.id,
        valueM: value,
        createdDay: f.lastReleaseDay > 0 ? f.lastReleaseDay : today,
        visualSeed: f.visualSeed,
      );
    }

    // 2. Released movies with real box office or revenue history
    for (final m in state.movies) {
      if (m.phase != ProductionPhase.released && m.worldwideGrossM <= 0.1) continue;
      final ageYears = ((today - (m.actualReleaseDay > 0 ? m.actualReleaseDay : today)) / 365.0)
          .clamp(0.0, 25.0);
      final decay = SimMath.powSafe(0.92, ageYears);
      final scoreFactor = 0.65 + (SimMath.clamp(m.criticScore, 0, 100) / 100.0) * 0.65;
      final base = m.worldwideGrossM * 0.22 + m.studioRentalsTotalM * 0.15 + m.ancillaryRevenueTotalM * 0.25;
      final value = SimMath.round2(base * scoreFactor * decay);
      if (value < 0.25 && !playerIds.contains(m.ownerCompanyId)) continue;
      upsert(
        kind: 'movie',
        sourceId: m.id,
        name: m.title,
        ownerCompanyId: m.ownerCompanyId,
        franchiseId: m.franchiseId,
        valueM: value,
        createdDay: m.actualReleaseDay > 0 ? m.actualReleaseDay : today,
        visualSeed: m.artworkSeed,
      );
    }

    // 3. Active/completed series with real seasons
    for (final s in state.series) {
      if (s.seasons.isEmpty) continue;
      final value = SimMath.round2(
        s.lifetimeRevenueM * 0.45 +
            s.lifetimeViewsM * 0.35 +
            (s.avgQuality / 100.0) * s.seasons.length * 4.0,
      );
      if (value < 0.25 && !playerIds.contains(s.ownerCompanyId)) continue;
      upsert(
        kind: 'series',
        sourceId: s.id,
        name: s.title,
        ownerCompanyId: s.ownerCompanyId,
        franchiseId: s.franchiseId,
        valueM: value,
        createdDay: today,
        visualSeed: s.id * 7919 + 17,
      );
    }

    // 4. Live or revenue-generating games
    for (final g in state.empire.gameProjects) {
      if (g.cancelled || (!g.stage.isLive && g.lifetimeRevenueM <= 0.1)) continue;
      final scoreFactor = 0.6 + (SimMath.clamp(g.userScore > 0 ? g.userScore : g.qualityOverall, 0, 100) / 100.0) * 0.6;
      final value = SimMath.round2((g.lifetimeRevenueM * 0.38 + g.mauM * 1.4) * scoreFactor);
      upsert(
        kind: 'game',
        sourceId: g.id,
        name: g.title,
        ownerCompanyId: g.ownerCompanyId,
        franchiseId: g.franchiseId,
        valueM: value,
        createdDay: g.launchDay > 0 ? g.launchDay : today,
        visualSeed: g.visualSeed,
      );
    }

    // Bound total registry size for 50-year stability while always keeping
    // player-group assets, protected assets, franchises and any licensed IP.
    final keep = <IpAsset>[];
    final rivalExtras = <IpAsset>[];
    for (final a in existing.values) {
      if (playerIds.contains(a.ownerCompanyId) ||
          a.protectedAsset ||
          a.licensingDeals > 0 ||
          a.kind == 'franchise') {
        keep.add(a);
      } else {
        rivalExtras.add(a);
      }
    }
    rivalExtras.sort((a, b) => b.commercialValueM.compareTo(a.commercialValueM));
    final room = (maxRegisteredAssets - keep.length).clamp(0, rivalExtras.length);
    keep.addAll(rivalExtras.take(room));
    keep.sort((a, b) => b.commercialValueM.compareTo(a.commercialValueM));
    state.empire.ipAssets
      ..clear()
      ..addAll(keep);
  }

  static SimResult<IpAsset> setProtected(WorldState state, int assetId, bool protectedAsset) {
    final asset = assetById(state, assetId);
    if (asset == null) return const SimResult.failure('IP asset not found.');
    asset.protectedAsset = protectedAsset;
    return SimResult.success(
      asset,
      protectedAsset ? '${asset.name} marked Protected.' : '${asset.name} unlocked for licensing.',
    );
  }

  static double suggestedLicenseFeeM(IpAsset asset, String targetDivision) {
    final mult = switch (targetDivision) {
      'movie' => 0.14,
      'games' => 0.12,
      'ott' => 0.10,
      'social' => 0.06,
      _ => 0.10,
    };
    return SimMath.round2(SimMath.clamp(asset.commercialValueM * mult, 0.5, 180.0));
  }

  /// Licenses an IP asset to a group subsidiary (intercompany, consolidated out)
  /// or an independent third party (cash-conserving ledger booking on both sides).
  static SimResult<double> licenseIp(
    WorldState state, {
    required int assetId,
    required String licenseeCompanyId,
    required String targetDivision, // movie, ott, games, social
    double? customFeeM,
  }) {
    final asset = assetById(state, assetId);
    if (asset == null) return const SimResult.failure('IP asset not found.');
    final licensor = state.companyById(asset.ownerCompanyId);
    final licensee = state.companyById(licenseeCompanyId);
    if (licensor == null || !licensor.isActive) {
      return const SimResult.failure('IP owner company is inactive.');
    }
    if (licensee == null || !licensee.isActive) {
      return const SimResult.failure('Licensee company is inactive.');
    }
    if (licensor.id == licensee.id) {
      return const SimResult.failure('A company does not need to license its own IP.');
    }
    final sameGroup = _isSameGroup(state, licensor.id, licensee.id);
    if (asset.protectedAsset && !sameGroup) {
      return SimResult.failure('${asset.name} is protected from external licensing.');
    }
    final fee = SimMath.round2(
      customFeeM != null
          ? SimMath.clamp(customFeeM, 0.1, 500.0)
          : suggestedLicenseFeeM(asset, targetDivision),
    );
    if (!state.sandboxMode && licensee.cashM < fee) {
      return SimResult.failure('${licensee.name} needs ${SimMath.formatMoney(fee)} for this license.');
    }

    final day = state.calendar.dayIndex;
    final key = 'ip_lic_${asset.id}_${licensee.id}_${targetDivision}_$day';
    if (sameGroup) {
      if (!licensee.ledger.spend(TxCategory.intercompanyLicense, fee, idempotencyKey: '${key}_out')) {
        return const SimResult.failure('Intercompany license already booked today.');
      }
      licensor.ledger.earn(TxCategory.intercompanyLicense, fee, idempotencyKey: '${key}_in');
    } else {
      final spendCat = switch (targetDivision) {
        'movie' => TxCategory.ipLicensingIn,
        'games' => TxCategory.gameDevelopment,
        'social' => TxCategory.socialProduct,
        _ => TxCategory.ottContentLicenseIn,
      };
      final earnCat = asset.kind == 'game'
          ? TxCategory.gameLicensingOut
          : (targetDivision == 'social' ? TxCategory.socialLicensing : TxCategory.catalogLicensingOut);
      if (!licensee.ledger.spend(spendCat, fee, idempotencyKey: '${key}_out')) {
        return const SimResult.failure('License already booked today or insufficient funds.');
      }
      licensor.ledger.earn(earnCat, fee, idempotencyKey: '${key}_in');
    }

    asset.licensingDeals++;
    asset.licensingRevenueM = SimMath.round2(asset.licensingRevenueM + fee);
    state.emitNews(
      category: NewsCategory.franchise,
      headline: '${licensee.name} licenses ${asset.name} IP ($targetDivision)',
      detail: sameGroup
          ? 'Internal group transfer of ${SimMath.formatMoney(fee)} (eliminated in consolidated P&L).'
          : '${licensor.name} receives ${SimMath.formatMoney(fee)} licensing fee.',
      sourceEntityType: 'company',
      sourceEntityId: licensor.id,
    );
    return SimResult.success(
      fee,
      sameGroup
          ? 'Internal IP license recorded (${SimMath.formatMoney(fee)}, eliminated on consolidation).'
          : 'Licensed ${asset.name} to ${licensee.name} for ${SimMath.formatMoney(fee)}.',
    );
  }

  static void tickMonthly(WorldState state) => sync(state);
}
