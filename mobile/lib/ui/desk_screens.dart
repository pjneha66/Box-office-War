/// Specialty desks opened from More: Empire, Treasury, Library, Awards,
/// Festivals, Rivals, Board, Crisis, Espionage, Operations, Guide, Settings.
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/data.dart';
import '../core/engine.dart';
import '../core/models.dart';
import '../services/game_controller.dart';
import '../services/game_io.dart';
import 'theme.dart';
import 'widgets.dart';

String _m(double v) {
  final a = v.abs();
  final sign = v < -0.049 ? '−' : '';
  return a >= 1000 ? '$sign\$${(a / 1000).toStringAsFixed(2)}B' : '$sign\$${a.toStringAsFixed(1)}M';
}

void _toast(BuildContext context, String err, {String ok = ''}) {
  if (err.isNotEmpty) {
    showBowSnack(context, err, error: true);
  } else if (ok.isNotEmpty) {
    showBowSnack(context, ok);
  }
}

class DeskScreen extends StatelessWidget {
  const DeskScreen({super.key, required this.c, required this.kind, required this.go});
  final GameController c;
  final String kind;
  final void Function(int tab, int sub) go;

  static const _titles = {
    'empire': 'Empire', 'treasury': 'Treasury', 'library': 'The Library', 'awards': 'Awards', 'festivals': 'Festivals',
    'rivals': 'Rival Watch', 'settings': 'Settings', 'guide': 'Field Guide', 'board': 'Board Room', 'crisis': 'Crisis Desk',
    'espionage': 'Espionage', 'operations': 'Studio Operations',
  };

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final titles = {..._titles};
    return Scaffold(
      backgroundColor: p.ink,
      body: SafeArea(
        child: Column(children: [
          Container(
            padding: const EdgeInsets.fromLTRB(8, 6, 14, 8),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.line, width: 0.8))),
            child: Row(children: [
              IconButton(onPressed: () => Navigator.of(context).maybePop(), icon: Icon(Icons.arrow_back, color: p.bone), tooltip: 'Back'),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('DESK', style: t.labelSmall?.copyWith(color: p.ember, fontSize: 9)),
                Text(titles[kind] ?? 'Desk', style: t.titleLarge?.copyWith(fontSize: 20)),
              ])),
              Tag(kind.toUpperCase(), color: p.gold),
            ]),
          ),
          Expanded(child: AnimatedBuilder(animation: c, builder: (context, _) => _body(context))),
        ]),
      ),
    );
  }

  Widget _body(BuildContext context) {
    return switch (kind) {
      'empire' => _EmpireScreen(c: c, go: go),
      'treasury' => _TreasuryScreen(c: c),
      'library' => _LibraryScreen(c: c),
      'awards' => _AwardsScreen(c: c),
      'festivals' => _FestivalsScreen(c: c),
      'rivals' => _RivalsScreen(c: c),
      'board' => _BoardScreen(c: c),
      'crisis' => _CrisisDesk(c: c),
      'espionage' => _EspionageScreen(c: c),
      'operations' => _OperationsScreen(c: c, go: go),
      'guide' => const _GuideScreen(),
      'settings' => _SettingsScreen(c: c),
      _ => const SizedBox.shrink(),
    };
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// EMPIRE
// ═══════════════════════════════════════════════════════════════════════════
class _EmpireScreen extends StatelessWidget {
  const _EmpireScreen({required this.c, required this.go});
  final GameController c;
  final void Function(int tab, int sub) go;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final e = c.engine!;
    final g = e.g;
    final franchises = [...g.franchises]..sort((a, b) => b.bestGross.compareTo(a.bestGross));
    final empireAssets = GameData.assets.where((a) => a.category == 'empire' && g.assetLevel(a.id) > 0).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        ShaderHero(
          asset: 'shaders/title_rays.frag',
          height: 172,
          warmth: 1.0,
          scrim: 0.66,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('THE EMPIRE', style: t.labelMedium?.copyWith(color: p.bone.withValues(alpha: 0.8))),
              const Spacer(),
              Text(g.franchises.isEmpty ? 'One hit is a start. A franchise is an empire.' : '${g.franchises.length} franchise${g.franchises.length == 1 ? '' : 's'} in the vault.', style: t.headlineSmall?.copyWith(fontSize: 24, height: 1.05), maxLines: 2),
              const SizedBox(height: 5),
              Text('Franchises, merchandise, labels, parks, stage and sports.', style: t.bodySmall?.copyWith(color: p.bone.withValues(alpha: 0.8))),
            ]),
          ),
        ),
        const SizedBox(height: 18),
        SectionLabel('Franchises', trailing: '${g.franchises.length} IN THE VAULT'),
        if (franchises.isEmpty)
          EmptyState(glyph: '🏰', title: 'No franchise yet', body: 'A theatrical picture that reaches \$60M worldwide with a quality of 55 or more becomes a franchise. Sequels then appear in the greenlight wizard.')
        else
          for (final f in franchises) ...[
            BowCard(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(GameData.genre(f.genre).glyph, style: const TextStyle(fontSize: 20)), const SizedBox(width: 9),
                  Expanded(child: Text(f.name, style: t.titleLarge?.copyWith(fontSize: 19), maxLines: 1, overflow: TextOverflow.ellipsis)),
                  Tag('${f.entries} ENTR${f.entries == 1 ? 'Y' : 'IES'}', color: p.gold),
                ]),
                const SizedBox(height: 9),
                Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('FRANCHISE HEAT', style: t.labelSmall?.copyWith(fontSize: 9)), const SizedBox(height: 4), Text('${f.heat.toStringAsFixed(2)}×', style: t.titleLarge?.copyWith(fontSize: 21, color: p.ember)), Text('Multiplies the opening of the next entry', style: t.bodySmall?.copyWith(fontSize: 11.3))])),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('FATIGUE', style: t.labelSmall?.copyWith(fontSize: 9)), const SizedBox(height: 4), Text(f.fatigue.toStringAsFixed(2), style: t.titleLarge?.copyWith(fontSize: 21, color: f.fatigue > 0.7 ? p.red : p.gold)), Text('Each new entry raises it. A long gap or a hit cools it.', style: t.bodySmall?.copyWith(fontSize: 11.3))])),
                ]),
                const SizedBox(height: 8),
                Meter(value: f.fatigue / 1.2, color: f.fatigue > 0.7 ? p.red : p.gold),
                const SizedBox(height: 8),
                Text('Best opening / run: ${_m(f.bestGross)} · plan the next ${GameData.genre(f.genre).name} entry from Create → Scripts.', style: t.bodySmall?.copyWith(fontSize: 11.5)),
              ]),
            ),
            const SizedBox(height: 10),
          ],
        const SizedBox(height: 10),
        SectionLabel('Empire businesses', trailing: '${empireAssets.length} OWNED'),
        if (empireAssets.isEmpty)
          BowCard(padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('You do not own an empire business yet. A merchandise line costs \$16M, a music label \$55M and a theme park \$180M.', style: t.bodySmall?.copyWith(fontSize: 12.3)),
            const SizedBox(height: 12),
            PrimaryButton(label: 'Open Studio → Assets', icon: '🏗', height: 48, onTap: () {
              Navigator.of(context).maybePop();
              go(1, 2);
            }),
          ]))
        else
          for (final a in empireAssets) ...[
            BowCard(padding: const EdgeInsets.fromLTRB(13, 10, 12, 10), child: Row(children: [
              Text(a.glyph, style: const TextStyle(fontSize: 19)), const SizedBox(width: 9),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${a.name}  ×${g.assetLevel(a.id)}', style: t.titleSmall), Text('${_m(a.incomeAt(g.assetLevel(a.id)))} income · ${_m(a.upkeepAt(g.assetLevel(a.id)))} upkeep per week', style: t.bodySmall?.copyWith(fontSize: 11.3))])),
              Tag('${_m(a.incomeAt(g.assetLevel(a.id)) - a.upkeepAt(g.assetLevel(a.id)))}/WK', color: p.green),
            ])),
            const SizedBox(height: 8),
          ],
        if (empireAssets.isNotEmpty) ...[
          const SizedBox(height: 4),
          PrimaryButton(label: 'Grow the empire in Studio → Assets', icon: '🏗', height: 48, onTap: () {
            Navigator.of(context).maybePop();
            go(1, 2);
          }),
        ],
        const SizedBox(height: 18),
        BowCard(padding: const EdgeInsets.all(14), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('👑', style: TextStyle(fontSize: 18)), const SizedBox(width: 9),
          Expanded(child: Text('Merchandise and retail income also arrives through the Merch window lever on live runs. Publishing, music, stage, sports and parks pay every week once built.', style: t.bodySmall?.copyWith(fontSize: 12))),
        ])),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// TREASURY
// ═══════════════════════════════════════════════════════════════════════════
class _TreasuryScreen extends StatelessWidget {
  const _TreasuryScreen({required this.c});
  final GameController c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final e = c.engine!;
    final g = e.g;
    final forecast = e.cashForecast(12);
    final last = g.txHistory.isEmpty ? null : g.txHistory.last;
    final cats = last == null ? <MapEntry<String, double>>[] : (last.cats.entries.toList()..sort((a, b) => b.value.abs().compareTo(a.value.abs())));
    final maxCat = cats.isEmpty ? 1.0 : cats.map((x) => x.value.abs()).reduce(math.max);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        ShaderHero(
          asset: 'shaders/boxoffice_glow.frag',
          height: 172,
          warmth: 0.0,
          scrim: 0.68,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Expanded(child: Text('THE BOOKS · ${g.weekLabel(g.week).toUpperCase()}', style: t.labelMedium?.copyWith(color: p.bone.withValues(alpha: 0.8), fontSize: 9.8))), Tag(g.stock.public ? 'PUBLIC · \$${g.stock.price.toStringAsFixed(2)}' : 'PRIVATE', color: g.stock.public ? p.green : p.bone)]),
              const Spacer(),
              Text(_m(g.cash), style: t.displayLarge?.copyWith(fontSize: 40, height: 1)),
              const SizedBox(height: 4),
              Text('Capital on hand. Debt ${_m(g.debt)} · net worth ${_m(g.netWorth)}', style: t.bodySmall?.copyWith(color: p.bone.withValues(alpha: 0.8), fontSize: 12)),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: StatTile(label: 'Credit line', value: _m(e.maxDebt()), sub: 'Net debt ${_m(g.debt - math.max(0, g.cash))}', glyph: '🏦', valueColor: g.weeksInDebt > 0 ? p.red : p.bone)),
          const SizedBox(width: 9),
          Expanded(child: StatTile(label: 'Last week net', value: last == null ? '—' : _m(last.net), sub: last == null ? 'Finish one week' : 'Excludes financing', glyph: '📒', valueColor: (last?.net ?? 0) >= 0 ? p.green : p.red)),
        ]),
        const SizedBox(height: 18),
        SectionLabel('12-week cash forecast', trailing: 'OUTLOOK ${_m(forecast.last)}'),
        BowCard(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
          child: Column(children: [
            _ForecastChart(values: forecast),
            const SizedBox(height: 8),
            Row(children: [
              Text('NOW ${_m(forecast.first)}', style: t.labelSmall?.copyWith(fontSize: 9.5)),
              const Spacer(),
              Text('+12 WEEKS ${_m(forecast.last)}', style: t.labelSmall?.copyWith(fontSize: 9.5, color: forecast.last >= forecast.first ? p.green : p.red)),
            ]),
            const SizedBox(height: 6),
            Text('Baseline operating run rate plus live theatrical runs and already-dated releases.', style: t.bodySmall?.copyWith(fontSize: 11.3)),
          ]),
        ),
        const SizedBox(height: 18),
        SectionLabel('Capital actions'),
        _action(context, '🏦', 'Borrow \$20.0M', 'Adds \$20M cash and debt. Weekly interest is 0.18% of the balance.', 'Borrow', () => c.run((e) => e.takeLoan(20))),
        _action(context, '💳', 'Repay \$10.0M of debt', 'Uses cash to cut debt. Financing moves never touch the operating net.', 'Repay', () => c.run((e) => e.repayDebt(10))),
        _action(context, '📜', 'Issue a corporate bond', 'Raises \$40M now and repays \$45M through the debt balance. One issue every 26 weeks; standing 30+.', 'Issue', () => c.run((e) => e.issueBond())),
        _action(context, '🔔', 'Take the studio public', 'IPO needs standing 45. Raises fresh equity at a market price and starts quarterly reporting.', 'IPO', () => c.run((e) => e.goPublic())),
        _action(context, '📈', 'Buy back shares', 'Spends \$8M of cash to retire shares and lift the price. Public companies only.', 'Buy back', () => c.run((e) => e.buyBack())),
        _action(context, '💵', 'Pay a dividend', 'Shares up to 25% of quarterly profit with shareholders. Board approval rises.', 'Dividend', () => c.run((e) => e.payDividend())),
        const SizedBox(height: 18),
        SectionLabel('This week\'s ledger', trailing: last == null ? '' : 'NET ${_m(last.net)}'),
        if (cats.isEmpty)
          BowCard(padding: const EdgeInsets.all(15), child: Text('The ledger books every dollar during the weekly tick. Advance a week to see the categories.', style: t.bodySmall?.copyWith(fontSize: 12.3)))
        else
          BowCard(padding: const EdgeInsets.fromLTRB(14, 10, 14, 12), child: Column(children: [
            for (final entry in cats) Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(children: [
                Row(children: [
                  Expanded(child: Text(_cap(entry.key), style: t.titleSmall?.copyWith(fontSize: 13))),
                  Text('${entry.value >= 0 ? '+' : '−'}${_m(entry.value.abs())}', style: TextStyle(fontFamily: 'monospace', fontSize: 12, fontWeight: FontWeight.w700, color: entry.value >= 0 ? p.green : p.red)),
                ]),
                const SizedBox(height: 4),
                Meter(value: entry.value.abs() / maxCat, height: 3, color: entry.value >= 0 ? p.green : p.red),
              ]),
            ),
          ])),
        if (last != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Net ${_m(last.net)} excludes financing: loans, equity, buybacks and dividends are balance-sheet moves.', style: t.bodySmall?.copyWith(fontSize: 11.3))),
        const SizedBox(height: 18),
        SectionLabel('Recent weeks', trailing: '${g.txHistory.length} RECORDS'),
        if (g.txHistory.isNotEmpty) BowCard(padding: const EdgeInsets.fromLTRB(14, 12, 14, 8), child: Column(children: [
          SizedBox(height: 62, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (final s in g.txHistory.reversed.take(10).toList().reversed)
              Expanded(child: Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Container(height: (6 + 38 * (s.net.abs() / math.max(1.0, g.txHistory.map((x) => x.net.abs()).reduce(math.max)))).clamp(4, 48).toDouble(), decoration: BoxDecoration(color: (s.net >= 0 ? p.green : p.red).withValues(alpha: 0.7), borderRadius: BorderRadius.circular(3))),
                  const SizedBox(height: 4),
                  Text('W${s.week}', style: t.labelSmall?.copyWith(fontSize: 8)),
                ]),
              )),
          ])),
        ])),
        const SizedBox(height: 18),
        BowCard(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('How the bank sees you', style: t.titleSmall), const SizedBox(height: 5),
          Text('Credit line = \$45M + 1.4 × standing + 8 × weekly asset income + 25% of market cap + 15% of library value. If net debt stays above 115% of that line for six weeks, the bank seizes the lot.\n\nInterest is 0.18% per week on debt, scaled by difficulty. Negative cash is automatically drawn on the credit line at the end of each week.', style: t.bodySmall?.copyWith(fontSize: 12, height: 1.45)),
        ])),
      ],
    );
  }

  Widget _action(BuildContext context, String glyph, String title, String desc, String button, String Function() run) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: BowCard(
        padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
        child: Row(children: [
          Text(glyph, style: const TextStyle(fontSize: 20)), const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: t.titleSmall?.copyWith(fontSize: 13.5)), const SizedBox(height: 2), Text(desc, style: t.bodySmall?.copyWith(fontSize: 11.2))])),
          const SizedBox(width: 8),
          GhostButton(label: button, onTap: () {
            final err = run();
            _toast(context, err, ok: 'Done. The books are updated.');
          }),
        ]),
      ),
    );
  }

  String _cap(String s) => s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
}

class _ForecastChart extends StatelessWidget {
  const _ForecastChart({required this.values});
  final List<double> values;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return SizedBox(
      height: 108,
      width: double.infinity,
      child: CustomPaint(painter: _ForecastPainter(values, p.ember, values.isNotEmpty && values.last >= values.first ? p.green : p.red, p.line)),
    );
  }
}

class _ForecastPainter extends CustomPainter {
  _ForecastPainter(this.values, this.line, this.end, this.grid);
  final List<double> values;
  final Color line, end, grid;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final lo = values.reduce(math.min);
    final hi = values.reduce(math.max);
    final span = math.max(1.0, hi - lo);
    Offset pt(int i) => Offset(size.width * i / math.max(1, values.length - 1), size.height - (values[i] - lo) / span * (size.height - 14) - 7);
    final g = Paint()..color = grid..strokeWidth = 0.7;
    for (var i = 0; i <= 2; i++) {
      final y = size.height * i / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), g);
    }
    final path = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 1; i < values.length; i++) {
      final a = pt(i - 1), b = pt(i);
      final c = Offset((a.dx + b.dx) / 2, a.dy);
      final d = Offset((a.dx + b.dx) / 2, b.dy);
      path.cubicTo(c.dx, c.dy, d.dx, d.dy, b.dx, b.dy);
    }
    final fill = Path.from(path)..lineTo(size.width, size.height)..lineTo(0, size.height)..close();
    final fillPaint = Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [line.withValues(alpha: 0.24), line.withValues(alpha: 0.0)]).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fill, fillPaint);
    canvas.drawPath(path, Paint()..color = line..style = PaintingStyle.stroke..strokeWidth = 2.2..strokeCap = StrokeCap.round);
    final last = pt(values.length - 1);
    canvas.drawCircle(last, 5, Paint()..color = end.withValues(alpha: 0.25));
    canvas.drawCircle(last, 2.6, Paint()..color = end);
  }

  @override
  bool shouldRepaint(covariant _ForecastPainter old) => old.values != values || old.line != line;
}

// ═══════════════════════════════════════════════════════════════════════════
// LIBRARY
// ═══════════════════════════════════════════════════════════════════════════
class _LibraryScreen extends StatelessWidget {
  const _LibraryScreen({required this.c});
  final GameController c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final g = c.engine!.g;
    final films = g.films.reversed.toList();
    final awards = g.awards.reversed.toList();
    final totalWw = g.films.fold(0.0, (s, f) => s + f.ww);
    final totalProfit = g.films.fold(0.0, (s, f) => s + f.profit);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Row(children: [
          Expanded(child: StatTile(label: 'Titles', value: '${films.length}', sub: '${films.where((f) => f.streamingOriginal).length} streaming originals', glyph: '🎞')),
          const SizedBox(width: 9),
          Expanded(child: StatTile(label: 'Lifetime WW', value: _m(totalWw), sub: 'Profit ${_m(totalProfit)}', glyph: '🌍', valueColor: p.gold)),
        ]),
        const SizedBox(height: 18),
        SectionLabel('Catalogue', trailing: 'NEWEST FIRST'),
        if (films.isEmpty)
          EmptyState(glyph: '📚', title: 'The vault is empty', body: 'Every released film lands here with its full record: gross, reviews, profit and awards eligibility.')
        else
          for (final f in films) ...[
            BowCard(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(f.streamingOriginal ? '📡' : GameData.genre(f.genre).glyph, style: const TextStyle(fontSize: 19)), const SizedBox(width: 8),
                  Expanded(child: Text('Y${f.year} · ${g.weekLabel(f.releaseWeek).toUpperCase()} · ${GameData.genre(f.genre).name}', style: t.labelMedium?.copyWith(color: p.gold, fontSize: 9.6), maxLines: 1, overflow: TextOverflow.ellipsis)),
                  Tag(f.streamingOriginal ? 'STREAMING' : (f.inTheaters ? 'IN THEATERS' : (f.hit ? 'HIT' : (f.profit < 0 ? 'FLOP' : 'BREAK-EVEN'))), color: f.streamingOriginal ? p.blue : (f.inTheaters ? p.ember : (f.hit ? p.green : (f.profit < 0 ? p.red : p.muted)))),
                ]),
                const SizedBox(height: 7),
                Text(f.title, style: t.headlineSmall?.copyWith(fontSize: 20), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 7),
                Row(children: [
                  Expanded(child: _lil(context, 'QUALITY', '${f.quality.round()}')),
                  Expanded(child: _lil(context, 'CRITICS', '${f.critic.round()}')),
                  Expanded(child: _lil(context, 'AUDIENCE', '${f.audience.round()}')),
                  Expanded(child: _lil(context, 'WW GROSS', _m(f.ww))),
                  Expanded(child: _lil(context, 'PROFIT', _m(f.profit), color: f.profit >= 0 ? p.green : p.red)),
                ]),
                const SizedBox(height: 8),
                Text(f.streamingOriginal ? 'Sold to ${f.soldTo} for ${_m(f.studioRev)}' : 'Studio receipts ${_m(f.studioRev)} · cost ${_m(f.totalCost)} · ROI ${(f.roi * 100).round()}% · ${f.weeksOut} weeks', style: t.bodySmall?.copyWith(fontSize: 11.3)),
              ]),
            ),
            const SizedBox(height: 9),
          ],
        const SizedBox(height: 12),
        SectionLabel('Trophy cabinet', trailing: '${awards.length} WON'),
        BowCard(padding: const EdgeInsets.fromLTRB(14, 6, 14, 6), child: awards.isEmpty
            ? Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text('No awards yet. Enter festivals and launch campaigns in Awards.', style: t.bodySmall?.copyWith(fontSize: 12.3)))
            : Column(children: [
                for (final a in awards.take(20)) Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(children: [const Text('🏆', style: TextStyle(fontSize: 15)), const SizedBox(width: 8), Expanded(child: Text(a, style: t.bodySmall?.copyWith(fontSize: 12.5, color: p.bone)))]),
                ),
              ])),
      ],
    );
  }

  Widget _lil(BuildContext context, String label, String value, {Color? color}) {
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: t.labelSmall?.copyWith(fontSize: 8.3)),
      const SizedBox(height: 2),
      Text(value, style: t.titleSmall?.copyWith(fontSize: 12.4, color: color)),
    ]);
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// AWARDS
// ═══════════════════════════════════════════════════════════════════════════
class _AwardsScreen extends StatelessWidget {
  const _AwardsScreen({required this.c});
  final GameController c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final e = c.engine!;
    final g = e.g;
    final eligible = g.films.where((f) => f.releaseWeek >= g.week - 52).toList()..sort((a, b) => b.quality.compareTo(a.quality));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        BowCard(padding: const EdgeInsets.all(15), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('🏆', style: TextStyle(fontSize: 28)), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Awards season', style: t.titleLarge),
            const SizedBox(height: 4),
            Text('The ceremony runs at the end of every year (week 52). A campaign adds +10 to a picture\'s Best Picture score and costs ${_m((6 + 10 * 0.04).clamp(6.0, 20.0))}–${_m(20)}. The awards fund asset adds +2 per level.', style: t.bodySmall?.copyWith(fontSize: 12.2)),
          ])),
        ])),
        const SizedBox(height: 18),
        SectionLabel('Eligible pictures', trailing: '${eligible.length} IN THE LAST 52 WEEKS'),
        if (eligible.isEmpty)
          EmptyState(glyph: '🎞', title: 'No eligible pictures', body: 'Release a film during the year, then come back to fund its awards campaign before week 52.')
        else
          for (final f in eligible) ...[
            BowCard(
              padding: const EdgeInsets.all(14),
              highlight: f.awardsCampaign,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(f.title, style: t.titleLarge?.copyWith(fontSize: 18), maxLines: 1, overflow: TextOverflow.ellipsis)),
                  const SizedBox(width: 8),
                  Tag(f.awardsCampaign ? 'CAMPAIGN RUNNING' : 'ELIGIBLE', color: f.awardsCampaign ? p.green : p.gold),
                ]),
                const SizedBox(height: 6),
                Text('Quality ${f.quality.round()} · critics ${f.critic.round()} · audience ${f.audience.round()} · released ${g.weekLabel(f.releaseWeek)} · worldwide ${_m(f.ww)}', style: t.bodySmall?.copyWith(fontSize: 11.8)),
                const SizedBox(height: 10),
                if (f.awardsCampaign)
                  Row(children: [Icon(Icons.check_circle, size: 17, color: p.green), const SizedBox(width: 6), Expanded(child: Text('FYC campaign live. Legs are longer, and the film carries +10 awards score.', style: t.bodySmall?.copyWith(fontSize: 11.8, color: p.green)))])
                else
                  PrimaryButton(label: 'Launch campaign · ${_m((6 + f.budget * 0.04).clamp(6.0, 20.0))}', icon: '🏆', height: 46, onTap: () {
                    final err = c.run((e) => e.launchAwardsCampaign(f.id));
                    _toast(context, err, ok: 'Awards campaign launched for "${f.title}".');
                  }),
              ]),
            ),
            const SizedBox(height: 9),
          ],
        const SizedBox(height: 14),
        SectionLabel('Trophy cabinet', trailing: '${g.awards.length} WON'),
        BowCard(padding: const EdgeInsets.fromLTRB(14, 6, 14, 6), child: g.awards.isEmpty
            ? Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text('Empty for now. Festival wins add trophies before the year-end ceremony.', style: t.bodySmall?.copyWith(fontSize: 12.3)))
            : Column(children: [
                for (final a in g.awards.reversed.take(20)) Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(children: [const Text('🏆', style: TextStyle(fontSize: 15)), const SizedBox(width: 8), Expanded(child: Text(a, style: t.bodySmall?.copyWith(fontSize: 12.5, color: p.bone)))]),
                ),
              ])),
        const SizedBox(height: 14),
        BowCard(padding: const EdgeInsets.all(14), child: Text('A Best Picture win pays a \$12.0M award bonus and +10 standing. A craft award adds 1.5–4 standing. A strong rival release can still beat you, so campaign early and keep craft high.', style: t.bodySmall?.copyWith(fontSize: 12))),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// FESTIVALS
// ═══════════════════════════════════════════════════════════════════════════
class _FestivalsScreen extends StatelessWidget {
  const _FestivalsScreen({required this.c});
  final GameController c;

  int _targetWeek(FestivalDef f, GameState g) {
    var target = g.week + ((f.weekOfYear - g.weekOfYear + 52) % 52);
    if (target <= g.week) target += 52;
    return target;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final g = c.engine!.g;
    final entries = g.festivalEntries.reversed.toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        BowCard(padding: const EdgeInsets.all(15), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('🎪', style: TextStyle(fontSize: 26)), const SizedBox(width: 11),
          Expanded(child: Text('An entry costs \$3.0M. A jury picks a winner in the festival week: high quality, a loved genre and festival prestige all raise the odds. A win pays the prize, lifts standing by 3 × prestige and stretches the film\'s legs.', style: t.bodySmall?.copyWith(fontSize: 12.2))),
        ])),
        const SizedBox(height: 16),
        for (final f in GameData.festivals) ...[
          BowCard(
            padding: const EdgeInsets.all(15),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(f.glyph, style: const TextStyle(fontSize: 23)), const SizedBox(width: 9),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(f.name, style: t.titleLarge?.copyWith(fontSize: 19)), Text('Jury week · ${g.weekLabel(_targetWeek(f, g))}', style: t.labelSmall?.copyWith(fontSize: 10))])),
                Tag('PRIZE ${_m(f.prize * f.prestige)}', color: p.gold),
              ]),
              const SizedBox(height: 8),
              Text(f.desc, style: t.bodySmall?.copyWith(fontSize: 12.2)),
              const SizedBox(height: 9),
              Wrap(spacing: 6, runSpacing: 6, children: [
                Tag('PRESTIGE ${f.prestige.toStringAsFixed(1)}×', color: p.ember),
                for (final id in f.loves.take(4)) Tag(GameData.genre(id).name.toUpperCase(), color: p.blue),
              ]),
              const SizedBox(height: 11),
              PrimaryButton(label: 'Enter a picture · \$3.0M', icon: '🎬', height: 46, onTap: () => showBowSheet<void>(context, builder: (_) => _FestivalPick(c: c, fest: f))),
            ]),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 8),
        SectionLabel('Entries', trailing: '${entries.length} SUBMITTED'),
        if (entries.isEmpty)
          BowCard(padding: const EdgeInsets.all(15), child: Text('No entries yet. Pick a festival above and submit a released picture.', style: t.bodySmall?.copyWith(fontSize: 12.3)))
        else
          for (final en in entries) ...[
            BowCard(padding: const EdgeInsets.fromLTRB(13, 10, 12, 10), child: Row(children: [
              Text(GameData.festival(en.festivalId).glyph, style: const TextStyle(fontSize: 18)), const SizedBox(width: 9),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(en.title, style: t.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text('${GameData.festival(en.festivalId).name} · jury ${g.weekLabel(en.week)} · quality ${en.quality.round()}', style: t.bodySmall?.copyWith(fontSize: 11.3)),
              ])),
              Tag(!en.resolved ? 'PENDING' : (en.won ? 'WON ${_m(en.prize)}' : 'NO PRIZE'), color: !en.resolved ? p.gold : (en.won ? p.green : p.muted)),
            ])),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}

class _FestivalPick extends StatelessWidget {
  const _FestivalPick({required this.c, required this.fest});
  final GameController c;
  final FestivalDef fest;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final g = c.engine!.g;
    final films = [...g.films]..sort((a, b) => b.quality.compareTo(a.quality));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${fest.glyph} ${fest.name}', style: t.headlineSmall), Text('Pick a picture · entry fee \$3.0M', style: t.bodySmall)])), IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close, color: p.muted))]),
        const SizedBox(height: 8),
        if (films.isEmpty)
          Padding(padding: const EdgeInsets.symmetric(vertical: 20), child: Text('You have no released pictures to enter.', style: t.bodySmall))
        else
          Flexible(child: ListView.separated(
            shrinkWrap: true,
            itemCount: films.length,
            separatorBuilder: (_, __) => const SizedBox(height: 7),
            itemBuilder: (context, i) {
              final f = films[i];
              final loved = fest.loves.contains(f.genre);
              final entered = g.festivalEntries.any((e) => e.filmId == f.id && !e.resolved);
              return BowCard(
                padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                onTap: entered ? null : () {
                  final err = c.run((e) => e.enterFestival(fest.id, f.id));
                  _toast(context, err, ok: 'Entered "${f.title}" at ${fest.name}.');
                  if (err.isEmpty) Navigator.pop(context);
                },
                child: Row(children: [
                  Text(GameData.genre(f.genre).glyph, style: const TextStyle(fontSize: 18)), const SizedBox(width: 9),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(f.title, style: t.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text('Quality ${f.quality.round()} · ${GameData.genre(f.genre).name}${loved ? ' · festival favourite' : ''}', style: t.bodySmall?.copyWith(fontSize: 11.3, color: loved ? p.gold : p.muted)),
                  ])),
                  if (entered) Tag('ENTERED', color: p.gold) else Icon(Icons.chevron_right, size: 19, color: p.muted),
                ]),
              );
            },
          )),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// RIVALS
// ═══════════════════════════════════════════════════════════════════════════
class _RivalsScreen extends StatelessWidget {
  const _RivalsScreen({required this.c});
  final GameController c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final e = c.engine!;
    final g = e.g;
    final sorted = [...g.rivals]..sort((a, b) => b.ytd.compareTo(a.ytd));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        for (var i = 0; i < sorted.length; i++) ...[
          BowCard(padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('#${i + 1}', style: t.titleLarge?.copyWith(fontSize: 24, color: i == 0 ? p.ember : p.muted)),
              const SizedBox(width: 8), Text(sorted[i].glyph, style: const TextStyle(fontSize: 23)), const SizedBox(width: 8),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(sorted[i].name, style: t.titleLarge?.copyWith(fontSize: 18)), Text(sorted[i].blurb, style: t.bodySmall?.copyWith(fontSize: 11.3))])),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(_m(sorted[i].ytd), style: t.titleLarge?.copyWith(fontSize: 19, color: p.gold)), Text('YTD', style: t.labelSmall?.copyWith(fontSize: 8.5))]),
            ]),
            const SizedBox(height: 10),
            Text('STYLE ${sorted[i].style.toUpperCase()} · AGGRESSION ${(sorted[i].aggression * 100).round()}%', style: t.labelSmall?.copyWith(fontSize: 9.3, color: p.ember)),
            const SizedBox(height: 6),
            for (final s in (sorted[i].slate.where((x) => x.week >= g.week).toList()..sort((a, b) => a.week.compareTo(b.week))).take(5))
              Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Row(children: [Expanded(child: Text('"${s.title}"', style: t.bodySmall?.copyWith(fontSize: 12, color: p.bone), maxLines: 1, overflow: TextOverflow.ellipsis)), Text('${g.weekLabel(s.week)} · ${_m(s.opening)}', style: t.labelSmall?.copyWith(fontSize: 9.5, color: s.opening >= 45 ? p.red : p.muted))])),
          ])),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 6),
        PrimaryButton(label: 'Run an espionage mission · \$3.0M', icon: '🕵️', height: 50, onTap: () {
          final err = c.run((e) => e.runEspionage());
          _toast(context, err, ok: 'Mission complete. Check the headlines.');
        }),
        const SizedBox(height: 8),
        Text('Success adds +4% opening buzz to every finished theatrical picture (up to +25%). A burned operation costs 2 standing.', style: t.bodySmall?.copyWith(fontSize: 11.5)),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// BOARD ROOM
// ═══════════════════════════════════════════════════════════════════════════
class _BoardScreen extends StatelessWidget {
  const _BoardScreen({required this.c});
  final GameController c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final g = c.engine!.g;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        BowCard(highlight: true, padding: const EdgeInsets.all(17), child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('BOARD APPROVAL', style: t.labelMedium?.copyWith(color: p.ember)),
            const SizedBox(height: 6),
            Text('${g.boardApproval.round()}%', style: t.displayMedium?.copyWith(fontSize: 38, color: g.boardApproval >= 50 ? p.gold : p.red)),
            const SizedBox(height: 2),
            Text(g.boardApproval >= 60 ? 'The board is behind you.' : (g.boardApproval >= 45 ? 'Cautious support. Keep hits coming.' : 'The board is losing patience.'), style: t.bodySmall),
          ])),
          SizedBox(width: 96, height: 96, child: Stack(fit: StackFit.expand, children: [CircularProgressIndicator(value: g.boardApproval / 100, strokeWidth: 7, backgroundColor: p.line, color: g.boardApproval >= 50 ? p.gold : p.red), Center(child: Text('${g.boardApproval.round()}', style: t.titleLarge?.copyWith(fontSize: 24)))])),
        ])),
        const SizedBox(height: 18),
        SectionLabel('The seats'),
        for (final m in g.board) ...[
          BowCard(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Expanded(child: Text(m.name, style: t.titleLarge?.copyWith(fontSize: 18))), Tag(m.hawk ? 'MONEY HAWK' : m.trait.toUpperCase(), color: m.hawk ? p.red : p.gold)]),
            const SizedBox(height: 5),
            Text('${m.trait} · approval ${m.approval.round()}%', style: t.bodySmall?.copyWith(fontSize: 12)),
            const SizedBox(height: 7),
            Meter(value: m.approval / 100, color: m.hawk ? p.ember : p.gold),
          ])),
          const SizedBox(height: 9),
        ],
        const SizedBox(height: 8),
        SectionLabel('How the board votes'),
        BowCard(padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _bullet(context, '🎬', 'Tentpoles with a budget of \$110M or more need board support. Below 42% approval, a \$110M+ picture is refused. Below 50%, a \$120M+ picture can be voted down.'),
          _bullet(context, '📈', 'A hit adds about +6 approval. A flop costs about −6 and extra standing. Building assets adds +1.5 per level.'),
          _bullet(context, '🗳', 'Board approval drifts toward the average of the three seats. Each seat drifts toward its own base mood over time.'),
          _bullet(context, '🏦', 'The board also sets your credit line through standing: every point adds \$1.4M of borrowing room.'),
        ])),
        const SizedBox(height: 14),
        BowCard(padding: const EdgeInsets.all(14), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('🧭', style: TextStyle(fontSize: 18)), const SizedBox(width: 9),
          Expanded(child: Text('Current scenario: ${GameData.scenarios.firstWhere((s) => s.id == g.scenario, orElse: () => GameData.scenarios[1]).name}${g.scenarioWon ? ' — COMPLETE' : ''}. ${g.sandbox ? 'Sandbox rules are on: the board cannot block a greenlight and bankruptcy is off.' : 'Win the board with hits, a strong slate and a healthy balance sheet.'}', style: t.bodySmall?.copyWith(fontSize: 12))),
        ])),
      ],
    );
  }

  Widget _bullet(BuildContext context, String g, String text) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    return Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 25, child: Text(g, style: const TextStyle(fontSize: 15))), Expanded(child: Text(text, style: t.bodySmall?.copyWith(fontSize: 12.2, color: p.bone.withValues(alpha: 0.86))))]));
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CRISIS DESK
// ═══════════════════════════════════════════════════════════════════════════
class _CrisisDesk extends StatelessWidget {
  const _CrisisDesk({required this.c});
  final GameController c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final e = c.engine!;
    final g = e.g;
    final crisis = e.currentCrisis;
    final headlines = g.news.where((n) => n.kind == 'bad').take(8).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        if (g.pendingCrisis != null && crisis != null) ...[
          BowCard(highlight: true, padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Tag('OPEN CRISIS · WEEK ${g.pendingCrisis!.week}', color: p.red), const Spacer(), Icon(Icons.priority_high, size: 18, color: p.red)]),
            const SizedBox(height: 10),
            Text(crisis.title, style: t.headlineMedium?.copyWith(fontSize: 24)),
            const SizedBox(height: 7),
            Text(crisis.body, style: t.bodyMedium?.copyWith(fontSize: 13)),
            const SizedBox(height: 13),
            for (var i = 0; i < crisis.options.length; i++) ...[
              PrimaryButton(label: crisis.options[i].label, icon: '→', trailing: _crisisEffect(crisis.options[i]), color: i == 0 ? p.bone : p.card2, foreground: i == 0 ? p.ink : p.bone, height: 50, onTap: () {
                final err = c.run((x) => x.respondCrisis(i));
                _toast(context, err, ok: 'Handled: ${crisis.options[i].result}');
              }),
              const SizedBox(height: 8),
            ],
            Text('An unanswered crisis burns out after four weeks with an extra standing hit.', style: t.bodySmall?.copyWith(fontSize: 11.3)),
          ])),
        ] else
          EmptyState(glyph: '🕊', title: 'All quiet on the lot', body: 'No crisis is open. Crises appear while pictures are in production or on screens. The PR war room and studio security assets reduce the damage.', actionLabel: 'Back to Home', action: () => Navigator.of(context).maybePop()),
        const SizedBox(height: 20),
        SectionLabel('The bad news archive'),
        BowCard(padding: const EdgeInsets.fromLTRB(14, 6, 14, 6), child: headlines.isEmpty
            ? Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text('No bad headlines so far. Keep it that way.', style: t.bodySmall?.copyWith(fontSize: 12.3)))
            : Column(children: [
                for (final n in headlines) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Container(margin: const EdgeInsets.only(top: 6), width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: p.red)), const SizedBox(width: 9), Expanded(child: Text(n.text, style: t.bodySmall?.copyWith(fontSize: 12.3, color: p.bone))), Text('W${n.week}', style: t.labelSmall?.copyWith(fontSize: 9.3))])),
              ])),
      ],
    );
  }

  String _crisisEffect(CrisisOption o) {
    final parts = <String>[];
    if (o.cash > 0) parts.add('+\$${o.cash.toStringAsFixed(1)}M');
    if (o.cash < 0) parts.add('−\$${o.cash.abs().toStringAsFixed(1)}M');
    if (o.rep != 0) parts.add('${o.rep > 0 ? '+' : '−'}${o.rep.abs()} rep');
    return parts.join(' · ');
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ESPIONAGE
// ═══════════════════════════════════════════════════════════════════════════
class _EspionageScreen extends StatelessWidget {
  const _EspionageScreen({required this.c});
  final GameController c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final e = c.engine!;
    final g = e.g;
    final ready = g.projects.where((x) => x.isReady && x.plan == 'theatrical').toList();
    final aggression = g.rivals.isEmpty ? 0.5 : g.rivals.fold(0.0, (s, r) => s + r.aggression) / g.rivals.length;
    final chance = ((0.52 + g.rep / 320 - aggression * 0.08).clamp(0.25, 0.85) * 100).round();
    final missions = g.news.where((n) => n.text.startsWith('🕵️')).take(6).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        ShaderHero(
          asset: 'shaders/title_rays.frag',
          height: 176,
          warmth: 1.3,
          scrim: 0.7,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('THE QUIET WAR', style: t.labelMedium?.copyWith(color: p.bone.withValues(alpha: 0.8))),
              const Spacer(),
              Text('A rival playbook is worth more than a good trailer.', style: t.headlineSmall?.copyWith(fontSize: 23, height: 1.05), maxLines: 2),
              const SizedBox(height: 6),
              Text('Success chance $chance% · cost \$3.0M · targets ${ready.length} finished picture${ready.length == 1 ? '' : 's'}', style: t.bodySmall?.copyWith(color: p.bone.withValues(alpha: 0.82), fontSize: 12)),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        BowCard(padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Mission briefing', style: t.titleLarge),
          const SizedBox(height: 6),
          Text('Your operatives target a rival\'s release playbook: which weekend they fear, which press circle they feed. On success, every finished theatrical picture gains +4% opening buzz, up to +25% total. On failure, the trades run the story and standing drops 2.', style: t.bodySmall?.copyWith(fontSize: 12.3)),
          const SizedBox(height: 12),
          _row(context, 'Success chance', '$chance%  (0.52 + standing/320 − 0.08 × rival aggression)'),
          _row(context, 'Cost', '\$3.0M from the marketing ledger'),
          _row(context, 'Requires', 'At least one finished theatrical picture'),
          _row(context, 'Targets', ready.isEmpty ? 'None ready' : ready.map((x) => x.title).join(', ')),
          const SizedBox(height: 12),
          PrimaryButton(label: 'Run mission · \$3.0M', icon: '🕵️', height: 50, onTap: () {
            final err = c.run((e) => e.runEspionage());
            _toast(context, err, ok: 'Mission finished. Read the headline.');
          }),
        ])),
        const SizedBox(height: 18),
        SectionLabel('Mission log'),
        if (missions.isEmpty)
          BowCard(padding: const EdgeInsets.all(15), child: Text('No missions run yet.', style: t.bodySmall?.copyWith(fontSize: 12.3)))
        else
          for (final n in missions) ...[
            BowCard(padding: const EdgeInsets.fromLTRB(13, 11, 13, 11), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(n.kind == 'gold' ? Icons.check_circle : Icons.error_outline, size: 18, color: n.kind == 'gold' ? p.green : p.red),
              const SizedBox(width: 9),
              Expanded(child: Text(n.text, style: t.bodySmall?.copyWith(fontSize: 12.3, color: p.bone))),
              Text('W${n.week}', style: t.labelSmall?.copyWith(fontSize: 9.3)),
            ])),
            const SizedBox(height: 8),
          ],
      ],
    );
  }

  Widget _row(BuildContext context, String k, String v) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    return Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 105, child: Text(k, style: t.bodySmall?.copyWith(fontSize: 12, color: p.muted))), Expanded(child: Text(v, style: t.bodySmall?.copyWith(fontSize: 12, color: p.bone)))]));
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// OPERATIONS
// ═══════════════════════════════════════════════════════════════════════════
class _OperationsScreen extends StatelessWidget {
  const _OperationsScreen({required this.c, required this.go});
  final GameController c;
  final void Function(int tab, int sub) go;

  void _jump(BuildContext context, int tab, int sub) {
    Navigator.of(context).maybePop();
    go(tab, sub);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final e = c.engine!;
    final g = e.g;
    final assets = g.assets.entries.where((x) => x.value > 0).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Row(children: [
          Expanded(child: StatTile(label: 'Assets built', value: '$assets', sub: '${_m(e.assetIncomeTotal() - e.assetUpkeepTotal())} net / wk', glyph: '🏗', valueColor: p.gold)),
          const SizedBox(width: 9),
          Expanded(child: StatTile(label: 'Pictures', value: '${g.statsFilms}', sub: '${g.runningFilms.length} live · ${g.activeProjects.length} in house', glyph: '🎬')),
        ]),
        const SizedBox(height: 9),
        Row(children: [
          Expanded(child: StatTile(label: 'Seasoned TV', value: '${g.statsSeries}', sub: '${g.series.where((s) => s.phase == 'airing' || s.phase == 'dev').length} active shows', glyph: '📺', valueColor: p.blue)),
          const SizedBox(width: 9),
          Expanded(child: StatTile(label: 'Games shipped', value: '${g.statsGames}', sub: '${g.games.where((x) => x.phase == 'dev').length} in development', glyph: '🎮', valueColor: p.blue)),
        ]),
        const SizedBox(height: 18),
        SectionLabel('Operating multipliers'),
        Wrap(spacing: 7, runSpacing: 7, children: [
          Tag('QUALITY +${e.qualityBonus.round()}', color: p.blue),
          Tag('OPENING +${(e.openingBonus * 100).round()}%', color: p.ember),
          Tag('LEGS +${e.legsBonus.toStringAsFixed(2)}', color: p.gold),
          Tag('GROSS +${(e.grossBonus * 100).round()}%', color: p.green),
          Tag('PROD COST −${(e.productionDiscount * 100).round()}%', color: p.green),
          Tag('OVERRUN −${(e.overrunCut * 100).round()}%', color: p.green),
        ]),
        const SizedBox(height: 18),
        SectionLabel('Jump to a desk'),
        _jumpCard(context, '🏰', 'Studio lot', 'Build stages, VFX, cameras and post', 1, 0),
        _jumpCard(context, '🏗', 'All assets', 'Streamer, theaters, label, parks, games hardware', 1, 2),
        _jumpCard(context, '✍️', 'Create', 'Scripts, productions, series and games', 2, 0),
        _jumpCard(context, '📊', 'Market', 'Chart, collection, rivals and calendar', 3, 0),
        _jumpCard(context, '🏦', 'Treasury', 'Cash, debt, stock and capital actions', -1, -1),
        const SizedBox(height: 18),
        SectionLabel('The machine in one paragraph'),
        BowCard(padding: const EdgeInsets.all(15), child: Text('Scripts become pictures. Pictures spend budget across pre-production, shoot and post. Marketing buys reach with diminishing returns. Released films decay week by week, while level, season, review score and collection levers shape the tail. Every week, overhead, interest, film burn, asset income and taxes of the trade flow through one ledger. Standing opens credit, board votes, better talent and the IPO. Franchises feed sequels; sequels feed merchandise, parks and a library that keeps paying.', style: t.bodySmall?.copyWith(fontSize: 12.3, height: 1.5))),
      ],
    );
  }

  Widget _jumpCard(BuildContext context, String glyph, String title, String sub, int tab, int subIndex) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: BowCard(
        padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
        onTap: () => tab < 0 ? Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => DeskScreen(c: c, kind: 'treasury', go: go))) : _jump(context, tab, subIndex),
        child: Row(children: [
          Text(glyph, style: const TextStyle(fontSize: 19)), const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: t.titleSmall?.copyWith(fontSize: 13.5)), Text(sub, style: t.bodySmall?.copyWith(fontSize: 11.3))])),
          const Icon(Icons.arrow_forward, size: 16),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// FIELD GUIDE
// ═══════════════════════════════════════════════════════════════════════════
class _GuideScreen extends StatelessWidget {
  const _GuideScreen();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final tips = [
      ('🎬', 'Your first picture', 'Open Create → Scripts. Tap Develop film on a script you like. The wizard picks a director, writer, producer and cast for you; change any of them by tapping the row. Set a budget and marketing, then Greenlight. In Production, advance weeks until the film is ready, then Date release for the next open weekend. Open the box office desk to watch the run.'),
      ('💸', 'The money rules', 'Every dollar moves through earn or spend, and each move is booked to a category in the weekly ledger. Financing (loans, equity, buybacks, dividends) is excluded from operating net. Overhead, film burn, interest and asset upkeep are paid every week. The bank seizes the lot after six weeks above your credit line.'),
      ('🍿', 'How an opening is made', 'Opening = scale base × genre mass × genre boost × inflation × season × rating × stars × marketing curve × standing × competition × buzz × franchise heat × asset bonuses. Star draw adds 7.5% per point up to +45%; marketing above \$45M follows a log curve; holiday weeks add 18%.'),
      ('📉', 'Legs and decay', 'Legs = 1.6 + 0.028 × (quality − 30) + genre legs + holiday + audience bonus − piracy + format + campaign + collection. Legs are clamped to 1.45–4.4. Each week decays by 1 − 1/legs. A film leaves theaters after 16 weeks or when a week falls under 0.6% of its opening.'),
      ('🎛', 'Collection Command', 'Levers cost marketing cash and multiply a live run\'s weekly gross: screens +10% per level, pricing +5%, international blitz +6%, corridor +5%, Discount Tuesday +4%, all capped at 2.3×. The merch window pays 3% of weekly gross per level directly. Closed films can return for an anniversary run once every 52 weeks.'),
      ('🎭', 'Talent and scripts', 'Directors and writers with a genre fit perform better. Cast draw drives the opening; cast skill and producer skill drive quality. Co-stars who work together repeatedly add buzz. A picture together reveals hidden abilities. Multi-picture deals cut fees by 35%.'),
      ('🏰', 'Assets and empire', 'Assets pay weekly income and upkeep and grant real multipliers: quality, opening, legs, gross, production discount and overrun cut. Build exhibition assets before a wide release; build a streamer before keeping a series exclusive; build game tech before AAA development.'),
      ('⚔️', 'Rivals and festivals', 'Rivals open pictures on their own schedule and counter-program your dated releases. A crowded weekend lowers your opening through the competition factor. Festivals cost \$3M, take a released film and pay a prize plus standing. Awards campaigns add +10 to your Best Picture score at year end.'),
      ('📈', 'Going public', 'An IPO needs standing 45. Shares trade on standing, net cash, and trailing profit. Quarterly results move standing. You can buy back shares or pay dividends; both are financing flows.'),
      ('📱', 'This build', 'Box Office War: Native Edition is a Flutter app written in Dart, with GLSL fragment shaders for the live studio-lot, title rays, box-office glow and film grain backdrops, plus Kotlin for haptics, private storage, device info and the home-screen studio widget. It runs fully offline. Saves live in the app\'s private files directory with six manual slots plus autosave.'),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Text('How to run a studio', style: t.headlineMedium?.copyWith(fontSize: 26)),
        const SizedBox(height: 5),
        Text('The full rulebook in ten short sections. No network needed.', style: t.bodySmall?.copyWith(fontSize: 12.5)),
        const SizedBox(height: 16),
        for (var i = 0; i < tips.length; i++) ...[
          BowCard(
            padding: const EdgeInsets.all(15),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Text(tips[i].$1, style: const TextStyle(fontSize: 20)), const SizedBox(width: 9), Text('${(i + 1).toString().padLeft(2, '0')}  ${tips[i].$2}', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800, fontSize: 15))]),
              const SizedBox(height: 8),
              Text(tips[i].$3, style: t.bodySmall?.copyWith(fontSize: 12.7, height: 1.52, color: context.pal.bone.withValues(alpha: 0.88))),
            ]),
          ),
          const SizedBox(height: 9),
        ],
        Center(child: Text('BOX OFFICE WAR · NATIVE EDITION 1.0.0', style: t.labelSmall?.copyWith(fontSize: 9))),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// SETTINGS
// ═══════════════════════════════════════════════════════════════════════════
class _SettingsScreen extends StatefulWidget {
  const _SettingsScreen({required this.c});
  final GameController c;

  @override
  State<_SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<_SettingsScreen> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await widget.c.refreshSlots();
      if (mounted) setState(() => _loading = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final c = widget.c;
    final g = c.engine!.g;
    final current = g.themeId;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        SectionLabel('Look and feel'),
        Wrap(spacing: 9, runSpacing: 9, children: [
          for (final pal in [BowPalette.frontpage, BowPalette.midnight, BowPalette.noir, BowPalette.emerald])
            GestureDetector(
              onTap: () {
                g.themeId = pal == BowPalette.frontpage ? 'frontpage' : (pal == BowPalette.midnight ? 'midnight' : (pal == BowPalette.noir ? 'noir' : 'emerald'));
                GameIO.ambient(g.sound, g.themeId);
                c.commit();
              },
              child: Container(
                width: 150,
                constraints: const BoxConstraints(minHeight: 64),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: pal.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: (current == (pal == BowPalette.frontpage ? 'frontpage' : pal == BowPalette.midnight ? 'midnight' : pal == BowPalette.noir ? 'noir' : 'emerald')) ? pal.ember : pal.line, width: 1.6)),
                child: Row(children: [
                  Column(mainAxisAlignment: MainAxisAlignment.center, children: [Container(width: 22, height: 22, decoration: BoxDecoration(color: pal.ember, shape: BoxShape.circle)), const SizedBox(height: 4), Container(width: 22, height: 4, decoration: BoxDecoration(color: pal.bone, borderRadius: BorderRadius.circular(2)))]),
                  const SizedBox(width: 10),
                  Expanded(child: Text(pal.name, style: TextStyle(color: pal.bone, fontFamily: 'serif', fontSize: 16, fontWeight: FontWeight.w700))),
                ]),
              ),
            ),
        ]),
        const SizedBox(height: 18),
        SectionLabel('Play preferences'),
        BowCard(padding: const EdgeInsets.fromLTRB(14, 4, 8, 4), child: Column(children: [
          _switchRow(context, '🔊', 'Sound', 'Native synthesized cues and a generative studio score', g.sound, (v) {
            g.sound = v;
            GameIO.ambient(v, g.themeId);
            if (v) GameIO.tone('coin');
            c.commit();
          }),
          Divider(color: p.line, height: 1),
          _switchRow(context, '📳', 'Haptics', 'A light tap on every accepted action', g.haptics, (v) {
            g.haptics = v;
            if (v) GameIO.haptic('success');
            c.commit();
          }),
        ])),
        const SizedBox(height: 18),
        SectionLabel('Career slots', trailing: _loading ? 'LOADING' : '${c.slots.where((s) => s.exists).length} / ${c.slotCount} USED'),
        BowCard(padding: const EdgeInsets.fromLTRB(14, 10, 12, 10), child: Row(children: [
          const Text('💾', style: TextStyle(fontSize: 20)), const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Autosave every week', style: t.titleSmall),
            Text('${g.studioName} · ${g.weekLabel(g.week)} · saved ${c.lastSaved.isEmpty ? 'now' : c.lastSaved}', style: t.bodySmall?.copyWith(fontSize: 11.4)),
          ])),
          Tag('AUTO', color: p.green),
        ])),
        const SizedBox(height: 9),
        for (final slot in c.slots) ...[_slotCard(context, slot), const SizedBox(height: 8)],
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: GhostButton(label: 'Export save', icon: '📤', onTap: () async {
            final code = c.exportSave();
            if (code.isEmpty) return;
            await Clipboard.setData(ClipboardData(text: code));
            if (context.mounted) showBowSnack(context, 'Save code copied. Keep it private.');
          })),
          const SizedBox(width: 8),
          Expanded(child: GhostButton(label: 'Import save', icon: '📥', onTap: () async {
            final text = await showBowPrompt(context, title: 'Import a save', hint: 'Paste a save code', maxLines: 4, confirm: 'Import');
            if (text == null || text.trim().isEmpty) return;
            final err = c.importSave(text);
            if (context.mounted) _toast(context, err, ok: 'Career imported. Close Settings to play.');
          })),
        ]),
        const SizedBox(height: 18),
        SectionLabel('About this build'),
        BowCard(padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Text('Box Office War', style: t.titleLarge?.copyWith(fontSize: 19)), const Spacer(), Tag('NATIVE 1.0.0', color: p.ember)]),
          const SizedBox(height: 6),
          Text('A studio tycoon built as a native Android app. Simulation and interface in Dart (Flutter), live backdrops in GLSL fragment shaders, and native Android glue in Kotlin: private save folder, haptics, device status and the home-screen studio widget.', style: t.bodySmall?.copyWith(fontSize: 12.3, height: 1.5)),
          const SizedBox(height: 10),
          FutureBuilder<Map<String, dynamic>>(
            future: GameIO.deviceInfo(),
            builder: (context, snap) {
              final info = snap.data;
              return Text(info == null ? 'Reading device…' : 'Device: ${info['model'] ?? info['platform'] ?? 'Android'} · Android ${info['android'] ?? '—'} · ${info['native'] == true ? 'native bridge online' : 'offline mode'}', style: t.labelSmall?.copyWith(fontSize: 9.6));
            },
          ),
        ])),
        const SizedBox(height: 11),
        BowCard(padding: const EdgeInsets.all(14), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('🔒', style: TextStyle(fontSize: 18)), const SizedBox(width: 9),
          Expanded(child: Text('No account, no ads, no network calls. Saves and exports stay on this device. A corrupt save file is reported and left untouched; the autosave is only replaced by a successful write.', style: t.bodySmall?.copyWith(fontSize: 12))),
        ])),
        const SizedBox(height: 18),
        PrimaryButton(label: 'Back to More desks', icon: '←', height: 50, trailing: '', onTap: () => Navigator.of(context).maybePop()),
      ],
    );
  }

  Widget _switchRow(BuildContext context, String glyph, String title, String sub, bool value, ValueChanged<bool> onChanged) {
    final t = Theme.of(context).textTheme;
    return Row(children: [
      Text(glyph, style: const TextStyle(fontSize: 19)), const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: t.titleSmall), Text(sub, style: t.bodySmall?.copyWith(fontSize: 11.3))])),
      Switch(value: value, onChanged: onChanged),
    ]);
  }

  Widget _slotCard(BuildContext context, SaveSummary slot) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final c = widget.c;
    final date = slot.savedAt > 0 ? DateTime.fromMillisecondsSinceEpoch(slot.savedAt) : null;
    final when = date == null ? '' : '${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    return BowCard(
      padding: const EdgeInsets.fromLTRB(13, 11, 11, 11),
      highlight: slot.exists && slot.studio == c.game?.studioName,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('SLOT ${slot.slot}  ${slot.exists ? '· ${slot.studio.toUpperCase()}' : '· EMPTY'}', style: t.labelMedium?.copyWith(color: slot.exists ? p.gold : p.muted, fontSize: 10)),
            const SizedBox(height: 4),
            if (slot.exists)
              Text('Week ${slot.week} · ${_m(slot.cash)} · standing ${slot.rep.round()} · ${slot.scenario} · $when', style: t.bodySmall?.copyWith(fontSize: 11.5))
            else
              Text('No career saved here.', style: t.bodySmall?.copyWith(fontSize: 11.5)),
          ])),
          if (slot.exists) Tag('${slot.week}W', color: p.muted) else const SizedBox.shrink(),
        ]),
        const SizedBox(height: 9),
        Row(children: [
          Expanded(child: GhostButton(label: 'Save here', onTap: () async {
            if (slot.exists) {
              final yes = await showBowConfirm(context, title: 'Overwrite slot ${slot.slot}?', body: 'The current "${slot.studio}" save in this slot will be replaced by your live career.', confirm: 'Overwrite');
              if (!yes) return;
            }
            final err = await c.saveToSlot(slot.slot);
            if (context.mounted) _toast(context, err, ok: 'Saved to slot ${slot.slot}.');
          })),
          if (slot.exists) ...[
            const SizedBox(width: 7),
            Expanded(child: GhostButton(label: 'Load', onTap: () async {
              final yes = await showBowConfirm(context, title: 'Load "${slot.studio}"?', body: 'Your live career is autosaved. Loading this slot replaces the active game.', confirm: 'Load slot');
              if (!yes) return;
              final err = await c.loadSlot(slot.slot);
              if (!context.mounted) return;
              if (err.isNotEmpty) {
                showBowSnack(context, err, error: true);
              } else {
                Navigator.of(context).popUntil((r) => r.isFirst);
              }
            })),
            const SizedBox(width: 7),
            GhostButton(label: 'Delete', color: p.red, onTap: () async {
              final yes = await showBowConfirm(context, title: 'Delete slot ${slot.slot}?', body: 'This cannot be undone. The live autosave is not touched.', confirm: 'Delete', destructive: true);
              if (yes) await c.deleteSlot(slot.slot);
            }),
          ],
        ]),
      ]),
    );
  }
}
