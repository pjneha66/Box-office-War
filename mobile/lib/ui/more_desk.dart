/// More tab: the launch pad for every desk outside the four main tabs.
library;

import 'package:flutter/material.dart';
import '../services/game_controller.dart';
import 'desk_screens.dart';
import 'theme.dart';
import 'widgets.dart';

class MoreDesk extends StatefulWidget {
  const MoreDesk({super.key, required this.c, required this.go});
  final GameController c;
  final void Function(int tab, int sub) go;

  @override
  State<MoreDesk> createState() => _MoreDeskState();
}

class _MoreDeskState extends State<MoreDesk> {
  bool _more = false;
  bool _tools = false;

  void _open(String kind) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DeskScreen(c: widget.c, kind: kind, go: widget.go)));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final g = widget.c.engine!.g;
    final primary = [
      ('empire', '👑', 'Empire', 'Franchises, parks, labels', p.gold),
      ('treasury', '🏦', 'Treasury', 'Cash flow, debt, stock', p.green),
      ('library', '📚', 'Library', 'Catalogue and IP rights', p.blue),
      ('awards', '🏆', 'Awards', 'Campaigns and trophies', p.gold),
      ('festivals', '❄️', 'Festivals', 'Premieres and prizes', p.blue),
      ('rivals', '⚔️', 'Rivals', 'Standings and slates', p.red),
      ('settings', '⚙️', 'Settings', 'Theme, sound, saves', p.muted),
      ('guide', '📖', 'Field Guide', 'Rules and formulas', p.muted),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: ShaderHero(
            asset: 'shaders/print_ink.frag',
            height: 104,
            warmth: 1.0,
            scrim: 0.55,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.end, children: [
                Text('05 / THE STUDIO', style: t.labelMedium?.copyWith(color: p.ember)),
                const SizedBox(height: 4),
                Text('More desks', style: t.headlineMedium?.copyWith(fontSize: 26)),
                const SizedBox(height: 3),
                Text('${g.studioName} · every specialty desk in one place', style: t.bodySmall?.copyWith(fontSize: 12.2), maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
          ),
        ),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.72,
          children: [
            for (final x in primary)
              BowCard(
                padding: const EdgeInsets.fromLTRB(13, 11, 11, 11),
                onTap: () => _open(x.$1),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [Text(x.$2, style: const TextStyle(fontSize: 21)), const Spacer(), Icon(Icons.arrow_outward, size: 16, color: x.$5)]),
                  const Spacer(),
                  Text(x.$3, style: t.titleMedium?.copyWith(fontSize: 15, fontWeight: FontWeight.w800), maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(x.$4, style: t.bodySmall?.copyWith(fontSize: 11.3), maxLines: 1, overflow: TextOverflow.ellipsis),
                ]),
              ),
          ],
        ),
        const SizedBox(height: 18),
        _expandable(
          title: 'More game desks',
          subtitle: 'Divisions, calendar and collection shortcuts',
          open: _more,
          onTap: () => setState(() => _more = !_more),
          child: Column(children: [
            _shortcut(context, '📡', 'Streamer & Live TV', 'Launch platforms under Studio → Assets', () => widget.go(1, 2)),
            _shortcut(context, '📺', 'Series & Games', 'Create → Series or Games', () => widget.go(2, 2)),
            _shortcut(context, '🖥', 'Game Studio', 'Create → Games', () => widget.go(2, 3)),
            _shortcut(context, '📅', 'Release calendar', 'Market → Calendar', () => widget.go(3, 3)),
            _shortcut(context, '🎛', 'Collection Command', 'Market → Collection', () => widget.go(3, 1)),
          ]),
        ),
        const SizedBox(height: 9),
        _expandable(
          title: 'Specialist tools',
          subtitle: 'Board, crises, espionage, operations',
          open: _tools,
          onTap: () => setState(() => _tools = !_tools),
          child: Column(children: [
            _shortcut(context, '🏛', 'Board room', 'Approval, members and tentpole votes', () => _open('board')),
            _shortcut(context, '🚨', 'Crisis desk', 'Answer the story before it burns standing', () => _open('crisis')),
            _shortcut(context, '🕵️', 'Espionage', 'Rival intelligence for your next release', () => _open('espionage')),
            _shortcut(context, '🧭', 'Studio operations', 'Your whole machine at a glance', () => _open('operations')),
          ]),
        ),
        const SizedBox(height: 16),
        Center(child: Text('BOX OFFICE WAR · NATIVE EDITION 1.0.0', style: t.labelSmall?.copyWith(fontSize: 9))),
      ],
    );
  }

  Widget _expandable({required String title, required String subtitle, required bool open, required VoidCallback onTap, required Widget child}) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    return Column(children: [
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Row(children: [
            Icon(open ? Icons.expand_more : Icons.chevron_right, size: 20, color: p.ember),
            const SizedBox(width: 6),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: t.titleSmall?.copyWith(fontSize: 14)),
              Text(subtitle, style: t.bodySmall?.copyWith(fontSize: 11.3)),
            ])),
          ]),
        ),
      ),
      if (open) Padding(padding: const EdgeInsets.only(bottom: 4), child: child),
    ]);
  }

  Widget _shortcut(BuildContext context, String glyph, String title, String sub, VoidCallback onTap) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 7),
      child: BowCard(
        padding: const EdgeInsets.fromLTRB(12, 9, 10, 9),
        onTap: onTap,
        child: Row(children: [
          Text(glyph, style: const TextStyle(fontSize: 19)), const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: t.titleSmall?.copyWith(fontSize: 13.5)),
            Text(sub, style: t.bodySmall?.copyWith(fontSize: 11.2)),
          ])),
          Icon(Icons.arrow_forward, size: 16, color: p.muted),
        ]),
      ),
    );
  }
}
