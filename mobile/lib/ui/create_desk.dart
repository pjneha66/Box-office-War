/// Create desk: scripts, the greenlight wizard, productions, series and games.
library;

import 'package:flutter/material.dart';
import '../core/data.dart';
import '../core/engine.dart';
import '../core/models.dart';
import '../core/rules.dart';
import '../services/game_controller.dart';
import 'theme.dart';
import 'widgets.dart';

String _m(double v) {
  final a = v.abs();
  final sign = v < -0.049 ? '−' : '';
  return a >= 1000 ? '$sign\$${(a / 1000).toStringAsFixed(2)}B' : '$sign\$${a.toStringAsFixed(1)}M';
}

class CreateDesk extends StatelessWidget {
  const CreateDesk({super.key, required this.c, required this.sub, required this.onSub});
  final GameController c;
  final int sub;
  final ValueChanged<int> onSub;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    const names = ['Scripts', 'Productions', 'Series', 'Games'];
    const icons = ['✍️', '🎬', '📺', '🎮'];
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
          child: PillRail(children: [
            for (var i = 0; i < names.length; i++) PillButton(label: names[i], icon: icons[i], selected: sub == i, onTap: () => onSub(i)),
          ]),
        ),
        Expanded(child: IndexedStack(index: sub, children: [
          _ScriptsDesk(c: c),
          _ProductionsDesk(c: c),
          _SeriesDesk(c: c),
          _GamesDesk(c: c),
        ])),
      ],
    ).withPaletteBackground(p);
  }
}

extension _PaletteBg on Column {
  Widget withPaletteBackground(BowPalette p) => Column(children: children);
}

class _DeskHead extends StatelessWidget {
  const _DeskHead({required this.index, required this.title, required this.subtitle, this.trailing});
  final int index;
  final String title, subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${index.toString().padLeft(2, '0')} / THE DESK', style: t.labelMedium?.copyWith(color: p.ember)),
            const SizedBox(height: 5),
            Text(title, style: t.headlineMedium?.copyWith(fontSize: 27)),
            const SizedBox(height: 4),
            Text(subtitle, style: t.bodySmall?.copyWith(fontSize: 12.5)),
          ])),
          if (trailing != null) ...[const SizedBox(width: 12), trailing!],
        ],
      ),
    );
  }
}

Widget _weekStamp(BuildContext context, GameState g) {
  final p = context.pal;
  final t = Theme.of(context).textTheme;
  return Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
    Text('WEEK', style: t.labelSmall),
    Text(g.weekOfYear.toString().padLeft(2, '0'), style: t.titleLarge?.copyWith(fontSize: 25, height: 1.0)),
    Text(g.weekLabel(g.week).split(' ').first, style: t.labelSmall?.copyWith(color: p.muted)),
  ]);
}

void _snack(BuildContext context, String err, {String ok = ''}) {
  if (err.isNotEmpty) {
    showBowSnack(context, err, error: true);
  } else if (ok.isNotEmpty) {
    showBowSnack(context, ok);
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// SCRIPTS
// ═══════════════════════════════════════════════════════════════════════════
class _ScriptsDesk extends StatefulWidget {
  const _ScriptsDesk({required this.c});
  final GameController c;

  @override
  State<_ScriptsDesk> createState() => _ScriptsDeskState();
}

class _ScriptsDeskState extends State<_ScriptsDesk> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final g = widget.c.engine!.g;
    final genres = <String>{for (final i in g.ideas) i.genre}.toList();
    final ideas = g.ideas.where((i) => _filter == 'all' || i.genre == _filter).toList()
      ..sort((a, b) => ((b.owned ? 1 : 0) - (a.owned ? 1 : 0)) != 0
          ? ((b.owned ? 1 : 0) - (a.owned ? 1 : 0))
          : (b.hot ? 2 : 0) + (b.script / 50) - ((a.hot ? 2 : 0) + (a.script / 50)) > 0 ? 1 : -1);
    final draftCount = g.ideas.length;
    final inDev = g.projects.where((x) => x.phase == 'pre').length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _DeskHead(index: 1, title: 'Find a story', subtitle: 'Script market · $draftCount drafts available · $inDev in development', trailing: _weekStamp(context, g)),
        Row(children: [
          Expanded(child: GhostButton(label: 'Pitch a concept', icon: '✍️', onTap: () => _openPitch(context))),
          const SizedBox(width: 8),
          Expanded(child: GhostButton(label: 'Talent', icon: '🎭', onTap: () => _openTalent(context))),
        ]),
        const SizedBox(height: 12),
        PillRail(children: [
          PillButton(label: 'All genres', selected: _filter == 'all', dense: true, onTap: () => setState(() => _filter = 'all')),
          for (final id in genres) PillButton(label: GameData.genre(id).name, selected: _filter == id, dense: true, onTap: () => setState(() => _filter = id)),
        ]),
        const SizedBox(height: 14),
        if (ideas.isEmpty)
          EmptyState(glyph: '📝', title: 'No scripts on the pile', body: 'Pitch your own concept for \$2.0M. The market also refreshes every week.', actionLabel: 'Pitch a concept', action: () => _openPitch(context)),
        for (final idea in ideas) ...[_ideaCard(context, idea), const SizedBox(height: 11)],
        const SizedBox(height: 8),
        BowCard(
          padding: const EdgeInsets.all(14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('💡', style: TextStyle(fontSize: 18)),
            const SizedBox(width: 9),
            Expanded(child: Text('Script score drives quality. A writer who fits the genre adds up to +11. Theme matches add +5 craft; clashes cost −4. Rights are paid when you greenlight, unless you option the script first.', style: t.bodySmall?.copyWith(fontSize: 12))),
          ]),
        ),
      ],
    );
  }

  Widget _ideaCard(BuildContext context, Idea idea) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final genre = GameData.genre(idea.genre);
    final scale = GameData.scale(idea.scale);
    final theme = GameData.theme(idea.theme);
    return BowCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      highlight: idea.owned,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text('${genre.name}  ·  ${scale.name}', style: t.labelMedium?.copyWith(color: p.gold, fontSize: 10.5))),
            Tag(idea.hot ? 'HOT · SCRIPT ${idea.script.round()}' : 'SCRIPT ${idea.script.round()}', color: idea.script >= 72 ? p.green : (idea.script < 55 ? p.red : p.muted)),
          ]),
          const SizedBox(height: 8),
          Text(idea.title, style: t.headlineSmall?.copyWith(fontSize: 22)),
          const SizedBox(height: 5),
          Text('“${idea.blurb}”', style: t.bodySmall?.copyWith(fontStyle: FontStyle.italic, fontSize: 12.5)),
          const SizedBox(height: 11),
          Wrap(spacing: 7, runSpacing: 7, children: [
            if (theme != null) Tag('${theme.glyph} ${theme.name.toUpperCase()}', color: p.blue),
            if (idea.owned) Tag('OWNED', color: p.green),
            if (idea.hot) const Tag('HOT PROPERTY', color: Colors.orangeAccent),
            Tag('${g_trend(widget.c.engine!.g, idea.genre).toStringAsFixed(2)}× TREND', color: p.muted),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: Text('Budget ${_m(scale.bMin)}–${_m(scale.bMax)} · Rights ${_m(idea.owned ? 0 : idea.rights)}', style: t.labelSmall?.copyWith(fontSize: 10))),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: GhostButton(label: idea.owned ? 'Owned ✓' : 'Option · ${_m(idea.rights)}', onTap: idea.owned ? null : () {
              final err = widget.c.run((e) => e.optionIdea(idea.id));
              _snack(context, err, ok: 'Script optioned.');
            })),
            const SizedBox(width: 9),
            Expanded(flex: 2, child: PrimaryButton(label: 'Develop film', icon: '🎬', height: 48, onTap: () => _openWizard(context, idea))),
          ]),
        ],
      ),
    );
  }

  double g_trend(GameState g, String genre) => g.trends[genre] ?? 1.0;

  Future<void> _openPitch(BuildContext context) async {
    await showBowSheet<void>(context, builder: (ctx) => _PitchSheet(c: widget.c));
  }

  Future<void> _openWizard(BuildContext context, Idea idea) async {
    final ok = await showBowSheet<bool>(context, builder: (ctx) => _WizardSheet(c: widget.c, idea: idea));
    if (ok == true && context.mounted) showBowSnack(context, 'Greenlit. The picture is now in pre-production.');
  }

  Future<void> _openTalent(BuildContext context) async {
    await showBowSheet<void>(context, builder: (ctx) => _TalentRosterSheet(c: widget.c));
  }
}

class _PitchSheet extends StatefulWidget {
  const _PitchSheet({required this.c});
  final GameController c;
  @override
  State<_PitchSheet> createState() => _PitchSheetState();
}

class _PitchSheetState extends State<_PitchSheet> {
  final _title = TextEditingController();
  String _genre = 'thriller';
  String _scale = 'mid';
  String _theme = 'revenge';

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 22),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [Expanded(child: Text('Pitch a concept', style: t.headlineMedium)), IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close, color: p.muted))]),
          Text('A bespoke concept costs \$2.0M to develop. It lands on the script pile, owned by you.', style: t.bodySmall),
          const SizedBox(height: 14),
          TextField(controller: _title, textCapitalization: TextCapitalization.words, maxLength: 42, decoration: const InputDecoration(labelText: 'Working title', counterText: '')),
          const SizedBox(height: 16),
          const SectionLabel('Genre'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final gen in GameData.genres) PillButton(label: gen.name, selected: _genre == gen.id, dense: true, onTap: () => setState(() => _genre = gen.id)),
          ]),
          const SizedBox(height: 16),
          const SectionLabel('Scale'),
          Row(children: [
            for (final s in GameData.scales) ...[Expanded(child: PillButton(label: '${s.glyph} ${s.name}', selected: _scale == s.id, dense: true, onTap: () => setState(() => _scale = s.id))), if (s.id != 'tentpole') const SizedBox(width: 8)],
          ]),
          const SizedBox(height: 16),
          const SectionLabel('Theme'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final th in GameData.themes.take(10)) PillButton(label: '${th.glyph} ${th.name}', selected: _theme == th.id, dense: true, onTap: () => setState(() => _theme = th.id)),
          ]),
          const SizedBox(height: 18),
          PrimaryButton(label: 'Pitch for \$2.0M', icon: '✍️', onTap: () {
            final err = widget.c.run((e) => e.pitchIdea(title: _title.text, genre: _genre, scale: _scale, theme: _theme));
            if (err.isNotEmpty) {
              showBowSnack(context, err, error: true);
            } else {
              Navigator.pop(context);
            }
          }),
        ]),
      ),
    );
  }
}

class _TalentRosterSheet extends StatelessWidget {
  const _TalentRosterSheet({required this.c});
  final GameController c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final g = c.engine!.g;
    final roster = [...g.talent]..sort((a, b) => (b.power + b.skill / 30).compareTo(a.power + a.skill / 30));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Talent roster', style: t.headlineMedium),
          Text('${g.talent.length} people · sign multi-picture deals or attach them in the wizard', style: t.bodySmall),
        ])), IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close, color: p.muted))]),
        const SizedBox(height: 10),
        Flexible(child: ListView.separated(
          shrinkWrap: true,
          itemCount: roster.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final talent = roster[i];
            final free = talent.isFreeAt(g.week);
            final cost = r1(talent.fee > 0 ? talent.fee * 1.4 : 2.0 + talent.power);
            return BowCard(
              padding: const EdgeInsets.fromLTRB(13, 10, 10, 10),
              child: Row(children: [
                Text(talent.glyph, style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [Flexible(child: Text(talent.name, style: t.titleSmall, overflow: TextOverflow.ellipsis)), const SizedBox(width: 6), Tag(talent.role.toUpperCase(), color: p.gold)]),
                  const SizedBox(height: 3),
                  Text('Skill ${talent.skill.round()} · Draw ${talent.power.toStringAsFixed(1)} · ${talent.genreFit.isEmpty ? 'no genre fit' : GameData.genre(talent.genreFit).name}${talent.contractFilms > 0 ? ' · ${talent.contractFilms} pics left' : ''}', style: t.labelSmall?.copyWith(fontSize: 9.8)),
                  Text(talent.abilityKnown ? '${talent.ability}: ${talent.abilityBlurb}' : 'Hidden ability · revealed after a release', style: t.bodySmall?.copyWith(fontSize: 11, color: talent.abilityKnown ? p.green : p.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
                  if (!free) Text('Booked: ${talent.booked}', style: t.bodySmall?.copyWith(fontSize: 11, color: p.ember)),
                ])),
                const SizedBox(width: 6),
                Column(children: [
                  Text('${_m(talent.fee)}/pic', style: t.labelSmall?.copyWith(color: p.gold, fontSize: 10)),
                  const SizedBox(height: 5),
                  GhostButton(label: 'Sign · ${_m(cost)}', color: p.bone, onTap: () {
                    final err = c.run((e) => e.signTalent(talent.id));
                    _snack(context, err, ok: 'Signed ${talent.name}.');
                  }),
                ]),
              ]),
            );
          },
        )),
      ]),
    );
  }
}

// ── Greenlight wizard ───────────────────────────────────────────────────────
class _WizardSheet extends StatefulWidget {
  const _WizardSheet({required this.c, required this.idea});
  final GameController c;
  final Idea idea;

  @override
  State<_WizardSheet> createState() => _WizardSheetState();
}

class _WizardSheetState extends State<_WizardSheet> {
  late final TextEditingController _title;
  late double _budget;
  late double _marketing;
  late String _theme;
  String _rating = 'PG-13', _pattern = 'wide', _rollout = 'day', _location = 'home', _plan = 'theatrical', _franchise = '';
  int _window = 45;
  int _directorId = 0, _writerId = 0, _producerId = 0;
  List<int> _castIds = [];
  bool _imax = false, _premium = true, _soundtrack = true, _foreignLang = false, _aiCast = false, _aiScript = false, _polish = false, _insured = false, _presales = false, _coProd = false;

  @override
  void initState() {
    super.initState();
    final g = widget.c.engine!.g;
    final idea = widget.idea;
    final s = GameData.scale(idea.scale);
    _title = TextEditingController(text: idea.title);
    _budget = r1(double.parse(s.bDefault.toStringAsFixed(1)));
    _marketing = widget.c.engine!.recommendedMarketing(_budget, idea.scale);
    _theme = idea.theme;
    final franchises = g.franchises.where((f) => f.genre == idea.genre).toList();
    if (franchises.isNotEmpty) _franchise = franchises.first.name;
    _directorId = _top(g, 'director')?.id ?? 0;
    _writerId = _top(g, 'writer')?.id ?? 0;
    _producerId = _top(g, 'producer')?.id ?? 0;
    _castIds = _best(g, 'actor').take(3).map((t) => t.id).toList();
  }

  Talent? _top(GameState g, String role) {
    final list = _best(g, role);
    return list.isEmpty ? null : list.first;
  }

  List<Talent> _best(GameState g, String role) {
    final list = g.talent.where((t) => t.role == role && t.isFreeAt(g.week)).toList()
      ..sort((a, b) => (b.skill + b.power * 8 - b.fee * 2).compareTo(a.skill + a.power * 8 - a.fee * 2));
    return list;
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  GreenlightRequest _request() => GreenlightRequest(
        ideaId: widget.idea.id, title: _title.text, budget: _budget, marketing: _marketing,
        directorId: _aiScript ? 0 : _directorId, writerId: _writerId, producerId: _producerId,
        castIds: _aiCast ? const [] : _castIds, rating: _rating, pattern: _pattern, rollout: _rollout, window: _window,
        imax: _imax, premium: _premium, soundtrack: _soundtrack, foreignLang: _foreignLang, aiCast: _aiCast, aiScript: _aiScript,
        scriptPolish: _polish, insured: _insured, presales: _presales, coProd: _coProd, location: _location, theme: _theme,
        plan: _plan, franchiseName: _franchise,
      );

  double _estimateUpfront() {
    final e = widget.c.engine!;
    final req = _request();
    var total = e.devCostFor(widget.idea, polish: _polish);
    for (final id in [_aiScript ? 0 : req.directorId, _aiScript ? 0 : req.writerId, req.producerId]) {
      final t = e.g.talentById(id);
      if (t != null) total += e.talentFee(t, widget.idea.scale) * (t.contractFilms > 0 ? 0.35 : 1);
    }
    for (final id in req.castIds) {
      final t = e.g.talentById(id);
      if (t != null) total += e.talentFee(t, widget.idea.scale) * (t.contractFilms > 0 ? 0.35 : 1);
    }
    if (_insured) total += _budget * 0.025;
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final g = widget.c.engine!.g;
    final idea = widget.idea;
    final s = GameData.scale(idea.scale);
    final genre = GameData.genre(idea.genre);
    final rec = widget.c.engine!.recommendedMarketing(_budget, idea.scale);
    final maxMkt = r1(s.bMax * s.mktRate * 1.8);
    final director = g.talentById(_aiScript ? 0 : _directorId);
    final writer = g.talentById(_aiScript ? 0 : _writerId);
    final producer = g.talentById(_producerId);
    final cast = _aiCast ? <Talent>[] : _castIds.map(g.talentById).whereType<Talent>().toList();
    final franchises = g.franchises.where((f) => f.genre == idea.genre).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('GREENLIGHT WIZARD', style: t.labelMedium?.copyWith(color: p.ember)),
            const SizedBox(height: 3),
            Text('${genre.glyph} ${genre.name} · ${s.name}', style: t.headlineSmall?.copyWith(fontSize: 22)),
          ])),
          IconButton(onPressed: () => Navigator.pop(context, false), icon: Icon(Icons.close, color: p.muted)),
        ]),
        const SizedBox(height: 8),
        Flexible(child: ListView(
          shrinkWrap: true,
          children: [
            TextField(controller: _title, textCapitalization: TextCapitalization.words, maxLength: 50, decoration: const InputDecoration(labelText: 'Release title', counterText: '', prefixIcon: Icon(Icons.movie_outlined, size: 19))),
            const SizedBox(height: 16),
            const SectionLabel('The package', trailing: 'TAP TO CHANGE'),
            _pickRow(context, 'Director', director?.name ?? 'None (AI script)', director == null ? 'Set' : '${director.skill.round()} skill', () => _pickSingle('director', _directorId, (id) => setState(() => _directorId = id))),
            _pickRow(context, 'Writer', writer?.name ?? 'None', writer == null ? 'Set' : '${writer.skill.round()} skill · ${writer.genreFit == idea.genre ? 'genre fit' : 'no fit'}', () => _pickSingle('writer', _writerId, (id) => setState(() => _writerId = id))),
            _pickRow(context, 'Producer', producer?.name ?? 'None', producer == null ? 'Set' : '${producer.skill.round()} skill', () => _pickSingle('producer', _producerId, (id) => setState(() => _producerId = id))),
            _pickRow(context, 'Cast (up to 3)', cast.isEmpty ? 'No cast' : cast.map((c) => c.name.split(' ').first).join(', '), cast.isEmpty ? 'Set' : 'draw ${cast.fold(0.0, (x, y) => x + y.power).toStringAsFixed(1)}', () => _pickCast()),
            const SizedBox(height: 16),
            const SectionLabel('Budget & marketing', trailing: 'ALL IN \$M'),
            _sliderBlock(context, 'Production budget', _budget, s.bMin, s.bMax, _m(_budget), (v) => setState(() { _budget = r1(v); _marketing = _marketing.clamp(1, r1(_budget * s.mktRate * 2.2)); })),
            _sliderBlock(context, 'Marketing (P&A)', _marketing, 1, maxMkt, _m(_marketing), (v) => setState(() => _marketing = r1(v)), note: 'Recommended ${_m(rec)} · 25% down when you date the film'),
            const SizedBox(height: 6),
            BowCard(padding: const EdgeInsets.all(12), child: Column(children: [
              _kv(context, 'Development + rights', _m(widget.c.engine!.devCostFor(idea, polish: _polish))),
              _kv(context, 'Talent fees (up front)', _m((_estimateUpfront() - widget.c.engine!.devCostFor(idea, polish: _polish)).clamp(0, 99999))),
              _kv(context, 'Production budget (spent weekly)', _m(_budget)),
              _kv(context, 'Total picture cost', _m(_estimateUpfront() + _budget + _marketing), strong: true),
            ])),
            const SizedBox(height: 16),
            const SectionLabel('Release plan'),
            _choiceRow(context, ['PG-13', 'R'], _rating == 'R' ? 1 : 0, (i) => setState(() => _rating = i == 0 ? 'PG-13' : 'R'), labels: ['🍿 PG-13', '🔞 R']),
            const SizedBox(height: 8),
            _choiceRow(context, ['wide', 'platform'], GameData.patterns.indexWhere((x) => x.id == _pattern), (i) => setState(() => _pattern = GameData.patterns[i].id), labels: ['📣 Wide release', '🏙 Platform rollout']),
            const SizedBox(height: 8),
            _choiceRow(context, ['day', 'staggered'], GameData.rollouts.indexWhere((x) => x.id == _rollout), (i) => setState(() => _rollout = GameData.rollouts[i].id), labels: ['🌍 Day-and-date', '🧭 Staggered intl']),
            const SizedBox(height: 8),
            _choiceRow(context, ['17', '45', '90'], [17, 45, 90].indexOf(_window), (i) => setState(() => _window = [17, 45, 90][i]), labels: ['17-day window', '45-day window', '90-day window']),
            const SizedBox(height: 8),
            _choiceRow(context, ['theatrical', 'streaming'], _plan == 'streaming' ? 1 : 0, (i) => setState(() => _plan = i == 0 ? 'theatrical' : 'streaming'), labels: ['🎟 Theatrical plan', '📡 Streaming original']),
            if (_plan == 'streaming') Padding(padding: const EdgeInsets.only(top: 6), child: Text('Streaming originals skip theaters. When finished, sell the picture to a platform for a lump sum.', style: t.bodySmall?.copyWith(fontSize: 11.5))),
            const SizedBox(height: 14),
            const SectionLabel('Shoot location'),
            Wrap(spacing: 8, runSpacing: 8, children: [for (final l in GameData.locations) PillButton(label: '${l.glyph} ${l.name}', selected: _location == l.id, dense: true, onTap: () => setState(() => _location = l.id))]),
            Padding(padding: const EdgeInsets.only(top: 7), child: Text(GameData.location(_location).desc, style: t.bodySmall?.copyWith(fontSize: 11.5))),
            const SizedBox(height: 14),
            if (franchises.isNotEmpty) ...[
              const SectionLabel('Franchise'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                PillButton(label: 'Standalone', selected: _franchise.isEmpty, dense: true, onTap: () => setState(() => _franchise = '')),
                for (final f in franchises) PillButton(label: '${f.name} (${f.heat.toStringAsFixed(2)}× heat)', selected: _franchise == f.name, dense: true, tone: _franchise == f.name ? p.gold : null, onTap: () => setState(() => _franchise = f.name)),
              ]),
              const SizedBox(height: 14),
            ],
            const SectionLabel('Story & theme'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              PillButton(label: 'No theme', selected: _theme.isEmpty, dense: true, onTap: () => setState(() => _theme = '')),
              for (final th in GameData.themes) PillButton(label: '${th.glyph} ${th.name}', selected: _theme == th.id, dense: true, onTap: () => setState(() => _theme = th.id)),
            ]),
            if (_theme.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 7), child: Text(_themeNote(idea.genre, _theme), style: t.bodySmall?.copyWith(fontSize: 11.5, color: p.gold))),
            const SizedBox(height: 16),
            const SectionLabel('Creative choices'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              _toggle('🎼 Original soundtrack', _soundtrack, (v) => setState(() => _soundtrack = v)),
              _toggle('🎞 IMAX', _imax, (v) => setState(() => _imax = v)),
              _toggle('🍿 Premium formats', _premium, (v) => setState(() => _premium = v)),
              _toggle('🌐 Foreign-language', _foreignLang, (v) => setState(() => _foreignLang = v)),
              _toggle('✍️ Script polish (+40% dev)', _polish, (v) => setState(() => _polish = v)),
            ]),
            const SizedBox(height: 16),
            const SectionLabel('Money & risk'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              _toggle('🛡 Production insurance', _insured, (v) => setState(() => _insured = v)),
              _toggle('🌍 Pre-sales (22% budget)', _presales, (v) => setState(() => _presales = v)),
              _toggle('🤝 Co-production (30% budget)', _coProd, (v) => setState(() => _coProd = v)),
            ]),
            if (_presales) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Pre-sales bank cash now, but international box office goes to the buyers.', style: t.bodySmall?.copyWith(fontSize: 11.5))),
            if (_coProd) Padding(padding: const EdgeInsets.only(top: 6), child: Text('The partner wires 30% of the budget at greenlight and keeps 35% of net receipts.', style: t.bodySmall?.copyWith(fontSize: 11.5))),
            const SizedBox(height: 16),
            const SectionLabel('Synthetic media'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              _toggle('🤖 AI cast (no cast fees, −9 audience)', _aiCast, (v) => setState(() => _aiCast = v)),
              _toggle('🤖 AI script (no director/writer, −4 craft)', _aiScript, (v) => setState(() { _aiScript = v; if (v) _writerId = 0; })),
            ]),
            const SizedBox(height: 8),
          ],
        )),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.only(top: 10),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: p.line, width: 0.8))),
          child: Column(children: [
            Row(children: [
              Expanded(child: Text('UP FRONT  ${_m(_estimateUpfront())}', style: t.labelMedium?.copyWith(color: g.cash >= _estimateUpfront() ? p.bone : p.red, fontSize: 11.5))),
              Text('ALL IN  ${_m(_estimateUpfront() + _budget + _marketing)}', style: t.labelMedium?.copyWith(color: p.gold, fontSize: 11.5)),
            ]),
            const SizedBox(height: 8),
            PrimaryButton(label: 'Greenlight "${_title.text.trim().isEmpty ? idea.title : _title.text.trim()}"', icon: '🎬', onTap: () {
              final err = widget.c.run((e) => e.greenlight(_request()));
              if (err.isNotEmpty) {
                showBowSnack(context, err, error: true);
              } else {
                Navigator.pop(context, true);
              }
            }),
          ]),
        ),
      ]),
    );
  }

  String _themeNote(String genre, String themeId) {
    final mood = GameData.theme(themeId)?.moodFor(genre) ?? 'neutral';
    return switch (mood) {
      'love' => 'Great match: +5 craft and a warmer reception.',
      'clash' => 'Clash: −4 craft. The pairing fights itself.',
      _ => 'Neutral pairing: no bonus, no penalty.',
    };
  }

  Widget _toggle(String label, bool value, ValueChanged<bool> onTap) => PillButton(label: label, selected: value, dense: true, tone: context.pal.gold, onTap: () => onTap(!value));

  Widget _pickRow(BuildContext context, String label, String name, String meta, VoidCallback onTap) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: p.line, width: 0.8), color: p.ink2),
          child: Row(children: [
            SizedBox(width: 104, child: Text(label.toUpperCase(), style: t.labelSmall?.copyWith(fontSize: 9.5))),
            Expanded(child: Text(name, style: t.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis)),
            const SizedBox(width: 6),
            Text(meta, style: t.labelSmall?.copyWith(color: p.gold, fontSize: 9.5)),
            Icon(Icons.chevron_right, size: 18, color: p.muted),
          ]),
        ),
      ),
    );
  }

  Widget _sliderBlock(BuildContext context, String label, double value, double min, double max, String display, ValueChanged<double> onChanged, {String? note}) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text(label, style: t.titleSmall)), Text(display, style: t.titleMedium?.copyWith(color: p.gold, fontFamily: 'monospace', fontSize: 14))]),
        Slider(value: value.clamp(min, max), min: min, max: max <= min ? min + 1 : max, onChanged: onChanged),
        if (note != null) Text(note, style: t.bodySmall?.copyWith(fontSize: 11.5)),
      ]),
    );
  }

  Widget _kv(BuildContext context, String k, String v, {bool strong = false}) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        Expanded(child: Text(k, style: (strong ? t.titleSmall : t.bodySmall)?.copyWith(fontSize: 12.3, color: strong ? p.bone : p.muted))),
        Text(v, style: (strong ? t.titleMedium : t.labelMedium)?.copyWith(color: strong ? p.gold : p.bone, fontSize: strong ? 14 : 11.5)),
      ]),
    );
  }

  Widget _choiceRow(BuildContext context, List<String> ids, int selected, ValueChanged<int> onSelect, {required List<String> labels}) {
    return Row(children: [
      for (var i = 0; i < labels.length; i++) ...[
        Expanded(child: PillButton(label: labels[i], selected: selected == i, dense: true, onTap: () => onSelect(i))),
        if (i != labels.length - 1) const SizedBox(width: 7),
      ],
    ]);
  }

  Future<void> _pickSingle(String role, int current, ValueChanged<int> onPicked) async {
    final g = widget.c.engine!.g;
    final list = g.talent.where((x) => x.role == role && x.isFreeAt(g.week)).toList()
      ..sort((a, b) => b.skill.compareTo(a.skill));
    await showBowSheet<void>(context, builder: (ctx) => _PickList(c: widget.c, title: 'Choose a $role', list: list, selected: [current], onDone: (ids) {
      if (ids.isNotEmpty) onPicked(ids.first);
      Navigator.pop(ctx);
    }));
  }

  Future<void> _pickCast() async {
    final g = widget.c.engine!.g;
    final list = g.talent.where((x) => x.role == 'actor' && x.isFreeAt(g.week)).toList()..sort((a, b) => (b.power + b.skill / 40).compareTo(a.power + a.skill / 40));
    await showBowSheet<void>(context, builder: (ctx) => _PickList(c: widget.c, title: 'Choose your cast', list: list, selected: _castIds, max: 3, onDone: (ids) {
      setState(() => _castIds = ids);
      Navigator.pop(ctx);
    }));
  }
}

class _PickList extends StatefulWidget {
  const _PickList({required this.c, required this.title, required this.list, required this.selected, required this.onDone, this.max = 1});
  final GameController c;
  final String title;
  final List<Talent> list;
  final List<int> selected;
  final ValueChanged<List<int>> onDone;
  final int max;

  @override
  State<_PickList> createState() => _PickListState();
}

class _PickListState extends State<_PickList> {
  late List<int> _sel = [...widget.selected.where((id) => widget.list.any((t) => t.id == id))];

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final g = widget.c.engine!.g;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.title, style: t.headlineSmall), Text(widget.max > 1 ? 'Pick up to ${widget.max}' : 'Pick one', style: t.bodySmall)])), TextButton(onPressed: () => widget.onDone(_sel), child: Text('Done', style: TextStyle(color: p.ember, fontWeight: FontWeight.w800)))]),
        const SizedBox(height: 8),
        Flexible(child: ListView.separated(
          shrinkWrap: true,
          itemCount: widget.list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 7),
          itemBuilder: (context, i) {
            final talent = widget.list[i];
            final on = _sel.contains(talent.id);
            return BowCard(
              highlight: on,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              onTap: () => setState(() {
                if (on) {
                  _sel.remove(talent.id);
                } else if (widget.max == 1) {
                  _sel = [talent.id];
                } else if (_sel.length < widget.max) {
                  _sel.add(talent.id);
                }
              }),
              child: Row(children: [
                Icon(on ? Icons.check_circle : Icons.circle_outlined, size: 19, color: on ? p.ember : p.muted),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(talent.name, style: t.titleSmall),
                  Text('Skill ${talent.skill.round()} · Draw ${talent.power.toStringAsFixed(1)} · Fee ${_m(widget.c.engine!.talentFee(talent, 'mid'))} (mid)${talent.genreFit.isNotEmpty ? ' · ${GameData.genre(talent.genreFit).name} fit' : ''}', style: t.labelSmall?.copyWith(fontSize: 9.6)),
                ])),
                if (talent.contractFilms > 0) Tag('CONTRACT', color: p.green),
              ]),
            );
          },
        )),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// PRODUCTIONS
// ═══════════════════════════════════════════════════════════════════════════
class _ProductionsDesk extends StatelessWidget {
  const _ProductionsDesk({required this.c});
  final GameController c;

  @override
  Widget build(BuildContext context) {
    final g = c.engine!.g;
    final t = Theme.of(context).textTheme;
    final active = [...g.projects]..sort((a, b) => (b.isReady ? 1 : 0).compareTo(a.isReady ? 1 : 0));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _DeskHead(index: 2, title: 'Productions', subtitle: '${active.length} picture${active.length == 1 ? '' : 's'} in the pipeline · test, date, release', trailing: _weekStamp(context, g)),
        if (active.isEmpty)
          EmptyState(glyph: '🎬', title: 'The stage is dark', body: 'No picture is in production. Pick a script and greenlight it.', actionLabel: 'Find a script', action: () => c.commit())
        else
          for (final proj in active) ...[_projectCard(context, proj), const SizedBox(height: 11)],
        const SizedBox(height: 6),
        BowCard(padding: const EdgeInsets.all(14), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('🧾', style: TextStyle(fontSize: 18)), const SizedBox(width: 9),
          Expanded(child: Text('Every picture spends its budget across pre-production, shoot and post. Overruns raise the budget. Rebates arrive during the shoot. Finished pictures become ready to date.', style: t.bodySmall?.copyWith(fontSize: 12))),
        ])),
      ],
    );
  }

  Widget _projectCard(BuildContext context, Project p) {
    final pal = context.pal;
    final t = Theme.of(context).textTheme;
    final g = c.engine!.g;
    final e = c.engine!;
    final genre = GameData.genre(p.genre);
    final dir = g.talentById(p.directorId);
    final cast = p.castIds.map(g.talentById).whereType<Talent>().toList();
    final phaseLen = p.phase == 'pre' ? p.preLen : (p.phase == 'shoot' ? p.shootLen : p.postLen);
    final label = p.isReady ? (p.releaseWeek > 0 ? 'DATED · ${g.weekLabel(p.releaseWeek).toUpperCase()}' : 'READY TO DATE') : p.phase.toUpperCase();
    return BowCard(
      highlight: p.isReady,
      padding: const EdgeInsets.all(15),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(genre.glyph, style: const TextStyle(fontSize: 21)), const SizedBox(width: 8),
          Expanded(child: Text('${genre.name} · ${GameData.scale(p.scale).name} · ${p.rating}', style: t.labelMedium?.copyWith(color: pal.gold, fontSize: 10.3))),
          Tag(label, color: p.isReady ? (p.releaseWeek > 0 ? pal.green : pal.gold) : pal.ember),
        ]),
        const SizedBox(height: 8),
        Text(p.title, style: t.headlineSmall?.copyWith(fontSize: 21), maxLines: 2, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 5),
        Text('${dir?.name ?? 'AI director'}${p.aiScript ? ' (SynthScribe)' : ''} · ${cast.isEmpty ? 'AI ensemble' : cast.map((x) => x.name.split(' ').last).join(', ')}', style: t.bodySmall?.copyWith(fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 10),
        if (p.isReady) ...[
          Row(children: [
            Expanded(child: _metric(context, 'QUALITY', '${p.qualityOverall.round()}', pal.ember)),
            Expanded(child: _metric(context, 'CRITICS', '${p.critic.round()}', pal.blue)),
            Expanded(child: _metric(context, 'AUDIENCE', '${p.audience.round()}', pal.green)),
            Expanded(child: _metric(context, 'TEST', p.tested ? '${p.testScore.round()}' : '—', pal.gold)),
          ]),
          const SizedBox(height: 10),
          if (p.tested) Padding(padding: const EdgeInsets.only(bottom: 9), child: Text(p.testScore <= p.qualityOverall - 4 ? 'The preview audience was restless. Reshoots can lift the cut.' : (p.testScore >= p.qualityOverall + 4 ? 'The preview crowd loved it. Opening buzz is up.' : 'A solid preview score.'), style: t.bodySmall?.copyWith(fontSize: 11.8, color: pal.muted))),
        ] else ...[
          Row(children: [
            Expanded(child: Text(_phaseCopy(p), style: t.bodySmall?.copyWith(fontSize: 12.3))),
            Text('${p.phaseWeek}/${phaseLen.clamp(1, 99)} wks', style: t.labelSmall),
          ]),
          const SizedBox(height: 7),
          Meter(value: p.phaseWeek / phaseLen.clamp(1, 99), color: p.phase == 'shoot' ? pal.ember : pal.gold),
          const SizedBox(height: 8),
        ],
        Row(children: [
          Expanded(child: Text('Budget ${_m(p.budget)} · Spent ${_m(p.spent)} · P&A ${_m(p.marketing)}${p.marketingPaid > 0 ? ' (${_m(p.marketingPaid)} paid)' : ''}', style: t.labelSmall?.copyWith(fontSize: 9.5))),
        ]),
        if (p.overrunOrNot()) Padding(padding: const EdgeInsets.only(top: 4), child: Text('Overrun ${_m(p.budget - p.budget0)}', style: t.labelSmall?.copyWith(color: pal.red, fontSize: 9.5))),
        const SizedBox(height: 11),
        if (!p.isReady) ...[
          Row(children: [
            if (p.phase == 'pre') Expanded(child: GhostButton(label: 'Cancel picture', onTap: () async {
              final yes = await showBowConfirm(context, title: 'Cancel "${p.title}"?', body: 'Development and pre-production money is written off and standing drops by 1.', confirm: 'Cancel picture', cancel: 'Keep it', destructive: true);
              if (yes) {
                final err = c.run((x) => x.cancelProject(p.id));
                _snack(context, err);
              }
            })),
          ]),
        ] else if (p.plan == 'streaming') ...[
          PrimaryButton(label: 'Sell to a streamer', icon: '📡', height: 48, onTap: () => _openStreamerSale(context, p)),
        ] else ...[
          Row(children: [
            Expanded(child: PrimaryButton(label: p.releaseWeek > 0 ? 'Change date' : 'Date release', icon: '📅', height: 48, onTap: () => _openDatePicker(context, p))),
            const SizedBox(width: 8),
            Expanded(child: GhostButton(label: 'P&A +', onTap: () => _openMarketing(context, p))),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: GhostButton(label: p.tested ? 'Screened ✓' : 'Test screening · ${_m(g.assetLevel('screening') > 0 ? 0.6 : 1.2)}', onTap: p.tested ? null : () {
              final err = c.run((x) => x.testScreening(p.id));
              _snack(context, err, ok: 'Screening report is in.');
            })),
            const SizedBox(width: 8),
            Expanded(child: GhostButton(label: p.reshootBonus > 0 ? 'Reshot ✓' : 'Order reshoots · ${_m(p.budget * 0.12)}', onTap: p.reshootBonus > 0 ? null : () {
              final err = c.run((x) => x.beginReshoot(p.id));
              _snack(context, err, ok: 'Reshoots scheduled.');
            })),
          ]),
          if (p.reshootBonus > 0) Padding(padding: const EdgeInsets.only(top: 7), child: Text('Reshoot bonus +${p.reshootBonus.toStringAsFixed(1)} quality.', style: t.bodySmall?.copyWith(color: pal.green, fontSize: 11.5))),
        ],
      ]),
    );
  }

  String _phaseCopy(Project p) => switch (p.phase) {
        'pre' => 'Pre-production: casting, sets and script work.',
        'shoot' => 'Principal photography. Overrun risk is live.',
        'post' => 'Post-production: edit, sound, score and visual effects.',
        'reshoot' => 'Reshoots are under way to lift the final cut.',
        _ => '',
      };

  Widget _metric(BuildContext context, String label, String value, Color color) {
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: t.labelSmall?.copyWith(fontSize: 8.8)),
      const SizedBox(height: 3),
      Text(value, style: t.titleLarge?.copyWith(fontSize: 21, color: color)),
    ]);
  }

  Future<void> _openDatePicker(BuildContext context, Project p) async {
    await showBowSheet<void>(context, builder: (ctx) => _DatePickerSheet(c: c, project: p));
  }

  Future<void> _openMarketing(BuildContext context, Project p) async {
    await showBowSheet<void>(context, builder: (ctx) => _MarketingSheet(c: c, project: p));
  }

  Future<void> _openStreamerSale(BuildContext context, Project p) async {
    await showBowSheet<void>(context, builder: (ctx) => _StreamerSaleSheet(c: c, project: p));
  }
}

extension on Project {
  bool overrunOrNot() => budget > budget0 + 0.05;
}

class _DatePickerSheet extends StatelessWidget {
  const _DatePickerSheet({required this.c, required this.project});
  final GameController c;
  final Project project;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final g = c.engine!.g;
    final down = (project.marketing * 0.25 - project.marketingPaid).clamp(0.0, 1e9);
    final weeks = [for (var i = 0; i < 12; i++) g.week + i];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Date the release', style: t.headlineMedium), Text('"${project.title}" · P&A down payment ${_m(down)}', style: t.bodySmall)])), IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close, color: p.muted))]),
        const SizedBox(height: 8),
        Flexible(child: ListView.separated(
          shrinkWrap: true,
          itemCount: weeks.length,
          separatorBuilder: (_, __) => const SizedBox(height: 7),
          itemBuilder: (context, i) {
            final w = weeks[i];
            final holiday = g.isHolidayWeek(w);
            final rivals = g.rivals.fold(0, (s, r) => s + r.slate.where((x) => x.week == w && x.opening >= 25).length);
            final rivalsSmall = g.rivals.fold(0, (s, r) => s + r.slate.where((x) => x.week == w && x.opening < 25).length);
            final season = g.seasonOf(w);
            final selected = project.releaseWeek == w;
            return BowCard(
              highlight: selected,
              padding: const EdgeInsets.fromLTRB(13, 10, 10, 10),
              onTap: () {
                final err = c.run((e) => e.scheduleRelease(project.id, w));
                _snack(context, err, ok: 'Dated for ${g.weekLabel(w)}.');
                if (err.isEmpty) Navigator.pop(context);
              },
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(g.weekLabel(w), style: t.titleSmall?.copyWith(fontSize: 14)),
                  const SizedBox(height: 3),
                  Text('Season ${season.toStringAsFixed(2)}×${holiday ? ' · holiday +18%' : ''}${i == 0 ? ' · this week' : ''}', style: t.bodySmall?.copyWith(fontSize: 11.5)),
                ])),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  if (rivals > 0) Tag('$rivals BIG RIVAL${rivals == 1 ? '' : 'S'}', color: p.red) else if (rivalsSmall > 0) Tag('$rivalsSmall opener${rivalsSmall == 1 ? '' : 's'}', color: p.gold) else Tag('OPEN WEEKEND', color: p.green),
                  const SizedBox(height: 5),
                  Text('${g.weekOfYear == 1 ? 52 : (w - 1) % 52 + 1}/52', style: t.labelSmall?.copyWith(fontSize: 9.5)),
                ]),
                const SizedBox(width: 4),
                Icon(selected ? Icons.check_circle : Icons.chevron_right, size: 19, color: selected ? p.ember : p.muted),
              ]),
            );
          },
        )),
      ]),
    );
  }
}

class _MarketingSheet extends StatefulWidget {
  const _MarketingSheet({required this.c, required this.project});
  final GameController c;
  final Project project;

  @override
  State<_MarketingSheet> createState() => _MarketingSheetState();
}

class _MarketingSheetState extends State<_MarketingSheet> {
  late double _amount = widget.project.marketing;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final proj = widget.project;
    final e = widget.c.engine!;
    final s = GameData.scale(proj.scale);
    final max = r1(s.bMax * s.mktRate * 2.2);
    final delta = _amount - proj.marketing;
    final down = delta * 0.25;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text('Add marketing', style: t.headlineMedium)), IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close, color: p.muted))]),
        Text('"${proj.title}" · current P&A ${_m(proj.marketing)} · recommended ${_m(e.recommendedMarketing(proj.budget, proj.scale))}', style: t.bodySmall),
        const SizedBox(height: 14),
        Row(children: [Text('New P&A budget', style: t.titleSmall), const Spacer(), Text(_m(_amount), style: t.titleMedium?.copyWith(color: p.gold, fontFamily: 'monospace'))]),
        Slider(value: _amount.clamp(proj.marketing, max <= proj.marketing ? proj.marketing + 1 : max), min: proj.marketing, max: max <= proj.marketing ? proj.marketing + 1 : max, onChanged: (v) => setState(() => _amount = r1(v))),
        Text('Additional cash needed now: ${_m(down <= 0 ? 0 : down)}. The rest is paid at release.', style: t.bodySmall?.copyWith(fontSize: 12)),
        const SizedBox(height: 8),
        Text('Marketing has diminishing returns above \$45M. Past the recommended level the opening still rises, but more slowly.', style: t.bodySmall?.copyWith(fontSize: 11.5)),
        const SizedBox(height: 14),
        PrimaryButton(label: 'Confirm P&A ${_m(_amount)}', height: 48, onTap: () {
          final err = widget.c.run((x) => x.setProjectMarketing(proj.id, _amount));
          _snack(context, err, ok: 'Marketing budget updated.');
          if (err.isEmpty) Navigator.pop(context);
        }),
      ]),
    );
  }
}

class _StreamerSaleSheet extends StatelessWidget {
  const _StreamerSaleSheet({required this.c, required this.project});
  final GameController c;
  final Project project;

  double _offer(double generosity) {
    final genre = GameData.genre(project.genre);
    return r1((project.budget * 0.9 + project.marketing) * generosity * (0.65 + project.qualityOverall / 140) * genre.mass);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Sell to a streamer', style: t.headlineMedium), Text('"${project.title}" · one buyer, one lump sum, no theatrical upside', style: t.bodySmall)])), IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close, color: p.muted))]),
        const SizedBox(height: 10),
        Flexible(child: ListView.separated(
          shrinkWrap: true,
          itemCount: GameData.platforms.length,
          separatorBuilder: (_, __) => const SizedBox(height: 7),
          itemBuilder: (context, i) {
            final plat = GameData.platforms[i];
            return BowCard(
              padding: const EdgeInsets.fromLTRB(13, 10, 12, 10),
              onTap: () {
                final err = c.run((e) => e.sellToStreamer(project.id, plat.id));
                _snack(context, err, ok: 'Sold "${project.title}" to ${plat.name}.');
                if (err.isEmpty) Navigator.pop(context);
              },
              child: Row(children: [
                Container(width: 34, height: 34, alignment: Alignment.center, decoration: BoxDecoration(color: p.ember.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(9)), child: Text(plat.glyph, style: TextStyle(color: p.ember, fontWeight: FontWeight.w900, fontSize: 16))),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(plat.name, style: t.titleSmall), Text('${plat.desc} · renews at ${plat.subsBase}%', style: t.bodySmall?.copyWith(fontSize: 11.3), maxLines: 2, overflow: TextOverflow.ellipsis)])),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(_m(_offer(plat.generosity)), style: t.titleMedium?.copyWith(color: p.gold, fontSize: 14)), Text('OFFER', style: t.labelSmall?.copyWith(fontSize: 8.5))]),
              ]),
            );
          },
        )),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// SERIES
// ═══════════════════════════════════════════════════════════════════════════
class _SeriesDesk extends StatelessWidget {
  const _SeriesDesk({required this.c});
  final GameController c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final g = c.engine!.g;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _DeskHead(index: 3, title: 'Series', subtitle: 'Order seasons, watch them air, then sell or keep them exclusive', trailing: _weekStamp(context, g)),
        PrimaryButton(label: 'Order a new series', icon: '📺', height: 48, onTap: () => showBowSheet<void>(context, builder: (_) => _SeriesOrderSheet(c: c))),
        const SizedBox(height: 14),
        if (g.series.isEmpty)
          EmptyState(glyph: '📺', title: 'No series ordered', body: 'Episodic TV builds recurring income, wins subscribers and keeps your studio in the conversation every week.', actionLabel: 'Order a series', action: () => showBowSheet<void>(context, builder: (_) => _SeriesOrderSheet(c: c)))
        else
          for (final show in g.series.reversed) ...[
            BowCard(
              padding: const EdgeInsets.all(15),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(GameData.genre(show.genre).glyph, style: const TextStyle(fontSize: 19)), const SizedBox(width: 8),
                  Expanded(child: Text('${GameData.genre(show.genre).name} · ${GameData.seriesFormats.firstWhere((f) => f.id == show.formatId, orElse: () => GameData.seriesFormats.first).name}', style: t.labelMedium?.copyWith(color: p.gold, fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis)),
                  Tag('S${show.season} · ${show.phase.toUpperCase()}', color: switch (show.phase) { 'ended' => p.green, 'dev' || 'airing' => p.ember, 'exclusive' => p.blue, _ => p.muted }),
                ]),
                const SizedBox(height: 8),
                Text(show.title, style: t.headlineSmall?.copyWith(fontSize: 21)),
                const SizedBox(height: 4),
                Text('${show.episodes} episodes · ${_m(show.episodeCost)}/episode · ${GameData.platform(show.platformId).name} · quality ${show.quality.round()}', style: t.bodySmall?.copyWith(fontSize: 12)),
                const SizedBox(height: 10),
                if (show.phase == 'dev') ...[
                  Text('In development · ${show.weeksLeft} week${show.weeksLeft == 1 ? '' : 's'} to premiere', style: t.bodySmall),
                  const SizedBox(height: 6),
                  Meter(value: 1 - show.weeksLeft / 3, color: p.gold),
                ] else if (show.phase == 'airing') ...[
                  Text('Airing now · ${show.airWeeks} episode${show.airWeeks == 1 ? '' : 's'} left this season', style: t.bodySmall),
                  const SizedBox(height: 6),
                  Meter(value: 1 - show.airWeeks / show.episodes.clamp(1, 99), color: p.ember),
                ] else
                  Text('${show.totalViewers.toStringAsFixed(0)}M cumulative viewers · lifetime revenue ${_m(show.revenue)}${show.phase == 'ended' ? ' · buyout worth ${_m(show.dealValue)}' : ''}', style: t.bodySmall?.copyWith(fontSize: 12)),
                if (show.phase == 'ended' || show.phase == 'exclusive' || show.phase == 'sold') ...[
                  const SizedBox(height: 11),
                  Row(children: [
                    if (show.phase == 'ended') ...[
                      Expanded(child: PrimaryButton(label: 'Sell · ${_m(show.dealValue)}', height: 46, onTap: () {
                        final err = c.run((e) => e.sellSeries(show.id));
                        _snack(context, err, ok: 'Sold "${show.title}".');
                      })),
                      const SizedBox(width: 7),
                      if (g.assetLevel('streamer') > 0) Expanded(child: GhostButton(label: 'Keep exclusive', onTap: () {
                        final err = c.run((e) => e.sellSeries(show.id, exclusive: true));
                        _snack(context, err, ok: '"${show.title}" is now exclusive to your streamer.');
                      })),
                    ] else
                      Expanded(child: Text(show.phase == 'exclusive' ? 'Streaming exclusively on your platform every week.' : 'Sold. The buyer holds all rights.', style: t.bodySmall?.copyWith(fontSize: 11.5))),
                    const SizedBox(width: 7),
                    if (show.phase != 'ended' || g.assetLevel('streamer') == 0)
                      GhostButton(label: 'Renew · ${_m(show.seasonCost * 0.25)}', onTap: () {
                        final err = c.run((e) => e.renewSeries(show.id));
                        _snack(context, err, ok: 'Renewed for season ${show.season + 1}.');
                      }),
                  ]),
                ],
              ]),
            ),
            const SizedBox(height: 11),
          ],
      ],
    );
  }
}

class _SeriesOrderSheet extends StatefulWidget {
  const _SeriesOrderSheet({required this.c});
  final GameController c;

  @override
  State<_SeriesOrderSheet> createState() => _SeriesOrderSheetState();
}

class _SeriesOrderSheetState extends State<_SeriesOrderSheet> {
  final _title = TextEditingController();
  String _genre = 'drama', _format = 'standard', _platform = 'streamflix';
  int _episodes = 8;
  double _epCost = 4.0;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final g = widget.c.engine!.g;
    final fmt = GameData.seriesFormats.firstWhere((f) => f.id == _format);
    final upfront = r1(_epCost * _episodes * 0.25);
    final genreChoices = [...GameData.genres.map((x) => x.id), 'reality', 'documentary'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [Expanded(child: Text('Order a series', style: t.headlineMedium)), IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close, color: p.muted))]),
        const SizedBox(height: 6),
        Flexible(child: ListView(shrinkWrap: true, children: [
          TextField(controller: _title, textCapitalization: TextCapitalization.words, maxLength: 40, decoration: const InputDecoration(labelText: 'Series title', counterText: '')),
          const SizedBox(height: 14),
          const SectionLabel('Genre'),
          Wrap(spacing: 8, runSpacing: 8, children: [for (final id in genreChoices) PillButton(label: GameData.genre(id).name, selected: _genre == id, dense: true, onTap: () => setState(() => _genre = id))]),
          const SizedBox(height: 14),
          const SectionLabel('Format'),
          for (final f in GameData.seriesFormats) ...[
            BowCard(padding: const EdgeInsets.all(12), highlight: _format == f.id, onTap: () => setState(() => _format = f.id), child: Row(children: [Text(f.glyph, style: const TextStyle(fontSize: 18)), const SizedBox(width: 9), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(f.name, style: t.titleSmall), Text(f.desc, style: t.bodySmall?.copyWith(fontSize: 11.5))])), Text('${(f.costMult * 100).round()}%', style: t.labelSmall?.copyWith(color: p.gold))])),
            const SizedBox(height: 6),
          ],
          const SizedBox(height: 8),
          const SectionLabel('Platform'),
          Wrap(spacing: 8, runSpacing: 8, children: [for (final plat in GameData.platforms.take(6)) PillButton(label: plat.name, selected: _platform == plat.id, dense: true, onTap: () => setState(() => _platform = plat.id))]),
          const SizedBox(height: 6),
          Text(GameData.platform(_platform).desc, style: t.bodySmall?.copyWith(fontSize: 11.5)),
          const SizedBox(height: 12),
          Row(children: [Text('Episodes', style: t.titleSmall), const Spacer(), Text('$_episodes', style: t.titleMedium?.copyWith(color: p.gold, fontFamily: 'monospace'))]),
          Slider(value: _episodes.toDouble().clamp(2, 16), min: 2, max: 16, divisions: 14, onChanged: (v) => setState(() => _episodes = v.round())),
          Row(children: [Text('Budget per episode', style: t.titleSmall), const Spacer(), Text(_m(_epCost), style: t.titleMedium?.copyWith(color: p.gold, fontFamily: 'monospace'))]),
          Slider(value: _epCost.clamp(0.5, 20), min: 0.5, max: 20, onChanged: (v) => setState(() => _epCost = r1(v))),
          Text('Season production cost ${_m(_epCost * _episodes * fmt.costMult)} · due now ${_m(upfront)}. The rest is spent during development. Higher episode budgets lift quality and licence income.', style: t.bodySmall?.copyWith(fontSize: 11.5)),
        ])),
        const SizedBox(height: 10),
        PrimaryButton(label: 'Order season · ${_m(upfront)} now', icon: '📺', onTap: () {
          final err = widget.c.run((e) => e.startSeries(title: _title.text, genre: _genre, formatId: _format, platformId: _platform, episodes: _episodes, episodeCost: _epCost));
          if (err.isNotEmpty) {
            showBowSnack(context, err, error: true);
          } else if (g.series.isNotEmpty) {
            Navigator.pop(context);
          }
        }),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// GAME STUDIO
// ═══════════════════════════════════════════════════════════════════════════
class _GamesDesk extends StatelessWidget {
  const _GamesDesk({required this.c});
  final GameController c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final g = c.engine!.g;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _DeskHead(index: 4, title: 'Game Studio', subtitle: 'Publish your own games, license platforms and build hardware', trailing: _weekStamp(context, g)),
        PrimaryButton(label: 'Start a new game', icon: '🎮', height: 48, onTap: () => showBowSheet<void>(context, builder: (_) => _GameOrderSheet(c: c))),
        const SizedBox(height: 14),
        if (g.games.isEmpty)
          EmptyState(glyph: '🎮', title: 'No games in the pipeline', body: 'Games are a second revenue engine. Start small on mobile, then grow into PC and console.', actionLabel: 'Start a game', action: () => showBowSheet<void>(context, builder: (_) => _GameOrderSheet(c: c)))
        else
          for (final game in g.games.reversed) ...[
            BowCard(
              padding: const EdgeInsets.all(15),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(GameEngine.gamePlatforms.firstWhere((x) => x.id == game.platformId, orElse: () => GameEngine.gamePlatforms.first).glyph, style: const TextStyle(fontSize: 19)), const SizedBox(width: 8),
                  Expanded(child: Text('${GameData.genre(game.genre).name} · ${GameEngine.gamePlatforms.firstWhere((x) => x.id == game.platformId, orElse: () => GameEngine.gamePlatforms.first).name} · ${GameEngine.devHouses.firstWhere((x) => x.id == game.devHouse, orElse: () => GameEngine.devHouses.first).name}', style: t.labelMedium?.copyWith(color: p.gold, fontSize: 9.8), maxLines: 1, overflow: TextOverflow.ellipsis)),
                  Tag(game.phase == 'dev' ? 'IN DEV' : (game.phase == 'released' ? 'ON SALE' : 'CATALOG'), color: game.phase == 'dev' ? p.ember : p.green),
                ]),
                const SizedBox(height: 8),
                Text(game.title, style: t.headlineSmall?.copyWith(fontSize: 21)),
                const SizedBox(height: 4),
                if (game.phase == 'dev') ...[
                  Text('${game.weeksLeft} weeks to gold master · budget ${_m(game.budget)} · spent ${_m(game.spent)}', style: t.bodySmall?.copyWith(fontSize: 12)),
                  const SizedBox(height: 7),
                  Meter(value: 1 - game.weeksLeft / game.totalWeeks.clamp(1, 99), color: p.gold),
                  const SizedBox(height: 5),
                  Text('Quality target ${game.quality.round()}/100 before review noise.', style: t.bodySmall?.copyWith(fontSize: 11.5)),
                ] else ...[
                  Row(children: [
                    Expanded(child: Text('Review score', style: t.labelSmall)),
                    Text('${game.score.round()}/100', style: t.titleMedium?.copyWith(color: game.score >= 75 ? p.green : p.gold)),
                    const SizedBox(width: 14),
                    Expanded(child: Text('Lifetime revenue', style: t.labelSmall)),
                    Text(_m(game.revenue), style: t.titleMedium?.copyWith(color: p.gold)),
                  ]),
                  const SizedBox(height: 7),
                  Meter(value: game.score / 100, color: p.green),
                  const SizedBox(height: 5),
                  Text(game.phase == 'released' ? 'On sale · ${_m(game.weeklySales)} this week' : 'Sales tail ended · ${game.units}M units shipped', style: t.bodySmall?.copyWith(fontSize: 11.5)),
                ],
              ]),
            ),
            const SizedBox(height: 11),
          ],
        const SizedBox(height: 8),
        BowCard(padding: const EdgeInsets.all(14), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('🎛', style: TextStyle(fontSize: 18)), const SizedBox(width: 9),
          Expanded(child: Text('Build engine tech, a game studio HQ, handheld hardware or a first-party console in Studio → Lot & Assets. Each raises quality, cuts cost or pays royalties every week.', style: t.bodySmall?.copyWith(fontSize: 12))),
        ])),
      ],
    );
  }
}

class _GameOrderSheet extends StatefulWidget {
  const _GameOrderSheet({required this.c});
  final GameController c;

  @override
  State<_GameOrderSheet> createState() => _GameOrderSheetState();
}

class _GameOrderSheetState extends State<_GameOrderSheet> {
  final _title = TextEditingController();
  String _genre = 'action', _platform = 'pc', _house = 'partner';
  double _target = 72;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final house = GameEngine.devHouses.firstWhere((x) => x.id == _house);
    final plat = GameEngine.gamePlatforms.firstWhere((x) => x.id == _platform);
    final weeks = ((house.minWeeks + house.maxWeeks) / 2).round();
    final budget = r1((house.cost * 0.25 + plat.cost * 0.25 + _target * 0.45) * (1 - widget.c.engine!.productionDiscount * 0.3));
    const genres = ['action', 'scifi', 'fantasy', 'horror', 'comedy', 'sports'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [Expanded(child: Text('Start a game', style: t.headlineMedium)), IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close, color: p.muted))]),
        const SizedBox(height: 6),
        Flexible(child: ListView(shrinkWrap: true, children: [
          TextField(controller: _title, textCapitalization: TextCapitalization.words, maxLength: 40, decoration: const InputDecoration(labelText: 'Game title', counterText: '')),
          const SizedBox(height: 14),
          const SectionLabel('Genre'),
          Wrap(spacing: 8, runSpacing: 8, children: [for (final id in genres) PillButton(label: GameData.genre(id).name, selected: _genre == id, dense: true, onTap: () => setState(() => _genre = id))]),
          const SizedBox(height: 14),
          const SectionLabel('Platform'),
          for (final gp in GameEngine.gamePlatforms) ...[
            BowCard(padding: const EdgeInsets.all(12), highlight: _platform == gp.id, onTap: () => setState(() => _platform = gp.id), child: Row(children: [Text(gp.glyph, style: const TextStyle(fontSize: 18)), const SizedBox(width: 9), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(gp.name, style: t.titleSmall), Text(gp.blurb, style: t.bodySmall?.copyWith(fontSize: 11.5))])), Text('${gp.mult.toStringAsFixed(2)}×', style: t.labelMedium?.copyWith(color: p.gold))])),
            const SizedBox(height: 6),
          ],
          const SizedBox(height: 8),
          const SectionLabel('Developer'),
          Row(children: [for (final h in GameEngine.devHouses) ...[Expanded(child: PillButton(label: h.name.split(' ').first, selected: _house == h.id, dense: true, onTap: () => setState(() => _house = h.id))), if (h.id != 'elite') const SizedBox(width: 7)]]),
          const SizedBox(height: 6),
          Text('${house.name}: base quality ${house.quality.round()}, ${house.minWeeks}–${house.maxWeeks} weeks, licence cost ${_m(house.cost)}.', style: t.bodySmall?.copyWith(fontSize: 11.5)),
          const SizedBox(height: 12),
          Row(children: [Text('Quality target', style: t.titleSmall), const Spacer(), Text('${_target.round()}', style: t.titleMedium?.copyWith(color: p.gold, fontFamily: 'monospace'))]),
          Slider(value: _target, min: 45, max: 90, onChanged: (v) => setState(() => _target = v.roundToDouble())),
          Text('Estimated budget ${_m(budget)} · about $weeks weeks · first cheque ${_m(budget * 0.4)} now. Review score adds noise and drives launch sales.', style: t.bodySmall?.copyWith(fontSize: 11.5, color: p.muted)),
        ])),
        const SizedBox(height: 10),
        PrimaryButton(label: 'Greenlight game · ${_m(budget * 0.4)} now', icon: '🎮', onTap: () {
          final err = widget.c.run((e) => e.startGame(title: _title.text, genre: _genre, platformId: _platform, devHouse: _house, qualityTarget: _target));
          if (err.isNotEmpty) {
            showBowSnack(context, err, error: true);
          } else {
            Navigator.pop(context);
          }
        }),
      ]),
    );
  }
}
