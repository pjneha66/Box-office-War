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

    // v60 Entertainment Empire invariants
    final emp = state.empire;
    for (final gs in emp.gameStudios) {
      if (gs.staff <= 0 || !gs.reputation.isFinite || !gs.totalRevenueM.isFinite || gs.totalRevenueM < 0) {
        issues.add(ValidationIssue('error', 'Game studio "${gs.name}" invalid staff/reputation/revenue.'));
      }
    }
    for (final gp in emp.gameProjects) {
      if (!gp.budgetM.isFinite || gp.budgetM < 0 || !gp.spentM.isFinite || gp.spentM < 0) {
        issues.add(ValidationIssue('error', 'Game project "${gp.title}" invalid budget/spend.'));
      }
      if (!gp.bugLevel.isFinite || gp.bugLevel < 0 || gp.bugLevel > 100 || !gp.qualityOverall.isFinite) {
        issues.add(ValidationIssue('error', 'Game project "${gp.title}" invalid bug/quality metrics.'));
      }
    }
    for (final sp in emp.socialPlatforms) {
      if (!sp.mauM.isFinite || sp.mauM < 0 || !sp.dauM.isFinite || sp.dauM < 0) {
        issues.add(ValidationIssue('error', 'Social platform "${sp.name}" invalid MAU/DAU.'));
      }
      if (sp.mauM > 0 && sp.dauM > sp.mauM + 0.05) {
        issues.add(ValidationIssue('error', 'Social platform "${sp.name}" DAU exceeds MAU.'));
      }
      if (!sp.churnMonthly.isFinite || sp.churnMonthly < 0 || sp.churnMonthly > 1) {
        issues.add(ValidationIssue('error', 'Social platform "${sp.name}" invalid churn rate.'));
      }
      if (!sp.totalRevenueM.isFinite || sp.totalRevenueM < 0) {
        issues.add(ValidationIssue('error', 'Social platform "${sp.name}" invalid total revenue.'));
      }
    }
    emp.cinemaOps.forEach((chainId, ops) {
      if (!ops.ticketPriceIndex.isFinite || ops.ticketPriceIndex < 0.5 || ops.ticketPriceIndex > 2.0) {
        issues.add(ValidationIssue('error', 'Cinema ops "$chainId" invalid ticket price index.'));
      }
      if (!ops.maintenanceBacklog.isFinite || ops.maintenanceBacklog < 0 || ops.maintenanceBacklog > 100) {
        issues.add(ValidationIssue('error', 'Cinema ops "$chainId" invalid maintenance backlog.'));
      }
    });
    emp.assistants.forEach((roleId, prof) {
      if (!prof.spentTodayM.isFinite || prof.spentTodayM < 0 ||
          !prof.spentWeekM.isFinite || prof.spentWeekM < 0 ||
          !prof.spentMonthM.isFinite || prof.spentMonthM < 0 ||
          !prof.spentYearM.isFinite || prof.spentYearM < 0) {
        issues.add(ValidationIssue('error', 'Assistant "$roleId" has negative/non-finite spend counter.'));
      }
    });
    for (final ip in emp.ipAssets) {
      if (!ip.commercialValueM.isFinite || ip.commercialValueM < 0 ||
          !ip.licensingRevenueM.isFinite || ip.licensingRevenueM < 0) {
        issues.add(ValidationIssue('error', 'IP asset "${ip.name}" invalid value/revenue.'));
      }
    }

    // v61 Intelligent Empire invariants
    final v61 = state.v61;
    for (final r in v61.reservations) {
      if (!r.immediateM.isFinite || r.immediateM < 0 || !r.futureCommitmentM.isFinite || r.futureCommitmentM < 0) {
        issues.add(ValidationIssue('error', 'Budget reservation #${r.id} has negative/non-finite amount.'));
      }
    }
    for (final t in v61.tasks) {
      if (!t.progress.isFinite || t.progress < 0 || t.progress > 1.0) {
        issues.add(ValidationIssue('error', 'Assistant task #${t.id} invalid progress ${t.progress}.'));
      }
    }
    for (final b in v61.cinemaBookings) {
      if (b.screens < 0 || b.studioRentalShare < 0 || b.studioRentalShare > 1.0 || !b.grossM.isFinite || b.grossM < 0) {
        issues.add(ValidationIssue('error', 'Cinema booking #${b.id} invalid screens/share/gross.'));
      }
    }
    for (final cr in v61.creators) {
      if (!cr.followersM.isFinite || cr.followersM < 0 || !cr.loyalty.isFinite || cr.loyalty < 0 || cr.loyalty > 100) {
        issues.add(ValidationIssue('error', 'Social creator "${cr.name}" invalid followers/loyalty.'));
      }
    }
    for (final u in v61.universes) {
      if (!u.continuityScore.isFinite || u.continuityScore < 0 || u.continuityScore > 100) {
        issues.add(ValidationIssue('error', 'Cinematic universe "${u.name}" invalid continuity score.'));
      }
    }

    // v62 Complete Assistant Overhaul invariants
    final v62 = state.v62;
    for (final pr in v62.proposals) {
      if (!pr.budgetM.isFinite || pr.budgetM < 0 || !pr.marketingBudgetM.isFinite || pr.marketingBudgetM < 0) {
        issues.add(ValidationIssue('error', 'Content proposal #${pr.id} has negative/non-finite budget.'));
      }
    }
    for (final ap in state.empire.approvals) {
      if (!ap.costM.isFinite || ap.costM < 0 || !ap.commitmentM.isFinite || ap.commitmentM < 0) {
        issues.add(ValidationIssue('error', 'Approval #${ap.id} has negative/non-finite cost or commitment.'));
      }
    }

    // v70 Streaming Empire invariants
    for (final sp in state.v70.sponsorships) {
      if (!sp.monthlyFeeM.isFinite || sp.monthlyFeeM < 0) {
        issues.add(ValidationIssue('error', 'Sponsorship #${sp.id} invalid monthly fee.'));
      }
    }
    state.v70.accountingByPlatform.forEach((k, acc) {
      if (!acc.cashFlowM.isFinite || !acc.accountingProfitM.isFinite || !acc.amortizedContentM.isFinite) {
        issues.add(ValidationIssue('error', 'Platform accounting $k has non-finite value.'));
      }
    });

    return issues;
  }

  static bool isValid(WorldState state) =>
      validate(state).every((i) => i.severity != 'error');
}
