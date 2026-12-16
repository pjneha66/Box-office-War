/// Home desk: the front page. One clear next move, the live slate, the books
/// at a glance and the week's headlines.
library;

import 'package:flutter/material.dart';
import '../core/data.dart';
import '../core/models.dart';
import '../services/game_controller.dart';
import 'theme.dart';
import 'widgets.dart';

class HomeDesk extends StatelessWidget {
  const HomeDesk({super.key, required this.c, required this.go});
  final GameController c;
  final void Function(int tab, int sub) go;

  @override
  Widget build(BuildContext context) {
    final g = c.engine!.g;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _hero(context, g),
        if (g.pendingCrisis != null) ...[const SizedBox(height: 14), _CrisisCard(c: c)],
        const SizedBox(height: 14),
        _upNext(context, g),
        const SizedBox(height: 22),
        const SectionLabel('The books', trailing: 'LIVE'),
        _stats(context, g),
        const SizedBox(height: 22),
        const SectionLabel('The weekend chart'),
        _weekendCard(context, g),
        const SizedBox(height: 22),
        const SectionLabel('Active slate'),
        _slate(context, g),
        const SizedBox(height: 22),
        const SectionLabel('Market pulse', trailing: 'GENRE TREND'),
        _trends(context, g),
        const SizedBox(height: 22),
        const SectionLabel('Latest headlines'),
        _headlines(context, g),
      ],
    );
  }

  Widget _hero(BuildContext context, GameState g) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final crisis = g.pendingCrisis != null;
    final running = g.runningFilms;
    final String eyebrow, title, body, action;
    int tab, sub;
    if (crisis) {
      eyebrow = 'NEEDS AN ANSWER';
      title = 'Put out the fire.';
      body = 'A crisis is waiting in the trade papers. Answer it before it burns standing.';
      action = 'Review the crisis';
      tab = 0; sub = 0;
    } else if (g.tutorialStep <= 1) {
      eyebrow = 'NEXT DECISION';
      title = 'Every empire starts with a story.';
      body = 'Discover a script, assemble your cast, and turn a blank page into a box-office contender.';
      action = 'Find a story';
      tab = 2; sub = 0;
    } else if (g.tutorialStep == 2 && g.projects.any((x) => x.inProduction)) {
      eyebrow = 'IN PRODUCTION';
      title = 'The cameras are rolling.';
      body = 'Track the shoot, screen the cut, then date the picture for a weekend that fits.';
      action = 'Manage productions';
      tab = 2; sub = 1;
    } else if (g.projects.any((x) => x.isReady)) {
      eyebrow = 'READY TO RELEASE';
      title = 'The picture is finished.';
      body = 'Pick a weekend, fund the P&A, and put your studio on the chart.';
      action = 'Date a release';
      tab = 2; sub = 1;
    } else if (running.isNotEmpty) {
      final f = running.reduce((a, b) => a.ww >= b.ww ? a : b);
      eyebrow = 'LIVE ON SCREENS';
      title = '"${f.title}" is playing.';
      body = 'Week ${f.weeksOut} of the theatrical run. Push prints, pricing and international before the tail fades.';
      action = 'Open the box office';
      tab = 3; sub = 0;
    } else if (g.ideas.isEmpty) {
      eyebrow = 'DEVELOPMENT';
      title = 'A quiet slate is a risk.';
      body = 'The script market refreshes every week. Option a story or pitch your own concept.';
      action = 'Browse scripts';
      tab = 2; sub = 0;
    } else {
      eyebrow = g.statsFilms == 0 ? 'NEXT DECISION' : 'YOUR NEXT PICTURE';
      title = g.statsFilms == 0 ? 'Every empire starts with a story.' : 'Keep the slate moving.';
      body = g.statsFilms == 0 ? 'Discover a script, assemble your cast, and turn a blank page into a box-office contender.' : 'Your last run is in the books. Find the next story before the town forgets your name.';
      action = 'Find a story';
      tab = 2; sub = 0;
    }
    return ShaderHero(
      asset: 'shaders/title_rays.frag',
      height: 248,
      warmth: g.weekOfYear > 43 ? 1.4 : 0.2,
      scrim: 0.7,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('YEAR ${g.year} · ${_tier(g.rep)}', style: t.labelMedium?.copyWith(color: p.bone.withValues(alpha: 0.8)))),
                Tag('WEEK ${g.week.toString().padLeft(2, '0')} · ${g.weekLabel(g.week).split(' ').first.toUpperCase()}', color: p.bone),
              ],
            ),
            const Spacer(),
            Text(eyebrow, style: t.labelMedium?.copyWith(color: p.ember, fontSize: 10.5)),
            const SizedBox(height: 6),
            Text(title, style: t.headlineMedium?.copyWith(fontSize: 28, height: 1.04), maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 7),
            Text(body, style: t.bodySmall?.copyWith(color: p.bone.withValues(alpha: 0.82), fontSize: 12.8), maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 12),
            PrimaryButton(
              label: action, height: 46, trailing: 'GO',
              onTap: () => crisis ? _openCrisis(context) : go(tab, sub),
            ),
          ],
        ),
      ),
    );
  }

  void _openCrisis(BuildContext context) {
    final g = c.engine!.g;
    if (g.pendingCrisis == null) return;
    showBowSheet(context, builder: (ctx) => Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), child: _CrisisCard(c: c)));
  }

  Widget _upNext(BuildContext context, GameState g) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final steps = <(String, String, bool, int, int)>[
      ('Find a script', 'Option or pitch a story', g.tutorialStep >= 1 || g.projects.isNotEmpty, 2, 0),
      ('Attach cast and director', 'Package the picture', g.tutorialStep >= 2 || g.projects.isNotEmpty, 2, 0),
      ('Greenlight production', 'Turn the script into a shoot', g.tutorialStep >= 2, 2, 1),
      ('Date the release', 'Pick a weekend and open', g.tutorialStep >= 3, 2, 1),
    ];
    final done = steps.where((s) => s.$3).length;
    if (done >= 4) {
      return BowCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(children: [
          Container(width: 28, height: 28, alignment: Alignment.center, decoration: BoxDecoration(color: p.green.withValues(alpha: 0.16), shape: BoxShape.circle), child: Icon(Icons.check, size: 16, color: p.green)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('You know the loop', style: t.titleSmall),
            Text('Script → cast → greenlight → date → opening. Now scale it.', style: t.bodySmall?.copyWith(fontSize: 12)),
          ])),
          GhostButton(label: 'Field guide', onTap: () => go(4, 0)),
        ]),
      );
    }
    return BowCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text('UP NEXT', style: t.labelMedium?.copyWith(color: p.ember))),
            Text('$done/4 done', style: t.labelSmall),
          ]),
          const SizedBox(height: 8),
          for (final s in steps)
            InkWell(
              onTap: () => go(s.$4, s.$5),
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Container(
                      width: 24, height: 24,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: s.$3 ? p.green.withValues(alpha: 0.15) : Colors.transparent, border: Border.all(color: s.$3 ? p.green : p.line, width: 1.2)),
                      child: s.$3 ? Icon(Icons.check, size: 14, color: p.green) : null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(s.$1, style: t.titleSmall?.copyWith(decoration: s.$3 ? TextDecoration.lineThrough : null, color: s.$3 ? p.muted : p.bone))),
                    Text(s.$2, style: t.bodySmall?.copyWith(fontSize: 11.5)),
                    const SizedBox(width: 4),
                    Icon(Icons.chevron_right, size: 17, color: p.muted),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _stats(BuildContext context, GameState g) {
    final p = context.pal;
    final diff = g.cash - g.prevCash;
    final tier = _tier(g.rep);
    return Column(
      children: [
        Row(children: [
          Expanded(child: StatTile(label: 'Capital', value: c.engine!.money(g.cash), sub: g.prevCash == 0 ? 'Operating cash' : '${diff >= 0 ? '+' : '−'}\$${diff.abs().toStringAsFixed(1)}M vs last week', glyph: '💰', valueColor: g.cash < 0 ? p.red : p.bone)),
          const SizedBox(width: 10),
          Expanded(child: StatTile(label: 'Standing', value: '${g.rep.round()}', sub: tier, glyph: '★', valueColor: p.gold)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: StatTile(label: 'Worldwide', value: c.engine!.money(g.totalWW), sub: '${g.statsFilms} pictures released', glyph: '🌍')),
          const SizedBox(width: 10),
          Expanded(child: StatTile(label: 'Slate', value: '${g.activeProjects.length} in house', sub: '${g.runningFilms.length} in theaters · ${g.ideas.length} scripts', glyph: '🎬')),
        ]),
      ],
    );
  }

  Widget _weekendCard(BuildContext context, GameState g) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final running = g.runningFilms;
    if (running.isEmpty) {
      return BowCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [Tag('NO RUNS', color: p.muted), const Spacer(), Text('Domestic / week  \$0.0M', style: t.labelSmall)]),
            const SizedBox(height: 18),
            Center(child: Text('The multiplex is dark.', style: t.headlineSmall)),
            const SizedBox(height: 6),
            Center(child: Text('No picture is on screens right now. Finish a film, then date it from Productions.', textAlign: TextAlign.center, style: t.bodySmall?.copyWith(fontSize: 12.5))),
            const SizedBox(height: 14),
            PrimaryButton(label: 'Open productions', icon: '🎬', trailing: 'CREATE', height: 48, onTap: () => go(2, 1)),
          ],
        ),
      );
    }
    final top = running.reduce((a, b) => (a.weekly.isNotEmpty ? a.weekly.last.gross : 0) >= (b.weekly.isNotEmpty ? b.weekly.last.gross : 0) ? a : b);
    final topGross = top.weekly.isEmpty ? top.opening : top.weekly.last.gross;
    final totalWeek = running.fold(0.0, (s, f) => s + (f.weekly.isEmpty ? 0 : f.weekly.last.gross));
    return BowCard(
      padding: const EdgeInsets.all(16),
      onTap: () => go(3, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [Tag('THIS WEEK', color: p.ember), const Spacer(), Text('${running.length} run${running.length == 1 ? '' : 's'}', style: t.labelSmall)]),
          const SizedBox(height: 14),
          Text(top.title, style: t.headlineSmall?.copyWith(fontSize: 21), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 4),
          Text('${GameData.genre(top.genre).name} · ${GameData.scale(top.scale).name} · ${top.weeksOut} week${top.weeksOut == 1 ? '' : 's'} out', style: t.bodySmall),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(c.engine!.money(topGross), style: t.displayMedium?.copyWith(fontSize: 31, color: p.ember)),
                Text('WEEKEND GROSS · LEAD TITLE', style: t.labelSmall),
              ])),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(c.engine!.money(totalWeek), style: t.titleLarge?.copyWith(fontSize: 19)),
                Text('ALL RUNS THIS WEEK', style: t.labelSmall),
              ])),
            ],
          ),
          const SizedBox(height: 12),
          Meter(value: (topGross / 80).clamp(0.02, 1.0), color: p.ember),
          const SizedBox(height: 8),
          Row(children: [Text('${top.critic.round()} critic · ${top.audience.round()} audience · ${top.freshness.round()}% fresh', style: t.bodySmall?.copyWith(fontSize: 11.5)), const Spacer(), Text('Collection →', style: t.labelMedium?.copyWith(color: p.ember))]),
        ],
      ),
    );
  }

  Widget _slate(BuildContext context, GameState g) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final active = g.activeProjects;
    if (active.isEmpty) {
      return BowCard(padding: const EdgeInsets.all(16), child: Row(children: [
        Text('📝', style: TextStyle(fontSize: 24)),
        const SizedBox(width: 12),
        Expanded(child: Text('Nothing in development. Option a script to get moving.', style: t.bodySmall?.copyWith(fontSize: 12.5))),
        GhostButton(label: 'Create', onTap: () => go(2, 0)),
      ]));
    }
    return Column(
      children: [
        for (final proj in active.take(4)) ...[
          BowCard(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            onTap: () => go(2, 1),
            child: Row(
              children: [
                Text(GameData.genre(proj.genre).glyph, style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(proj.title, style: t.titleSmall?.copyWith(fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text('${proj.phase == 'ready' ? 'READY' : proj.phase.toUpperCase()} · ${c.engine!.money(proj.budget)} · ${GameData.genre(proj.genre).name}', style: t.labelSmall),
                ])),
                if (proj.isReady)
                  Tag(proj.releaseWeek > 0 ? g.weekLabel(proj.releaseWeek).toUpperCase() : 'NEEDS DATE', color: proj.releaseWeek > 0 ? p.green : p.gold)
                else
                  SizedBox(
                    width: 74,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text('${proj.phaseWeek}/${_phaseLen(proj)} wks', style: t.labelSmall),
                      const SizedBox(height: 5),
                      Meter(value: proj.phaseWeek / _phaseLen(proj).clamp(1, 99), color: p.gold),
                    ]),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  int _phaseLen(Project p) => p.phase == 'pre' ? p.preLen : (p.phase == 'shoot' ? p.shootLen : p.postLen);

  Widget _trends(BuildContext context, GameState g) {
    final p = context.pal;
    final entries = g.trends.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return Wrap(
      spacing: 8, runSpacing: 8,
      children: [
        for (final e in entries.take(6))
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: p.line, width: 0.8)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(GameData.genre(e.key).glyph, style: const TextStyle(fontSize: 14)),
              const SizedBox(width: 6),
              Text(GameData.genre(e.key).name, style: TextStyle(fontSize: 12.5, color: p.bone, fontWeight: FontWeight.w600)),
              const SizedBox(width: 6),
              Text('${e.value.toStringAsFixed(2)}×', style: TextStyle(fontFamily: 'monospace', fontSize: 10.5, color: e.value >= 1 ? p.green : p.red, fontWeight: FontWeight.w700)),
            ]),
          ),
      ],
    );
  }

  Widget _headlines(BuildContext context, GameState g) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final items = g.news.take(4).toList();
    if (items.isEmpty) return BowCard(padding: const EdgeInsets.all(16), child: Text('The wires are quiet.', style: t.bodySmall));
    return BowCard(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 11),
              decoration: BoxDecoration(border: Border(bottom: i == items.length - 1 ? BorderSide.none : BorderSide(color: p.line, width: 0.7))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(margin: const EdgeInsets.only(top: 6), width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: _kindColor(p, items[i].kind))),
                const SizedBox(width: 10),
                Expanded(child: Text(items[i].text, style: t.bodyMedium?.copyWith(fontSize: 13, height: 1.35))),
                const SizedBox(width: 8),
                Text('W${items[i].week}', style: t.labelSmall?.copyWith(fontSize: 9.5)),
              ]),
            ),
        ],
      ),
    );
  }

  Color _kindColor(BowPalette p, String kind) => switch (kind) { 'gold' => p.gold, 'bad' => p.red, 'good' => p.green, _ => p.muted };

  String _tier(double rep) {
    if (rep < 30) return 'Indie Boutique';
    if (rep < 55) return 'Growing Label';
    if (rep < 75) return 'Major Studio';
    if (rep < 90) return 'Global Conglomerate';
    return 'Media Empire';
  }
}

class _CrisisCard extends StatelessWidget {
  const _CrisisCard({required this.c});
  final GameController c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final crisis = c.engine!.currentCrisis;
    if (crisis == null) return const SizedBox.shrink();
    final g = c.engine!.g;
    return BowCard(
      highlight: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [Tag('CRISIS · WEEK ${g.pendingCrisis!.week}', color: p.red), const Spacer(), Icon(Icons.priority_high, color: p.red, size: 17)]),
          const SizedBox(height: 10),
          Text(crisis.title, style: t.headlineSmall),
          const SizedBox(height: 6),
          Text(crisis.body, style: t.bodySmall?.copyWith(fontSize: 12.7)),
          const SizedBox(height: 12),
          for (var i = 0; i < crisis.options.length; i++) ...[
            PrimaryButton(
              label: crisis.options[i].label, height: 46, color: i == 0 ? p.bone : p.card2, foreground: i == 0 ? p.ink : p.bone,
              trailing: _effectLabel(crisis.options[i].cash, crisis.options[i].rep),
              onTap: () {
                final err = c.run((e) => e.respondCrisis(i));
                if (err.isNotEmpty) showBowSnack(context, err, error: true);
              },
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  String _effectLabel(double cash, int rep) {
    final parts = <String>[];
    if (cash > 0) parts.add('+\$${cash.toStringAsFixed(1)}M');
    if (cash < 0) parts.add('−\$${cash.abs().toStringAsFixed(1)}M');
    if (rep != 0) parts.add('${rep > 0 ? '+' : '−'}${rep.abs()} rep');
    return parts.join(' · ');
  }
}
