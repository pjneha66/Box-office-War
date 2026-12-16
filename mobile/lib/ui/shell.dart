/// App shell: studio masthead, ledger strip, the five tab desks, inbox sheet,
/// the persistent Next Week ticket and the game-over flow.
library;

import 'package:flutter/material.dart';
import '../core/data.dart';
import '../core/models.dart';
import '../services/game_controller.dart';
import '../services/game_io.dart';
import 'create_desk.dart';
import 'desk_screens.dart';
import 'home_desk.dart';
import 'market_desk.dart';
import 'more_desk.dart';
import 'studio_desk.dart';
import 'theme.dart';
import 'widgets.dart';

class Shell extends StatefulWidget {
  const Shell({super.key, required this.controller});
  final GameController controller;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int _tab = 0;
  int _studioSub = 0;
  int _createSub = 0;
  int _marketSub = 0;
  bool _advancing = false;

  GameController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    c.shortcut.addListener(_consumeShortcut);
    WidgetsBinding.instance.addPostFrameCallback((_) => c.consumeShortcut());
  }

  @override
  void dispose() {
    c.shortcut.removeListener(_consumeShortcut);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) c.consumeShortcut();
  }

  void _consumeShortcut() {
    final code = c.shortcut.value;
    if (code == null || !mounted) return;
    c.shortcut.value = null;
    switch (code) {
      case 'create':
        _go(2, 0);
      case 'market':
        _go(3, 0);
      case 'studio':
        _go(1, 0);
      case 'treasury':
        _openDesk('treasury');
      case 'settings':
        _openDesk('settings');
      default:
        _go(0, 0);
    }
  }

  void _go(int tab, int sub) {
    if (c.autoPlay) c.stopAuto();
    setState(() {
      _tab = tab;
      if (tab == 1) _studioSub = sub;
      if (tab == 2) _createSub = sub;
      if (tab == 3) _marketSub = sub;
    });
  }

  void _openDesk(String kind) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DeskScreen(c: c, kind: kind, go: _go)));
  }

  Future<void> _advance() async {
    if (_advancing) return;
    setState(() => _advancing = true);
    final crisis = await c.advance();
    if (!mounted) return;
    setState(() => _advancing = false);
    if (crisis != null) showBowSnack(context, 'Crisis: $crisis. Open Home or Crisis desk to answer.', error: true);
  }

  Future<void> _openInbox() async {
    final e = c.engine;
    if (e == null) return;
    final items = [...e.g.news];
    c.markInboxSeen();
    await showBowSheet<void>(context, builder: (ctx) {
      final p = ctx.pal;
      final t = Theme.of(ctx).textTheme;
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('INBOX', style: t.labelMedium?.copyWith(color: p.ember)),
              const SizedBox(height: 3),
              Text('The week in trades', style: t.headlineMedium?.copyWith(fontSize: 24)),
            ])),
            IconButton(onPressed: () => Navigator.pop(ctx), icon: Icon(Icons.close, color: p.muted)),
          ]),
          const SizedBox(height: 8),
          Flexible(child: items.isEmpty
              ? Padding(padding: const EdgeInsets.all(24), child: Text('No headlines yet. Advance a week and the trades will write.', style: t.bodySmall))
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: items.length,
                  separatorBuilder: (_, __) => Divider(color: p.line, height: 16),
                  itemBuilder: (context, i) {
                    final n = items[i];
                    final col = switch (n.kind) { 'gold' => p.gold, 'bad' => p.red, 'good' => p.green, _ => p.muted };
                    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(margin: const EdgeInsets.only(top: 6), width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: col)),
                      const SizedBox(width: 10),
                      Expanded(child: Text(n.text, style: t.bodyMedium?.copyWith(fontSize: 13, height: 1.4, color: n.kind.isEmpty ? p.bone.withValues(alpha: 0.86) : p.bone))),
                      const SizedBox(width: 8),
                      Text('W${n.week}', style: t.labelSmall?.copyWith(fontSize: 9.5)),
                    ]);
                  },
                )),
        ]),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final e = c.engine;
    if (e == null) return const SizedBox.shrink();
    final g = e.g;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    if (g.isOver) return _GameOver(c: c, g: g);
    return Scaffold(
      backgroundColor: p.ink,
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          _Masthead(c: c, unread: g.unread, onInbox: _openInbox),
          _LedgerStrip(c: c, onOpen: _openDesk, onCalendar: () => _go(3, 3), onBoard: () => _openDesk('board')),
          Expanded(child: IndexedStack(index: _tab, children: [
            HomeDesk(c: c, go: _go),
            StudioDesk(c: c, sub: _studioSub, onSub: (i) => _go(1, i)),
            CreateDesk(c: c, sub: _createSub, onSub: (i) => _go(2, i)),
            MarketDesk(c: c, sub: _marketSub, onSub: (i) => _go(3, i), go: _go),
            MoreDesk(c: c, go: _go),
          ])),
          if (!keyboard) ...[
            _weekBar(context),
            _bottomNav(context),
          ],
        ]),
      ),
    );
  }

  Widget _weekBar(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final g = c.engine!.g;
    final busy = c.autoPlay || _advancing;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(color: p.ink, border: Border(top: BorderSide(color: p.line, width: 0.8))),
      child: Row(children: [
        Expanded(child: PrimaryButton(
          label: c.autoPlay ? 'Auto-playing week ${g.week + 1}…' : 'Next Week',
          icon: '→',
          trailing: 'OH −\$${(g.overhead + g.activeProjects.where((x) => x.inProduction).length * 0.12).toStringAsFixed(1)}M',
          busy: _advancing,
          height: 52,
          onTap: c.autoPlay ? c.toggleAuto : _advance,
        )),
        const SizedBox(width: 8),
        SizedBox(
          height: 52,
          child: PillButton(
            label: c.autoPlay ? 'Pause' : '+4W',
            icon: c.autoPlay ? '⏸' : '⏩',
            selected: c.autoPlay,
            onTap: c.autoPlay ? c.toggleAuto : () async {
              if (_advancing) return;
              setState(() => _advancing = true);
              await c.advance(4);
              if (mounted) setState(() => _advancing = false);
            },
          ),
        ),
      ]),
    );
  }

  Widget _bottomNav(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    const labels = ['Home', 'Studio', 'Create', 'Market', 'More'];
    const icons = [Icons.home_rounded, Icons.apartment_rounded, Icons.movie_creation_outlined, Icons.equalizer_rounded, Icons.grid_view_rounded];
    return Container(
      decoration: BoxDecoration(color: p.ink2, border: Border(top: BorderSide(color: p.line, width: 0.8))),
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: SizedBox(
        height: 60,
        child: Row(children: [
          for (var i = 0; i < 5; i++)
            Expanded(
              child: InkWell(
                onTap: () => _go(i, i == 1 ? _studioSub : (i == 2 ? _createSub : (i == 3 ? _marketSub : 0))),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    decoration: BoxDecoration(color: _tab == i ? p.ember.withValues(alpha: 0.16) : Colors.transparent, borderRadius: BorderRadius.circular(12)),
                    child: Icon(icons[i], size: 22, color: _tab == i ? p.ember : p.muted),
                  ),
                  const SizedBox(height: 2),
                  Text(labels[i], style: t.labelSmall?.copyWith(fontSize: 9.6, color: _tab == i ? p.bone : p.muted, fontWeight: _tab == i ? FontWeight.w800 : FontWeight.w500, letterSpacing: 0.2)),
                ]),
              ),
            ),
        ]),
      ),
    );
  }
}

class _Masthead extends StatelessWidget {
  const _Masthead({required this.c, required this.unread, required this.onInbox});
  final GameController c;
  final int unread;
  final VoidCallback onInbox;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final g = c.engine!.g;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 12, 8),
      color: p.ink,
      child: Row(children: [
        Container(width: 34, height: 34, alignment: Alignment.center, decoration: BoxDecoration(color: p.ember, borderRadius: BorderRadius.circular(10)), child: Text('B', style: TextStyle(color: p.ink, fontFamily: 'serif', fontWeight: FontWeight.w900, fontSize: 21, height: 1))),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(g.studioName, style: t.titleLarge?.copyWith(fontSize: 18, height: 1.1), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text('Y${g.year} · ${g.weekLabel(g.week).toUpperCase()} · ${g.sandbox ? 'SANDBOX' : g.difficulty.toUpperCase()}', style: t.labelSmall?.copyWith(fontSize: 8.9)),
        ])),
        InkWell(
          onTap: onInbox,
          borderRadius: BorderRadius.circular(15),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 76),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(15), border: Border.all(color: p.line, width: 1)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.mail_outline_rounded, size: 17, color: unread > 0 ? p.ember : p.bone),
              const SizedBox(width: 6),
              Text('Inbox', style: t.titleSmall?.copyWith(fontSize: 12.5)),
              if (unread > 0) ...[
                const SizedBox(width: 6),
                Container(width: 18, height: 18, alignment: Alignment.center, decoration: BoxDecoration(color: p.ember, shape: BoxShape.circle), child: Text(unread > 9 ? '9+' : '$unread', style: TextStyle(color: p.ink, fontSize: 9.5, fontWeight: FontWeight.w900))),
              ],
            ]),
          ),
        ),
      ]),
    );
  }
}

class _LedgerStrip extends StatelessWidget {
  const _LedgerStrip({required this.c, required this.onOpen, required this.onCalendar, required this.onBoard});
  final GameController c;
  final void Function(String kind) onOpen;
  final VoidCallback onCalendar, onBoard;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final e = c.engine!;
    final g = e.g;
    Widget cell(String label, String value, VoidCallback onTap, {Color? color}) => Expanded(
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
              decoration: BoxDecoration(border: Border(left: BorderSide(color: p.line, width: 0.7))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(label, style: t.labelSmall?.copyWith(fontSize: 8.1, letterSpacing: 0.7), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                Text(value, style: TextStyle(color: color ?? p.bone, fontFamily: 'serif', fontSize: 14.5, fontWeight: FontWeight.w700, height: 1.05), maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
          ),
        );
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 4),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: p.line, width: 0.8), color: p.card.withValues(alpha: 0.55)),
      clipBehavior: Clip.antiAlias,
      child: Row(children: [
        cell('CAPITAL', e.money(g.cash), () => onOpen('treasury'), color: g.cash < 0 ? p.red : p.bone),
        cell('LIABILITIES', e.money(g.debt), () => onOpen('treasury'), color: g.debt > e.maxDebt() ? p.red : p.bone),
        cell('STANDING', '${g.rep.round()}', onBoard, color: p.gold),
        cell('CALENDAR', g.weekLabel(g.week).toUpperCase().replaceFirst(RegExp(r' Y\d+ '), ' '), onCalendar, color: p.bone),
      ]),
    );
  }
}

class _GameOver extends StatelessWidget {
  const _GameOver({required this.c, required this.g});
  final GameController c;
  final GameState g;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: p.ink,
      body: Stack(fit: StackFit.expand, children: [
        const BowShader(asset: 'shaders/studio_lot.frag', warmth: 1.3),
        DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [p.ink.withValues(alpha: 0.55), p.ink, p.ink], stops: const [0, 0.5, 1]))),
        SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(22, 40, 22, 30), children: [
          Text('CAREER OVER', style: t.labelMedium?.copyWith(color: p.ember)),
          const SizedBox(height: 10),
          Text(g.overTitle, style: t.displayMedium?.copyWith(fontSize: 36)),
          const SizedBox(height: 12),
          Text(g.overBody, style: t.bodyLarge?.copyWith(color: p.bone.withValues(alpha: 0.86))),
          const SizedBox(height: 26),
          BowCard(padding: const EdgeInsets.all(16), child: Column(children: [
            _stat(context, 'Weeks played', '${g.week}'),
            _stat(context, 'Pictures released', '${g.statsFilms}'),
            _stat(context, 'Worldwide gross', c.engine!.money(g.totalWW)),
            _stat(context, 'Hits / flops', '${g.hits} / ${g.flops}'),
            _stat(context, 'Final capital', c.engine!.money(g.cash)),
            _stat(context, 'Final standing', '${g.rep.round()}'),
            _stat(context, 'Awards won', '${g.awards.length}'),
          ])),
          const SizedBox(height: 18),
          PrimaryButton(label: 'Start a new studio', icon: '🎬', onTap: () async {
            c.closeGame();
          }),
          const SizedBox(height: 10),
          GhostButton(label: 'Continue this career in sandbox mode', onTap: () {
            g.over = '';
            g.sandbox = true;
            g.weeksInDebt = 0;
            c.commit();
          }),
          const SizedBox(height: 18),
          Center(child: Text('Saved careers in manual slots are not touched.', style: t.bodySmall?.copyWith(fontSize: 11.5))),
        ])),
      ]),
    );
  }

  Widget _stat(BuildContext context, String k, String v) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [Expanded(child: Text(k, style: t.bodySmall?.copyWith(fontSize: 12.8, color: p.muted))), Text(v, style: t.titleSmall?.copyWith(fontSize: 14, color: p.bone))]),
    );
  }
}
