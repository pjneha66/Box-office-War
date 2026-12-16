/// Launch screen: resume a saved career or found a new studio against the
/// animated studio-lot shader.
library;

import 'package:flutter/material.dart';
import '../core/data.dart';
import '../core/models.dart';
import '../services/game_controller.dart';
import 'theme.dart';
import 'widgets.dart';

class StartScreen extends StatefulWidget {
  const StartScreen({super.key, required this.controller});
  final GameController controller;

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen> {
  final _name = TextEditingController();
  String _arch = 'producer';
  String _scenario = 'standard';
  String _difficulty = 'normal';
  bool _sandbox = false;
  bool _launching = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  double _startCash(ArchetypeDef a) => a.cash + GameData.scenarios.firstWhere((s) => s.id == _scenario).cash;
  ScenarioDef get _scenarioDef => GameData.scenarios.firstWhere((s) => s.id == _scenario);
  ArchetypeDef get _archDef => GameData.archetypes.firstWhere((a) => a.id == _arch);

  Future<void> _launch() async {
    if (_name.text.trim().length < 2) {
      showBowSnack(context, 'Name your studio first.', error: true);
      return;
    }
    setState(() => _launching = true);
    await widget.controller.startNew(name: _name.text, archId: _arch, scenario: _scenario, difficulty: _difficulty, sandbox: _sandbox);
    if (mounted) setState(() => _launching = false);
  }

  void _resume() {
    // The controller already holds the autosaved game; rebuilding BowApp opens the shell.
    widget.controller.commit();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final c = widget.controller;
    final saved = c.game;
    return Scaffold(
      backgroundColor: p.ink,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const BowShader(asset: 'shaders/studio_lot.frag', warmth: 0.8),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [p.ink.withValues(alpha: 0.25), p.ink.withValues(alpha: 0.48), p.ink.withValues(alpha: 0.96), p.ink],
                stops: const [0, 0.34, 0.7, 1],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 120),
                    children: [
                      Row(
                        children: [
                          _Stamp(p: p),
                          const SizedBox(width: 10),
                          Expanded(child: Text('A NATIVE STUDIO SIMULATION', style: t.labelMedium?.copyWith(color: p.bone.withValues(alpha: 0.8)))),
                          Tag('DART · GLSL · KOTLIN', color: p.bone.withValues(alpha: 0.8)),
                        ],
                      ),
                      const SizedBox(height: 38),
                      Text('Box Office', style: t.displayLarge?.copyWith(fontSize: 50, height: 0.95, shadows: const [Shadow(blurRadius: 18, color: Colors.black54)])),
                      Text('War', style: t.displayLarge?.copyWith(fontSize: 74, height: 0.98, color: p.ember, fontStyle: FontStyle.italic, shadows: const [Shadow(blurRadius: 22, color: Colors.black54)])),
                      const SizedBox(height: 12),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 360),
                        child: Text('Greenlight pictures. Win the weekend. Build an empire from a blank page. Every week is simulated, every dollar is booked.',
                            style: t.bodyLarge?.copyWith(color: p.bone.withValues(alpha: 0.9), fontSize: 15)),
                      ),
                      const SizedBox(height: 26),
                      if (saved != null && !saved.isOver) _ResumeCard(game: saved, onResume: _resume),
                      if (saved != null && !saved.isOver) const SizedBox(height: 24),
                      _formCard(context),
                      const SizedBox(height: 20),
                      Center(child: Text('OFFLINE · LOCAL SAVES · NO ACCOUNT', style: t.labelSmall)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0, right: 0, bottom: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(20, 26, 20, MediaQuery.paddingOf(context).bottom + 14),
              decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [p.ink.withValues(alpha: 0), p.ink, p.ink], stops: const [0, 0.42, 1])),
              child: PrimaryButton(
                label: _launching ? 'Opening the lot…' : 'Launch studio career',
                icon: '🎬',
                trailing: _startCash(_archDef) >= 0 ? '\$${_startCash(_archDef).toStringAsFixed(0)}M' : '−\$${_startCash(_archDef).abs().toStringAsFixed(0)}M',
                busy: _launching,
                onTap: _launch,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _formCard(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final scen = _scenarioDef;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Start a new studio', trailing: 'YOUR ORIGIN STORY'),
        TextField(
          controller: _name,
          maxLength: 26,
          textCapitalization: TextCapitalization.words,
          onSubmitted: (_) => FocusScope.of(context).unfocus(),
          decoration: const InputDecoration(hintText: 'e.g. Lighthouse Pictures', counterText: '', prefixIcon: Icon(Icons.movie_filter_outlined, size: 19)),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8, runSpacing: 8,
          children: [
            for (final s in GameData.studioNameSuggestions.take(4))
              GestureDetector(
                onTap: () => setState(() => _name.text = s),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 40),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: p.line)),
                  child: Text(s, style: t.bodySmall?.copyWith(color: p.bone, fontSize: 12)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 24),
        const SectionLabel('Choose an origin'),
        for (final a in GameData.archetypes) ...[
          _ArchCard(a: a, selected: _arch == a.id, cash: _startCash(a), onTap: () => setState(() => _arch = a.id)),
          const SizedBox(height: 9),
        ],
        const SizedBox(height: 15),
        const SectionLabel('Scenario'),
        Wrap(
          spacing: 8, runSpacing: 8,
          children: [
            for (final s in GameData.scenarios)
              PillButton(label: '${s.glyph} ${s.name}', selected: _scenario == s.id, dense: true, onTap: () => setState(() => _scenario = s.id)),
          ],
        ),
        const SizedBox(height: 12),
        BowCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(scen.glyph, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 11),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(scen.name, style: t.titleMedium),
                const SizedBox(height: 4),
                Text(scen.desc, style: t.bodySmall?.copyWith(fontSize: 12.5)),
                if (scen.goalFilms > 0) Padding(padding: const EdgeInsets.only(top: 8), child: Tag('GOAL  ${scen.goalFilms} FILM · \$${scen.goalGross.round()}M · ${scen.deadline} WEEKS', color: p.gold)),
                if (scen.debt > 0) Padding(padding: const EdgeInsets.only(top: 8), child: Tag('INHERITED DEBT  \$${scen.debt.round()}M', color: p.red)),
              ])),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const SectionLabel('Difficulty'),
        Row(
          children: [
            for (final d in GameData.difficulties) ...[
              Expanded(child: PillButton(label: d.name, selected: _difficulty == d.id, onTap: () => setState(() => _difficulty = d.id))),
              if (d.id != 'hard') const SizedBox(width: 8),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Text(GameData.difficulties.firstWhere((d) => d.id == _difficulty).desc, style: t.bodySmall),
        const SizedBox(height: 18),
        BowCard(
          padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
          onTap: () => setState(() => _sandbox = !_sandbox),
          child: Row(
            children: [
              Text('🧪', style: const TextStyle(fontSize: 19)),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Sandbox mode', style: t.titleSmall),
                Text('No bankruptcy. Board votes pass. Free-form empire building.', style: t.bodySmall?.copyWith(fontSize: 11.5)),
              ])),
              Switch(value: _sandbox, onChanged: (v) => setState(() => _sandbox = v)),
            ],
          ),
        ),
      ],
    );
  }
}

class _Stamp extends StatelessWidget {
  const _Stamp({required this.p, this.size = 36});
  final BowPalette p;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size, height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: p.ember, borderRadius: BorderRadius.circular(size * 0.28)),
      child: Text('B', style: TextStyle(color: p.ink, fontFamily: 'serif', fontWeight: FontWeight.w900, fontSize: size * 0.58, height: 1)),
    );
  }
}

class _ArchCard extends StatelessWidget {
  const _ArchCard({required this.a, required this.selected, required this.cash, required this.onTap});
  final ArchetypeDef a;
  final bool selected;
  final double cash;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    return BowCard(
      onTap: onTap,
      highlight: selected,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      color: selected ? p.card2 : p.card.withValues(alpha: 0.92),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42, height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: selected ? p.ember.withValues(alpha: 0.18) : p.ink2, borderRadius: BorderRadius.circular(12)),
            child: Text(a.glyph, style: const TextStyle(fontSize: 21)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(a.name, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800))),
              Text(cash >= 0 ? '\$${cash.toStringAsFixed(0)}M' : '−\$${cash.abs().toStringAsFixed(0)}M', style: t.labelMedium?.copyWith(color: selected ? p.ember : p.gold, fontSize: 12)),
            ]),
            const SizedBox(height: 4),
            Text(a.sub, style: t.bodySmall?.copyWith(fontSize: 12)),
            const SizedBox(height: 6),
            Text('STANDING ${(a.rep + GameData.scenarios.firstWhere((s) => s.id == 'standard').rep).clamp(5, 99)} · OVERHEAD \$${a.overhead.toStringAsFixed(1)}M/WK · DEV +${a.devBonus.round()}', style: t.labelSmall?.copyWith(fontSize: 9.5)),
          ])),
          const SizedBox(width: 8),
          Icon(selected ? Icons.radio_button_checked : Icons.radio_button_unchecked, size: 19, color: selected ? p.ember : p.muted),
        ],
      ),
    );
  }
}

class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.game, required this.onResume});
  final GameState game;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final scen = GameData.scenarios.firstWhere((s) => s.id == game.scenario, orElse: () => GameData.scenarios[1]);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(colors: [p.bone.withValues(alpha: 0.97), p.bone.withValues(alpha: 0.9)]),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text('SAVED CAREER', style: t.labelMedium?.copyWith(color: p.ink.withValues(alpha: 0.65)))),
            Tag('${scen.glyph} ${scen.name.toUpperCase()}', color: p.ink),
          ]),
          const SizedBox(height: 10),
          Text(game.studioName, style: t.headlineMedium?.copyWith(color: p.ink, fontSize: 26)),
          const SizedBox(height: 4),
          Text('${game.weekLabel(game.week)} · ${game.difficulty.toUpperCase()} · ${game.sandbox ? 'SANDBOX' : 'CAREER'}', style: t.labelSmall?.copyWith(color: p.ink.withValues(alpha: 0.65))),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _ResumeStat(label: 'CAPITAL', value: game.cash < 0 ? '−\$${game.cash.abs().toStringAsFixed(1)}M' : '\$${game.cash.toStringAsFixed(1)}M')),
              Expanded(child: _ResumeStat(label: 'STANDING', value: '${game.rep.round()}')),
              Expanded(child: _ResumeStat(label: 'RELEASES', value: '${game.statsFilms}')),
            ],
          ),
          const SizedBox(height: 14),
          PrimaryButton(label: 'Resume career', icon: '▶', color: p.ink, foreground: p.bone, height: 50, onTap: onResume, trailing: '${game.runningFilms.length} LIVE'),
          const SizedBox(height: 10),
          Center(child: Text('or create a new studio below', style: t.bodySmall?.copyWith(color: p.ink.withValues(alpha: 0.55), fontSize: 11.5))),
        ],
      ),
    );
  }
}

class _ResumeStat extends StatelessWidget {
  const _ResumeStat({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(fontFamily: 'monospace', fontSize: 9.5, fontWeight: FontWeight.w700, color: p.ink.withValues(alpha: 0.55), letterSpacing: 0.8)),
      const SizedBox(height: 3),
      Text(value, style: TextStyle(fontFamily: 'serif', fontSize: 21, fontWeight: FontWeight.w700, color: p.ink)),
    ]);
  }
}
