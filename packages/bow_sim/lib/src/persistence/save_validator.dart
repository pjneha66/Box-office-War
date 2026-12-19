/// Structural & numerical invariant validator for [WorldState].
/// Rejects NaN, Infinity, impossible subscriber counts, negative screen counts,
/// and overlapping exclusive licensing conflicts.
library;

import '../models/world_state.dart';

class ValidationIssue {
  const ValidationIssue(this.severity, this.message);
  final String severity; // 'error' or 'warning'
  final String message;

  @override
  String toString() => '[$severity] $message';
}

class SaveValidator {
  SaveValidator._();

  static List<ValidationIssue> validate(WorldState state) {
    final issues = <ValidationIssue>[];

    if (state.companies.isEmpty) {
      issues.add(const ValidationIssue('error', 'World contains zero companies.'));
    }
    if (state.companyById(state.playerCompanyId) == null) {
      issues.add(ValidationIssue(
          'error', 'Player company "${state.playerCompanyId}" not found.'));
    }
    if (state.calendar.dayIndex < 1) {
      issues.add(ValidationIssue('error', 'Invalid dayIndex ${state.calendar.dayIndex}.'));
    }

    // Company financial finiteness
    for (final c in state.companies) {
      if (!c.ledger.rawCash.isFinite) {
        issues.add(ValidationIssue('error', 'Company ${c.id} has non-finite cash.'));
      }
      if (!c.reputation.isFinite) {
        issues.add(ValidationIssue('error', 'Company ${c.id} has non-finite reputation.'));
      }
      if (c.ownedCinemaScreens < 0) {
        issues.add(ValidationIssue('error', 'Company ${c.id} has negative cinema screens.'));
      }
      for (final l in c.loans) {
        if (!l.balanceM.isFinite || l.balanceM < -0.01) {
          issues.add(ValidationIssue('error', 'Company ${c.id} loan ${l.id} invalid balance.'));
        }
      }
      for (final b in c.bonds) {
        if (!b.faceValueM.isFinite || b.faceValueM < 0) {
          issues.add(ValidationIssue('error', 'Company ${c.id} bond ${b.id} invalid face value.'));
        }
      }
    }

    // Movie checks
    for (final m in state.movies) {
      if (!m.budgetM.isFinite || m.budgetM < 0) {
        issues.add(ValidationIssue('error', 'Movie "${m.title}" invalid budget.'));
      }
      if (!m.domesticGrossM.isFinite || m.domesticGrossM < 0 || !m.intlGrossM.isFinite || m.intlGrossM < 0) {
        issues.add(ValidationIssue('error', 'Movie "${m.title}" invalid box office gross.'));
      }
      m.marketRuns.forEach((mkt, r) {
        if (r.screens < 0 || r.plfScreens < 0) {
          issues.add(ValidationIssue('error', 'Movie "${m.title}" negative screens in $mkt.'));
        }
        if (!r.avgOccupancy.isFinite || r.avgOccupancy < 0 || r.avgOccupancy > 1.0) {
          issues.add(ValidationIssue('error', 'Movie "${m.title}" occupancy out of bounds in $mkt.'));
        }
      });
    }

    // OTT subscriber & metric checks
    for (final p in state.platforms) {
      if (!p.currentChurnRateMonthly.isFinite || p.currentChurnRateMonthly < 0 || p.currentChurnRateMonthly > 1) {
        issues.add(ValidationIssue('error', 'Platform "${p.name}" invalid churn rate.'));
      }
      if (!p.currentArpuUsd.isFinite || p.currentArpuUsd < 0) {
        issues.add(ValidationIssue('error', 'Platform "${p.name}" invalid ARPU.'));
      }
      p.territories.forEach((mkt, t) {
        if (!t.paidSubscribersM.isFinite || t.paidSubscribersM < 0 || t.paidSubscribersM > 1500) {
          issues.add(ValidationIssue('error', 'Platform "${p.name}" impossible paid subs in $mkt: ${t.paidSubscribersM}.'));
        }
        if (!t.freeUsersM.isFinite || t.freeUsersM < 0 || t.freeUsersM > 1500) {
          issues.add(ValidationIssue('error', 'Platform "${p.name}" impossible free users in $mkt: ${t.freeUsersM}.'));
        }
      });
      if (p.dailyWatchHoursCapacityM > 0 && p.lastDailyWatchHoursM > p.dailyWatchHoursCapacityM + 0.05) {
        issues.add(ValidationIssue('error', 'Platform "${p.name}" watch hours exceeded simulated capacity.'));
      }
    }

    // Dynamic market attention & talent contract sanity
    state.dynamicMarkets.forEach((id, dm) {
      if (!dm.monthlyAttentionUsedHoursM.isFinite || dm.monthlyAttentionUsedHoursM < 0) {
        issues.add(ValidationIssue('error', 'Market $id has invalid attention usage.'));
      }
      if (dm.monthlyAttentionUsedHoursM > dm.maxMonthlyAttentionHoursM + 0.5) {
        issues.add(ValidationIssue('error', 'Market $id exceeded monthly entertainment attention budget.'));
      }
    });
    for (final tc in state.talentContracts) {
      if (tc.upfrontSalaryM < 0 || tc.boBonusM < 0 || tc.ottBonusM < 0) {
        issues.add(ValidationIssue('error', 'Talent contract #${tc.id} contains negative fee/bonus.'));
      }
      if (state.talentById(tc.talentId) == null) {
        issues.add(ValidationIssue('warning', 'Talent contract #${tc.id} references missing talent #${tc.talentId}.'));
      }
      if (state.companyById(tc.companyId) == null) {
        issues.add(ValidationIssue('warning', 'Talent contract #${tc.id} references missing company "${tc.companyId}".'));
      }
      if (tc.projectMovieId > 0 && state.movieById(tc.projectMovieId) == null) {
        issues.add(ValidationIssue('warning', 'Talent contract #${tc.id} references missing movie #${tc.projectMovieId}.'));
      }
      if (tc.projectSeriesId > 0 && state.seriesById(tc.projectSeriesId) == null) {
        issues.add(ValidationIssue('warning', 'Talent contract #${tc.id} references missing series #${tc.projectSeriesId}.'));
      }
    }

    // Check dangling contract references & overlapping exclusive license contracts
    final activeContracts = state.contracts.where((c) => c.active).toList();
    for (final c in activeContracts) {
      if (state.titleById(c.titleId) == null) {
        issues.add(ValidationIssue('error', 'Contract #${c.id} references missing title #${c.titleId}.'));
      }
      if (state.platformById(c.licenseePlatformId) == null) {
        issues.add(ValidationIssue('error', 'Contract #${c.id} references missing platform #${c.licenseePlatformId}.'));
      }
    }
    for (var i = 0; i < activeContracts.length; i++) {
      final a = activeContracts[i];
      if (!a.isExclusive) continue;
      for (var j = i + 1; j < activeContracts.length; j++) {
        final b = activeContracts[j];
        if (!b.isExclusive || a.titleId != b.titleId) continue;
        if (a.overlapsTerritories(b.territories) && a.overlapsTime(b.startDay, b.expiryDay)) {
          issues.add(ValidationIssue(
            'error',
            'Overlapping exclusive contracts #${a.id} and #${b.id} on title #${a.titleId}.',
          ));
        }
      }
    }

    return issues;
  }

  static bool isValid(WorldState state) =>
      validate(state).every((i) => i.severity != 'error');
}
