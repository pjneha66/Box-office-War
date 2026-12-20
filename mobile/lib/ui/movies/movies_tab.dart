/// Movies Business Desk:
/// - Slate: searchable/sortable poster catalog opening the Film Command Sheet
/// - Wizard: 8-stage visual Movie Creation Wizard with live `ProjectForecast`,
///   clash analyzer, draft profit-share isolation & zero silent auto-attach!
/// - Marketing: diminishing-returns campaign actions with awareness meters
/// - Box Office Wars: `boxoffice_glow.frag` hero, records, clickable verdicts
/// - Franchises: visual canon tree, continuity, ownership & 1-tap sequel launch
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../visuals/cinematic_art.dart';
import '../widgets/common_widgets.dart';
import '../v52_sheets.dart';
import '../v62/assistant_wizard_sheet.dart';
import 'movie_sheets.dart';

class MoviesTab extends StatefulWidget {
  const MoviesTab({super.key, required this.controller, this.initialSubTab = 0});
  final GameController controller;
  final int initialSubTab;

  @override
  State<MoviesTab> createState() => _MoviesTabState();
}

class _MoviesTabState extends State<MoviesTab> {
  late int _sub;
  int _wizStep = 0; // 0..7 (8-stage visual wizard!)
  String _slateSearch = '';
  String _slateSort = 'newest'; // newest, gross, profit, budget
  final _titleCtrl = TextEditingController(text: 'Midnight Signal');
  final _loglineCtrl = TextEditingController();
  String _genreId = 'thriller';
  String _subgenre = '';
  String _themeId = 'conspiracy';
  String _language = 'English';
  String _targetAudience = 'four_quadrant';
  String _storyStructure = 'three_act';
  String _productionMethod = 'practical_hybrid';
  OriginSourceType _source = OriginSourceType.originalStory;
  MovieScale _scale = MovieScale.mid;
  double _budget = 42;
  String _locationId = 'atlanta';
  String _cameraId = 'digital_4k';
  bool _insured = true;
  String _rating = 'PG-13';
  int _franchiseId = 0;
  int _scriptOpportunityId = 0;
  double _scriptQuality = 65;
  ReleaseStrategy _wizRelease = ReleaseStrategy.theatricalExclusive;
  int _wizWindowDays = 45;
  int _wizWeeksOut = 12;
  bool _wizPlf = false;
  final Set<String> _wizMarkets = {'us_ca', 'uk', 'europe', 'india', 'latam'};
  int _selectedMovieId = 0;
  final CrewSelection _crewSelection = CrewSelection();

  @override
  void initState() {
    super.initState();
    _sub = widget.initialSubTab;
    if (widget.controller.pendingWizardDirectOtt) {
      _wizRelease = ReleaseStrategy.directToOtt;
      _wizWindowDays = 0;
      widget.controller.pendingWizardDirectOtt = false;
    }
    if (widget.controller.pendingWizardGenre.isNotEmpty) {
      _genreId = widget.controller.pendingWizardGenre;
      _subgenre = ContentData.genre(_genreId).subgenres.first;
      widget.controller.pendingWizardGenre = '';
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final fid = widget.controller.focusMovieId;
      if (fid > 0 && mounted) {
        final m = widget.controller.state?.movieById(fid);
        widget.controller.setFocusMovie(0);
        if (m != null) {
          showMovieCommandSheet(context: context, controller: widget.controller, movie: m);
        }
      }
    });
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _loglineCtrl.dispose();
    super.dispose();
  }

  MovieCreationSpec _buildSpec(WorldState w) => MovieCreationSpec(
        title: _titleCtrl.text.trim(),
        genreId: _genreId,
        subgenre: _subgenre.isNotEmpty
            ? _subgenre
            : ContentData.genre(_genreId).subgenres.first,
        themeId: _themeId,
        logline: _loglineCtrl.text.trim(),
        language: _language,
        targetAudience: _targetAudience,
        storyStructure: _storyStructure,
        productionMethod: _productionMethod,
        originSource: _source,
        scriptQuality: _scriptQuality,
        scriptOpportunityId: _scriptOpportunityId,
        franchiseId: _franchiseId,
        scale: _scale,
        budgetM: _budget,
        locationId: _locationId,
        cameraFormatId: _cameraId,
        insured: _insured,
        ageRating: _rating,
        homeMarketId: w.primaryMarketId,
        crewIds: Map.of(_crewSelection.crewIds),
        leadCastIds: List.of(_crewSelection.leadCastIds),
        supportingCastIds: List.of(_crewSelection.supportingCastIds),
        releaseStrategy: _wizRelease,
        theatricalWindowDays: _wizWindowDays,
        plfEnabled: _wizPlf,
        targetMarkets: _wizMarkets.toList(),
      );

  @override
  Widget build(BuildContext context) {
    final w = widget.controller.state!;
    return Column(
      children: [
        const SizedBox(height: 6),
        SubTabRail(
          labels: const ['Slate', 'Wizard', 'Marketing', 'Box Office', 'Franchises'],
          selectedIndex: _sub,
          onSelected: (i) => setState(() => _sub = i),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: switch (_sub) {
            1 => _buildWizard(context, w),
            2 => _buildMarketing(context, w),
            3 => _buildBoxOffice(context, w),
            4 => _buildFranchises(context, w),
            _ => _buildSlate(context, w),
          },
        ),
      ],
    );
  }

  Widget _buildSlate(BuildContext context, WorldState w) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final q = _slateSearch.trim().toLowerCase();
    final mine = w.movies
        .where((m) =>
            m.ownerCompanyId == w.playerCompanyId &&
            (q.isEmpty || m.title.toLowerCase().contains(q) || m.genreId.contains(q)))
        .toList();
    mine.sort((a, b) => switch (_slateSort) {
          'gross' => b.worldwideGrossM.compareTo(a.worldwideGrossM),
          'profit' => b.netProfitM.compareTo(a.netProfitM),
          'budget' => b.budgetM.compareTo(a.budgetM),
          _ => b.id.compareTo(a.id),
        });

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search movies…',
                  prefixIcon: Icon(Icons.search, size: 18),
                ),
                onChanged: (v) => setState(() => _slateSearch = v),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 112,
              child: DropdownButtonFormField<String>(
                key: ValueKey('ssort_$_slateSort'),
                isExpanded: true,
                initialValue: _slateSort,
                decoration: const InputDecoration(labelText: 'Sort'),
                items: const [
                  DropdownMenuItem(value: 'newest', child: Text('Newest')),
                  DropdownMenuItem(value: 'gross', child: Text('Gross')),
                  DropdownMenuItem(value: 'profit', child: Text('Profit')),
                  DropdownMenuItem(value: 'budget', child: Text('Budget')),
                ],
                onChanged: (v) => setState(() => _slateSort = v ?? 'newest'),
              ),
            ),
            const SizedBox(width: 6),
            IconButton.outlined(
              tooltip: 'Movie Studio Assistant',
              icon: Icon(Icons.support_agent_rounded, color: c.gold),
              onPressed: () => showAssistantWizardSheet(
                context: context,
                controller: widget.controller,
                role: AssistantRole.movieStudio,
                entityKey: 'movie:${w.playerCompanyId}',
                entityLabel: w.playerCompany.name,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (mine.isEmpty)
          PanelCard(
            child: Column(
              children: [
                Text('No matching films on your slate.', style: t.bodyMedium),
                const SizedBox(height: 8),
                ActionButton(label: 'Launch 8-Stage Wizard', onPressed: () => setState(() => _sub = 1)),
              ],
            ),
          )
        else
          for (final m in mine) ...[
            PanelCard(
              onTap: () => showMovieCommandSheet(context: context, controller: widget.controller, movie: m),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MoviePosterCard(
                    title: m.title,
                    genreId: m.genreId,
                    seed: m.id,
                    badge: m.inTheaters ? 'LIVE' : m.phase.label,
                    rating: m.ageRating,
                    score: m.qualityOverall > 0 ? m.qualityOverall : null,
                    width: 68,
                    height: 98,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.title, style: t.titleMedium),
                        Text(
                          '${ContentData.genre(m.genreId).name} · ${m.scale.label} · ${m.phase.label}',
                          style: t.labelSmall?.copyWith(color: m.inTheaters ? c.good : c.accent),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          m.phase == ProductionPhase.released
                              ? 'WW ${SimMath.formatMoney(m.worldwideGrossM)} · Net ${SimMath.formatMoney(m.netProfitM)}'
                              : 'Budget ${SimMath.formatMoney(m.budgetM)} · Spent ${SimMath.formatMoney(m.spentM)}',
                          style: t.bodySmall,
                        ),
                        if (m.awardsWinsCount > 0)
                          Text('🏆 ${m.awardsWinsCount} award(s)', style: t.labelSmall?.copyWith(color: c.gold)),
                        const SizedBox(height: 4),
                        Text('Tap poster/card to manage production, festivals, Pay-1 & reports →', style: t.labelSmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }

  Widget _buildWizard(BuildContext context, WorldState w) {
    const steps = [
      'Concept & IP',
      'Screenplay',
      'Director & Cast',
      'Design',
      'Budget',
      'Distribution',
      'Forecast',
      'Greenlight',
    ];
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final spec = _buildSpec(w);
    final fc = MovieSystem.forecastMovie(w, spec);
    final sDef = ContentData.scaleDef(_scale);
    final releaseDay = w.calendar.nextFridayOnOrAfter(w.calendar.dayIndex + _wizWeeksOut * 7);
    final clashes = BoxOfficeSystem.analyzeReleaseClashes(
      w,
      releaseDay: releaseDay,
      targetMarkets: _wizMarkets.toList(),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        // Stage Stepper Header
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: steps.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (_, i) => ChoiceChip(
              label: Text('${i + 1}. ${steps[i]}', style: const TextStyle(fontSize: 11.5)),
              selected: _wizStep == i,
              onSelected: (_) => setState(() => _wizStep = i),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: (_wizStep + 1) / steps.length, minHeight: 4, color: c.gold, backgroundColor: c.surfaceAlt),
        const SizedBox(height: 10),

        PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('STAGE ${_wizStep + 1} OF 8 — ${steps[_wizStep].toUpperCase()}', style: t.labelMedium?.copyWith(color: c.gold)),
              const SizedBox(height: 10),
              ...switch (_wizStep) {
                0 => [
                    TextField(controller: _titleCtrl, decoration: const InputDecoration(labelText: 'Film Title')),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<OriginSourceType>(
                      key: ValueKey('src_$_source'),
                      isExpanded: true,
                      initialValue: _source,
                      decoration: const InputDecoration(labelText: 'Source / IP Type'),
                      items: [for (final s in OriginSourceType.values) DropdownMenuItem(value: s, child: Text(s.label, overflow: TextOverflow.ellipsis))],
                      onChanged: (v) => setState(() => _source = v ?? OriginSourceType.originalStory),
                    ),
                    if (w.franchises.any((f) => f.ownerCompanyId == w.playerCompanyId)) ...[
                      const SizedBox(height: 8),
                      DropdownButtonFormField<int>(
                        key: ValueKey('fr_$_franchiseId'),
                        isExpanded: true,
                        initialValue: _franchiseId,
                        decoration: const InputDecoration(labelText: 'Franchise / Shared Universe (Optional)'),
                        items: [
                          const DropdownMenuItem(value: 0, child: Text('Standalone Original')),
                          for (final f in w.franchises.where((f) => f.ownerCompanyId == w.playerCompanyId))
                            DropdownMenuItem(value: f.id, child: Text('${f.name} (Fanbase ${f.fanbaseScore.round()})', overflow: TextOverflow.ellipsis)),
                        ],
                        onChanged: (v) => setState(() => _franchiseId = v ?? 0),
                      ),
                    ],
                    const SizedBox(height: 12),
                    SectionHeader('Optioned & marketplace scripts', trailing: '${w.scriptMarket.length} available'),
                    for (final opp in w.scriptMarket) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${opp.title} (${opp.sourceType.label})', style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                                  Text('${ContentData.genre(opp.genreId).name} · ${opp.language} · Q${opp.scriptQuality.round()}', style: t.bodySmall),
                                ],
                              ),
                            ),
                            ActionButton(
                              label: opp.ownedByPlayer ? 'Use' : SimMath.formatMoney(opp.rightsCostM),
                              color: opp.ownedByPlayer ? c.good : c.accent,
                              onPressed: opp.ownedByPlayer
                                  ? () {
                                      final sd = ContentData.scaleDef(opp.scale);
                                      setState(() {
                                        _titleCtrl.text = opp.title;
                                        _genreId = opp.genreId;
                                        _subgenre = opp.subgenre;
                                        _themeId = opp.themeId.isNotEmpty ? opp.themeId : _themeId;
                                        _language = opp.language;
                                        _source = opp.sourceType;
                                        _scale = opp.scale;
                                        _budget = sd.defaultBudget.clamp(sd.minBudget, sd.maxBudget);
                                        _scriptQuality = opp.scriptQuality;
                                        _scriptOpportunityId = opp.id;
                                        _wizStep = 1;
                                      });
                                      showFeedback(context, 'Loaded "${opp.title}" into Stage 2.');
                                    }
                                  : () {
                                      final r = widget.controller.perform((st) => MovieSystem.optionScript(st, opp.id));
                                      showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                                    },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                1 => [
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey('gen_$_genreId'),
                            isExpanded: true,
                            initialValue: _genreId,
                            decoration: const InputDecoration(labelText: 'Genre'),
                            items: [for (final g in ContentData.genres) DropdownMenuItem(value: g.id, child: Text(g.name, overflow: TextOverflow.ellipsis))],
                            onChanged: (v) => setState(() {
                              _genreId = v ?? 'drama';
                              _subgenre = ContentData.genre(_genreId).subgenres.first;
                            }),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey('sg_${_genreId}_$_subgenre'),
                            isExpanded: true,
                            initialValue: ContentData.genre(_genreId).subgenres.contains(_subgenre)
                                ? _subgenre
                                : ContentData.genre(_genreId).subgenres.first,
                            decoration: const InputDecoration(labelText: 'Subgenre'),
                            items: [for (final sg in ContentData.genre(_genreId).subgenres) DropdownMenuItem(value: sg, child: Text(sg, overflow: TextOverflow.ellipsis))],
                            onChanged: (v) => setState(() => _subgenre = v ?? ''),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      key: ValueKey('th_$_themeId'),
                      isExpanded: true,
                      initialValue: _themeId,
                      decoration: const InputDecoration(labelText: 'Theme'),
                      items: [for (final th in ContentData.themes) DropdownMenuItem(value: th.id, child: Text(th.name, overflow: TextOverflow.ellipsis))],
                      onChanged: (v) => setState(() => _themeId = v ?? 'conspiracy'),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey('lang_$_language'),
                            isExpanded: true,
                            initialValue: _language,
                            decoration: const InputDecoration(labelText: 'Language'),
                            items: [
                              for (final l in const ['English', 'Hindi', 'Tamil', 'Telugu', 'Malayalam', 'Kannada', 'Marathi', 'Bengali', 'Punjabi', 'Korean', 'Japanese', 'Spanish', 'French', 'Mandarin'])
                                DropdownMenuItem(value: l, child: Text(l)),
                            ],
                            onChanged: (v) => setState(() => _language = v ?? 'English'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey('rat_$_rating'),
                            isExpanded: true,
                            initialValue: _rating,
                            decoration: const InputDecoration(labelText: 'Age Rating'),
                            items: [for (final r in ContentData.ageRatings) DropdownMenuItem(value: r, child: Text(r))],
                            onChanged: (v) => setState(() => _rating = v ?? 'PG-13'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey('aud_$_targetAudience'),
                            isExpanded: true,
                            initialValue: _targetAudience,
                            decoration: const InputDecoration(labelText: 'Audience'),
                            items: const [
                              DropdownMenuItem(value: 'four_quadrant', child: Text('Four-Quadrant')),
                              DropdownMenuItem(value: 'young_adult', child: Text('Young Adult')),
                              DropdownMenuItem(value: 'family', child: Text('Family')),
                              DropdownMenuItem(value: 'adult_prestige', child: Text('Adult Prestige')),
                              DropdownMenuItem(value: 'regional', child: Text('Regional Mass')),
                            ],
                            onChanged: (v) => setState(() => _targetAudience = v ?? 'four_quadrant'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey('str_$_storyStructure'),
                            isExpanded: true,
                            initialValue: _storyStructure,
                            decoration: const InputDecoration(labelText: 'Structure'),
                            items: const [
                              DropdownMenuItem(value: 'three_act', child: Text('Three-Act')),
                              DropdownMenuItem(value: 'ensemble', child: Text('Ensemble')),
                              DropdownMenuItem(value: 'nonlinear', child: Text('Nonlinear')),
                              DropdownMenuItem(value: 'anthology', child: Text('Anthology')),
                            ],
                            onChanged: (v) => setState(() => _storyStructure = v ?? 'three_act'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(controller: _loglineCtrl, decoration: const InputDecoration(labelText: 'Custom Logline (optional)')),
                  ],
                2 => [
                    Text(
                      'No silent auto-casting! Attach your own director, stars & crew (house staff cover any unassigned role).',
                      style: t.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    ActionButton(
                      label: 'Open Portrait Roster (${_crewSelection.totalCount} attached)',
                      icon: Icons.groups_rounded,
                      color: c.ottAccent,
                      onPressed: () => showCrewPickerSheet(
                        context: context,
                        world: w,
                        selection: _crewSelection,
                        onChanged: () => setState(() {}),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_crewSelection.leadCastIds.isNotEmpty) ...[
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          for (final id in _crewSelection.leadCastIds)
                            Builder(builder: (_) {
                              final tal = w.talentById(id);
                              if (tal == null) return const SizedBox.shrink();
                              return Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CelebrityPortrait(name: tal.name, id: tal.id, age: tal.age, starPower: tal.starPower, size: 32),
                                  const SizedBox(width: 6),
                                  Text(tal.name, style: t.bodySmall),
                                ],
                              );
                            }),
                        ],
                      ),
                    ],
                  ],
                3 => [
                    DropdownButtonFormField<String>(
                      key: ValueKey('loc_$_locationId'),
                      isExpanded: true,
                      initialValue: _locationId,
                      decoration: const InputDecoration(labelText: 'Filming Location & Tax Rebate'),
                      items: [for (final l in ContentData.locations) DropdownMenuItem(value: l.id, child: Text('${l.name} (${(l.taxRebateRate * 100).round()}% rebate)', overflow: TextOverflow.ellipsis))],
                      onChanged: (v) => setState(() => _locationId = v ?? 'atlanta'),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      key: ValueKey('cam_$_cameraId'),
                      isExpanded: true,
                      initialValue: _cameraId,
                      decoration: const InputDecoration(labelText: 'Camera Format'),
                      items: [for (final cm in ContentData.cameraFormats) DropdownMenuItem(value: cm.id, child: Text('${cm.name} (+${SimMath.formatMoney(cm.costM)})', overflow: TextOverflow.ellipsis))],
                      onChanged: (v) => setState(() => _cameraId = v ?? 'digital_4k'),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      key: ValueKey('pm_$_productionMethod'),
                      isExpanded: true,
                      initialValue: _productionMethod,
                      decoration: const InputDecoration(labelText: 'Production Method'),
                      items: const [
                        DropdownMenuItem(value: 'practical_hybrid', child: Text('Practical Hybrid')),
                        DropdownMenuItem(value: 'practical', child: Text('Practical (+Action/Drama)')),
                        DropdownMenuItem(value: 'cgi_heavy', child: Text('CGI Heavy')),
                        DropdownMenuItem(value: 'virtual_stage', child: Text('Virtual LED Stage (+Sci-Fi/Fantasy)')),
                      ],
                      onChanged: (v) => setState(() => _productionMethod = v ?? 'practical_hybrid'),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Production Insurance (2.2% of budget)'),
                      subtitle: const Text('Covers 55% of unexpected shooting overruns'),
                      value: _insured,
                      onChanged: (v) => setState(() => _insured = v),
                    ),
                  ],
                4 => [
                    DropdownButtonFormField<MovieScale>(
                      key: ValueKey('sc_$_scale'),
                      isExpanded: true,
                      initialValue: _scale,
                      decoration: const InputDecoration(labelText: 'Production Scale'),
                      items: [for (final s in MovieScale.values) DropdownMenuItem(value: s, child: Text(s.label))],
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() {
                          _scale = v;
                          _budget = ContentData.scaleDef(v).defaultBudget;
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    Text('Production Budget: ${SimMath.formatMoney(_budget)}', style: t.titleMedium),
                    Slider(
                      min: sDef.minBudget,
                      max: sDef.maxBudget,
                      value: _budget.clamp(sDef.minBudget, sDef.maxBudget),
                      onChanged: (v) => setState(() => _budget = SimMath.round1(v)),
                    ),
                    Text('Upfront needed today: ${SimMath.formatMoney(fc.upfrontCashNeededM)} · Cash on hand: ${SimMath.formatMoney(fc.availableCashM)}', style: t.bodySmall),
                    Text('Existing slate commitments: ${SimMath.formatMoney(fc.existingCommitmentsM)}', style: t.bodySmall),
                  ],
                5 => [
                    DropdownButtonFormField<ReleaseStrategy>(
                      key: ValueKey('wrs_$_wizRelease'),
                      isExpanded: true,
                      initialValue: _wizRelease,
                      decoration: const InputDecoration(labelText: 'Planned Release Strategy'),
                      items: [for (final r in ReleaseStrategy.values) DropdownMenuItem(value: r, child: Text(r.label, overflow: TextOverflow.ellipsis))],
                      onChanged: (v) => setState(() => _wizRelease = v ?? ReleaseStrategy.theatricalExclusive),
                    ),
                    const SizedBox(height: 8),
                    Text('Window: $_wizWindowDays days · Target Friday: ${w.calendar.resolve(releaseDay).shortLabel}', style: t.bodySmall),
                    Slider(min: 0, max: 120, divisions: 12, value: _wizWindowDays.toDouble(), onChanged: (v) => setState(() => _wizWindowDays = v.round())),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('IMAX / PLF Format'),
                      value: _wizPlf,
                      onChanged: (v) => setState(() => _wizPlf = v),
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final mkt in MarketsData.markets)
                          FilterChip(
                            label: Text(mkt.shortName),
                            selected: _wizMarkets.contains(mkt.id),
                            onSelected: (sel) => setState(() {
                              if (sel) {
                                _wizMarkets.add(mkt.id);
                              } else if (_wizMarkets.length > 1) {
                                _wizMarkets.remove(mkt.id);
                              }
                            }),
                          ),
                      ],
                    ),
                    if (clashes.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text('Clash check: ${clashes.length} nearby release(s) around ${w.calendar.resolve(releaseDay).shortLabel}.', style: t.labelSmall?.copyWith(color: c.warn)),
                    ],
                  ],
                6 => [
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      children: [
                        StatChip(label: 'Quality Est.', value: '${fc.qualityLow.round()}–${fc.qualityHigh.round()}'),
                        StatChip(label: 'Break-Even WW', value: SimMath.formatMoney(fc.breakevenWorldwideM)),
                        StatChip(label: 'Total Cost', value: SimMath.formatMoney(fc.totalProjectCostM)),
                        StatChip(label: 'Rev Low / Mid / High', value: '${SimMath.formatMoney(fc.revenueLowM)} / ${SimMath.formatMoney(fc.revenueMidM)} / ${SimMath.formatMoney(fc.revenueHighM)}'),
                        StatChip(label: 'Worst-Case', value: SimMath.formatMoney(fc.worstCaseProfitM)),
                        StatChip(label: 'Financing Need', value: SimMath.formatMoney(fc.financingNeededM)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(fc.opportunityCostNote, style: t.bodySmall?.copyWith(color: c.gold)),
                    const SizedBox(height: 8),
                    const SectionHeader('Audience quadrant mix'),
                    InteractiveBarChart(
                      values: fc.quadrantShares.values.map((v) => v * 100).toList(),
                      labels: fc.quadrantShares.keys.toList(),
                      color: c.ottAccent,
                      unitSuffix: '%',
                      height: 108,
                    ),
                    const SizedBox(height: 8),
                    const SectionHeader('Risks & trade-offs'),
                    for (final rk in fc.risks) Text('⚠ $rk', style: t.bodySmall?.copyWith(color: c.warn)),
                    for (final td in fc.tradeoffs) Text('• $td', style: t.bodySmall),
                  ],
                _ => [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MoviePosterCard(
                          title: _titleCtrl.text.trim().isEmpty ? 'Untitled' : _titleCtrl.text.trim(),
                          genreId: _genreId,
                          rating: _rating,
                          badge: _scale.label,
                          subtitle: _language,
                          width: 104,
                          height: 152,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_titleCtrl.text.trim(), style: t.headlineSmall),
                              Text('${ContentData.genre(_genreId).name} · ${_scale.label}', style: t.bodySmall?.copyWith(color: c.gold)),
                              const SizedBox(height: 4),
                              Text('Upfront today: ${SimMath.formatMoney(fc.upfrontCashNeededM)}', style: t.bodySmall),
                              Text('Break-Even WW: ${SimMath.formatMoney(fc.breakevenWorldwideM)}', style: t.bodySmall),
                              Text('Cast/Crew: ${_crewSelection.totalCount} attached', style: t.bodySmall),
                              Text('Markets: ${_wizMarkets.length} · ${_wizRelease.label}', style: t.bodySmall),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ActionButton(
                        label: 'Greenlight Picture (${SimMath.formatMoney(fc.upfrontCashNeededM)} upfront)',
                        icon: Icons.check_circle_rounded,
                        color: c.good,
                        onPressed: () {
                          final res = widget.controller.perform((st) => MovieSystem.greenlightMovie(
                                st,
                                companyId: st.playerCompanyId,
                                spec: spec,
                              ));
                          showFeedback(context, res.ok ? res.message : res.error, error: !res.ok);
                          if (res.ok) {
                            setState(() {
                              _titleCtrl.clear();
                              _loglineCtrl.clear();
                              _crewSelection.clear();
                              _franchiseId = 0;
                              _scriptOpportunityId = 0;
                              _scriptQuality = 65;
                              _wizStep = 0;
                              _sub = 0;
                            });
                          }
                        },
                      ),
                    ),
                  ],
              },
              const SizedBox(height: 14),
              Row(
                children: [
                  if (_wizStep > 0)
                    Expanded(
                      child: ActionButton(
                        label: 'Back',
                        outlined: true,
                        onPressed: () => setState(() => _wizStep--),
                      ),
                    ),
                  if (_wizStep > 0 && _wizStep < 7) const SizedBox(width: 8),
                  if (_wizStep < 7)
                    Expanded(
                      child: ActionButton(
                        label: 'Next: ${steps[_wizStep + 1]}',
                        onPressed: () => setState(() => _wizStep++),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMarketing(BuildContext context, WorldState w) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final candidates = w.movies
        .where((m) => m.ownerCompanyId == w.playerCompanyId && m.phase != ProductionPhase.cancelled)
        .toList();
    if (candidates.isEmpty) {
      return const Center(child: Text('Greenlight a movie first to run marketing campaigns.'));
    }
    final selected = candidates.firstWhere((m) => m.id == _selectedMovieId, orElse: () => candidates.first);

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        DropdownButtonFormField<int>(
          key: ValueKey('mkt_mov_${selected.id}'),
          isExpanded: true,
          initialValue: selected.id,
          decoration: const InputDecoration(labelText: 'Select Film'),
          items: [for (final m in candidates) DropdownMenuItem(value: m.id, child: Text('${m.title} (${m.phase.label})', overflow: TextOverflow.ellipsis))],
          onChanged: (v) => setState(() => _selectedMovieId = v ?? selected.id),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: ActionButton(
                label: 'Campaign Builder & 18 Stages',
                icon: Icons.campaign_rounded,
                color: c.gold,
                onPressed: () => showMovieCampaignBuilderSheet(
                  context: context,
                  controller: widget.controller,
                  movie: selected,
                ),
              ),
            ),
            if (w.releaseResults.any((r) => r.isMovie && r.entityId == selected.id)) ...[
              const SizedBox(width: 8),
              ActionButton(
                label: 'Release Report',
                outlined: true,
                color: c.accent,
                onPressed: () => showReleaseDayResultSheet(
                  context: context,
                  result: w.releaseResults.firstWhere((r) => r.isMovie && r.entityId == selected.id),
                  reducedMotion: widget.controller.reducedMotion,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        PanelCard(
          child: Row(
            children: [
              MoviePosterCard(title: selected.title, genreId: selected.genreId, seed: selected.id, width: 64, height: 92),
              const SizedBox(width: 12),
              Expanded(
                child: Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    StatChip(label: 'Awareness', value: '${(selected.marketing.awareness * 100).round()}%'),
                    StatChip(label: 'Interest', value: '${(selected.marketing.interest * 100).round()}%'),
                    StatChip(label: 'Reach', value: '${(selected.marketing.reach * 100).round()}%'),
                    StatChip(label: 'Sentiment', value: '${(selected.marketing.sentiment * 100).round()}%'),
                    StatChip(label: 'Spend', value: SimMath.formatMoney(selected.marketing.spendM)),
                    if (selected.marketing.advanceBookingsM > 0)
                      StatChip(label: 'Adv. Bookings', value: SimMath.formatMoney(selected.marketing.advanceBookingsM)),
                    if (selected.marketing.trailerPerformance > 0)
                      StatChip(label: 'Trailer Score', value: '${selected.marketing.trailerPerformance.round()}'),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        for (final act in ContentData.marketingActions) ...[
          Builder(builder: (_) {
            final uses = selected.marketing.actionCounts[act.id] ?? 0;
            final maxed = uses >= act.maxUses;
            final estCost = MarketingSystem.costForAction(selected, act);
            final mult = SimMath.powSafe(0.68, uses);
            return Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: PanelCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${act.name} ($uses/${act.maxUses})', style: t.titleMedium),
                          Text(
                            'Aware +${(act.awarenessGain * mult * 100).round()}% · Reach +${(act.reachGain * mult * 100).round()}% · Interest +${(act.interestGain * mult * 100).round()}%',
                            style: t.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    ActionButton(
                      label: maxed ? 'Max' : SimMath.formatMoney(estCost),
                      color: maxed ? c.muted : c.accent,
                      onPressed: maxed
                          ? null
                          : () {
                              final r = widget.controller.perform((st) => MarketingSystem.runCampaignAction(st, movieId: selected.id, actionId: act.id));
                              showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                            },
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildBoxOffice(BuildContext context, WorldState w) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final released = w.movies.where((m) => m.ownerCompanyId == w.playerCompanyId && m.phase == ProductionPhase.released).toList()
      ..sort((a, b) => b.actualReleaseDay.compareTo(a.actualReleaseDay));
    final rec = w.records;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [c.accent.withValues(alpha: 0.22), c.surface],
            ),
            border: Border.all(color: c.accent.withValues(alpha: 0.40), width: 0.8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('BOX OFFICE WARS · ALL-TIME RECORDS', style: t.labelSmall?.copyWith(color: c.gold)),
              const SizedBox(height: 6),
              Text(
                rec.biggestOpeningWeekendM > 0
                    ? 'OW Record: ${rec.biggestOpeningWeekendTitle} (${SimMath.formatMoney(rec.biggestOpeningWeekendM)})'
                    : 'Advance releases to establish opening records!',
                style: t.titleMedium,
              ),
              if (rec.highestWorldwideM > 0)
                Text('WW Record: ${rec.highestWorldwideTitle} (${SimMath.formatMoney(rec.highestWorldwideM)})', style: t.bodySmall),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (released.isEmpty)
          const PanelCard(child: Text('No released films yet. Wrap and date a picture to enter Box Office Wars!'))
        else
          for (final m in released) ...[
            Builder(builder: (_) {
              final v = ProgressionSystem.computeReleaseVerdict(w, m);
              final vColor = switch (v.label) {
                'BLOCKBUSTER' => c.gold,
                'HIT' => c.good,
                'PROFITABLE' => c.ottAccent,
                'UNDERPERFORMER' => c.warn,
                _ => c.bad,
              };
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: PanelCard(
                  borderColor: vColor.withValues(alpha: 0.55),
                  onTap: () => showBoxOfficeReportSheet(context: context, world: w, movie: m),
                  child: Row(
                    children: [
                      MoviePosterCard(title: m.title, genreId: m.genreId, seed: m.id, badge: v.label, score: m.qualityOverall, width: 62, height: 88),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.title, style: t.titleMedium),
                            Text('WW ${SimMath.formatMoney(m.worldwideGrossM)} · Net ${SimMath.formatMoney(m.netProfitM)} (${v.roiPct.round()}% ROI)', style: t.bodySmall?.copyWith(color: vColor)),
                            Text('OW ${SimMath.formatMoney(m.openingWeekendGrossM)} · Drop ${m.lastWeekendDropPct.round()}% · ${m.inTheaters ? '${m.totalActiveScreens} screens' : 'Closed'}', style: t.labelSmall),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
              );
            }),
          ],
      ],
    );
  }

  Widget _buildFranchises(BuildContext context, WorldState w) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final list = w.franchises.where((f) => f.ownerCompanyId == w.playerCompanyId).toList();
    if (list.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Score a breakout theatrical hit (\$140M+ WW) to launch a franchise & shared universe!'),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        for (final f in list) ...[
          PanelCard(
            borderColor: c.gold.withValues(alpha: 0.45),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: FranchiseEmblem(
                        name: f.name,
                        genreId: f.primaryGenreId,
                        seed: f.visualSeed != 0 ? f.visualSeed : f.id,
                        rebootIndex: f.rebootStyleIndex,
                        entriesCount: f.entriesCount,
                      ),
                    ),
                    if (f.isSharedUniverse)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: c.gold.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(6)),
                        child: Text('UNIVERSE', style: t.labelSmall?.copyWith(color: c.gold)),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    StatChip(label: 'Entries', value: '${f.entriesCount}'),
                    StatChip(label: 'Fanbase', value: '${f.fanbaseScore.round()}'),
                    StatChip(label: 'Continuity', value: '${f.continuityScore.round()}'),
                    StatChip(label: 'Fatigue', value: '${(f.fatigue * 100).round()}%'),
                    StatChip(label: 'Total Gross', value: SimMath.formatMoney(f.totalGrossM)),
                    StatChip(label: 'IP Value', value: SimMath.formatMoney(f.commercialValueM)),
                  ],
                ),
                const SizedBox(height: 8),
                if (f.canonContentIds.isNotEmpty) ...[
                  Text('CANON TREE', style: t.labelSmall?.copyWith(color: c.accent)),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 96,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final cid in f.canonContentIds)
                          Builder(builder: (_) {
                            final m = w.movieById(cid);
                            if (m == null) return const SizedBox.shrink();
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: MoviePosterCard(
                                title: m.title,
                                genreId: m.genreId,
                                seed: m.id,
                                width: 64,
                                height: 92,
                                onTap: () => showMovieCommandSheet(context: context, controller: widget.controller, movie: m),
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                ActionButton(
                  label: 'Launch Sequel / Spin-Off',
                  outlined: true,
                  color: c.gold,
                  onPressed: () {
                    setState(() {
                      _franchiseId = f.id;
                      _genreId = f.primaryGenreId;
                      _source = OriginSourceType.sequel;
                      _titleCtrl.text = '${f.name} II';
                      _wizStep = 0;
                      _sub = 1;
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
