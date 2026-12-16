/// The simulation engine. One mutable [GameState], one weekly tick, every
/// dollar through [earn] / [spend]. No Flutter imports: this runs headless.
library;

import 'dart:math';
import 'dart:math' as math;
import 'data.dart';
import 'models.dart';
import 'rules.dart';

extension _FirstOrNullX<T> on Iterable<T> {
  T? get firstOrNullX {
    for (final item in this) {
      return item;
    }
    return null;
  }
}

class LeverDef {
  const LeverDef(this.id, this.name, this.glyph, this.cost, this.blurb, {this.income = false});
  final String id, name, glyph, blurb;
  final double cost;
  final bool income;
}

class DevHouseDef {
  const DevHouseDef(this.id, this.name, this.minWeeks, this.maxWeeks, this.quality, this.cost);
  final String id, name;
  final int minWeeks, maxWeeks;
  final double quality, cost;
}

class GamePlatformDef {
  const GamePlatformDef(this.id, this.name, this.glyph, this.cost, this.mult, this.blurb);
  final String id, name, glyph, blurb;
  final double cost, mult;
}

class GreenlightRequest {
  GreenlightRequest({
    required this.ideaId,
    required this.title,
    required this.budget,
    required this.marketing,
    required this.directorId,
    required this.writerId,
    required this.producerId,
    required this.castIds,
    this.rating = 'PG-13',
    this.pattern = 'wide',
    this.rollout = 'day',
    this.window = 45,
    this.imax = false,
    this.premium = false,
    this.soundtrack = false,
    this.foreignLang = false,
    this.aiCast = false,
    this.aiScript = false,
    this.scriptPolish = false,
    this.insured = false,
    this.presales = false,
    this.coProd = false,
    this.location = 'home',
    this.theme = '',
    this.plan = 'theatrical',
    this.franchiseName = '',
  });
  int ideaId, directorId, writerId, producerId, window;
  String title, rating, pattern, rollout, location, theme, plan, franchiseName;
  List<int> castIds;
  double budget, marketing;
  bool imax, premium, soundtrack, foreignLang, aiCast, aiScript, scriptPolish, insured, presales, coProd;
}

class GameEngine {
  GameEngine(this.g, {Random? rng}) : rng = rng ?? Random();

  GameState g;
  Random rng;

  static const List<LeverDef> levers = [
    LeverDef('screens', 'Screen expansion', '🎞', 7, 'More prints and shows on a live run. +10% weekly gross per level.'),
    LeverDef('pricing', 'Event pricing', '🎟', 5, 'Premium pricing on PLF and holiday shows. +5% weekly gross per level.'),
    LeverDef('intl', 'International blitz', '🌍', 6, 'Day-and-date dubs and press in cold territories. +6% weekly gross per level.'),
    LeverDef('merch', 'Merch window', '👕', 4, 'Character licensing while the picture is hot. Pays 3% of weekly gross per level.', income: true),
    LeverDef('corridor', 'Booking corridor', '📅', 9, 'Lock a clear weekend corridor for the slate. +5% weekly gross while active.'),
    LeverDef('tuesday', 'Discount Tuesday', '🍿', 3, 'A circuit-wide price programme. +4% weekly gross per level.'),
  ];

  static const List<DevHouseDef> devHouses = [
    DevHouseDef('inhouse', 'In-house team', 8, 12, 55, 12),
    DevHouseDef('partner', 'Partner studio', 6, 9, 72, 30),
    DevHouseDef('elite', 'Elite AAA house', 5, 8, 88, 70),
  ];

  static const List<GamePlatformDef> gamePlatforms = [
    GamePlatformDef('mobile', 'Mobile', '📱', 8, 0.9, 'Low cost, fast ship, steady ad and IAP revenue.'),
    GamePlatformDef('pc', 'PC', '💻', 22, 1.35, 'Strong critical ceiling and a modding community.'),
    GamePlatformDef('console', 'Console', '🎮', 45, 1.95, 'Massive launch momentum and AAA retail.'),
  ];

  // ── Construction ─────────────────────────────────────────────────────────
  static GameState createGame({
    required String name,
    String archId = 'producer',
    String scenarioId = 'standard',
    String difficultyId = 'normal',
    bool sandbox = false,
    Random? rng,
  }) {
    final arch = GameData.archetypes.firstWhere((a) => a.id == archId, orElse: () => GameData.archetypes[1]);
    final scen = GameData.scenarios.firstWhere((s) => s.id == scenarioId, orElse: () => GameData.scenarios[1]);
    final s = GameState(
      studioName: name.trim().isEmpty ? 'Parallax Pictures' : name.trim(),
      archId: arch.id,
      scenario: scen.id,
      difficulty: difficultyId,
      sandbox: sandbox,
      cash: r1((arch.cash + scen.cash) * 10) / 10,
      debt: scen.debt,
      rep: GameRules.clamp((arch.rep + scen.rep).toDouble(), 5, 99),
      overhead: arch.overhead + scen.overhead,
      flopPenalty: arch.flopPenalty + scen.flopPenalty,
      devBonus: arch.devBonus + scen.devBonus,
      talent: const [],
      ideas: const [],
      rivals: const [],
      board: const [],
      stock: StockState(),
      seed: (DateTime.now().millisecondsSinceEpoch % 0xFFFFFF).toRadixString(36).toUpperCase(),
      lastSavedAt: DateTime.now().millisecondsSinceEpoch,
    );
    final e = GameEngine(s, rng: rng ?? Random());
    e._bootstrap();
    return s;
  }

  void _bootstrap() {
    for (final r in GameData.rivals) {
      g.rivals.add(RivalStudio(name: r.name, glyph: r.glyph, style: r.style, blurb: r.blurb, aggression: r.aggression));
    }
    for (var i = 0; i < GameData.genres.length; i++) {
      g.trends[GameData.genres[i].id] = 0.9 + rng.nextDouble() * 0.2;
    }
    _seedTalent();
    _refreshIdeas(force: true);
    for (var i = 0; i < 4; i++) {
      _generateRivalSlate(g.week + i);
    }
    final traits = [
      ['Vera Kessler', 'ex-studio head', false],
      ['Alden Price', 'money hawk', true],
      ['Solomon Rae', 'legend producer', false],
    ];
    for (final t in traits) {
      g.board.add(BoardMember(name: t[0] as String, trait: t[1] as String, hawk: t[2] as bool, approval: 50 + rng.nextInt(15).toDouble()));
    }
    g.boardApproval = 55;
    if (g.scenario == 'franchise') {
      g.franchises.add(Franchise(name: 'The Meridian Saga', genre: 'scifi', entries: 2, fatigue: 0.15, bestGross: 180));
    }
    if (g.scenario == 'turnaround') g.rep = (g.rep - 6).clamp(5, 99).toDouble();
    log('🎬 ${g.studioName} is founded. ${g.sandbox ? 'Sandbox mode: no bankruptcy.' : 'Build a slate, win the weekend, grow an empire.'}', 'gold');
    log('💡 Tip: find a script in Create, greenlight it, then date the release in Productions.', '');
  }

  // ── Ledger: the only writers of cash ─────────────────────────────────────
  void earn(String cat, double amount) {
    if (amount == 0) return;
    final a = r1(amount);
    g.cash = r1(g.cash + a);
    g.weekTx[cat] = r1((g.weekTx[cat] ?? 0) + a);
  }

  void spend(String cat, double amount) {
    if (amount == 0) return;
    final a = r1(amount);
    g.cash = r1(g.cash - a);
    g.weekTx[cat] = r1((g.weekTx[cat] ?? 0) - a);
  }

  void log(String text, [String kind = '']) {
    g.news.insert(0, NewsItem(g.week, text, kind));
    if (g.news.length > 160) g.news.removeRange(160, g.news.length);
  }

  double weekNet() => GameRules.netLedger(g.weekTx);

  // ── Helpers ──────────────────────────────────────────────────────────────
  double _gauss() {
    var u = 0.0;
    var v = 0.0;
    while (u == 0) {
      u = rng.nextDouble();
    }
    while (v == 0) {
      v = rng.nextDouble();
    }
    return sqrt(-2 * math.log(u)) * cos(2 * pi * v);
  }

  String _pick(List<String> list) => list[rng.nextInt(list.length)];
  int _rint(int a, int b) => a + rng.nextInt(b - a + 1);
  bool _chance(double p) => rng.nextDouble() < p;

  void _rep(double delta) {
    if (delta == 0) return;
    if (delta < 0) {
      final shield = (g.assetLevel('security') * 0.08 + g.assetLevel('pr') * 0.07).clamp(0.0, 0.5);
      delta *= 1 - shield;
    }
    g.rep = GameRules.clamp(g.rep + delta, 5, 99);
  }

  void _approve(double delta) => g.boardApproval = GameRules.clamp(g.boardApproval + delta, 5, 95);

  double _lv(String id) => g.assetLevel(id).toDouble();

  double get openingBonus => _sumBonus((a) => a.openBonus);
  double get legsBonus => _sumBonus((a) => a.legsBonus);
  double get grossBonus => _sumBonus((a) => a.grossBonus).clamp(0.0, 0.45);
  double get productionDiscount => _sumBonus((a) => a.prodDiscount).clamp(0.0, 0.35);
  double get qualityBonus => _sumBonus((a) => a.qualityBonus).clamp(0.0, 16.0);
  double get overrunCut => _sumBonus((a) => a.overrunCut).clamp(0.0, 0.45);

  double _sumBonus(double Function(AssetDef) f) {
    var total = 0.0;
    g.assets.forEach((id, level) {
      final def = GameData.asset(id);
      if (def != null) total += f(def) * level;
    });
    return total;
  }

  int _abilityIndex(Talent? t) {
    if (t == null) return -1;
    return GameData.abilityNames.indexOf(t.ability);
  }

  double _abilityCritic(Project p) {
    var v = 0.0;
    for (final id in [p.directorId, p.writerId, p.producerId, ...p.castIds]) {
      final a = _abilityIndex(g.talentById(id));
      if (a == 1) v += 3;
      if (a == 7) v += 2;
      if (a == 8) v += 2;
    }
    return v;
  }

  double _abilityAudience(Project p) {
    var v = 0.0;
    for (final id in [p.writerId, ...p.castIds]) {
      final a = _abilityIndex(g.talentById(id));
      if (a == 2) v += 3;
      if (a == 7) v += 1;
      if (a == 11) v += 2;
    }
    return v;
  }

  double _abilityLegs(Project p) {
    var v = 0.0;
    for (final id in [p.directorId, ...p.castIds]) {
      final a = _abilityIndex(g.talentById(id));
      if (a == 3) v += 0.12;
      if (a == 13) v += 0.15;
    }
    return v.clamp(0.0, 0.3);
  }

  double _abilityOverall(Project p) {
    var v = 0.0;
    for (final id in [p.directorId, p.writerId, p.producerId, ...p.castIds]) {
      final a = _abilityIndex(g.talentById(id));
      if (a == 7) v += 3;
    }
    return v;
  }

  double _abilityOpening(Project p) {
    var v = 0.0;
    for (final id in [p.directorId, ...p.castIds]) {
      final a = _abilityIndex(g.talentById(id));
      if (a == 0) v += 0.06;
      if (a == 12 && p.franchiseName.isNotEmpty) v += 0.10;
    }
    return v.clamp(0.0, 0.18);
  }

  double _overrunAbility(Project p) {
    var cut = 0.0;
    for (final id in [p.directorId, p.producerId]) {
      final a = _abilityIndex(g.talentById(id));
      if (a == 4) cut += 0.04;
      if (a == 5) cut += 0.05;
      if (a == 10) cut += 0.03;
    }
    return cut.clamp(0.0, 0.5);
  }

  double talentFee(Talent t, String scale) {
    final mult = switch (scale) { 'indie' => 0.55, 'tentpole' => 1.9, _ => 1.0 };
    final fee = t.role == 'actor' ? (0.8 + t.power * 1.9 + t.skill / 28) : (1.8 + t.skill / 16 + t.power * 0.4);
    return r1(fee * mult * (1 - productionDiscount * 0.3));
  }

  double devCostFor(Idea idea, {bool polish = false}) {
    final s = GameData.scale(idea.scale);
    var cost = s.devCost + (idea.hot ? 2.0 : 0.0) + (idea.owned ? 0.0 : idea.rights) + (polish ? s.devCost * 0.4 : 0.0);
    cost *= 1 - productionDiscount;
    return r1(max(0.6, cost - g.devBonus * 0.05));
  }

  double recommendedMarketing(double budget, String scale) {
    final mult = GameData.scale(scale).mktRate;
    return r1(max(1.0, budget * mult * 0.9));
  }

  double neededBudget(String genre, String scale) => GameData.scale(scale).bDefault * GameData.genre(genre).budgetBias;

  // ── Talent and ideas ─────────────────────────────────────────────────────
  void _seedTalent() {
    const counts = {'actor': 12, 'director': 5, 'writer': 5, 'producer': 5};
    counts.forEach((role, n) {
      for (var i = 0; i < n; i++) {
        g.talent.add(_genTalent(role, star: i < 2));
      }
    });
  }

  Talent _genTalent(String role, {bool star = false}) {
    final name = '${_pick(GameData.firstNames)} ${_pick(GameData.lastNames)}';
    final skill = (star ? 68 : 46) + rng.nextDouble() * (star ? 22 : 34);
    final power = role == 'actor' ? ((star ? 3.0 : 1.0) + rng.nextDouble() * (star ? 2.0 : 2.2)) : (role == 'director' ? rng.nextDouble() * 1.5 : rng.nextDouble());
    final ai = rng.nextInt(GameData.abilityNames.length);
    return Talent(
      id: g.newId(),
      name: name,
      role: role,
      skill: r1(skill),
      power: r1(power),
      fee: 0,
      genreFit: rng.nextDouble() < 0.72 ? GameData.genres[rng.nextInt(GameData.genres.length)].id : '',
      ability: GameData.abilityNames[ai],
      abilityBlurb: GameData.abilityBlurbs[ai],
      abilityKnown: false,
      age: 22 + rng.nextInt(30),
    );
  }

  void _refreshIdeas({bool force = false}) {
    var attempts = 0;
    while ((g.ideas.length < 6 || (force && g.ideas.length < 7)) && attempts < 20) {
      attempts++;
      final scale = _weightedScale();
      final genre = GameData.genres[rng.nextInt(GameData.genres.length)];
      final title = _pick(GameData.titles[genre.id]!).replaceAll(RegExp(r'[^A-Za-z0-9 &:!\-]'), '');
      final script = (44 + rng.nextDouble() * 50).roundToDouble() + (g.rep - 30) * 0.05;
      final theme = _chance(0.75) ? GameData.themes[rng.nextInt(GameData.themes.length)].id : '';
      final hot = _chance(0.18);
      final rights = r1((scale == 'indie' ? 2.0 : scale == 'mid' ? 4.5 : 9.0) * (0.7 + rng.nextDouble() * 0.7) + (hot ? 2 : 0));
      g.ideas.add(Idea(
        id: g.newId(), title: title, genre: genre.id, scale: scale,
        script: GameRules.clamp(script, 35, 96), rights: rights,
        blurb: GameData.blurbs[rng.nextInt(GameData.blurbs.length)], theme: theme, hot: hot,
      ));
    }
  }

  String _weightedScale() {
    final r = rng.nextDouble();
    if (r < 0.34) return 'indie';
    if (r < 0.83) return 'mid';
    return 'tentpole';
  }

  String optionIdea(int ideaId) {
    final idea = g.ideas.where((i) => i.id == ideaId).firstOrNullX;
    if (idea == null) return 'Script not found.';
    if (idea.owned) return 'You already own this script.';
    if (g.cash < idea.rights) return 'You need ${_m(idea.rights)} to option this script.';
    spend('development', idea.rights);
    idea.owned = true;
    if (g.tutorialStep == 0) g.tutorialStep = 1;
    log('📄 Optioned "${idea.title}" for ${_m(idea.rights)}. The script is yours to develop.', 'gold');
    return '';
  }

  String pitchIdea({required String title, required String genre, required String scale, required String theme}) {
    final clean = title.trim();
    if (clean.length < 2) return 'Give the pitch a title.';
    if (g.cash < 2.0) return 'A bespoke pitch costs \$2.0M.';
    spend('development', 2.0);
    final script = (55 + rng.nextDouble() * 25 + (g.devBonus * 0.3)).clamp(40.0, 96.0);
    g.ideas.insert(0, Idea(
      id: g.newId(), title: clean, genre: genre, scale: scale, script: script, rights: 0, owned: true,
      blurb: 'A bespoke pitch developed in-house.', theme: theme, hot: false,
    ));
    if (g.tutorialStep == 0) g.tutorialStep = 1;
    log('✍️ Pitched "$clean" ($genre, $scale) for \$2.0M. Script score $script.', 'gold');
    return '';
  }

  String signTalent(int talentId, {int films = 1}) {
    final t = g.talentById(talentId);
    if (t == null) return 'Talent not found.';
    final cost = r1(t.fee > 0 ? t.fee * films * 1.4 : 2.0 * films + t.power);
    if (g.cash < cost) return 'You need ${_m(cost)} for this deal.';
    spend('talent', cost);
    t.contractFilms += films;
    t.fee = r1(t.fee * 0.92);
    _rep(0.3);
    log('🖊 Signed ${t.name} to a $films-picture deal for ${_m(cost)}. Per-picture fee falls to ${_m(t.fee)}.', 'gold');
    return '';
  }

  // ── Greenlight and quality ───────────────────────────────────────────────
  double _scriptScore(Project p) {
    if (p.aiScript) return GameRules.clamp(56 + (p.scriptPolish ? 6 : 0), 20, 99);
    final w = g.talentById(p.writerId);
    if (w == null) return GameRules.clamp(p.script, 20, 99);
    final fit = w.genreFit == p.genre ? 1.25 : 0.9;
    final bonus = GameRules.clamp((w.skill - 52) / 4.2, -3, 11) * fit;
    return GameRules.clamp(p.script + bonus, 20, 99);
  }

  void _computeQuality(Project p) {
    final genre = GameData.genre(p.genre);
    final scale = GameData.scale(p.scale);
    final dir = g.talentById(p.directorId);
    final prod = g.talentById(p.producerId);
    final writer = g.talentById(p.writerId);
    final cast = p.castIds.map(g.talentById).whereType<Talent>().toList();
    final dirFit = dir != null && (dir.genreFit == p.genre || _abilityIndex(dir) == 6);
    final dirScore = dir == null ? 52.0 : dir.skill * (dirFit ? 1.1 : 0.95);
    final castScore = p.aiCast ? 58.0 : (cast.isEmpty ? 50.0 : cast.map((c) => c.skill).reduce((a, b) => a + b) / cast.length);
    final needed = neededBudget(p.genre, p.scale);
    final pv = GameRules.clamp(p.budget / needed, 0.55, 1.14);
    var prodScore = 52 + 48 * pv;
    if (prod != null) prodScore += GameRules.clamp((prod.skill - 55) / 6, -3, 7);
    var craft = 0.30 * _scriptScore(p) + 0.24 * dirScore + 0.22 * castScore + 0.24 * prodScore;
    if (p.aiScript) craft -= 4;
    craft += _abilityOverall(p);
    final favCast = cast.any((c) => _abilityIndex(c) == 6);
    if (favCast) craft += 3;
    final mood = p.theme.isEmpty ? 'neutral' : GameData.theme(p.theme)?.moodFor(p.genre) ?? 'neutral';
    if (mood == 'love') craft += 5;
    if (mood == 'clash') craft -= 4;
    craft += qualityBonus;
    if (g.assetLevel('vfx') > 0 && p.scale == 'tentpole') craft += 3;
    if (g.assetLevel('animation') > 0 && (p.genre == 'animation' || p.genre == 'fantasy')) craft += 2;
    if (p.soundtrack) craft += 1;
    craft += _gauss() * 4.5;
    final overall = GameRules.clamp(craft.roundToDouble(), 8, 97);
    var critic = overall + genre.critic + _abilityCritic(p) + GameData.rating(p.rating).critic;
    if (p.foreignLang) critic += 3;
    if (p.soundtrack) critic += 2;
    critic = GameRules.clamp((critic + _gauss() * 3).roundToDouble(), 5, 99);
    var aud = overall + genre.aud + _abilityAudience(p) + min(cast.fold(0.0, (s, c) => s + (p.aiCast ? 0 : c.power)), 8) * 1.2;
    if (p.aiCast) aud -= 9;
    if (p.foreignLang) aud -= 4;
    aud = GameRules.clamp((aud + _gauss() * 3).roundToDouble(), 5, 99);
    p.qualityOverall = GameRules.clamp(((overall + critic + aud) / 3).roundToDouble(), 8, 98);
    p.critic = critic;
    p.audience = aud;
    // A modest budget below tracking still produces a coherent picture.
    if (p.qualityOverall.isNaN) p.qualityOverall = scale.openBase.clamp(45.0, 60.0);
  }

  String greenlight(GreenlightRequest req) {
    final idea = g.ideas.where((i) => i.id == req.ideaId).firstOrNullX;
    if (idea == null) return 'That script is no longer available.';
    final scale = GameData.scale(idea.scale);
    if (req.budget < scale.bMin || req.budget > scale.bMax) return '${scale.name} budgets run ${_m(scale.bMin)}–${_m(scale.bMax)}.';
    if (g.talentById(req.directorId) == null && !req.aiScript) return 'Attach a director first.';
    if (!g.sandbox && req.budget >= 110 && g.boardApproval < 42) return 'The board will not approve a ${_m(req.budget)} tentpole at ${g.boardApproval.round()}% approval. Win them back with a smaller hit.';
    if (!g.sandbox && req.budget >= 120 && g.boardApproval < 50 && _chance(0.35)) return 'The board voted down this tentpole. Improve approval with hits or a smaller budget.';
    final director = g.talentById(req.directorId);
    final writer = req.aiScript ? null : g.talentById(req.writerId);
    final producer = g.talentById(req.producerId);
    if (director != null && !director.isFreeAt(g.week)) return '${director.name} is booked on another picture.';
    if (producer != null && !producer.isFreeAt(g.week)) return '${producer.name} is booked on another picture.';
    if (writer != null && !writer.isFreeAt(g.week)) return '${writer.name} is booked on another picture.';
    final cast = req.aiCast ? <Talent>[] : req.castIds.map(g.talentById).whereType<Talent>().toList();
    if (!req.aiCast && cast.isEmpty) return 'Cast at least one actor, or choose an AI ensemble.';
    if (cast.any((c) => !c.isFreeAt(g.week))) return 'One of your cast members is still booked.';

    var dev = devCostFor(idea, polish: req.scriptPolish);
    var fees = 0.0;
    for (final t in [director, writer, producer].whereType<Talent>()) {
      if (t.contractFilms > 0) {
        fees += r1(talentFee(t, idea.scale) * 0.35);
      } else {
        fees += talentFee(t, idea.scale);
      }
    }
    for (final c in cast) {
      final f = talentFee(c, idea.scale);
      fees += c.contractFilms > 0 ? r1(f * 0.35) : f;
    }
    if (req.insured) fees += r1(req.budget * 0.025);
    final upfront = r1(dev + fees);
    if (g.cash < upfront) return 'You need ${_m(upfront)} up front. You hold ${_m(g.cash)}.';
    if (req.plan != 'theatrical' && req.plan != 'streaming') return 'Pick a distribution plan.';
    final franchise = req.franchiseName.isEmpty ? null : g.franchises.where((f) => f.name == req.franchiseName).firstOrNullX;
    if (franchise != null && franchise.genre != idea.genre) return 'A ${franchise.name} picture must stay in ${franchise.genre}.';

    spend('development', dev);
    spend('talent', fees);
    final pre = _rint(scale.preMin, scale.preMax) + (req.scriptPolish ? 1 : 0);
    final total = pre + _rint(scale.shootMin, scale.shootMax) + _rint(scale.postMin, scale.postMax);
    var buzz = franchise != null ? 0.12 * franchise.heat + 0.10 : 0.0;
    if (req.ideaId > 0 && idea.theme.isNotEmpty) buzz += 0;
    final p = Project(
      id: g.newId(), title: req.title.trim().isEmpty ? idea.title : req.title.trim(), genre: idea.genre, scale: idea.scale,
      script: idea.script + (req.scriptPolish ? 6 : 0), blurb: idea.blurb, budget: r1(req.budget), budget0: r1(req.budget), devCost: dev,
      preLen: pre, shootLen: _rint(scale.shootMin, scale.shootMax), postLen: _rint(scale.postMin, scale.postMax),
      marketing: r1(req.marketing), directorId: req.directorId, writerId: req.writerId, producerId: req.producerId,
      castIds: cast.map((c) => c.id).toList(), rating: req.rating, pattern: req.pattern, rollout: req.rollout,
      window: req.window, imax: req.imax, premium: req.premium, soundtrack: req.soundtrack, foreignLang: req.foreignLang,
      aiCast: req.aiCast, aiScript: req.aiScript, location: req.location, theme: req.theme, plan: req.plan,
      franchiseName: req.franchiseName, sequelOf: 0, buzzBonus: buzz, insured: req.insured, scriptPolish: req.scriptPolish,
      coProdShare: req.coProd ? 0.35 : 0, presales: req.presales ? r1(req.budget * 0.22) : 0,
    );
    if (req.coProd) earn('cofinance', r1(req.budget * 0.30));
    if (req.presales) earn('presales', p.presales);
    if (director != null) {
      director.bookedUntil = g.week + total + 2;
      director.booked = p.title;
    }
    if (writer != null) {
      writer.bookedUntil = g.week + p.preLen + 1;
      writer.booked = '${p.title} (writer)';
    }
    if (producer != null) {
      producer.bookedUntil = g.week + total + 2;
      producer.booked = p.title;
    }
    for (final c in cast) {
      c.bookedUntil = g.week + total + 2;
      c.booked = p.title;
      if (c.contractFilms > 0) c.contractFilms--;
    }
    // Reuniting co-stars builds chemistry and buzz.
    for (var i = 0; i < cast.length; i++) {
      for (var j = i + 1; j < cast.length; j++) {
        final a = cast[i];
        final b = cast[j];
        final prior = min(a.chem['${b.id}'] ?? 0, b.chem['${a.id}'] ?? 0);
        a.chem['${b.id}'] = (a.chem['${b.id}'] ?? 0) + 1;
        b.chem['${a.id}'] = (b.chem['${a.id}'] ?? 0) + 1;
        if (prior >= 1) p.buzzBonus = r1(p.buzzBonus + 0.02);
      }
    }
    if (cast.isNotEmpty && cast.any((c) => c.pics >= 2)) p.buzzBonus = r1(p.buzzBonus + 0.02);
    g.projects.add(p);
    g.ideas.removeWhere((i) => i.id == idea.id);
    if (req.scriptPolish || req.pattern == 'platform' || req.rollout == 'staggered') g.tutorialStep = max(g.tutorialStep, 1);
    g.tutorialStep = max(g.tutorialStep, 2);
    _approve(2);
    log('🎬 Greenlit "${p.title}" (${GameData.genre(p.genre).name}, ${_m(p.budget)}, $pre+${p.shootLen}+${p.postLen} weeks). ${req.plan == 'streaming' ? 'Streaming original.' : 'Theatrical plan.'}', 'gold');
    if (req.aiCast || req.aiScript) log('🤖 Synthetic ${req.aiCast ? 'cast' : 'script'} attached. Cheap now; audiences and critics may notice.', '');
    if (req.presales) log('🌍 International pre-sales banked ${_m(p.presales)}. Foreign box office goes to the buyers.', '');
    if (req.coProd) log('🤝 Co-production partner covers 30% of the budget and keeps 35% of net receipts.', 'gold');
    return '';
  }

  // ── Production ───────────────────────────────────────────────────────────
  String testScreening(int projectId) {
    final p = g.projectById(projectId);
    if (p == null || !p.isReady) return 'Only a finished picture can be screened.';
    if (p.tested) return 'This cut has already been screened.';
    final cost = g.assetLevel('screening') > 0 ? 0.6 : 1.2;
    if (g.cash < cost) return 'A test screening costs ${_m(cost)}.';
    spend('marketing', cost);
    p.tested = true;
    p.testScore = GameRules.clamp((p.qualityOverall + (rng.nextDouble() * 18 - 9)).roundToDouble(), 15, 98);
    if (p.testScore >= p.qualityOverall + 4) {
      p.buzzBonus = r1(p.buzzBonus + 0.04);
      p.awareness = r1(min(0.6, p.awareness + 0.04));
      log('🍿 Test screening for "${p.title}" scored ${p.testScore.round()}. The crowd loved it: buzz +4%.', 'good');
    } else if (p.testScore <= p.qualityOverall - 4) {
      log('🍿 Test screening for "${p.title}" scored ${p.testScore.round()}. The audience is restless. A reshoot may help.', 'bad');
    } else {
      log('🍿 Test screening for "${p.title}" scored ${p.testScore.round()}. Solid, not electric.', '');
    }
    return '';
  }

  String beginReshoot(int projectId) {
    final p = g.projectById(projectId);
    if (p == null || !p.isReady) return 'Only a finished picture can go back for reshoots.';
    if (p.reshootBonus > 0) return 'This picture has already been through reshoots.';
    final fee = r1(p.budget * 0.12);
    if (g.cash < fee) return 'Reshoots cost ${_m(fee)}.';
    spend('production', fee);
    p.spent = r1(p.spent + fee);
    p.phase = 'reshoot';
    p.phaseWeek = 0;
    p.postLen = _rint(2, 4);
    log('🎬 "${p.title}" goes back to the lot for reshoots. ${_m(fee)} and about ${p.postLen} weeks.', 'gold');
    return '';
  }

  String scheduleRelease(int projectId, int weekAbs) {
    final p = g.projectById(projectId);
    if (p == null || !p.isReady) return 'Only a finished picture can be dated.';
    if (p.plan == 'streaming') return 'Streaming originals are sold directly to a platform.';
    if (weekAbs < g.week) return 'Pick a week in the future.';
    final down = max(0.0, p.marketing * 0.25 - p.marketingPaid);
    if (g.cash < down) return 'The P&A down payment is ${_m(down)}. You hold ${_m(g.cash)}.';
    if (down > 0) {
      spend('marketing', down);
      p.marketingPaid = r1(p.marketingPaid + down);
    }
    p.releaseWeek = weekAbs;
    g.tutorialStep = max(g.tutorialStep, 3);
    log('📅 "${p.title}" dated for ${g.weekLabel(weekAbs)}. P&A down payment ${_m(down)}.', 'gold');
    return '';
  }

  String setProjectMarketing(int projectId, double amount) {
    final p = g.projectById(projectId);
    if (p == null || p.phase == 'inTheaters') return 'Project not found.';
    if (amount <= p.marketing) return 'Marketing can only be increased.';
    final delta = r1(amount - p.marketing);
    final down = r1(delta * 0.25);
    if (g.cash < down) return 'The extra P&A down payment is ${_m(down)}.';
    spend('marketing', down);
    p.marketing = r1(amount);
    p.marketingPaid = r1(p.marketingPaid + down);
    p.awareness = r1(min(1.0, p.awareness + delta / max(1.0, p.budget) * 0.30));
    log('📣 "${p.title}" marketing raised to ${_m(amount)}. ${_m(down)} paid now.', '');
    return '';
  }

  String cancelProject(int projectId) {
    final p = g.projectById(projectId);
    if (p == null) return 'Project not found.';
    if (p.phase != 'pre') return 'A picture already shooting cannot be cancelled without a loss.';
    for (final id in [p.directorId, p.writerId, p.producerId, ...p.castIds]) {
      final t = g.talentById(id);
      if (t != null) {
        t.bookedUntil = 0;
        t.booked = '';
      }
    }
    g.projects.removeWhere((x) => x.id == projectId);
    _rep(-1);
    log('🚫 Cancelled "${p.title}" in pre-production. ${_m(p.devCost)} written off; standing −1.', 'bad');
    return '';
  }

  void _tickProjects() {
    for (final p in [...g.projects]) {
      if (!p.inProduction) continue;
      final phaseLen = p.phase == 'pre' ? p.preLen : (p.phase == 'shoot' ? p.shootLen : p.postLen);
      var burn = 0.0;
      if (p.phase == 'pre') burn = p.budget * 0.10 / max(1, p.preLen);
      if (p.phase == 'shoot') burn = p.budget * 0.70 / max(1, p.shootLen);
      if (p.phase == 'post') burn = p.budget * 0.20 / max(1, p.postLen);
      if (p.phase == 'reshoot') burn = p.budget * 0.08 / max(1, p.postLen);
      burn = r1(burn * (1 - productionDiscount * 0.75));
      spend('production', burn);
      p.spent = r1(p.spent + burn);

      if (p.phase == 'shoot') {
        final prod = g.talentById(p.producerId);
        var risk = GameRules.clamp(0.15 - ((prod?.skill ?? 45) - 45) / 300, 0.03, 0.20);
        if (p.insured) risk *= 0.5;
        risk *= 1 - overrunCut;
        risk *= 1 - _overrunAbility(p);
        if (_chance(risk)) {
          var size = r1(p.budget * (0.008 + rng.nextDouble() * 0.017) * (prod != null ? 0.6 : 1));
          if (p.insured) size = r1(min(size, p.budget * 0.03));
          if (size > 0.05) {
            p.budget = r1(p.budget + size);
            p.spent = r1(p.spent + size);
            spend('production', size);
            if (size >= 1.0) log('💸 Overrun on "${p.title}": +${_m(size)}${p.insured ? ' (insurance capped it)' : (prod != null ? ' (your producer contained it)' : '')}.', 'bad');
          }
        }
        final loc = GameData.location(p.location);
        var rebate = burn * loc.rebate;
        if (loc.cap > 0) rebate = min(rebate, loc.cap);
        rebate = r1(rebate);
        if (rebate > 0) earn('incentives', rebate);
      }

      p.phaseWeek++;
      if (p.phaseWeek >= phaseLen) {
        p.phaseWeek = 0;
        if (p.phase == 'pre') {
          p.phase = 'shoot';
          log('🎥 "${p.title}" starts principal photography in ${GameData.location(p.location).name}.', '');
        } else if (p.phase == 'shoot') {
          p.phase = 'post';
          log('✂️ "${p.title}" wraps the shoot and enters post-production.', '');
        } else {
          final wasReshoot = p.phase == 'reshoot';
          _computeQuality(p);
          if (wasReshoot) {
            p.reshootBonus = r1(3 + rng.nextInt(6).toDouble());
            p.qualityOverall = GameRules.clamp(p.qualityOverall + p.reshootBonus, 8, 98);
            p.critic = GameRules.clamp(p.critic + (p.reshootBonus / 2).roundToDouble(), 5, 99);
            p.audience = GameRules.clamp(p.audience + p.reshootBonus, 5, 99);
            if (p.tested) {
              p.tested = false;
              p.testScore = 0;
            }
          }
          p.phase = 'ready';
          for (final id in [p.directorId, p.writerId, p.producerId, ...p.castIds]) {
            final t = g.talentById(id);
            if (t != null) {
              t.bookedUntil = min(t.bookedUntil, g.week);
              t.booked = '';
            }
          }
          if (wasReshoot) {
            log('🎬 Reshoots complete on "${p.title}". New audience score: ${p.qualityOverall.round()}/100.', 'good');
          } else if (p.plan == 'streaming') {
            log('🎞 "${p.title}" is finished. Score ${p.qualityOverall.round()}/100. The streamers are circling.', 'good');
          } else {
            log('🎞 "${p.title}" is finished. Score ${p.qualityOverall.round()}/100. Date it theatrically.', 'good');
          }
        }
      }
    }
  }

  // ── Opening model ────────────────────────────────────────────────────────
  List<RivalRelease> _rivalsOn(int weekAbs) {
    final list = <RivalRelease>[];
    for (final r in g.rivals) {
      for (final s in r.slate) {
        if (s.week == weekAbs) list.add(s);
      }
    }
    return list;
  }

  double expectedOpening(Project p, {int? weekAbs, bool withNoise = false}) {
    final w = weekAbs ?? (p.releaseWeek > 0 ? p.releaseWeek : g.week);
    final s = GameData.scale(p.scale);
    final genre = GameData.genre(p.genre);
    var base = GameRules.openingBase(scaleOpenBase: s.openBase, genreMass: genre.mass, genreOpenBoost: genre.openBoost, inflation: g.inflation);
    final diff = GameData.difficulties.firstWhere((d) => d.id == g.difficulty, orElse: () => GameData.difficulties[1]);
    base *= 0.94 + 0.06 * diff.rent;
    base *= g.seasonOf(w);
    base *= GameData.rating(p.rating).open;
    base *= GameData.pattern(p.pattern).value * GameData.rollout(p.rollout).value;
    final cast = p.castIds.map(g.talentById).whereType<Talent>().toList();
    final powers = cast.map((c) => c.power).toList();
    final scandalCount = cast.where((c) => c.scandal > 0).length;
    base *= GameRules.starFactor(powers, scandalCount: scandalCount, toxic: false);
    base *= 1 + _abilityOpening(p);
    final rec = recommendedMarketing(p.budget, p.scale);
    base *= GameRules.marketingEffect(MarketingInput(
      marketing: p.marketing, recommended: rec, upgradeMarketing: g.assetLevel('trailers') > 0 || g.assetLevel('social') > 0,
      ownsDistribution: g.assetLevel('circuit') > 0, cmoLevelMult: _lv('social') + _lv('trailers') * 0.5,
    ));
    base *= 1 + openingBonus;
    final franchise = p.franchiseName.isEmpty ? null : g.franchises.where((f) => f.name == p.franchiseName).firstOrNullX;
    if (franchise != null) base *= 1.15 + 0.30 * franchise.heat;
    base *= g.trends[p.genre] ?? 1.0;
    base *= 0.92 + g.rep / 600;
    final rivalWeights = _rivalsOn(w).map((e) => e.opening).toList();
    for (final other in g.projects) {
      if (other.id != p.id && other.releaseWeek == w) rivalWeights.add(GameData.scale(other.scale).openBase);
    }
    base *= GameRules.competitionFactor(max(1.0, s.openBase * genre.mass), rivalWeights);
    base *= 1 + p.buzzBonus;
    base *= 1 + p.awareness;
    if (p.premium || p.imax) base *= 1.12;
    if (p.foreignLang) base *= 0.78;
    if (p.aiCast) base *= 0.97;
    if (franchise != null) base *= 1 - (franchise.fatigue * 0.25).clamp(0.0, 0.35);
    if (withNoise) base *= 0.84 + rng.nextDouble() * 0.38;
    return GameRules.openingClamp(base);
  }

  List<Review> _reviewFilm(Film f) {
    final pool = [...GameData.critics]..shuffle(rng);
    final out = <Review>[];
    for (final c in pool.take(5)) {
      var score = f.critic - c.harsh + _gauss() * 7;
      if (c.loves.contains(f.genre)) score += 7;
      if (c.hates.contains(f.genre)) score -= 9;
      final s = GameRules.clamp(score.roundToDouble(), 3, 100).round();
      final list = s >= 85 ? GameData.criticRave : (s >= 68 ? GameData.criticGood : (s >= 45 ? GameData.criticMixed : GameData.criticBad));
      out.add(Review(c.name, c.outlet, s, _pick(list)));
    }
    return out;
  }

  String addMarketing(int projectId, double amount) => setProjectMarketing(projectId, (g.projectById(projectId)?.marketing ?? 0) + amount);

  // ── Release, run and collection ──────────────────────────────────────────
  void _releaseProject(Project p) {
    final rest = max(0.0, p.marketing - p.marketingPaid);
    if (rest > 0) {
      spend('marketing', rest);
      p.marketingPaid = r1(p.marketingPaid + rest);
    }
    if (p.qualityOverall <= 0) _computeQuality(p);
    final expected = expectedOpening(p);
    var opening = expected * (0.84 + rng.nextDouble() * 0.38);
    opening = GameRules.openingClamp(opening);
    final film = Film(
      id: p.id, title: p.title, genre: p.genre, scale: p.scale, releaseWeek: g.week, year: g.year, budget: p.budget,
      marketing: p.marketing, totalCost: r1(p.devCost + p.spent + p.marketing), quality: p.qualityOverall, critic: p.critic,
      audience: p.audience, opening: opening, expectedOpening: expected, decay: 0.5, legs: 2.0, franchiseName: p.franchiseName,
      inTheaters: true, weeksOut: 0, presales: p.presales, coProdShare: p.coProdShare, levers: {}, weekly: [], reviews: [],
    );
    film.reviews = _reviewFilm(film);
    final avg = film.reviews.fold(0, (s, r) => s + r.score) / max(1, film.reviews.length);
    film.critic = GameRules.clamp((film.critic * 0.45 + avg * 0.55).roundToDouble(), 5, 99);
    final genre = GameData.genre(p.genre);
    var legs = GameRules.legs(LegsInput(
      qualityOverall: film.quality, genreLegsAdj: genre.legsAdj, holiday: g.isHolidayWeek(p.releaseWeek), audienceScore: film.audience,
      patternLegs: GameData.pattern(p.pattern).legs, rolloutLegs: GameData.rollout(p.rollout).legs, premium: p.imax || p.premium,
      animationTech: p.genre == 'animation' && g.assetLevel('animation') > 0, animationBonus: p.genre == 'animation' ? 0.06 : 0,
      campaignLegs: film.campaignLegs, abilityLegs: _abilityLegs(p), collectionLegs: legsBonus, warRoomLegs: 0,
    ));
    legs += GameRules.performanceLegs(opening, expected);
    if (p.genre == 'family' || p.genre == 'animation' || p.genre == 'fantasy') legs += 0.05;
    if (p.testScore > p.qualityOverall + 4) legs += 0.08;
    film.legs = GameRules.clamp(legs, GameRules.legsMin, GameRules.legsMax);
    film.decay = GameRules.decayOf(film.legs);
    g.films.add(film);
    g.projects.removeWhere((x) => x.id == p.id);
    g.statsFilms++;
    g.tutorialStep = max(g.tutorialStep, 4);
    g.boardApproval = GameRules.clamp(g.boardApproval + 2, 5, 95);
    g.fans = r1(g.fans + film.quality / 20 + opening / 30);
    final fname = franchiseOf(film);
    if (fname != null) {
      fname.entries++;
      fname.bestGross = max(fname.bestGross, opening * film.legs);
      fname.fatigue = GameRules.clamp(fname.fatigue + 0.18, 0, 1.2);
    }
    if (franchiseOf(film) != null || film.quality >= 60) {
      for (final id in [p.directorId, p.writerId, p.producerId, ...p.castIds]) {
        final t = g.talentById(id);
        if (t != null) {
          t.abilityKnown = true;
          t.pics++;
        }
      }
    }
    log('🍿 OPENING: "${film.title}" opens to ${_m(opening)} (tracking ${_m(expected)}). ${film.reviews.where((r) => r.fresh).length}/5 critics fresh.', opening >= expected ? 'gold' : '');
  }

  Franchise? franchiseOf(Film f) {
    if (f.franchiseName.isEmpty) return null;
    return g.franchises.where((x) => x.name == f.franchiseName).firstOrNullX;
  }

  String sellToStreamer(int projectId, String platformId) {
    final p = g.projectById(projectId);
    if (p == null || !p.isReady) return 'Only a finished picture can be sold.';
    if (p.plan != 'streaming') return 'This picture is planned for theaters.';
    final plat = GameData.platform(platformId);
    final genre = GameData.genre(p.genre);
    final value = r1((p.budget * 0.9 + p.marketing) * plat.generosity * (0.65 + p.qualityOverall / 140) * genre.mass);
    earn('streaming', value);
    final film = Film(
      id: p.id, title: p.title, genre: p.genre, scale: p.scale, releaseWeek: g.week, year: g.year, budget: p.budget,
      marketing: p.marketing, totalCost: r1(p.devCost + p.spent + p.marketing), quality: p.qualityOverall, critic: p.critic,
      audience: p.audience, opening: 0, expectedOpening: 0, decay: 0, legs: 0, franchiseName: p.franchiseName,
      streamingOriginal: true, inTheaters: false, soldTo: plat.name, weeksOut: 0, studioRev: value, profit: r1(value - p.totalCost),
    );
    film.reviews = _reviewFilm(film);
    g.films.add(film);
    g.projects.removeWhere((x) => x.id == p.id);
    g.statsFilms++;
    g.totalProfit = r1(g.totalProfit + film.profit);
    g.totalWW = r1(g.totalWW + value * 2.1);
    g.tutorialStep = max(g.tutorialStep, 4);
    _rep(1);
    log('📺 "${p.title}" sold to ${plat.name} for ${_m(value)}. Profit ${_m(film.profit)}.', 'gold');
    return '';
  }

  void _tickTheatrical() {
    final diff = GameData.difficulties.firstWhere((d) => d.id == g.difficulty, orElse: () => GameData.difficulties[1]);
    final rivalsLive = _rivalsOn(g.week).length;
    for (final f in [...g.films]) {
      if (!f.inTheaters) continue;
      var base = GameRules.weeklyGross(f.opening, f.decay, f.weeksOut);
      final genre = GameData.genre(f.genre);
      final leverMult = leverMultiplier(f);
      var gross = base * leverMult * (1 + grossBonus);
      if (g.isHolidayWeek()) gross *= 1.18;
      final piracyDamage = 0.20 + 0.18 * (g.weekOfYear / 52);
      gross *= 1 - (g.piracy / 100) * piracyDamage;
      if (f.weeksOut >= 16 || (f.weeksOut > 0 && base < max(0.3, f.opening * 0.006))) {
        _endRun(f);
        continue;
      }
      f.weeksOut++;
      f.dom = r1(f.dom + gross);
      final splitMult = 1 + 0.02 * _lv('circuit');
      var rentals = GameRules.rentals(gross, splitMult) * diff.rent * (1 - f.coProdShare);
      earn('theatrical', rentals);
      f.studioRev = r1(f.studioRev + rentals);
      if (f.presales > 0) {
        f.intl = 0;
      } else {
        final share = genre.intlShare.clamp(0.2, 0.7);
        final intlGross = gross * ((1 - share) / share) * (1 + grossBonus * 0.8) * (1 + 0.04 * (_lv('officeLondon') + _lv('officeTokyo') + _lv('officeSeoul') + _lv('dub') * 0.6));
        final intlRentals = r1(intlGross * 0.36 * diff.rent * (1 - f.coProdShare));
        f.intl = r1(f.intl + intlGross);
        earn('international', intlRentals);
        f.studioRev = r1(f.studioRev + intlRentals);
      }
      f.ww = r1(f.dom + f.intl);
      final merch = f.levers['merch'] ?? 0;
      if (merch > 0) {
        earn('merchandise', r1(gross * 0.03 * merch * genre.merch + _lv('merch') * 0.15));
      }
      f.weekly.add(WeekGross(g.week, r1(gross), rivalsLive));
    }
  }

  double leverMultiplier(Film f) {
    final l = f.levers;
    var m = 1.0;
    m += 0.10 * (l['screens'] ?? 0).clamp(0, 3);
    m += 0.05 * (l['pricing'] ?? 0).clamp(0, 3);
    m += 0.06 * (l['intl'] ?? 0).clamp(0, 3);
    if ((l['corridor'] ?? 0) > 0) m += 0.05;
    m += 0.04 * (l['tuesday'] ?? 0).clamp(0, 3);
    return min(m, 2.3);
  }

  String applyLever(int filmId, String leverId) {
    final f = g.filmById(filmId);
    if (f == null || !f.inTheaters) return 'That picture is not running.';
    final def = levers.where((l) => l.id == leverId).firstOrNullX;
    if (def == null) return 'Unknown lever.';
    final lvl = f.levers[leverId] ?? 0;
    if (lvl >= (leverId == 'corridor' ? 1 : 3)) return '${def.name} is already at its ceiling for this run.';
    final scaleMult = f.scale == 'tentpole' ? 2.0 : (f.scale == 'mid' ? 1.0 : 0.5);
    final cost = r1(def.cost * scaleMult);
    if (g.cash < cost) return 'You need ${_m(cost)} for ${def.name}.';
    spend('marketing', cost);
    f.levers[leverId] = lvl + 1;
    log('${def.glyph} ${def.name} added to "${f.title}" at level ${lvl + 1} for ${_m(cost)}.${def.income ? ' Merch window booked.' : ' The lift pays on this week\'s tick.'}', 'gold');
    return '';
  }

  String rereleaseFilm(int filmId) {
    final f = g.filmById(filmId);
    if (f == null || f.inTheaters || f.streamingOriginal) return 'Only a closed theatrical title can return.';
    final last = f.levers['rereleaseWeek'] ?? -99;
    if (g.week - last < 52) return 'This title can return on its anniversary next year.';
    final cost = 6.0;
    if (g.cash < cost) return 'A restoration print costs ${_m(cost)}.';
    spend('marketing', cost);
    f.inTheaters = true;
    f.weeksOut = 0;
    f.opening = max(1.5, r1(f.opening * 0.42));
    f.decay = GameRules.decayOf(min(f.legs + 0.15, GameRules.legsMax));
    f.levers['rereleaseWeek'] = g.week;
    log('🎞 "${f.title}" returns to cinemas in a restored anniversary run. Opening week projected at ${_m(f.opening)}.', 'gold');
    return '';
  }

  void _endRun(Film f) {
    if (!f.inTheaters) return;
    f.inTheaters = false;
    f.weeksOut = min(f.weeksOut, 16);
    f.profit = r1(f.studioRev - f.totalCost);
    g.totalWW = r1(g.totalWW + f.ww);
    g.totalProfit = r1(g.totalProfit + f.profit);
    final franchise = franchiseOf(f);
    if (f.profit > f.totalCost * 0.35) {
      if (!f.levers.containsKey('hitCounted')) {
        g.hits++;
        f.levers['hitCounted'] = 1;
        _rep(2.0);
        _approve(6);
      }
      if (franchise == null && f.franchiseName.isEmpty && f.ww >= 60 && f.quality >= 55) {
        g.franchises.add(Franchise(name: f.title, genre: f.genre, entries: 1, fatigue: 0, bestGross: f.ww));
        log('🏰 A new franchise is born: "${f.title}" (${_m(f.ww)} worldwide). Sequels are now on the slate.', 'gold');
      }
      if (franchise != null) franchise.fatigue = GameRules.clamp(franchise.fatigue - 0.25, 0, 1.2);
    } else if (f.profit < 0) {
      if (!f.levers.containsKey('flopCounted')) {
        g.flops++;
        f.levers['flopCounted'] = 1;
        _rep(-2 * g.flopPenalty);
        _approve(-6);
      }
    }
    if (f.hit) g.buzz = GameRules.clamp(g.buzz + 0.1, -1, 2);
    log('🎟 RUN ENDS: "${f.title}" — ${_m(f.dom)} domestic, ${_m(f.intl)} international, ${_m(f.ww)} worldwide. Studio receipts ${_m(f.studioRev)}, profit ${_m(f.profit)}.', f.profit >= 0 ? 'gold' : 'bad');
  }

  void _autoRelease() {
    for (final p in [...g.projects]) {
      if (p.isReady && p.plan == 'theatrical' && p.releaseWeek > 0 && p.releaseWeek <= g.week) {
        _releaseProject(p);
      } else if (p.isReady && p.releaseWeek > 0 && p.releaseWeek < g.week) {
        p.releaseWeek = g.week + 1;
      }
    }
  }

  // ── Rivals ───────────────────────────────────────────────────────────────
  String _rivalTitle() {
    final genre = GameData.genres[rng.nextInt(GameData.genres.length)];
    final base = _pick(GameData.titles[genre.id]!);
    return _chance(0.2) ? '$base ${_pick(['II', 'III', 'Returns', 'Reborn'])}' : base;
  }

  void _generateRivalSlate(int weekAbs) {
    for (final r in g.rivals) {
      if (r.slate.any((s) => s.week == weekAbs)) continue;
      if (!_chance(0.42 + r.aggression * 0.1)) continue;
      final genre = GameData.genres[rng.nextInt(GameData.genres.length)];
      final roll = rng.nextDouble();
      final scale = roll < 0.28 ? 'indie' : (roll < 0.76 ? 'mid' : 'tentpole');
      final s = GameData.scale(scale);
      var opening = s.openBase * genre.mass * genre.openBoost * g.seasonOf(weekAbs) * (0.62 + rng.nextDouble() * 0.62);
      if (r.style == 'tentpole' && scale == 'tentpole') opening *= 1.15;
      if (r.style == 'prestige' && (genre.id == 'drama' || genre.id == 'war')) opening *= 1.2;
      opening = GameRules.clamp(opening, 2, 230);
      final title = _rivalTitle();
      r.slate.add(RivalRelease(title: title, genre: genre.id, scale: scale, week: weekAbs, opening: r1(opening), weeksOut: 0, alive: true));
      if (weekAbs == g.week && opening >= 35) {
        log('🏁 ${r.glyph} ${r.name} opens "${title}" against your slate — tracking ${_m(opening)}.', '');
      }
    }
  }

  void _tickRivals() {
    for (final r in g.rivals) {
      for (final s in r.slate) {
        if (!s.alive) continue;
        s.weeksOut++;
        if (s.weeksOut > 10) {
          s.alive = false;
          continue;
        }
        final gross = s.grossNow;
        r.ytd = r1(r.ytd + gross);
        r.lastOpening = r1(s.opening);
      }
      r.slate.removeWhere((s) => !s.alive);
      if (r.slate.length > 18) r.slate.removeRange(0, r.slate.length - 18);
    }
    _generateRivalSlate(g.week + 1);
    _generateRivalSlate(g.week + 2);
    _generateRivalSlate(g.week + 3);
    // Rivals counter-program a dated picture when they smell blood.
    final dated = g.projects.where((p) => p.isReady && p.releaseWeek > g.week && p.releaseWeek <= g.week + 3).toList();
    for (final p in dated) {
      for (final r in g.rivals) {
        if (_chance(0.14 * r.aggression) && !r.slate.any((s) => s.week == p.releaseWeek && s.opening > 30)) {
          final genre = r.style == 'prestige' ? GameData.genres[7] : GameData.genres[rng.nextInt(GameData.genres.length)];
          final opening = r1(GameData.scale('mid').openBase * genre.mass * g.seasonOf(p.releaseWeek) * (0.9 + rng.nextDouble() * 0.5));
          r.slate.add(RivalRelease(title: _rivalTitle(), genre: genre.id, scale: 'mid', week: p.releaseWeek, opening: opening, weeksOut: 0, alive: true));
          log('♟ ${r.glyph} ${r.name} slots a counter-programming release against "${p.title}" (${g.weekLabel(p.releaseWeek)}).', 'bad');
        }
      }
    }
    if (_chance(0.04 * GameData.difficulties.firstWhere((d) => d.id == g.difficulty, orElse: () => GameData.difficulties[1]).eventRate)) {
      final r = g.rivals[rng.nextInt(g.rivals.length)];
      log('📣 ${r.glyph} ${r.name} is briefing the trades that your studio is overextended. Expect a hotter weekend.', '');
    }
  }

  double rivalWeekendTotal() {
    var total = 0.0;
    for (final r in g.rivals) {
      for (final s in r.slate) {
        if (s.week == g.week) total += s.opening;
      }
    }
    return r1(total);
  }

  List<({String title, String studio, double gross, bool mine, String genre})> weekendChart() {
    final rows = <({String title, String studio, double gross, bool mine, String genre})>[];
    for (final r in g.rivals) {
      for (final s in r.slate) {
        if (s.grossNow > 0 && s.weeksOut <= 8) {
          rows.add((title: s.title, studio: r.name, gross: r1(s.grossNow), mine: false, genre: s.genre));
        }
      }
    }
    for (final f in g.films.where((f) => f.inTheaters)) {
      for (final w in f.weekly) {
        if (w.week == g.week) rows.add((title: f.title, studio: g.studioName, gross: w.gross, mine: true, genre: f.genre));
      }
    }
    rows.sort((a, b) => b.gross.compareTo(a.gross));
    return rows;
  }

  // ── Series ───────────────────────────────────────────────────────────────
  String startSeries({required String title, required String genre, required String formatId, required String platformId, required int episodes, required double episodeCost}) {
    if (title.trim().length < 2) return 'Give the series a title.';
    final fmt = GameData.seriesFormats.firstWhere((f) => f.id == formatId, orElse: () => GameData.seriesFormats.first);
    final eps = episodes.clamp(2, 16);
    if (episodeCost < 0.5) return 'Episodes need at least \$0.5M each.';
    final upfront = r1(episodeCost * eps * 0.25);
    if (g.cash < upfront) return 'The development order costs ${_m(upfront)}.';
    spend('development', upfront);
    final quality = GameRules.clamp(50 + rng.nextDouble() * 22 + (episodeCost / 3).clamp(0, 12) + g.devBonus * 0.4, 30, 95);
    final show = SeriesShow(
      id: g.newId(), title: title.trim(), genre: genre, formatId: fmt.id, platformId: platformId, episodes: eps,
      episodeCost: r1(episodeCost), quality: r1(quality), phase: 'dev', weeksLeft: 3, buzz: r1(fmt.buzz),
    );
    g.series.add(show);
    log('📺 Ordered "$title" (${fmt.name}, $eps episodes at ${_m(episodeCost)} each). Quality estimate ${quality.round()}.', 'gold');
    return '';
  }

  String renewSeries(int showId) {
    final s = g.series.where((x) => x.id == showId).firstOrNullX;
    if (s == null) return 'Series not found.';
    if (s.phase != 'ended' && s.phase != 'exclusive' && s.phase != 'sold') return 'Only a finished season can be renewed.';
    final cost = r1(s.seasonCost * 0.25);
    if (g.cash < cost) return 'The renewal order costs ${_m(cost)}.';
    spend('development', cost);
    s.season++;
    s.phase = 'dev';
    s.weeksLeft = 3;
    s.airWeeks = 0;
    s.quality = r1(GameRules.clamp(s.quality + rng.nextDouble() * 8 - 2, 25, 96));
    log('🔁 "${s.title}" renewed for season ${s.season}.', 'gold');
    return '';
  }

  void _tickSeries() {
    for (final s in g.series) {
      if (s.phase == 'dev') {
        s.weeksLeft--;
        final burn = r1(s.seasonCost * 0.75 / 3);
        spend('production', burn);
        s.revenue = r1(s.revenue - burn);
        if (s.weeksLeft <= 0) {
          s.phase = 'airing';
          s.airWeeks = s.episodes;
          log('📡 "${s.title}" season ${s.season} premieres on ${GameData.platform(s.platformId).name}.', 'gold');
        }
      } else if (s.phase == 'airing') {
        final plat = GameData.platform(s.platformId);
        final perEp = r1(s.episodeCost * plat.generosity * (0.72 + s.quality / 110) * (1 + s.buzz * 0.2));
        earn('series', perEp);
        s.revenue = r1(s.revenue + perEp);
        s.totalViewers = r1(s.totalViewers + perEp * 1.6 * (0.9 + rng.nextDouble() * 0.3));
        s.buzz = GameRules.clamp(s.buzz * 0.95 + 0.02, 0, 3);
        s.airWeeks--;
        if (s.airWeeks <= 0) {
          s.phase = 'ended';
          s.seasons++;
          s.dealValue = r1(s.episodes * s.episodeCost * plat.generosity * (0.9 + s.quality / 100) * (1 + (s.season - 1) * 0.1));
          log('🎬 "${s.title}" season ${s.season} finished. ${s.totalViewers.round()}M viewers. A streamer buyout is worth about ${_m(s.dealValue)}.', 'good');
          _rep(1);
        }
      } else if (s.phase == 'exclusive') {
        final income = r1(s.dealValue * 0.035 * max(1, g.assetLevel('streamer')));
        if (income > 0) {
          earn('streaming', income);
          s.revenue = r1(s.revenue + income);
        }
      }
    }
  }

  String sellSeries(int showId, {bool exclusive = false}) {
    final s = g.series.where((x) => x.id == showId).firstOrNullX;
    if (s == null) return 'Series not found.';
    if (s.phase != 'ended') return 'Finish the season first.';
    if (exclusive) {
      if (g.assetLevel('streamer') <= 0) return 'Launch your own streamer before keeping a show exclusive.';
      s.phase = 'exclusive';
      log('📡 "${s.title}" stays exclusive on ${g.studioName} Stream. It earns every week.', 'gold');
      return '';
    }
    if (s.dealValue <= 0) s.dealValue = r1(s.episodes * s.episodeCost * 1.3);
    earn('licensing', s.dealValue);
    s.revenue = r1(s.revenue + s.dealValue);
    s.phase = 'sold';
    log('💰 Sold "${s.title}" to a streamer for ${_m(s.dealValue)}.', 'gold');
    return '';
  }

  // ── Games ────────────────────────────────────────────────────────────────
  String startGame({required String title, required String genre, required String platformId, required String devHouse, required double qualityTarget}) {
    if (title.trim().length < 2) return 'Give the game a title.';
    final house = devHouses.firstWhere((d) => d.id == devHouse, orElse: () => devHouses.first);
    final plat = gamePlatforms.firstWhere((p) => p.id == platformId, orElse: () => gamePlatforms.first);
    final weeks = _rint(house.minWeeks, house.maxWeeks);
    final budget = r1((house.cost * 0.25 + plat.cost * 0.25 + qualityTarget * 0.45) * (1 - productionDiscount * 0.3));
    if (g.cash < budget * 0.4) return 'The first development cheque is ${_m(budget * 0.4)}.';
    spend('development', r1(budget * 0.4));
    final quality = GameRules.clamp(house.quality * 0.7 + qualityTarget * 0.3 + g.assetLevel('engine') * 2.0 + g.assetLevel('studio') * 0.8 + rng.nextDouble() * 8 - 4, 25, 97);
    final game = GameProject(
      id: g.newId(), title: title.trim(), genre: genre, platformId: plat.id, devHouse: house.id, totalWeeks: weeks, weeksLeft: weeks,
      budget: budget, quality: r1(quality), phase: 'dev', spent: r1(budget * 0.4),
    );
    g.games.add(game);
    log('🎮 Greenlit "${game.title}" with ${house.name} for ${plat.name}. ${weeks} weeks, budget ${_m(budget)}, quality target ${quality.round()}.', 'gold');
    return '';
  }

  void _tickGames() {
    for (final game in g.games) {
      if (game.phase == 'dev') {
        game.weeksLeft--;
        final burn = r1(game.budget * 0.6 / max(1, game.totalWeeks));
        spend('gameDev', burn);
        game.spent = r1(game.spent + burn);
        if (game.weeksLeft <= 0) {
          final plat = gamePlatforms.firstWhere((p) => p.id == game.platformId, orElse: () => gamePlatforms.first);
          game.phase = 'released';
          game.score = GameRules.clamp((game.quality + _gauss() * 5).roundToDouble(), 10, 100);
          game.units = (game.budget * plat.mult * (0.7 + game.score / 100) * (8 + rng.nextDouble() * 7)).round();
          game.weeklySales = r1(game.units * 0.34 * 0.012);
          game.weeksOut = 1;
          game.revenue = r1(game.revenue + game.weeklySales);
          earn('games', game.weeklySales);
          g.statsGames++;
          _rep(game.score >= 75 ? 1.5 : 0.5);
          log('🎮 "${game.title}" ships on ${plat.name}! Review score ${game.score.round()}/100. Opening sales ${_m(game.weeklySales)}.', game.score >= 75 ? 'gold' : '');
        }
      } else if (game.phase == 'released') {
        if (game.weeksOut >= 12 || game.weeklySales < 0.05) {
          game.phase = 'catalog';
          continue;
        }
        game.weeksOut++;
        game.weeklySales = r1(game.weeklySales * (0.66 + (game.score >= 80 ? 0.06 : 0)));
        game.units = game.units;
        earn('games', game.weeklySales);
        game.revenue = r1(game.revenue + game.weeklySales);
      }
    }
  }

  // ── Festivals and awards ─────────────────────────────────────────────────
  String enterFestival(String festivalId, int filmId) {
    final fest = GameData.festival(festivalId);
    final film = g.filmById(filmId);
    if (film == null) return 'Pick a released picture.';
    if (g.festivalEntries.any((e) => e.filmId == filmId && !e.resolved)) return 'That picture is already entered at a festival.';
    final cost = 3.0;
    if (g.cash < cost) return 'A festival entry costs ${_m(cost)}.';
    var target = g.week + ((fest.weekOfYear - g.weekOfYear + 52) % 52);
    if (target <= g.week) target += 52;
    spend('marketing', cost);
    g.festivalEntries.add(FestivalEntry(id: g.newId(), festivalId: fest.id, title: film.title, genre: film.genre, quality: film.quality, week: target, filmId: film.id));
    log('🎪 Entered "${film.title}" at ${fest.glyph} ${fest.name} (jury week ${g.weekLabel(target)}). Entry fee ${_m(cost)}.', 'gold');
    return '';
  }

  void _tickFestivals() {
    for (final e in g.festivalEntries) {
      if (e.resolved || e.week > g.week) continue;
      final f = GameData.festival(e.festivalId);
      final film = g.filmById(e.filmId);
      final loved = f.loves.contains(e.genre);
      final chance = GameRules.clamp(0.12 + (e.quality - 50) / 110 + (loved ? 0.18 : 0) + f.prestige * 0.06, 0.08, 0.9);
      e.resolved = true;
      if (_chance(chance)) {
        e.won = true;
        e.prize = r1(f.prize * f.prestige);
        earn('festival', e.prize);
        _rep(3 * f.prestige);
        _approve(4);
        if (film != null) film.campaignLegs = r1((film.campaignLegs + 0.12 * f.prestige).clamp(0, 0.4));
        g.awards.add('Y${g.year} ${f.name}: ${e.title}');
        log('🏆 "${e.title}" wins at ${f.glyph} ${f.name}! Prize ${_m(e.prize)}, standing +${(3 * f.prestige).round()}.', 'gold');
      } else {
        log('🎪 "${e.title}" screened at ${f.name} but left without a prize.', '');
      }
    }
  }

  String launchAwardsCampaign(int filmId) {
    final film = g.filmById(filmId);
    if (film == null) return 'Pick a released picture.';
    if (film.releaseWeek < g.week - 52) return 'Only pictures released in the last 52 weeks are eligible.';
    if (film.awardsCampaign) return 'This picture already has an awards campaign.';
    final cost = r1((6 + film.budget * 0.04).clamp(6.0, 20.0));
    if (g.cash < cost) return 'The FYC campaign costs ${_m(cost)}.';
    spend('marketing', cost);
    film.awardsCampaign = true;
    film.campaignLegs = r1(min(0.5, film.campaignLegs + 0.10));
    g.campaignFilmIds.add(film.id);
    log('🏆 Awards campaign launched for "${film.title}" (${_m(cost)}). Critics and guild voters are listening.', 'gold');
    return '';
  }

  void _yearWrap() {
    final eligible = g.films.where((f) => f.releaseWeek >= g.week - 52 && !f.streamingOriginal).toList()
      ..sort((a, b) => (b.quality + (b.awardsCampaign ? 8 : 0)).compareTo(a.quality + (a.awardsCampaign ? 8 : 0)));
    final rivalBest = 58 + rng.nextDouble() * 32 + g.rivals.fold(0.0, (s, r) => s + r.aggression) * 2;
    var note = 'Year ${g.year} closes. Apex and Lantern split the box office.';
    if (eligible.isNotEmpty) {
      final best = eligible.first;
      final score = best.quality + (best.awardsCampaign ? 10 : 0) + (g.assetLevel('awardsfund') * 2) + _gauss() * 5;
      if (score > rivalBest) {
        g.awards.add('Y${g.year} Best Picture: ${best.title}');
        earn('awards', 12.0);
        _rep(10);
        _approve(10);
        note = 'Year ${g.year}: "${best.title}" wins Best Picture! Standing +10, awards bonus \$12.0M.';
      } else {
        final cats = ['Cinematography', 'Editing', 'Sound', 'Score', 'Ensemble'];
        g.awards.add('Y${g.year} Best ${cats[best.id % cats.length]}: ${best.title}');
        _rep(best.quality >= 80 ? 4 : 1.5);
        _approve(3);
        note = 'Year ${g.year}: "${best.title}" takes a craft award. Best Picture goes to a rival.';
      }
    }
    g.awards = g.awards.length > 60 ? g.awards.sublist(g.awards.length - 60) : g.awards;
    g.rivals.sort((a, b) => b.ytd.compareTo(a.ytd));
    log('🏆 $note', 'gold');
    for (final r in g.rivals) {
      r.ytd = 0;
    }
    g.stock.quarterNet = 0;
  }

  // ── Crises and events ────────────────────────────────────────────────────
  void _maybeCrisis() {
    final diff = GameData.difficulties.firstWhere((d) => d.id == g.difficulty, orElse: () => GameData.difficulties[1]);
    final engaged = g.projects.any((p) => p.inProduction) || g.runningFilms.isNotEmpty;
    final p = engaged ? 0.055 * diff.eventRate : 0.015 * diff.eventRate;
    if (g.pendingCrisis != null) {
      if (g.week - g.pendingCrisis!.week >= 4) {
        _applyCrisisOption(1, auto: true);
      }
      return;
    }
    if (!_chance(p)) return;
    final t = GameData.crises[rng.nextInt(GameData.crises.length)];
    final active = g.projects.where((x) => x.inProduction).toList();
    g.pendingCrisis = CrisisState(templateId: t.id, week: g.week, projectId: active.isEmpty ? 0 : active[rng.nextInt(active.length)].id);
    log('🚨 ${t.title}: ${t.body}', 'bad');
  }

  CrisisTemplate? get currentCrisis {
    final c = g.pendingCrisis;
    if (c == null) return null;
    return GameData.crises.where((t) => t.id == c.templateId).firstOrNullX;
  }

  String respondCrisis(int optionIndex) {
    if (g.pendingCrisis == null) return 'No crisis is waiting.';
    _applyCrisisOption(optionIndex, auto: false);
    return '';
  }

  void _applyCrisisOption(int index, {required bool auto}) {
    final c = currentCrisis;
    if (c == null) {
      g.pendingCrisis = null;
      return;
    }
    final o = c.options[index.clamp(0, c.options.length - 1)];
    if (o.cash > 0) earn('other', o.cash);
    if (o.cash < 0) spend('pr', -o.cash);
    if (o.cash == 0 && auto && o.rep < 0) {
      // Unanswered crises burn out with a small extra hit.
      _rep(o.rep - 1);
    } else {
      _rep(o.rep.toDouble());
    }
    final p = g.projectById(g.pendingCrisis!.projectId);
    if (p != null) {
      if (o.rep < 0 && p.isReady) p.awareness = r1(max(0.0, p.awareness - 0.04));
      if (p.inProduction && o.cash < -2) p.phaseWeek = max(0, p.phaseWeek - 1);
    }
    log('${auto ? '⏳ Unanswered' : '✅ Handled'} — ${c.title}: ${o.result}', auto ? 'bad' : '');
    g.pendingCrisis = null;
  }

  void _tickMarket() {
    // Trends mean-revert and occasionally shift hard.
    g.trends.updateAll((k, v) => GameRules.clamp(v + (1 - v) * 0.08 + _gauss() * 0.035, 0.82, 1.22));
    g.piracy = GameRules.clamp(g.piracy + _gauss() * 0.8, 8, 55);
    g.inflation = GameRules.clamp(g.inflation * 1.0005, 1, 1.6);
    g.buzz = (g.buzz * 0.94).clamp(-1.0, 2.0);
    if (g.week % 26 == 0) {
      final hot = GameData.genres[rng.nextInt(GameData.genres.length)];
      g.trends[hot.id] = GameRules.clamp((g.trends[hot.id] ?? 1) + 0.12, 0.82, 1.22);
      log('📈 Trend watch: ${hot.glyph} ${hot.name} is heating up at the box office.', '');
    }
    if (_chance(0.2 * GameData.difficulties.firstWhere((d) => d.id == g.difficulty, orElse: () => GameData.difficulties[1]).eventRate)) {
      g.piracy = GameRules.clamp(g.piracy + 2 + rng.nextDouble() * 3, 8, 55);
      log('💿 A clean cam-rip hit the torrents. Piracy pressure rises to ${g.piracy.round()}%.', 'bad');
    }
    // Talent pool refresh.
    if (g.talent.length < 34 && _chance(0.22)) {
      final role = GameData.talentRoles[rng.nextInt(GameData.talentRoles.length)];
      g.talent.add(_genTalent(role, star: _chance(0.15)));
    }
    // Offers expire and scripts refresh.
    _refreshIdeas();
    // Fans decay slowly without releases.
    g.fans = r1(max(10, g.fans * 0.985 + (g.runningFilms.isNotEmpty ? 1.2 : 0.2)));
    // Board approval drifts toward its members' average.
    if (g.board.isNotEmpty) {
      final avg = g.board.fold(0.0, (s, m) => s + m.approval) / g.board.length;
      g.boardApproval = GameRules.clamp(g.boardApproval + (avg - g.boardApproval) * 0.05, 5, 95);
    }
  }

  void _tickStock() {
    final st = g.stock;
    st.quarterNet = r1(st.quarterNet + weekNet());
    if (g.week % 13 == 0 && st.public) {
      if (st.quarterNet < 0) {
        _rep(-2);
        log('📉 Shareholders punish a weak quarter (${_m(st.quarterNet)}). Standing −2.', 'bad');
      } else {
        _rep(1);
        log('📈 Quarter reported: ${_m(st.quarterNet)} operating profit. The street nods.', 'good');
      }
      st.quarterNet = 0;
    }
    if (!st.public) return;
    final trailing = g.txHistory.isNotEmpty ? g.txHistory.fold(0.0, (s, t) => s + t.net) / g.txHistory.length : 0.0;
    final fair = max(1.5, 2.2 + g.rep * 0.09 + (g.cash - g.debt) * 0.035 + trailing * 1.6);
    st.prevPrice = st.price;
    st.price = r1(GameRules.clamp(st.price + (fair - st.price) * 0.28 + _gauss() * 0.18, 0.5, 999));
    st.history.add(st.price);
    if (st.history.length > 52) st.history.removeAt(0);
  }

  /// Industrial espionage: buy a rival's playbook for the next release.
  /// Costs $3.0M, never guaranteed, and a botched job costs standing.
  String runEspionage() {
    final targets = g.projects.where((p) => p.isReady && p.plan == 'theatrical').toList();
    if (targets.isEmpty) return 'Finish a theatrical picture first. The mission needs a release to help.';
    if (g.cash < 3.0) return 'An intelligence mission costs \$3.0M.';
    spend('marketing', 3.0);
    final aggression = g.rivals.isEmpty ? 0.5 : g.rivals.fold(0.0, (s, r) => s + r.aggression) / g.rivals.length;
    final chance = GameRules.clamp(0.52 + g.rep / 320 - aggression * 0.08, 0.25, 0.85);
    if (_chance(chance)) {
      for (final p in targets) {
        p.buzzBonus = r1(min(0.25, p.buzzBonus + 0.04));
      }
      log('🕵️ Mission success: a rival playbook lands on your desk. Buzz +4% on every finished picture.', 'gold');
    } else {
      _rep(-2);
      log('🕵️ The operation was burned. The trades run the story and your standing drops 2.', 'bad');
    }
    return '';
  }

  // ── Assets ───────────────────────────────────────────────────────────────
  String buyAsset(String id) {
    final def = GameData.asset(id);
    if (def == null) return 'Unknown asset.';
    final owned = g.assetLevel(id);
    if (owned >= def.maxLevel) return '${def.name} is fully built.';
    final cost = def.costAt(owned);
    if (!g.sandbox && g.cash < cost) return 'You need ${_m(cost)} for ${def.name}.';
    spend('studio', cost);
    g.assets[id] = owned + 1;
    _approve(1.5);
    log('${def.glyph} Built ${def.name} (level ${owned + 1}) for ${_m(cost)}.${def.income > 0 ? ' Projected income ${_m(def.incomeAt(owned + 1))}/wk.' : ''}', 'gold');
    return '';
  }

  double assetIncomeTotal() => g.assets.entries.fold(0.0, (s, e) => s + (GameData.asset(e.key)?.incomeAt(e.value) ?? 0));
  double assetUpkeepTotal() => g.assets.entries.fold(0.0, (s, e) => s + (GameData.asset(e.key)?.upkeepAt(e.value) ?? 0));

  // ── Finance desk actions ─────────────────────────────────────────────────
  double maxDebt() => 45 + g.rep * 1.4 + assetIncomeTotal() * 8 + g.stock.marketCap * 0.25 + g.libraryValue * 0.15;

  String takeLoan([double amount = 20]) {
    if (g.debt + amount > maxDebt() * 1.4 && !g.sandbox) return 'The bank will not lend more at your current standing.';
    g.debt = r1(g.debt + amount);
    earn('financing', amount);
    log('🏦 Drew a \$${amount.round()}M loan. Debt is now ${_m(g.debt)}.', '');
    return '';
  }

  String repayDebt(double amount) {
    final pay = min(amount, min(g.debt, max(0.0, g.cash)));
    if (pay <= 0.1) return 'You need cash and outstanding debt to repay.';
    spend('financing', r1(pay));
    g.debt = r1(max(0.0, g.debt - pay));
    log('🏦 Repaid ${_m(pay)} of debt. Balance ${_m(g.debt)}.', 'good');
    return '';
  }

  String issueBond() {
    if (g.week - g.lastBondWeek < 26) return 'The bond window opens again in ${26 - (g.week - g.lastBondWeek)} weeks.';
    if (g.rep < 30) return 'Bond buyers want a standing of at least 30.';
    g.lastBondWeek = g.week;
    g.debt = r1(g.debt + 45);
    earn('financing', 40);
    log('📜 Issued a \$40.0M corporate bond. It repays \$45.0M through the debt balance.', '');
    return '';
  }

  String goPublic() {
    if (g.stock.public) return 'The studio is already public.';
    if (g.rep < 45) return 'An IPO needs a standing of at least 45.';
    final raise = r1((30 + g.rep * 0.6).clamp(30.0, 120.0));
    final shares = 20.0;
    g.stock.public = true;
    g.stock.shares = shares;
    g.stock.price = r1(raise / shares);
    g.stock.prevPrice = g.stock.price;
    g.stock.history.add(g.stock.price);
    earn('financing', raise);
    log('🔔 IPO priced at \$${g.stock.price.toStringAsFixed(2)} per share. Gross proceeds ${_m(raise)}.', 'gold');
    return '';
  }

  String buyBack() {
    if (!g.stock.public) return 'Go public before buying back shares.';
    if (g.cash < 8) return 'A buyback needs \$8.0M in cash.';
    spend('financing', 8);
    final bought = min(g.stock.shares * 0.15, 8 / max(0.5, g.stock.price));
    g.stock.shares = r1(max(1.0, g.stock.shares - bought));
    g.stock.price = r1(g.stock.price * (1 + 0.04 * (bought / max(1.0, g.stock.shares + bought))));
    log('📈 Bought back ${bought.toStringAsFixed(1)}M shares for \$8.0M. Price \$${g.stock.price.toStringAsFixed(2)}.', '');
    return '';
  }

  String payDividend() {
    if (!g.stock.public) return 'Dividends start after the IPO.';
    final amount = r1(min(g.cash * 0.04, max(0.0, g.stock.quarterNet) * 0.25));
    if (amount < 0.2) return 'No quarterly profit to support a dividend yet.';
    spend('financing', amount);
    _approve(3);
    log('💵 Paid a ${_m(amount)} dividend to shareholders. The board is pleased.', 'good');
    return '';
  }

  /// Cumulative cash forecast for the next [weeks] weeks. It combines the
  /// current operating baseline with live runs and dated releases.
  List<double> cashForecast(int weeks) {
    final out = <double>[g.cash];
    var cash = g.cash;
    final recent = g.txHistory.isEmpty ? <LedgerSnap>[] : g.txHistory.sublist(max(0, g.txHistory.length - 4));
    final base = recent.isEmpty ? weekNet() : recent.fold(0.0, (s, t) => s + t.net) / recent.length;
    for (var i = 1; i <= weeks; i++) {
      final w = g.week + i;
      var delta = base;
      for (final f in g.films.where((f) => f.inTheaters)) {
        final gross = GameRules.weeklyGross(f.opening, f.decay, f.weeksOut + i - 1) * leverMultiplier(f) * (1 + grossBonus);
        delta += gross * 0.53 * 0.9;
        if (f.presales <= 0) delta += gross * 0.45 * 0.36;
      }
      for (final p in g.projects.where((p) => p.isReady && p.plan == 'theatrical' && p.releaseWeek == w)) {
        final open = expectedOpening(p, weekAbs: w);
        delta += open * 0.53 - max(0.0, p.marketing - p.marketingPaid) * 0.1;
      }
      delta -= g.overhead * 0.15;
      cash = r1(cash + delta);
      out.add(cash);
    }
    return out;
  }

  // ── Weekly tick ──────────────────────────────────────────────────────────
  List<String> advanceWeek() {
    if (g.isOver) return [];
    final before = g.news.length;
    g.week++;
    g.prevCash = g.cash;
    g.weekTx = {};

    _tickFinance();
    _tickProjects();
    _autoRelease();
    _tickSeries();
    _tickGames();
    _tickTheatrical();
    _tickRivals();
    _tickFestivals();
    _tickMarket();
    _tickStock();
    _maybeCrisis();
    if (g.weekOfYear == 1 && g.week > 1) _yearWrap();
    _checkScenario();

    final net = weekNet();
    g.txHistory.add(LedgerSnap(g.week, Map<String, double>.from(g.weekTx), net));
    if (g.txHistory.length > 52) g.txHistory.removeAt(0);
    g.lastSavedAt = DateTime.now().millisecondsSinceEpoch;
    return g.news.take(max(0, g.news.length - before)).where((n) => n.kind.isNotEmpty).map((n) => n.text).toList();
  }

  void _tickFinance() {
    final active = g.projects.where((p) => p.inProduction).length;
    final seriesBusy = g.series.where((s) => s.phase == 'dev' || s.phase == 'airing').length;
    final overhead = r1(g.overhead + active * 0.12 + seriesBusy * 0.15);
    spend('overhead', overhead);
    if (g.debt > 0) {
      var rate = 0.0018;
      if (g.rivals.isNotEmpty) rate *= 1.0;
      rate *= switch (g.difficulty) { 'easy' => 0.85, 'hard' => 1.2, _ => 1.0 };
      final interest = r1(g.debt * rate);
      spend('interest', interest);
      g.debt = r1(g.debt + interest);
    }
    // Every active asset books its own income and upkeep.
    var repDrift = 0.0;
    g.assets.forEach((id, level) {
      final def = GameData.asset(id);
      if (def == null || level <= 0) return;
      final inc = r1(def.incomeAt(level));
      final up = r1(def.upkeepAt(level));
      if (inc > 0) earn('assets', inc);
      if (up > 0) spend('upkeep', up);
      repDrift += def.repBonus * 0.01;
    });
    if (repDrift > 0) _rep(repDrift);
    // Library annuity from finished pictures.
    final closed = g.films.where((f) => !f.inTheaters).length;
    final libBase = g.films.fold(0.0, (s, f) => s + (f.inTheaters ? 0.0 : f.ww * 0.0005));
    final library = r1(closed * 0.03 + libBase + _lv('library') * 0.12);
    if (library > 0) earn('library', library);

    if (g.cash < 0) {
      final short = -g.cash;
      g.debt = r1(g.debt + short);
      g.cash = 0;
      log('⚠️ The studio ran negative and drew ${_m(short)} on its credit line.', 'bad');
    }
    if (g.sandbox) return;
    final netDebt = g.debt - g.cash;
    if (netDebt > maxDebt() * 1.15) {
      g.weeksInDebt++;
      if (g.weeksInDebt == 3) log('🏦 The bank is calling: net debt ${_m(netDebt)} is past your credit line of ${_m(maxDebt())}. Three more weeks and the lot is seized.', 'bad');
      if (g.weeksInDebt >= 6) {
        g.over = 'Bankruptcy';
        g.overTitle = 'The bank seized the lot';
        g.overBody = 'Net debt of ${_m(netDebt)} stayed beyond the credit line of ${_m(maxDebt())} for six weeks. ${g.studioName} is no longer yours.';
        log('🏚 BANKRUPTCY: ${g.overBody}', 'bad');
      }
    } else {
      g.weeksInDebt = 0;
    }
  }

  void _checkScenario() {
    if (g.sandbox || g.scenarioWon) return;
    final scen = GameData.scenarios.firstWhere((s) => s.id == g.scenario, orElse: () => GameData.scenarios[1]);
    if (scen.goalFilms > 0) {
      if (g.statsFilms >= scen.goalFilms && g.totalWW >= scen.goalGross) {
        g.scenarioWon = true;
        _rep(6);
        earn('awards', 5);
        log('🏆 SCENARIO COMPLETE: ${scen.name} — ${scen.goalFilms} picture(s) and ${_m(scen.goalGross)} worldwide by week ${g.week}. +6 standing, \$5.0M bonus.', 'gold');
      } else if (g.week > scen.deadline && g.week == scen.deadline + 1) {
        log('⏳ The ${scen.name} deadline passed. The career continues, but the guided goal is out of reach.', 'bad');
      }
    } else if (g.rep >= 75 || g.week >= 200) {
      g.scenarioWon = true;
      log('🏆 SCENARIO COMPLETE: ${scen.name} — ${g.studioName} reaches ${g.rep.round()} standing at week ${g.week}.', 'gold');
    }
  }

  String advanceWeeks(int count) {
    for (var i = 0; i < count; i++) {
      if (g.isOver) break;
      advanceWeek();
      if (g.pendingCrisis != null) break;
    }
    return '';
  }

  void markInboxSeen() => g.lastSeenWeek = g.week;

  // ── Display helper ───────────────────────────────────────────────────────
  String money(double m) => _m(m);
  String _m(double m) {
    final a = m.abs();
    final sign = m < -0.049 ? '−' : '';
    if (a >= 1000) return '$sign\$${(a / 1000).toStringAsFixed(2)}B';
    return '$sign\$${a.toStringAsFixed(1)}M';
  }
}
