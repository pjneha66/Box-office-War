/// v61 Creative Development Studio & Character Casting System.
///
/// Pre-greenlight screenplay pipeline: original scripts, adaptations, writer
/// appointments, multi-draft revisions with diminishing & uncertain returns
/// (no infinite click-spam!), script readings, producer notes, promote-to-movie,
/// fictional character sheets, auditions, chemistry tests, and replacement
/// casting bound strictly to real movie/series IDs.
library;

import '../core/ledger.dart';
import '../core/math_utils.dart';
import '../core/result.dart';
import '../models/enums.dart';
import '../models/movie.dart';
import '../models/v61_models.dart';
import '../models/world_state.dart';
import 'movie_system.dart';

class CreativeStudioSystem {
  CreativeStudioSystem._();

  static const List<String> revisionModes = [
    'polish',
    'ending',
    'characters',
    'dialogue',
    'simplify_budget',
    'age_shift',
    'genre_shift',
  ];

  static CreativeScriptProject? scriptById(WorldState state, int id) {
    for (final s in state.v61.scriptProjects) {
      if (s.id == id) return s;
    }
    return null;
  }

  static StoryCharacter? characterById(WorldState state, int id) {
    for (final c in state.v61.characters) {
      if (c.id == id) return c;
    }
    return null;
  }

  static SimResult<CreativeScriptProject> createScript(
    WorldState state, {
    required String companyId,
    required String title,
    required String genreId,
    String targetAudience = 'four_quadrant',
    String ageRating = 'PG-13',
    String logline = '',
    String sourceType = 'original',
    int writerId = 0,
    int franchiseId = 0,
    int universeId = 0,
    double optionFeeM = 0.4,
  }) {
    final comp = state.companyById(companyId);
    if (comp == null || !comp.isActive) return const SimResult.failure('Company inactive.');
    final clean = title.trim();
    if (clean.length < 2) return const SimResult.failure('Enter a screenplay title.');
    final fee = SimMath.round2(SimMath.clamp(optionFeeM, 0.1, 40.0));
    final key = 'script_dev_${companyId}_${clean.toLowerCase()}_${state.calendar.dayIndex}';
    if (!state.sandboxMode && comp.cashM < fee) {
      return SimResult.failure('Script development requires ${SimMath.formatMoney(fee)}.');
    }
    if (!comp.ledger.spend(TxCategory.development, fee, idempotencyKey: key)) {
      return const SimResult.failure('Script already started today.');
    }
    final writer = writerId > 0 ? state.talentById(writerId) : null;
    final base = 46.0 + ((writer?.skill ?? 55.0) - 50.0) * 0.35 + state.rng.gauss(stdDev: 4.5);
    final sp = CreativeScriptProject(
      id: state.ids.next(),
      ownerCompanyId: companyId,
      title: clean,
      genreId: genreId,
      targetAudience: targetAudience,
      ageRating: ageRating,
      logline: logline,
      sourceType: sourceType,
      writerId: writerId,
      storyStructure: SimMath.round1(SimMath.clamp(base + state.rng.gauss(stdDev: 4), 25, 84)),
      dialogueQuality: SimMath.round1(SimMath.clamp(base + state.rng.gauss(stdDev: 4), 25, 84)),
      emotionalDepth: SimMath.round1(SimMath.clamp(base - 2 + state.rng.gauss(stdDev: 5), 22, 84)),
      commercialPotential: SimMath.round1(SimMath.clamp(base + 3 + state.rng.gauss(stdDev: 5), 25, 86)),
      originality: SimMath.round1(SimMath.clamp(sourceType == 'original' ? base + 8 : base - 4, 25, 92)),
      budgetFeasibility: SimMath.round1(SimMath.clamp(68 + state.rng.gauss(stdDev: 6), 30, 92)),
      totalSpentM: fee,
      franchiseId: franchiseId,
      universeId: universeId,
      createdDay: state.calendar.dayIndex,
    );
    state.v61.scriptProjects.insert(0, sp);
    return SimResult.success(sp, 'Started screenplay "$clean" (Draft 1, Q ${sp.overallQuality.round()}).');
  }

  static SimResult<CreativeScriptProject> hireWriter(
    WorldState state,
    int scriptId,
    int writerId, {
    double feeM = 0.6,
  }) {
    final sp = scriptById(state, scriptId);
    if (sp == null || sp.status == 'greenlit') return const SimResult.failure('Script unavailable.');
    final writer = state.talentById(writerId);
    if (writer == null || writer.retired) return const SimResult.failure('Writer unavailable.');
    final comp = state.companyById(sp.ownerCompanyId);
    if (comp == null) return const SimResult.failure('Company missing.');
    final fee = SimMath.round2(SimMath.clamp(feeM, 0.2, 15.0));
    if (!comp.ledger.spend(TxCategory.development, fee,
        idempotencyKey: 'scr_w_${sp.id}_${writer.id}_${state.calendar.dayIndex}')) {
      return SimResult.failure('Hiring writer requires ${SimMath.formatMoney(fee)}.');
    }
    sp.writerId = writer.id;
    sp.totalSpentM = SimMath.round2(sp.totalSpentM + fee);
    return SimResult.success(sp, 'Appointed ${writer.name} to write "${sp.title}".');
  }

  /// Requests a revision draft with uncertain outcomes & strict diminishing
  /// returns (capped at `maxRevisions` to block click-spam exploits!).
  static SimResult<CreativeScriptProject> reviseScript(
    WorldState state,
    int scriptId, {
    String mode = 'polish',
    String newAgeRating = '',
    String newGenreId = '',
  }) {
    final sp = scriptById(state, scriptId);
    if (sp == null) return const SimResult.failure('Screenplay not found.');
    if (sp.status == 'greenlit' || sp.status == 'abandoned') {
      return const SimResult.failure('Screenplay is locked.');
    }
    if (sp.revisionsCount >= sp.maxRevisions) {
      return SimResult.failure('Revision cap reached (${sp.maxRevisions} drafts). Conduct a reading or greenlight.');
    }
    if (sp.revisionDaysLeft > 0) {
      return SimResult.failure('Revision already in progress (${sp.revisionDaysLeft}d left).');
    }
    final comp = state.companyById(sp.ownerCompanyId);
    if (comp == null) return const SimResult.failure('Company missing.');
    final cost = SimMath.round2(0.35 + sp.revisionsCount * 0.18);
    if (!state.sandboxMode && comp.cashM < cost) {
      return SimResult.failure('Draft revision requires ${SimMath.formatMoney(cost)}.');
    }
    if (!comp.ledger.spend(TxCategory.development, cost,
        idempotencyKey: 'scr_rev_${sp.id}_${sp.revisionsCount}_${state.calendar.dayIndex}')) {
      return const SimResult.failure('Could not fund draft revision.');
    }

    // Diminishing returns + genuine uncertainty (revisions can occasionally misfire!)
    final writer = sp.writerId > 0 ? state.talentById(sp.writerId) : null;
    final skillBonus = ((writer?.skill ?? 58.0) - 55.0) * 0.08;
    final decay = SimMath.powSafe(0.72, sp.revisionsCount.toDouble());
    final swing = (state.rng.rangeDouble(-2.5, 6.8) + skillBonus) * decay;
    final minor = state.rng.rangeDouble(-1.8, 3.2) * decay;

    switch (mode) {
      case 'ending':
        sp.storyStructure = SimMath.round1(SimMath.clamp(sp.storyStructure + swing, 15, 98));
        sp.emotionalDepth = SimMath.round1(SimMath.clamp(sp.emotionalDepth + swing * 0.7, 15, 98));
      case 'characters':
        sp.emotionalDepth = SimMath.round1(SimMath.clamp(sp.emotionalDepth + swing, 15, 98));
        sp.dialogueQuality = SimMath.round1(SimMath.clamp(sp.dialogueQuality + minor, 15, 98));
      case 'dialogue':
        sp.dialogueQuality = SimMath.round1(SimMath.clamp(sp.dialogueQuality + swing, 15, 98));
      case 'simplify_budget':
        sp.budgetFeasibility = SimMath.round1(SimMath.clamp(sp.budgetFeasibility + swing.abs() + 2.5 * decay, 20, 99));
        sp.commercialPotential = SimMath.round1(SimMath.clamp(sp.commercialPotential + minor * 0.6, 15, 98));
      case 'age_shift':
        if (newAgeRating.isNotEmpty) sp.ageRating = newAgeRating;
        sp.commercialPotential = SimMath.round1(SimMath.clamp(sp.commercialPotential + swing * 0.85, 15, 98));
      case 'genre_shift':
        if (newGenreId.isNotEmpty) sp.genreId = newGenreId;
        sp.originality = SimMath.round1(SimMath.clamp(sp.originality + swing * 0.9, 15, 98));
      default:
        sp.storyStructure = SimMath.round1(SimMath.clamp(sp.storyStructure + swing * 0.6, 15, 98));
        sp.dialogueQuality = SimMath.round1(SimMath.clamp(sp.dialogueQuality + swing * 0.6, 15, 98));
    }
    sp.revisionsCount++;
    sp.draftNumber++;
    sp.revisionDaysLeft = (10 + sp.revisionsCount * 2).clamp(7, 28);
    sp.totalSpentM = SimMath.round2(sp.totalSpentM + cost);
    sp.producerNotes = swing >= 0
        ? 'Draft ${sp.draftNumber} ($mode) strengthened the script (+${swing.toStringAsFixed(1)} delta).'
        : 'Draft ${sp.draftNumber} ($mode) introduced uneven pacing (${swing.toStringAsFixed(1)} delta).';
    return SimResult.success(sp, sp.producerNotes);
  }

  static SimResult<CreativeScriptProject> conductReading(WorldState state, int scriptId) {
    final sp = scriptById(state, scriptId);
    if (sp == null) return const SimResult.failure('Screenplay not found.');
    if (sp.readingDone) return const SimResult.failure('Table read already completed for this draft.');
    final comp = state.companyById(sp.ownerCompanyId);
    if (comp == null) return const SimResult.failure('Company missing.');
    const cost = 0.25;
    if (!comp.ledger.spend(TxCategory.development, cost, idempotencyKey: 'scr_read_${sp.id}')) {
      return const SimResult.failure('Table read requires \$0.25M.');
    }
    sp.readingDone = true;
    sp.totalSpentM = SimMath.round2(sp.totalSpentM + cost);
    sp.status = 'ready';
    final weakest = [
      ('story structure', sp.storyStructure),
      ('dialogue', sp.dialogueQuality),
      ('emotional depth', sp.emotionalDepth),
      ('commercial hook', sp.commercialPotential),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    sp.producerNotes = 'Table read complete (Q ${sp.overallQuality.round()}). Weakest area: ${weakest.first.$1} (${weakest.first.$2.round()}).';
    return SimResult.success(sp, sp.producerNotes);
  }

  static SimResult<MovieEntity> promoteToMovie(
    WorldState state, {
    required int scriptId,
    required MovieScale scale,
    required double budgetM,
    ReleaseStrategy releaseStrategy = ReleaseStrategy.theatricalExclusive,
    int theatricalWindowDays = 45,
    List<int> leadCastIds = const [],
  }) {
    final sp = scriptById(state, scriptId);
    if (sp == null) return const SimResult.failure('Screenplay not found.');
    if (sp.status == 'greenlit') return const SimResult.failure('Screenplay already greenlit.');
    if (sp.revisionDaysLeft > 0) return const SimResult.failure('Wait for active revision draft to finish.');
    final res = MovieSystem.greenlightMovie(
      state,
      companyId: sp.ownerCompanyId,
      spec: MovieCreationSpec(
        title: sp.title,
        genreId: sp.genreId,
        logline: sp.logline,
        ageRating: sp.ageRating,
        targetAudience: sp.targetAudience,
        scale: scale,
        budgetM: budgetM,
        scriptQuality: sp.overallQuality,
        franchiseId: sp.franchiseId,
        leadCastIds: leadCastIds,
        releaseStrategy: releaseStrategy,
        theatricalWindowDays: theatricalWindowDays,
      ),
    );
    if (res.ok && res.value != null) {
      sp.status = 'greenlit';
      sp.linkedMovieId = res.value!.id;
    }
    return res;
  }

  static void tickDaily(WorldState state) {
    for (final sp in state.v61.scriptProjects) {
      if (sp.revisionDaysLeft > 0) {
        sp.revisionDaysLeft--;
        if (sp.revisionDaysLeft == 0 && sp.status == 'developing') {
          sp.status = 'ready';
        }
      }
    }
  }

  // ── Characters & Casting ───────────────────────────────────────────────────

  static SimResult<StoryCharacter> createCharacter(
    WorldState state, {
    required String companyId,
    required String name,
    int franchiseId = 0,
    int universeId = 0,
    String ageRange = '25-35',
    String roleImportance = 'lead',
    String personality = 'determined',
    double requiredActing = 62.0,
    String genreSuitability = 'action',
    String continuityNotes = '',
  }) {
    final clean = name.trim();
    if (clean.length < 2) return const SimResult.failure('Enter a character name.');
    final ch = StoryCharacter(
      id: state.ids.next(),
      name: clean,
      ownerCompanyId: companyId,
      franchiseId: franchiseId,
      universeId: universeId,
      ageRange: ageRange,
      roleImportance: roleImportance,
      personality: personality,
      requiredActing: SimMath.clamp(requiredActing, 15, 99),
      genreSuitability: genreSuitability,
      continuityNotes: continuityNotes,
      visualSeed: state.ids.next() * 2654435761 & 0x7fffffff,
    );
    state.v61.characters.insert(0, ch);
    return SimResult.success(ch, 'Created character "$clean".');
  }

  static SimResult<CastingRecord> runAudition(
    WorldState state, {
    required int characterId,
    required int talentId,
    int projectMovieId = 0,
    int projectSeriesId = 0,
    int directorId = 0,
    String roleType = 'lead',
  }) {
    final ch = characterById(state, characterId);
    final t = state.talentById(talentId);
    if (ch == null || t == null) return const SimResult.failure('Character or talent not found.');
    if (t.retired) return SimResult.failure('${t.name} is retired.');
    final gap = (t.skill - ch.requiredActing).clamp(-35.0, 35.0);
    final dir = directorId > 0 ? state.talentById(directorId) : null;
    final dirFit = SimMath.round1(SimMath.clamp(58.0 + ((dir?.skill ?? 60.0) - 55.0) * 0.4 + state.rng.gauss(stdDev: 6), 20, 99));
    final audition = SimMath.round1(SimMath.clamp(62.0 + gap * 0.85 + state.rng.gauss(stdDev: 7.5), 18, 99));
    final chem = SimMath.round1(SimMath.clamp(55.0 + (audition + dirFit - 120.0) * 0.35 + state.rng.gauss(stdDev: 8), 20, 99));
    final rec = CastingRecord(
      id: state.ids.next(),
      characterId: characterId,
      talentId: talentId,
      projectMovieId: projectMovieId,
      projectSeriesId: projectSeriesId,
      roleType: roleType,
      auditionScore: audition,
      chemistryScore: chem,
      directorFit: dirFit,
      agreedFeeM: SimMath.round2(t.salaryM),
      status: 'tested',
    );
    state.v61.castingRecords.insert(0, rec);
    return SimResult.success(rec, 'Auditioned ${t.name} for ${ch.name}: ${audition.round()}/100 (chem ${chem.round()}).');
  }

  /// Signs a tested casting record directly to a movie or series production,
  /// charging upfront fee ONCE and guarding against conflicting exclusivity.
  static SimResult<CastingRecord> castTalent(
    WorldState state, {
    required int castingRecordId,
    bool isReplacement = false,
  }) {
    final rec = state.v61.castingRecords.where((r) => r.id == castingRecordId).firstOrNull;
    if (rec == null) return const SimResult.failure('Casting record not found.');
    if (rec.status == 'signed') return const SimResult.failure('Already signed.');
    final ch = characterById(state, rec.characterId);
    final t = state.talentById(rec.talentId);
    if (ch == null || t == null) return const SimResult.failure('Character or talent missing.');
    if (t.retired || t.injuryDaysLeft > 0 || !t.isAvailableOn(state.calendar.dayIndex)) {
      return SimResult.failure('${t.name} is unavailable.');
    }
    final comp = state.companyById(ch.ownerCompanyId);
    if (comp == null) return const SimResult.failure('Company missing.');
    final key = 'cast_${rec.id}_${rec.projectMovieId}_${rec.projectSeriesId}';
    if (!comp.ledger.spend(TxCategory.talentFee, rec.agreedFeeM, idempotencyKey: key)) {
      return SimResult.failure('Insufficient funds or already billed (${SimMath.formatMoney(rec.agreedFeeM)}).');
    }
    // Release prior actor on replacement casting cleanly.
    if (isReplacement && ch.actorTalentId > 0 && ch.actorTalentId != t.id) {
      for (final old in state.v61.castingRecords) {
        if (old.characterId == ch.id && old.status == 'signed') old.status = 'released';
      }
      rec.isReplacement = true;
    }
    rec.status = 'signed';
    ch.actorTalentId = t.id;
    t.bookedUntilDay = state.calendar.dayIndex + 90;
    t.bookedProjectTitle = ch.name;
    if (rec.projectMovieId > 0) {
      final m = state.movieById(rec.projectMovieId);
      if (m != null && !m.leadCastIds.contains(t.id) && !m.supportingCastIds.contains(t.id)) {
        if (rec.roleType == 'lead') {
          m.leadCastIds.add(t.id);
        } else {
          m.supportingCastIds.add(t.id);
        }
      }
    }
    return SimResult.success(rec, 'Cast ${t.name} as ${ch.name} (${SimMath.formatMoney(rec.agreedFeeM)}).');
  }

  /// Updates character popularity/loyalty/fatigue strictly from real release performance.
  static void updateCharacterFromReception(
    StoryCharacter ch, {
    required double audienceScore,
    required String marketId,
    double reachBoost = 1.0,
  }) {
    final prev = ch.appearancesCount;
    ch.avgReception = SimMath.round1((ch.avgReception * prev + audienceScore) / (prev + 1));
    ch.appearancesCount = prev + 1;
    final delta = (audienceScore - 58.0) * 0.25 * reachBoost;
    ch.popularity = SimMath.round1(SimMath.clamp(ch.popularity + delta, 5, 99));
    ch.fanLoyalty = SimMath.round1(SimMath.clamp(ch.fanLoyalty + delta * 0.75, 5, 99));
    ch.merchDemand = SimMath.round1(SimMath.clamp(ch.popularity * 0.65 + ch.fanLoyalty * 0.35 - ch.fatigue * 12, 0, 99));
    ch.fatigue = SimMath.round2(SimMath.clamp(ch.fatigue + 0.14, 0, 1.5));
    ch.regionalPopularity[marketId] = SimMath.round1(
      SimMath.clamp((ch.regionalPopularity[marketId] ?? ch.popularity * 0.7) + delta * 1.1, 5, 99),
    );
  }
}
