/// Tab 2: Movies — Development (original/script/IP/sequel), Production
/// (crew/location/camera/overruns/post), 12 Marketing actions, Release strategy
/// & Calendar, Box Office capacity metrics, Pay-1 waterfall, and Franchises.
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'movie_sheets.dart';

class MoviesTab extends StatefulWidget {
  const MoviesTab({super.key, required this.controller});
  final GameController controller;

  @override
  State<MoviesTab> createState() => _MoviesTabState();
}

class _MoviesTabState extends State<MoviesTab> {
  int _sub = 0; // 0=Slate, 1=Develop, 2=Marketing, 3=Box Office, 4=Franchises
  final _titleCtrl = TextEditingController(text: 'Midnight Signal');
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
  int _selectedMovieId = 0;
  final CrewSelection _crewSelection = CrewSelection();

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.controller.state!;
    return Column(
      children: [
        const SizedBox(height: 6),
        SubTabRail(
          labels: const ['Slate', 'Develop', 'Marketing', 'Box Office', 'Franchises'],
          selectedIndex: _sub,
          onSelected: (i) => setState(() => _sub = i),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: switch (_sub) {
            1 => _buildDevelop(context, w),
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
    final mine = w.movies.where((m) => m.ownerCompanyId == w.playerCompanyId).toList().reversed.toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        if (mine.isEmpty)
          PanelCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your slate is empty.', style: t.titleMedium),
                const SizedBox(height: 4),
                Text('Create an original story or option a screenplay under Develop.', style: t.bodySmall),
                const SizedBox(height: 10),
                ActionButton(label: 'Open Development', onPressed: () => setState(() => _sub = 1)),
              ],
            ),
          )
        else
          for (final m in mine) ...[
            PanelCard(
              onTap: () => showBoxOfficeReportSheet(context: context, movie: m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(m.title, style: t.titleMedium)),
                      Text(m.phase.label.toUpperCase(), style: t.labelSmall?.copyWith(color: c.accent)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${ContentData.genre(m.genreId).name} · ${m.scale.label} · Budget ${SimMath.formatMoney(m.budgetM)} · Q ${m.qualityOverall > 0 ? m.qualityOverall.round() : m.scriptQuality.round()}',
                    style: t.bodySmall,
                  ),
                  if (m.phase == ProductionPhase.postProduction || m.phase == ProductionPhase.ready) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ActionButton(
                          label: 'Post & Cuts',
                          outlined: true,
                          onPressed: () => showPostProductionSheet(
                            context: context,
                            controller: widget.controller,
                            movie: m,
                          ),
                        ),
                        if (!m.postProduction.testScreened)
                          ActionButton(
                            label: 'Test Screen (\$0.85M)',
                            outlined: true,
                            onPressed: () {
                              final r = widget.controller.perform((st) => MovieSystem.runTestScreening(st, m.id));
                              showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                            },
                          ),
                        if (m.phase == ProductionPhase.ready && !m.reshootDone)
                          ActionButton(
                            label: 'Reshoots',
                            outlined: true,
                            color: c.warn,
                            onPressed: () {
                              final r = widget.controller.perform((st) => MovieSystem.orderReshoots(st, m.id));
                              showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                            },
                          ),
                        if (m.phase == ProductionPhase.ready)
                          ActionButton(
                            label: 'Schedule Release',
                            onPressed: () => showReleaseNegotiatorSheet(
                              context: context,
                              controller: widget.controller,
                              world: w,
                              movie: m,
                            ),
                          ),
                      ],
                    ),
                  ],
                  if (m.phase == ProductionPhase.released) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ActionButton(
                          label: 'Full Report',
                          outlined: true,
                          onPressed: () => showBoxOfficeReportSheet(context: context, movie: m),
                        ),
                        if (!m.awardsCampaignActive)
                          ActionButton(
                            label: 'FYC Awards (\$4M)',
                            outlined: true,
                            color: c.gold,
                            onPressed: () {
                              final r = widget.controller.perform((st) => TalentAwardsEventsSystem.launchAwardsCampaign(st, m.id, 4.0));
                              showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                            },
                          ),
                        ActionButton(
                          label: 'Submit Festival',
                          outlined: true,
                          color: c.ottAccent,
                          onPressed: () {
                            final r = widget.controller.perform((st) => TalentAwardsEventsSystem.submitToFestival(st, movieId: m.id, festivalId: WorldSeedData.festivals.first.id));
                            showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                          },
                        ),
                      ],
                    ),
                  ],
                  if (m.phase == ProductionPhase.released && !m.inTheaters && !m.pay1Paid) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ActionButton(
                          label: 'Sell Pay-1 Rights',
                          outlined: true,
                          color: c.gold,
                          onPressed: () {
                            final r = widget.controller.perform((st) => WindowsSynergySystem.sellPay1Rights(st, movieId: m.id));
                            showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                          },
                        ),
                        if (w.playerPrimaryPlatform != null)
                          ActionButton(
                            label: 'Keep Exclusive on ${w.playerPrimaryPlatform!.name}',
                            color: c.ottAccent,
                            onPressed: () {
                              final r = widget.controller.perform((st) => WindowsSynergySystem.retainMovieOnOwnStreamer(
                                    st,
                                    movieId: m.id,
                                    platformId: w.playerPrimaryPlatform!.id,
                                  ));
                              showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                            },
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }

  Widget _buildDevelop(BuildContext context, WorldState w) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final sDef = ContentData.scaleDef(_scale);
    final dirs = w.talent.where((x) => !x.retired && x.role == TalentRole.director).take(6).toList();
    final leads = w.talent.where((x) => !x.retired && x.role == TalentRole.leadActor).take(6).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader('Greenlight original feature'),
              TextField(controller: _titleCtrl, decoration: const InputDecoration(labelText: 'Title')),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: _genreId,
                      decoration: const InputDecoration(labelText: 'Genre'),
                      items: [for (final g in ContentData.genres) DropdownMenuItem(value: g.id, child: Text(g.name, overflow: TextOverflow.ellipsis))],
                      onChanged: (v) => setState(() {
                        _genreId = v ?? 'drama';
                        final subs = ContentData.genre(_genreId).subgenres;
                        if (!subs.contains(_subgenre)) _subgenre = subs.first;
                      }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<MovieScale>(
                      isExpanded: true,
                      value: _scale,
                      decoration: const InputDecoration(labelText: 'Scale'),
                      items: [for (final s in MovieScale.values) DropdownMenuItem(value: s, child: Text(s.label, overflow: TextOverflow.ellipsis))],
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() {
                          _scale = v;
                          _budget = ContentData.scaleDef(v).defaultBudget;
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('Production Budget: ${SimMath.formatMoney(_budget)}', style: t.bodySmall),
              Slider(
                min: sDef.minBudget,
                max: sDef.maxBudget,
                value: _budget.clamp(sDef.minBudget, sDef.maxBudget),
                onChanged: (v) => setState(() => _budget = SimMath.round1(v)),
              ),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: _locationId,
                      decoration: const InputDecoration(labelText: 'Filming Location'),
                      items: [for (final l in ContentData.locations) DropdownMenuItem(value: l.id, child: Text('${l.name} (${(l.taxRebateRate * 100).round()}%)', overflow: TextOverflow.ellipsis))],
                      onChanged: (v) => setState(() => _locationId = v ?? 'atlanta'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: _rating,
                      decoration: const InputDecoration(labelText: 'Rating'),
                      items: [for (final r in ContentData.ageRatings) DropdownMenuItem(value: r, child: Text(r))],
                      onChanged: (v) => setState(() => _rating = v ?? 'PG-13'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _cameraId,
                decoration: const InputDecoration(labelText: 'Camera Format'),
                items: [for (final cf in ContentData.cameraFormats) DropdownMenuItem(value: cf.id, child: Text('${cf.name} (+${SimMath.formatMoney(cf.costM)})'))],
                onChanged: (v) => setState(() => _cameraId = v ?? 'digital_4k'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<OriginSourceType>(
                      value: _source,
                      decoration: const InputDecoration(labelText: 'Source'),
                      items: [for (final s in OriginSourceType.values) DropdownMenuItem(value: s, child: Text(s.label))],
                      onChanged: (v) => setState(() => _source = v ?? OriginSourceType.originalStory),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _language,
                      decoration: const InputDecoration(labelText: 'Language'),
                      items: const [
                        DropdownMenuItem(value: 'English', child: Text('English')),
                        DropdownMenuItem(value: 'Hindi', child: Text('Hindi')),
                        DropdownMenuItem(value: 'Marathi', child: Text('Marathi')),
                        DropdownMenuItem(value: 'Tamil', child: Text('Tamil')),
                        DropdownMenuItem(value: 'Telugu', child: Text('Telugu')),
                        DropdownMenuItem(value: 'Malayalam', child: Text('Malayalam')),
                        DropdownMenuItem(value: 'Kannada', child: Text('Kannada')),
                        DropdownMenuItem(value: 'Korean', child: Text('Korean')),
                        DropdownMenuItem(value: 'Japanese', child: Text('Japanese')),
                        DropdownMenuItem(value: 'Spanish', child: Text('Spanish')),
                      ],
                      onChanged: (v) => setState(() => _language = v ?? 'English'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _themeId,
                decoration: const InputDecoration(labelText: 'Story Theme'),
                items: [for (final th in ContentData.themes) DropdownMenuItem(value: th.id, child: Text(th.name))],
                onChanged: (v) => setState(() => _themeId = v ?? 'conspiracy'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: ContentData.genre(_genreId).subgenres.contains(_subgenre)
                          ? _subgenre
                          : ContentData.genre(_genreId).subgenres.first,
                      decoration: const InputDecoration(labelText: 'Subgenre'),
                      items: [
                        for (final sg in ContentData.genre(_genreId).subgenres)
                          DropdownMenuItem(value: sg, child: Text(sg, overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (v) => setState(() => _subgenre = v ?? ''),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: _productionMethod,
                      decoration: const InputDecoration(labelText: 'Production Method'),
                      items: const [
                        DropdownMenuItem(value: 'practical_hybrid', child: Text('Practical Hybrid', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'practical', child: Text('Practical (+Action/Drama)', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'cgi_heavy', child: Text('CGI Heavy', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'virtual_stage', child: Text('Virtual LED Stage', overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (v) => setState(() => _productionMethod = v ?? 'practical_hybrid'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: _targetAudience,
                      decoration: const InputDecoration(labelText: 'Audience'),
                      items: const [
                        DropdownMenuItem(value: 'four_quadrant', child: Text('Four-Quadrant', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'young_adult', child: Text('Young Adult', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'family', child: Text('Family', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'adult_prestige', child: Text('Adult Prestige', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'regional', child: Text('Regional Mass', overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (v) => setState(() => _targetAudience = v ?? 'four_quadrant'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: _storyStructure,
                      decoration: const InputDecoration(labelText: 'Story Structure'),
                      items: const [
                        DropdownMenuItem(value: 'three_act', child: Text('Three-Act', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'ensemble', child: Text('Ensemble', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'nonlinear', child: Text('Nonlinear', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'anthology', child: Text('Anthology', overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (v) => setState(() => _storyStructure = v ?? 'three_act'),
                    ),
                  ),
                ],
              ),
              if (w.franchises.any((f) => f.ownerCompanyId == w.playerCompanyId)) ...[
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  value: w.franchises.any((f) => f.id == _franchiseId) ? _franchiseId : 0,
                  decoration: const InputDecoration(labelText: 'Attach Franchise (Optional)'),
                  items: [
                    const DropdownMenuItem(value: 0, child: Text('Standalone')),
                    for (final f in w.franchises.where((x) => x.ownerCompanyId == w.playerCompanyId))
                      DropdownMenuItem(value: f.id, child: Text(f.name)),
                  ],
                  onChanged: (v) => setState(() => _franchiseId = v ?? 0),
                ),
              ],
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ActionButton(
                  label: 'Pick Crew & Cast (${_crewSelection.totalAttached} attached)',
                  outlined: true,
                  icon: Icons.groups_outlined,
                  onPressed: () => showCrewPickerSheet(
                    context: context,
                    world: w,
                    selection: _crewSelection,
                    onChanged: () => setState(() {}),
                  ),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Production Insurance (+2.2% budget)'),
                value: _insured,
                onChanged: (v) => setState(() => _insured = v),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: ActionButton(
                  label: 'Greenlight Movie',
                  icon: Icons.movie_creation_outlined,
                  onPressed: () {
                    final fallbackCrew = _crewSelection.crewIds.isNotEmpty
                        ? _crewSelection.crewIds
                        : (dirs.isEmpty ? const <String, int>{} : {'director': dirs.first.id});
                    final fallbackLeads = _crewSelection.leadCastIds.isNotEmpty
                        ? _crewSelection.leadCastIds
                        : (leads.isEmpty ? const <int>[] : [leads.first.id]);
                    final res = widget.controller.perform((st) => MovieSystem.greenlightMovie(
                          st,
                          companyId: st.playerCompanyId,
                          spec: MovieCreationSpec(
                            title: _titleCtrl.text,
                            genreId: _genreId,
                            subgenre: _subgenre.isNotEmpty
                                ? _subgenre
                                : ContentData.genre(_genreId).subgenres.first,
                            themeId: _themeId,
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
                            ageRating: _rating,
                            insured: _insured,
                            crewIds: fallbackCrew,
                            leadCastIds: fallbackLeads,
                            supportingCastIds: _crewSelection.supportingCastIds,
                          ),
                        ));
                    showFeedback(context, res.ok ? res.message : res.error, error: !res.ok);
                    if (res.ok) {
                      setState(() {
                        _scriptOpportunityId = 0;
                        _scriptQuality = 65;
                        _sub = 0;
                      });
                    }
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const SectionHeader('Script & IP marketplace'),
        for (final opp in w.scriptMarket.take(8)) ...[
          PanelCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(opp.title, style: t.titleMedium),
                      Text('${opp.sourceType.label} · ${ContentData.genre(opp.genreId).name} · ${opp.scale.label} · Script ${opp.scriptQuality.round()}', style: t.bodySmall),
                    ],
                  ),
                ),
                ActionButton(
                  label: opp.ownedByPlayer ? 'Use Script' : SimMath.formatMoney(opp.rightsCostM),
                  color: opp.ownedByPlayer ? c.good : c.accent,
                  onPressed: opp.ownedByPlayer
                      ? () {
                          setState(() {
                            _titleCtrl.text = opp.title;
                            _genreId = opp.genreId;
                            _subgenre = opp.subgenre;
                            _themeId = opp.themeId.isNotEmpty ? opp.themeId : _themeId;
                            _source = opp.sourceType;
                            _scale = opp.scale;
                            _budget = ContentData.scaleDef(opp.scale).defaultBudget;
                            _scriptQuality = opp.scriptQuality;
                            _scriptOpportunityId = opp.id;
                          });
                          showFeedback(context, 'Loaded "${opp.title}" into Greenlight form above.');
                        }
                      : () {
                          final r = widget.controller.perform((st) => MovieSystem.optionScript(st, opp.id));
                          showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                        },
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildMarketing(BuildContext context, WorldState w) {
    final t = Theme.of(context).textTheme;
    final candidates = w.movies
        .where((m) => m.ownerCompanyId == w.playerCompanyId &&
            m.phase != ProductionPhase.released &&
            m.phase != ProductionPhase.cancelled)
        .toList();
    if (candidates.isEmpty) {
      return Center(child: Text('No unreleased movies available for campaigns.', style: t.bodySmall));
    }
    final active = candidates.firstWhere((m) => m.id == _selectedMovieId, orElse: () => candidates.first);

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        DropdownButtonFormField<int>(
          value: active.id,
          decoration: const InputDecoration(labelText: 'Select Movie'),
          items: [for (final m in candidates) DropdownMenuItem(value: m.id, child: Text(m.title))],
          onChanged: (v) => setState(() => _selectedMovieId = v ?? active.id),
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 2.1,
          children: [
            KpiTile(label: 'Awareness', value: '${(active.marketing.awareness * 100).round()}%', sub: 'Reach ${(active.marketing.reach * 100).round()}%'),
            KpiTile(label: 'Interest', value: '${(active.marketing.interest * 100).round()}%', sub: 'Sentiment ${(active.marketing.sentiment * 100).round()}%'),
            KpiTile(label: 'Spend', value: SimMath.formatMoney(active.marketing.spendM), sub: 'Adv ${SimMath.formatMoney(active.marketing.advanceBookingsM)}'),
            KpiTile(label: 'Trailer Score', value: active.marketing.trailerPerformance > 0 ? '${active.marketing.trailerPerformance.round()}/100' : 'Not dropped'),
          ],
        ),
        const SizedBox(height: 10),
        for (final act in ContentData.marketingActions) ...[
          PanelCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(act.name, style: t.titleMedium),
                      Text('Used ${active.marketing.actionCounts[act.id] ?? 0}/${act.maxUses} · Diminishing returns apply', style: t.bodySmall),
                    ],
                  ),
                ),
                ActionButton(
                  label: SimMath.formatMoney(MarketingSystem.costForAction(active, act)),
                  onPressed: (active.marketing.actionCounts[act.id] ?? 0) >= act.maxUses
                      ? null
                      : () {
                          final r = widget.controller.perform((st) => MarketingSystem.runCampaignAction(
                                st,
                                movieId: active.id,
                                actionId: act.id,
                              ));
                          showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                        },
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildBoxOffice(BuildContext context, WorldState w) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final released = w.movies.where((m) => m.ownerCompanyId == w.playerCompanyId && m.phase == ProductionPhase.released).toList().reversed.toList();
    if (released.isEmpty) {
      return Center(child: Text('No released films yet.', style: t.bodySmall));
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        for (final m in released) ...[
          PanelCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(m.title, style: t.titleMedium)),
                    Text(m.inTheaters ? 'LIVE' : 'CLOSED', style: t.labelSmall?.copyWith(color: m.inTheaters ? c.good : c.muted)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'WW Gross: ${SimMath.formatMoney(m.worldwideGrossM)} (Dom ${SimMath.formatMoney(m.domesticGrossM)} / Intl ${SimMath.formatMoney(m.intlGrossM)})',
                  style: t.bodyMedium,
                ),
                Text(
                  'Studio Rentals: ${SimMath.formatMoney(m.studioRentalsTotalM)} · Exhibitors: ${SimMath.formatMoney(m.exhibitionIncomeM)} · Net Profit: ${SimMath.formatMoney(m.netProfitM)}',
                  style: t.bodySmall?.copyWith(color: m.netProfitM >= 0 ? c.good : c.bad),
                ),
                const SizedBox(height: 6),
                Text(
                  'Screens: ${m.totalActiveScreens} · Occ: ${(m.currentAvgOccupancy * 100).toStringAsFixed(1)}% · Critics ${m.criticScore.round()} · Aud ${m.audienceScore.round()}',
                  style: t.bodySmall,
                ),
                if (m.dailyHistory.length >= 2) ...[
                  const SizedBox(height: 8),
                  MiniLineChart(
                    values: m.dailyHistory.map((p) => p.grossM).toList(),
                    color: c.accent,
                    height: 68,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildFranchises(BuildContext context, WorldState w) {
    final t = Theme.of(context).textTheme;
    final mine = w.franchises.where((f) => f.ownerCompanyId == w.playerCompanyId).toList();
    if (mine.isEmpty) {
      return Center(child: Text('Breakout hits (>\$140M WW) automatically birth franchises.', style: t.bodySmall));
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        for (final f in mine) ...[
          PanelCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(f.name, style: t.titleMedium),
                Text(
                  'Entries: ${f.entriesCount} · Fanbase ${f.fanbaseScore.round()} · Fatigue ${(f.fatigue * 100).round()}% · BO Mult ${f.boxOfficeMultiplier.toStringAsFixed(2)}×',
                  style: t.bodySmall,
                ),
                Text('Value: ${SimMath.formatMoney(f.commercialValueM)}', style: t.labelMedium),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}
