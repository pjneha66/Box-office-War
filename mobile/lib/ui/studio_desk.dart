/// Studio desk: the physical lot, the talent roster, buildable assets across
/// every division and the operating bonuses they add up to.
library;

import 'package:flutter/material.dart';
import '../core/data.dart';
import '../core/engine.dart';
import '../core/models.dart';
import '../services/game_controller.dart';
import 'theme.dart';
import 'widgets.dart';

String _m(double v) {
  final a = v.abs();
  final sign = v < -0.049 ? '−' : '';
  return a >= 1000 ? '$sign\$${(a / 1000).toStringAsFixed(2)}B' : '$sign\$${a.toStringAsFixed(1)}M';
}

class StudioDesk extends StatefulWidget {
  const StudioDesk({super.key, required this.c, required this.sub, required this.onSub});
  final GameController c;
  final int sub;
  final ValueChanged<int> onSub;

  @override
  State<StudioDesk> createState() => _StudioDeskState();
}

class _StudioDeskState extends State<StudioDesk> {
  String _cat = 'exhibition';
  String _role = 'all';

  @override
  Widget build(BuildContext context) {
    const names = ['The Lot', 'Talent', 'Assets', 'Tech & Ops'];
    const icons = ['🏰', '🎭', '🏗', '⚙️'];
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
          child: PillRail(children: [
            for (var i = 0; i < names.length; i++) PillButton(label: names[i], icon: icons[i], selected: widget.sub == i, onTap: () => widget.onSub(i)),
          ]),
        ),
        Expanded(child: IndexedStack(index: widget.sub, children: [
          _LotTab(c: widget.c, onAllAssets: () => widget.onSub(2)),
          _TalentTab(c: widget.c, role: _role, onRole: (r) => setState(() => _role = r)),
          _AssetsTab(c: widget.c, cat: _cat, onCat: (r) => setState(() => _cat = r)),
          _OpsTab(c: widget.c),
        ])),
      ],
    );
  }
}

class _SHead extends StatelessWidget {
  const _SHead({required this.index, required this.title, required this.subtitle, required this.g});
  final int index;
  final String title, subtitle;
  final GameState g;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${index.toString().padLeft(2, '0')} / THE STUDIO', style: t.labelMedium?.copyWith(color: p.ember)),
          const SizedBox(height: 5),
          Text(title, style: t.headlineMedium?.copyWith(fontSize: 27)),
          const SizedBox(height: 4),
          Text(subtitle, style: t.bodySmall?.copyWith(fontSize: 12.5)),
        ])),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('WEEK', style: t.labelSmall),
          Text(g.weekOfYear.toString().padLeft(2, '0'), style: t.titleLarge?.copyWith(fontSize: 25, height: 1)),
          Text('Y${g.year}', style: t.labelSmall),
        ]),
      ]),
    );
  }
}

List<Widget> _assetEffectChips(BuildContext context, AssetDef def, int level) {
  final p = context.pal;
  final chips = <Widget>[];
  void add(String label, Color color) => chips.add(Tag(label, color: color));
  if (def.openBonus > 0) add('+${(def.openBonus * 100).round()}% OPENING', p.ember);
  if (def.legsBonus > 0) add('+${(def.legsBonus * 100).round()}% LEGS', p.gold);
  if (def.qualityBonus > 0) add('+${def.qualityBonus.round()} QUALITY', p.blue);
  if (def.grossBonus > 0) add('+${(def.grossBonus * 100).round()}% GROSS', p.green);
  if (def.prodDiscount > 0) add('−${(def.prodDiscount * 100).round()}% PROD COST', p.green);
  if (def.overrunCut > 0) add('−${(def.overrunCut * 100).round()}% OVERRUN', p.green);
  if (def.repBonus > 0) add('+${def.repBonus} REP / YR', p.gold);
  if (def.income > 0) add('${_m(def.incomeAt(level))}/WK IN', p.gold);
  if (def.upkeep > 0) add('${_m(def.upkeepAt(level))}/WK UPKEEP', p.red);
  return chips;
}

class _AssetCard extends StatelessWidget {
  const _AssetCard({required this.c, required this.def, this.compact = false});
  final GameController c;
  final AssetDef def;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final e = c.engine!;
    final g = e.g;
    final level = g.assetLevel(def.id);
    final max = level >= def.maxLevel;
    final cost = def.costAt(level);
    return BowCard(
      padding: const EdgeInsets.fromLTRB(13, 12, 11, 12),
      highlight: level > 0,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 38, height: 38, alignment: Alignment.center, decoration: BoxDecoration(color: level > 0 ? p.ember.withValues(alpha: 0.14) : p.ink2, borderRadius: BorderRadius.circular(11)), child: Text(def.glyph, style: const TextStyle(fontSize: 20))),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(def.name, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800, fontSize: 14.5))),
              if (level > 0) Tag('LV $level${max ? ' · MAX' : '/${def.maxLevel}'}', color: max ? p.gold : p.green),
            ]),
            const SizedBox(height: 3),
            Text(def.blurb, style: t.bodySmall?.copyWith(fontSize: 11.8), maxLines: compact ? 2 : 3, overflow: TextOverflow.ellipsis),
          ])),
        ]),
        const SizedBox(height: 9),
        Wrap(spacing: 6, runSpacing: 6, children: _assetEffectChips(context, def, level > 0 ? level : 1)),
        if (def.maxLevel > 1) Padding(
          padding: const EdgeInsets.only(top: 9),
          child: Row(children: [
            for (var i = 0; i < def.maxLevel; i++) Container(margin: const EdgeInsets.only(right: 4), width: def.maxLevel > 6 ? 12 : 18, height: 4, decoration: BoxDecoration(color: i < level ? p.ember : p.line, borderRadius: BorderRadius.circular(2))),
          ]),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: Text(max ? 'Fully built. ${def.income > 0 ? 'Adds ${_m(def.incomeAt(level) - def.upkeepAt(level))} net each week.' : 'All bonuses are active.'}' : 'Next level: ${def.incomeAt(level + 1) > 0 ? '${_m(def.incomeAt(level + 1))} income' : ''}${def.incomeAt(level + 1) > 0 && def.upkeepAt(level + 1) > 0 ? ' · ' : ''}${def.upkeepAt(level + 1) > 0 ? '${_m(def.upkeepAt(level + 1))} upkeep' : ''}', style: t.bodySmall?.copyWith(fontSize: 11.4), maxLines: 2, overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 8),
          if (max)
            Tag('COMPLETE', color: p.gold)
          else
            GhostButton(label: level == 0 ? 'Build · ${_m(cost)}' : 'Upgrade · ${_m(cost)}', color: g.cash >= cost || g.sandbox ? p.bone : p.muted, onTap: () {
              final err = c.run((x) => x.buyAsset(def.id));
              if (err.isNotEmpty) {
                showBowSnack(context, err, error: true);
              } else {
                showBowSnack(context, '${def.name} is now level ${level + 1}.');
              }
            }),
        ]),
      ]),
    );
  }
}

// ── The Lot ─────────────────────────────────────────────────────────────────
class _LotTab extends StatelessWidget {
  const _LotTab({required this.c, required this.onAllAssets});
  final GameController c;
  final VoidCallback onAllAssets;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final e = c.engine!;
    final g = e.g;
    final lot = GameData.assets.where((a) => a.category == 'lot').toList();
    final built = lot.fold(0, (s, a) => s + (g.assetLevel(a.id) > 0 ? 1 : 0));
    final levels = lot.fold(0, (s, a) => s + g.assetLevel(a.id));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _SHead(index: 1, title: 'The Lot', subtitle: 'A living studio backlot. Build stages, tech and craft houses.', g: g),
        ShaderHero(
          asset: 'shaders/studio_lot.frag',
          height: 206,
          warmth: 0.7,
          scrim: 0.64,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Expanded(child: Text('${g.studioName.toUpperCase()} · BACKLOT', style: t.labelMedium?.copyWith(color: p.bone.withValues(alpha: 0.85), fontSize: 9.8))), Tag('$built/${lot.length} FACILITIES', color: p.bone)]),
              const Spacer(),
              Text('A working studio, not a spreadsheet.', style: t.headlineSmall?.copyWith(fontSize: 23, height: 1.05), maxLines: 2),
              const SizedBox(height: 6),
              Text('$levels levels built · every building changes the numbers on your next picture.', style: t.bodySmall?.copyWith(fontSize: 12, color: p.bone.withValues(alpha: 0.8))),
              const SizedBox(height: 10),
              Row(children: [
                Tag('QUALITY +${e.qualityBonus.round()}', color: p.blue),
                const SizedBox(width: 6),
                Tag('OPENING +${(e.openingBonus * 100).round()}%', color: p.ember),
                const SizedBox(width: 6),
                Tag('BURN −${(e.productionDiscount * 100).round()}%', color: p.green),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 18),
        SectionLabel('Facilities and technology', trailing: 'TAP BUILD TO UPGRADE'),
        for (final a in lot) ...[_AssetCard(c: c, def: a), const SizedBox(height: 10)],
        const SizedBox(height: 4),
        PrimaryButton(label: 'All assets and divisions', icon: '🏗', height: 48, trailing: '${GameData.assets.length} TOTAL', onTap: onAllAssets),
      ],
    );
  }
}

// ── Talent ──────────────────────────────────────────────────────────────────
class _TalentTab extends StatelessWidget {
  const _TalentTab({required this.c, required this.role, required this.onRole});
  final GameController c;
  final String role;
  final ValueChanged<String> onRole;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final e = c.engine!;
    final g = e.g;
    final free = g.talent.where((x) => x.isFreeAt(g.week)).length;
    final avg = g.talent.isEmpty ? 0.0 : g.talent.fold(0.0, (s, x) => s + x.skill) / g.talent.length;
    final list = g.talent.where((x) => role == 'all' || x.role == role).toList()..sort((a, b) => (b.power * 10 + b.skill).compareTo(a.power * 10 + a.skill));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _SHead(index: 2, title: 'Talent', subtitle: '$free available now · ${g.talent.length} on the roster · average skill ${avg.round()}', g: g),
        PillRail(children: [
          PillButton(label: 'All', selected: role == 'all', dense: true, onTap: () => onRole('all')),
          for (final r in GameData.talentRoles) PillButton(label: '${GameData.roleGlyph[r]} ${r[0].toUpperCase()}${r.substring(1)}s', selected: role == r, dense: true, onTap: () => onRole(r)),
        ]),
        const SizedBox(height: 12),
        for (final talent in list) ...[_talentCard(context, talent), const SizedBox(height: 9)],
        const SizedBox(height: 6),
        BowCard(padding: const EdgeInsets.all(14), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('🎭', style: TextStyle(fontSize: 18)), const SizedBox(width: 9),
          Expanded(child: Text('A multi-picture deal cuts that person\'s fee by 35% for the length of the contract. Hidden abilities are revealed after their first release together. Co-stars who return build chemistry and add opening buzz.', style: t.bodySmall?.copyWith(fontSize: 12))),
        ])),
      ],
    );
  }

  Widget _talentCard(BuildContext context, Talent talent) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final e = c.engine!;
    final g = e.g;
    final free = talent.isFreeAt(g.week);
    final cost = (talent.fee > 0 ? talent.fee * 1.4 : 2.0 + talent.power * 0.5) * 10;
    return BowCard(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      child: Row(children: [
        Container(width: 36, height: 36, alignment: Alignment.center, decoration: BoxDecoration(color: p.ink2, borderRadius: BorderRadius.circular(10)), child: Text(talent.glyph, style: const TextStyle(fontSize: 18))),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Flexible(child: Text(talent.name, style: t.titleSmall?.copyWith(fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis)),
            const SizedBox(width: 6),
            Tag(talent.role.toUpperCase(), color: p.gold),
            if (talent.contractFilms > 0) ...[const SizedBox(width: 5), Tag('${talent.contractFilms} PICS', color: p.green)],
          ]),
          const SizedBox(height: 4),
          Text('Skill ${talent.skill.round()} · ${talent.role == 'actor' ? 'Draw ${talent.power.toStringAsFixed(1)}' : 'Fee'} · ${talent.genreFit.isEmpty ? 'no genre fit' : '${GameData.genre(talent.genreFit).name} fit'} · ${_m(talent.fee)}/picture', style: t.labelSmall?.copyWith(fontSize: 9.6), maxLines: 2),
          const SizedBox(height: 2),
          Text(talent.abilityKnown ? '${talent.ability}: ${talent.abilityBlurb}' : 'Ability hidden until a release', style: t.bodySmall?.copyWith(fontSize: 11.3, color: talent.abilityKnown ? p.green : p.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
          if (!free) Padding(padding: const EdgeInsets.only(top: 2), child: Text('Booked on ${talent.booked} until week ${talent.bookedUntil}', style: t.bodySmall?.copyWith(fontSize: 11, color: p.ember))),
        ])),
        const SizedBox(width: 6),
        GhostButton(label: 'Sign · ${_m(cost)}', onTap: (!free || e.g.cash < cost) ? null : () {
          final err = c.run((x) => x.signTalent(talent.id));
          if (err.isNotEmpty) {
            showBowSnack(context, err, error: true);
          } else {
            showBowSnack(context, '${talent.name} signed.');
          }
        }),
      ]),
    );
  }
}

// ── Assets ──────────────────────────────────────────────────────────────────
class _AssetsTab extends StatelessWidget {
  const _AssetsTab({required this.c, required this.cat, required this.onCat});
  final GameController c;
  final String cat;
  final ValueChanged<String> onCat;

  static const _cats = [
    ('lot', 'Lot'),
    ('exhibition', 'Exhibition'),
    ('marketing', 'Marketing'),
    ('empire', 'Empire'),
    ('international', 'International'),
    ('games', 'Games'),
    ('talent', 'Talent'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final e = c.engine!;
    final g = e.g;
    final list = GameData.assets.where((a) => a.category == cat).toList();
    final built = GameData.assets.fold(0, (s, a) => s + g.assetLevel(a.id));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _SHead(index: 3, title: 'Assets', subtitle: 'Streamers, theaters, label, parks, offices, game hardware', g: g),
        BowCard(padding: const EdgeInsets.fromLTRB(13, 10, 13, 10), child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${_m(e.assetIncomeTotal())} income / wk', style: t.titleMedium?.copyWith(color: p.gold, fontSize: 14)),
            Text('${_m(e.assetUpkeepTotal())} upkeep / wk · $built levels built across all divisions', style: t.bodySmall?.copyWith(fontSize: 11.3)),
          ])),
          Tag('NET ${_m(e.assetIncomeTotal() - e.assetUpkeepTotal())}/WK', color: e.assetIncomeTotal() - e.assetUpkeepTotal() >= 0 ? p.green : p.red),
        ])),
        const SizedBox(height: 10),
        PillRail(children: [
          for (final (id, name) in _cats) PillButton(label: name, selected: cat == id, dense: true, onTap: () => onCat(id)),
        ]),
        const SizedBox(height: 12),
        for (final a in list) ...[_AssetCard(c: c, def: a), const SizedBox(height: 10)],
      ],
    );
  }
}

// ── Tech & Ops summary ──────────────────────────────────────────────────────
class _OpsTab extends StatelessWidget {
  const _OpsTab({required this.c});
  final GameController c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final e = c.engine!;
    final g = e.g;
    final active = g.assets.entries.where((x) => x.value > 0).toList();
    final sorted = [...g.talent]..sort((a, b) => b.skill.compareTo(a.skill));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _SHead(index: 4, title: 'Tech & Ops', subtitle: 'The operating multipliers from every level you own', g: g),
        Row(children: [
          Expanded(child: StatTile(label: 'Quality bonus', value: '+${e.qualityBonus.round()}', sub: 'On every finished picture', glyph: '🎞', valueColor: p.blue)),
          const SizedBox(width: 9),
          Expanded(child: StatTile(label: 'Opening bonus', value: '+${(e.openingBonus * 100).round()}%', sub: 'Across every release', glyph: '🍿', valueColor: p.ember)),
        ]),
        const SizedBox(height: 9),
        Row(children: [
          Expanded(child: StatTile(label: 'Legs bonus', value: '+${e.legsBonus.toStringAsFixed(2)}', sub: 'Added to the legs multiplier', glyph: '🦵', valueColor: p.gold)),
          const SizedBox(width: 9),
          Expanded(child: StatTile(label: 'Production discount', value: '−${(e.productionDiscount * 100).round()}%', sub: 'Burn and development costs', glyph: '💸', valueColor: p.green)),
        ]),
        const SizedBox(height: 9),
        Row(children: [
          Expanded(child: StatTile(label: 'Gross bonus', value: '+${(e.grossBonus * 100).round()}%', sub: 'Domestic and international', glyph: '🌍', valueColor: p.gold)),
          const SizedBox(width: 9),
          Expanded(child: StatTile(label: 'Overrun cut', value: '−${(e.overrunCut * 100).round()}%', sub: 'Shoot-week risk', glyph: '🛡', valueColor: p.green)),
        ]),
        const SizedBox(height: 20),
        SectionLabel('Active holdings', trailing: '${active.length} ASSET TYPES'),
        if (active.isEmpty)
          BowCard(padding: const EdgeInsets.all(15), child: Text('You own no assets yet. Start with a backlot expansion or a trailer house — both are cheap and lift every picture.', style: t.bodySmall?.copyWith(fontSize: 12.3)))
        else
          BowCard(padding: const EdgeInsets.fromLTRB(13, 5, 13, 5), child: Column(children: [
            for (final x in active) Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(children: [
                Text(GameData.asset(x.key)?.glyph ?? '🏗', style: const TextStyle(fontSize: 17)), const SizedBox(width: 9),
                Expanded(child: Text('${GameData.asset(x.key)?.name ?? x.key}  ×${x.value}', style: t.titleSmall?.copyWith(fontSize: 13.5))),
                Text('${_m((GameData.asset(x.key)?.incomeAt(x.value) ?? 0) - (GameData.asset(x.key)?.upkeepAt(x.value) ?? 0))}/wk', style: t.labelMedium?.copyWith(fontSize: 10.5, color: p.gold)),
              ]),
            ),
          ])),
        const SizedBox(height: 20),
        SectionLabel('Current key people', trailing: 'TOP SKILL'),
        BowCard(padding: const EdgeInsets.fromLTRB(13, 5, 13, 5), child: Column(children: [
          for (final talent in sorted.take(5)) Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              Text(talent.glyph, style: const TextStyle(fontSize: 17)), const SizedBox(width: 9),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(talent.name, style: t.titleSmall?.copyWith(fontSize: 13.5)),
                Text('${talent.role} · ${talent.genreFit.isEmpty ? 'generalist' : '${GameData.genre(talent.genreFit).name} specialist'}', style: t.bodySmall?.copyWith(fontSize: 11.3)),
              ])),
              Text('${talent.skill.round()}', style: t.titleMedium?.copyWith(color: p.gold, fontSize: 14)),
            ]),
          ),
        ])),
        const SizedBox(height: 18),
        BowCard(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('The operating formula', style: t.titleSmall),
          const SizedBox(height: 5),
          Text('Quality = 30% script + 24% director + 22% cast + 24% production + craft bonuses from assets, theme fit and technology.\n\nOpening = genre base × season × rating × stars × marketing × standing × competition × franchise heat × opening bonuses.\n\nCollection multiplier is applied on top of the decayed weekly gross; it is capped at 2.3×.', style: t.bodySmall?.copyWith(fontSize: 12, height: 1.48)),
        ])),
      ],
    );
  }
}
