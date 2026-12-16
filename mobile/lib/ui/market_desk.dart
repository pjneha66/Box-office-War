/// Market desk: the weekend chart, Collection Command, the rival war board
/// and the release calendar.
library;

import 'dart:math' as math;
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

class MarketDesk extends StatelessWidget {
  const MarketDesk({super.key, required this.c, required this.sub, required this.onSub, required this.go});
  final GameController c;
  final int sub;
  final ValueChanged<int> onSub;
  final void Function(int tab, int sub) go;

  @override
  Widget build(BuildContext context) {
    const names = ['Theatrical chart', 'Collection', 'Box Office War', 'Calendar'];
    const icons = ['📊', '🎛', '⚔️', '📅'];
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
          child: PillRail(children: [
            for (var i = 0; i < names.length; i++) PillButton(label: names[i], icon: icons[i], selected: sub == i, onTap: () => onSub(i)),
          ]),
        ),
        Expanded(child: IndexedStack(index: sub, children: [
          _ChartDesk(c: c, onCollection: () => onSub(1), go: go),
          _CollectionDesk(c: c, onChart: () => onSub(0)),
          _RivalsDesk(c: c),
          _CalendarDesk(c: c),
        ])),
      ],
    );
  }
}

class _MHead extends StatelessWidget {
  const _MHead({required this.index, required this.title, required this.subtitle, required this.g});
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
          Text('${index.toString().padLeft(2, '0')} / THE WEEKEND', style: t.labelMedium?.copyWith(color: p.ember)),
          const SizedBox(height: 5),
          Text(title, style: t.headlineMedium?.copyWith(fontSize: 27)),
          const SizedBox(height: 4),
          Text(subtitle, style: t.bodySmall?.copyWith(fontSize: 12.5)),
        ])),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('WEEK', style: t.labelSmall),
          Text(g.weekOfYear.toString().padLeft(2, '0'), style: t.titleLarge?.copyWith(fontSize: 25, height: 1)),
          Text('${g.year}', style: t.labelSmall),
        ]),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CHART
// ═══════════════════════════════════════════════════════════════════════════
class _ChartDesk extends StatelessWidget {
  const _ChartDesk({required this.c, required this.onCollection, required this.go});
  final GameController c;
  final VoidCallback onCollection;
  final void Function(int tab, int sub) go;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final e = c.engine!;
    final g = e.g;
    final running = g.runningFilms;
    final chart = e.weekendChart();
    final weekTotal = running.fold(0.0, (s, f) => s + (f.weekly.isEmpty ? 0 : f.weekly.last.gross));
    final closed = g.films.where((f) => !f.inTheaters && !f.streamingOriginal).toList().reversed.take(4).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _MHead(index: 1, title: 'Box Office', subtitle: running.isEmpty ? 'Nothing is playing. Finish a picture and date it.' : '${running.length} picture${running.length == 1 ? '' : 's'} on screens this week', g: g),
        ShaderHero(
          asset: 'shaders/boxoffice_glow.frag',
          height: 168,
          warmth: 0.4,
          scrim: 0.62,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Expanded(child: Text('THE WEEKEND CHART', style: t.labelMedium?.copyWith(color: p.bone.withValues(alpha: 0.8)))), Tag(g.isHolidayWeek() ? 'HOLIDAY +18%' : 'LIVE', color: g.isHolidayWeek() ? p.gold : p.green)]),
              const Spacer(),
              Text('Where the money went', style: t.headlineSmall?.copyWith(fontSize: 24)),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _heroStat(context, 'YOUR RUNS · WEEK', _m(weekTotal), p.ember)),
                Expanded(child: _heroStat(context, 'RIVAL OPENERS', _m(e.rivalWeekendTotal()), p.bone)),
                Expanded(child: _heroStat(context, 'PIRACY', '${g.piracy.round()}%', p.red)),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 20),
        SectionLabel('This weekend', trailing: '${chart.length} TITLES'),
        if (chart.isEmpty)
          EmptyState(glyph: '🍿', title: 'The multiplex is dark', body: 'No picture is on screens right now. Finish a film, then date it from Productions.', actionLabel: 'Open productions', action: () => go(2, 1))
        else
          BowCard(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
            child: Column(children: [
              for (var i = 0; i < chart.length && i < 9; i++)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(border: Border(bottom: i == math.min(8, chart.length - 1) ? BorderSide.none : BorderSide(color: p.line, width: 0.7))),
                  child: Row(children: [
                    SizedBox(width: 26, child: Text('${i + 1}', style: t.titleLarge?.copyWith(fontSize: 20, color: i == 0 ? p.ember : p.muted, height: 1))),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [Flexible(child: Text(chart[i].title, style: t.titleSmall?.copyWith(fontSize: 14, color: chart[i].mine ? p.bone : p.bone.withValues(alpha: 0.82)), maxLines: 1, overflow: TextOverflow.ellipsis)), if (chart[i].mine) ...[const SizedBox(width: 6), Tag('YOURS', color: p.ember)]]),
                      const SizedBox(height: 2),
                      Text('${chart[i].studio} · ${GameData.genre(chart[i].genre).name}', style: t.bodySmall?.copyWith(fontSize: 11.3)),
                    ])),
                    const SizedBox(width: 8),
                    Text(_m(chart[i].gross), style: t.titleMedium?.copyWith(color: chart[i].mine ? p.gold : p.bone, fontSize: 14)),
                  ]),
                ),
            ]),
          ),
        const SizedBox(height: 20),
        if (running.isNotEmpty) ...[
          SectionLabel('Your runs', trailing: 'TAP FOR REVIEWS'),
          for (final f in running) ...[_FilmCard(c: c, film: f, onCollection: onCollection), const SizedBox(height: 10)],
          const SizedBox(height: 6),
        ],
        if (closed.isNotEmpty) ...[
          const SectionLabel('Recently closed'),
          for (final f in closed) ...[_ClosedFilmCard(c: c, film: f), const SizedBox(height: 8)],
        ],
      ],
    );
  }

  Widget _heroStat(BuildContext context, String label, String value, Color color) {
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(value, style: t.titleLarge?.copyWith(fontSize: 21, color: color)),
      const SizedBox(height: 2),
      Text(label, style: t.labelSmall?.copyWith(fontSize: 8.5, color: t.bodySmall?.color)),
    ]);
  }
}

class _FilmCard extends StatelessWidget {
  const _FilmCard({required this.c, required this.film, required this.onCollection});
  final GameController c;
  final Film film;
  final VoidCallback onCollection;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final e = c.engine!;
    final g = e.g;
    final last = film.weekly.isEmpty ? film.opening : film.weekly.last.gross;
    final mult = e.leverMultiplier(film);
    return BowCard(
      padding: const EdgeInsets.all(14),
      onTap: () => showBowSheet<void>(context, builder: (_) => _FilmSheet(c: c, film: film)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(GameData.genre(film.genre).glyph, style: const TextStyle(fontSize: 19)), const SizedBox(width: 8),
          Expanded(child: Text('${GameData.genre(film.genre).name} · ${GameData.scale(film.scale).name} · WEEK ${film.weeksOut}', style: t.labelMedium?.copyWith(color: p.gold, fontSize: 9.8))),
          if (mult > 1.001) Tag('${mult.toStringAsFixed(2)}× LEVERS', color: p.green),
        ]),
        const SizedBox(height: 7),
        Text(film.title, style: t.headlineSmall?.copyWith(fontSize: 20), maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 9),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_m(last), style: t.displayMedium?.copyWith(fontSize: 27, color: p.ember)),
            Text('THIS WEEK', style: t.labelSmall),
          ])),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(_m(film.ww), style: t.titleLarge?.copyWith(fontSize: 18)),
            Text('WORLDWIDE', style: t.labelSmall),
          ])),
        ]),
        const SizedBox(height: 10),
        _WeekBars(film: film),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: Text('${film.critic.round()} critic · ${film.audience.round()} audience · ${film.freshness.round()}% fresh · ${(film.roi * 100).round()}% ROI', style: t.bodySmall?.copyWith(fontSize: 11.3), maxLines: 1, overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 6),
          GestureDetector(onTap: onCollection, child: Text('Collection →', style: t.labelMedium?.copyWith(color: p.ember))),
        ]),
      ]),
    );
  }
}

class _WeekBars extends StatelessWidget {
  const _WeekBars({required this.film});
  final Film film;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final all = [film.opening, ...film.weekly.map((w) => w.gross)];
    final data = all.take(10).toList();
    final maxVal = data.fold(0.0, math.max);
    return SizedBox(
      height: 44,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (var i = 0; i < data.length; i++)
          Expanded(child: Padding(
            padding: const EdgeInsets.only(right: 3),
            child: Container(
              height: (maxVal <= 0 ? 4.0 : 4.0 + 36.0 * (data[i] / maxVal)).clamp(4.0, 40.0),
              decoration: BoxDecoration(color: i == data.length - 1 ? p.ember : p.gold.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(3)),
            ),
          )),
      ]),
    );
  }
}

class _ClosedFilmCard extends StatelessWidget {
  const _ClosedFilmCard({required this.c, required this.film});
  final GameController c;
  final Film film;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final g = c.engine!.g;
    final canReturn = g.week - (film.levers['rereleaseWeek'] ?? -99) >= 52;
    return BowCard(
      padding: const EdgeInsets.fromLTRB(13, 11, 11, 11),
      onTap: () => showBowSheet<void>(context, builder: (_) => _FilmSheet(c: c, film: film)),
      child: Row(children: [
        Text(film.streamingOriginal ? '📡' : GameData.genre(film.genre).glyph, style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 9),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(film.title, style: t.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
          Text('${_m(film.ww)} WW · profit ${_m(film.profit)} · ${film.hit ? 'HIT' : (film.profit < 0 ? 'FLOP' : 'BREAK-EVEN')}', style: t.bodySmall?.copyWith(fontSize: 11.3, color: film.hit ? p.green : (film.profit < 0 ? p.red : p.muted))),
        ])),
        if (!film.streamingOriginal && canReturn)
          GhostButton(label: 'Re-release', onTap: () {
            final err = c.run((e) => e.rereleaseFilm(film.id));
            if (err.isNotEmpty) {
              showBowSnack(context, err, error: true);
            } else {
              showBowSnack(context, 'Restored run booked.');
            }
          }),
      ]),
    );
  }
}

class _FilmSheet extends StatelessWidget {
  const _FilmSheet({required this.c, required this.film});
  final GameController c;
  final Film film;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final e = c.engine!;
    final g = e.g;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${GameData.genre(film.genre).name.toUpperCase()} · ${GameData.scale(film.scale).name} · ${g.weekLabel(film.releaseWeek).toUpperCase()}', style: t.labelMedium?.copyWith(color: p.ember, fontSize: 10)),
            const SizedBox(height: 4),
            Text(film.title, style: t.headlineMedium?.copyWith(fontSize: 24)),
          ])),
          IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close, color: p.muted)),
        ]),
        const SizedBox(height: 8),
        Flexible(child: ListView(shrinkWrap: true, children: [
          Row(children: [
            Expanded(child: _bigStat(context, 'QUALITY', '${film.quality.round()}', p.ember)),
            Expanded(child: _bigStat(context, 'CRITICS', '${film.critic.round()}', p.blue)),
            Expanded(child: _bigStat(context, 'AUDIENCE', '${film.audience.round()}', p.green)),
            Expanded(child: _bigStat(context, 'LEGS', '${film.legs.toStringAsFixed(2)}×', p.gold)),
          ]),
          const SizedBox(height: 14),
          if (film.streamingOriginal)
            BowCard(padding: const EdgeInsets.all(13), child: Text('Streaming original sold to ${film.soldTo}. Studio revenue ${_m(film.studioRev)}; profit ${_m(film.profit)}.', style: t.bodyMedium))
          else ...[
            SectionLabel('Gross by week', trailing: '${film.weeksOut} WEEKS'),
            BowCard(padding: const EdgeInsets.fromLTRB(13, 14, 13, 10), child: Column(children: [
              SizedBox(height: 80, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (final w in ([WeekGross(film.releaseWeek, film.opening, 0), ...film.weekly].take(12)))
                  Expanded(child: Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                      Container(
                        height: (4 + 58 * (w.gross / math.max(0.1, film.opening))).clamp(4, 66).toDouble(),
                        decoration: BoxDecoration(color: w.week == g.week && film.inTheaters ? p.ember : p.gold.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(3)),
                      ),
                      const SizedBox(height: 4),
                      Text('${film.weekly.indexWhere((x) => x.week == w.week) + 1 > 0 ? (w.week == film.releaseWeek ? 1 : film.weekly.indexWhere((x) => x.week == w.week) + 2) : ''}', style: t.labelSmall?.copyWith(fontSize: 8.5)),
                    ]),
                  )),
              ])),
            ])),
            const SizedBox(height: 14),
            SectionLabel('The numbers'),
            BowCard(padding: const EdgeInsets.all(13), child: Column(children: [
              _row(context, 'Opening weekend', _m(film.opening) + '  (tracking ${_m(film.expectedOpening)})'),
              _row(context, 'Domestic gross', _m(film.dom)),
              _row(context, 'International gross', _m(film.intl)),
              _row(context, 'Worldwide gross', _m(film.ww), strong: true),
              _row(context, 'Budget + marketing', '${_m(film.budget)} + ${_m(film.marketing)}'),
              _row(context, 'Studio receipts', _m(film.studioRev)),
              _row(context, 'Profit', _m(film.profit), color: film.profit >= 0 ? p.green : p.red, strong: true),
              _row(context, 'Breakeven worldwide', _m((film.budget + film.marketing) / 0.48)),
              if (film.levers.isNotEmpty) _row(context, 'Collection multiplier', '${e.leverMultiplier(film).toStringAsFixed(2)}×'),
            ])),
          ],
          if (film.reviews.isNotEmpty) ...[
            const SizedBox(height: 14),
            SectionLabel('Critics', trailing: '${film.freshness.round()}% FRESH'),
            for (final r in film.reviews) ...[
              BowCard(padding: const EdgeInsets.all(12), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(width: 36, height: 36, alignment: Alignment.center, decoration: BoxDecoration(color: (r.fresh ? p.green : p.red).withValues(alpha: 0.14), borderRadius: BorderRadius.circular(9)), child: Text('${r.score}', style: t.titleMedium?.copyWith(color: r.fresh ? p.green : p.red))),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${r.name} · ${r.outlet}', style: t.labelSmall?.copyWith(color: p.bone, fontSize: 10.3)),
                  const SizedBox(height: 3),
                  Text('“${r.quote}”', style: t.bodySmall?.copyWith(fontStyle: FontStyle.italic, fontSize: 12.4)),
                ])),
              ])),
              const SizedBox(height: 7),
            ],
          ],
        ])),
      ]),
    );
  }

  Widget _bigStat(BuildContext context, String label, String value, Color color) {
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: t.labelSmall?.copyWith(fontSize: 8.8)),
      const SizedBox(height: 3),
      Text(value, style: t.titleLarge?.copyWith(fontSize: 21, color: color)),
    ]);
  }

  Widget _row(BuildContext context, String k, String v, {bool strong = false, Color? color}) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Expanded(child: Text(k, style: t.bodySmall?.copyWith(fontSize: 12.5, color: strong ? p.bone : p.muted))),
        Flexible(child: Text(v, textAlign: TextAlign.right, style: (strong ? t.titleSmall : t.labelMedium)?.copyWith(color: color ?? (strong ? p.gold : p.bone), fontSize: strong ? 13.5 : 11.5))),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// COLLECTION COMMAND
// ═══════════════════════════════════════════════════════════════════════════
class _CollectionDesk extends StatelessWidget {
  const _CollectionDesk({required this.c, required this.onChart});
  final GameController c;
  final VoidCallback onChart;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final e = c.engine!;
    final g = e.g;
    final running = g.runningFilms;
    final closed = g.films.where((f) => !f.inTheaters && !f.streamingOriginal).toList().reversed.take(6).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _MHead(index: 2, title: 'Collection Command', subtitle: 'Player levers that lift a live run, paid from the marketing ledger', g: g),
        if (running.isEmpty)
          EmptyState(glyph: '🎛', title: 'No live run to push', body: 'Levers work on pictures that are still in theaters. Release a film first, then expand screens, raise prices and blitz international.', actionLabel: 'See the chart', action: onChart)
        else
          for (final f in running) ...[_LeverPanel(c: c, film: f), const SizedBox(height: 14)],
        if (closed.isNotEmpty) ...[
          const SizedBox(height: 8),
          const SectionLabel('Revival and restoration', trailing: '52-WEEK COOLDOWN'),
          for (final f in closed) ...[
            BowCard(padding: const EdgeInsets.fromLTRB(13, 10, 11, 10), child: Row(children: [
              Text(GameData.genre(f.genre).glyph, style: const TextStyle(fontSize: 18)), const SizedBox(width: 9),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(f.title, style: t.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text('Closed run · ${_m(f.ww)} worldwide${f.levers['rereleaseWeek'] != null ? ' · last revival week ${f.levers['rereleaseWeek']}' : ''}', style: t.bodySmall?.copyWith(fontSize: 11.3)),
              ])),
              GhostButton(label: g.week - (f.levers['rereleaseWeek'] ?? -99) >= 52 ? 'Re-release · \$6.0M' : 'On cooldown', onTap: g.week - (f.levers['rereleaseWeek'] ?? -99) >= 52 ? () {
                final err = c.run((x) => x.rereleaseFilm(f.id));
                if (err.isNotEmpty) {
                  showBowSnack(context, err, error: true);
                } else {
                  showBowSnack(context, 'Anniversary run booked. Check the chart after the next tick.');
                }
              } : null),
            ])),
            const SizedBox(height: 8),
          ],
        ],
        const SizedBox(height: 8),
        BowCard(padding: const EdgeInsets.all(14), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('📈', style: TextStyle(fontSize: 18)), const SizedBox(width: 9),
          Expanded(child: Text('Every lever raises the weekly gross multiplier for that picture only (cap 2.3×). Costs scale with the picture: indie 0.5×, mid 1×, tentpole 2×. Circuit screens and PLF auditoriums in Studio assets lift every run.', style: t.bodySmall?.copyWith(fontSize: 12))),
        ])),
      ],
    );
  }
}

class _LeverPanel extends StatelessWidget {
  const _LeverPanel({required this.c, required this.film});
  final GameController c;
  final Film film;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final e = c.engine!;
    final scaleMult = film.scale == 'tentpole' ? 2.0 : (film.scale == 'mid' ? 1.0 : 0.5);
    final last = film.weekly.isEmpty ? film.opening : film.weekly.last.gross;
    return BowCard(
      highlight: true,
      padding: const EdgeInsets.all(15),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('LIVE RUN · WEEK ${film.weeksOut} · ${film.title.toUpperCase()}', style: t.labelMedium?.copyWith(color: p.ember, fontSize: 9.6), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 6),
            Text(film.title, style: t.headlineSmall?.copyWith(fontSize: 20), maxLines: 1, overflow: TextOverflow.ellipsis),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${e.leverMultiplier(film).toStringAsFixed(2)}×', style: t.titleLarge?.copyWith(fontSize: 24, color: p.ember)),
            Text('WEEKLY MULTIPLIER', style: t.labelSmall?.copyWith(fontSize: 8.2)),
          ]),
        ]),
        const SizedBox(height: 5),
        Text('Last week ${_m(last)} · worldwide ${_m(film.ww)} · lever spend is booked as marketing on the next tick', style: t.bodySmall?.copyWith(fontSize: 11.5)),
        const SizedBox(height: 12),
        for (final lever in GameEngine.levers) ...[
          _leverRow(context, lever, scaleMult, film),
          const SizedBox(height: 7),
        ],
      ]),
    );
  }

  Widget _leverRow(BuildContext context, LeverDef lever, double scaleMult, Film film) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final e = c.engine!;
    final lv = film.levers[lever.id] ?? 0;
    final max = lever.id == 'corridor' ? 1 : 3;
    final cost = (lever.cost * scaleMult * 10).round() / 10;
    final maxed = lv >= max;
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 9, 9, 9),
      decoration: BoxDecoration(color: p.ink2, borderRadius: BorderRadius.circular(13), border: Border.all(color: p.line, width: 0.7)),
      child: Row(children: [
        Text(lever.glyph, style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 9),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Flexible(child: Text(lever.name, style: t.titleSmall?.copyWith(fontSize: 13.5))),
            const SizedBox(width: 6),
            for (var i = 0; i < max; i++) Container(margin: const EdgeInsets.only(right: 3), width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: i < lv ? p.ember : p.line)),
          ]),
          const SizedBox(height: 3),
          Text(lever.blurb, style: t.bodySmall?.copyWith(fontSize: 11.2)),
        ])),
        const SizedBox(width: 8),
        maxed
            ? Tag('MAXED', color: p.green)
            : GhostButton(label: '+${_m(cost)}', color: e.g.cash >= cost ? p.bone : p.muted, onTap: () {
                final err = c.run((x) => x.applyLever(film.id, lever.id));
                if (err.isNotEmpty) {
                  showBowSnack(context, err, error: true);
                } else {
                  showBowSnack(context, '${lever.name} added. The lift lands on this week\'s tick.');
                }
              }),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// WAR BOARD
// ═══════════════════════════════════════════════════════════════════════════
class _RivalsDesk extends StatelessWidget {
  const _RivalsDesk({required this.c});
  final GameController c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final e = c.engine!;
    final g = e.g;
    final sorted = [...g.rivals]..sort((a, b) => b.ytd.compareTo(a.ytd));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _MHead(index: 3, title: 'Box Office War', subtitle: 'Rival studios, their slates and the weekends they are targeting', g: g),
        for (var i = 0; i < sorted.length; i++) ...[
          BowCard(
            padding: const EdgeInsets.all(15),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(sorted[i].glyph, style: const TextStyle(fontSize: 24)), const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('#${i + 1}  ${sorted[i].name}', style: t.titleLarge?.copyWith(fontSize: 18)),
                  Text('${sorted[i].blurb} · ${sorted[i].style.toUpperCase()} · aggression ${(sorted[i].aggression * 100).round()}%', style: t.bodySmall?.copyWith(fontSize: 11.3)),
                ])),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(_m(sorted[i].ytd), style: t.titleLarge?.copyWith(fontSize: 20, color: p.gold)),
                  Text('YEAR TO DATE', style: t.labelSmall?.copyWith(fontSize: 8.4)),
                ]),
              ]),
              const SizedBox(height: 12),
              Text('UPCOMING SLATE', style: t.labelSmall?.copyWith(fontSize: 9.4, color: p.ember)),
              const SizedBox(height: 5),
              if (sorted[i].slate.where((s) => s.week >= g.week).isEmpty)
                Text('Nothing dated in the next few weeks.', style: t.bodySmall?.copyWith(fontSize: 11.8))
              else
                for (final s in (sorted[i].slate.where((s) => s.week >= g.week).toList()..sort((a, b) => a.week.compareTo(b.week))).take(4))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(children: [
                      Expanded(child: Text('"${s.title}"', style: t.titleSmall?.copyWith(fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis)),
                      Text('${g.weekLabel(s.week)}  ·  ${_m(s.opening)} tracking', style: t.labelSmall?.copyWith(fontSize: 9.5, color: s.opening >= 45 ? p.red : p.muted)),
                    ]),
                  ),
            ]),
          ),
          const SizedBox(height: 11),
        ],
        SectionLabel('How the war works'),
        BowCard(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _bullet(context, '⚔️', 'A rival opening in your release week splits the audience. A crowded weekend can cost you 20–40% of your opening.'),
          _bullet(context, '🎯', 'Rivals counter-program a dated picture when they see a weak spot. A clear corridor is worth real money.'),
          _bullet(context, '🏆', 'Rival year-to-date gross resets every year. The studio with the strongest slate takes the town.'),
          _bullet(context, '🕵️', 'Espionage missions live under More → Specialist tools. Festival wins and awards raise your standing against them.'),
        ])),
      ],
    );
  }

  Widget _bullet(BuildContext context, String glyph, String text) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 24, child: Text(glyph, style: const TextStyle(fontSize: 15))),
        Expanded(child: Text(text, style: t.bodySmall?.copyWith(fontSize: 12.2, color: p.bone.withValues(alpha: 0.86)))),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CALENDAR
// ═══════════════════════════════════════════════════════════════════════════
class _CalendarDesk extends StatelessWidget {
  const _CalendarDesk({required this.c});
  final GameController c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final e = c.engine!;
    final g = e.g;
    final weeks = [for (var i = 0; i < 12; i++) g.week + i];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _MHead(index: 4, title: 'Release calendar', subtitle: 'Twelve weeks of corridors, holidays and rival dates', g: g),
        for (final w in weeks) ...[
          BowCard(
            padding: const EdgeInsets.fromLTRB(13, 10, 13, 10),
            highlight: w == g.week,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(g.weekLabel(w), style: t.titleSmall?.copyWith(fontSize: 14)),
                const SizedBox(width: 8),
                if (w == g.week) const Tag('THIS WEEK', color: Colors.white),
                const Spacer(),
                if (g.isHolidayWeek(w)) Tag('HOLIDAY · +18%', color: p.gold),
                if (!g.isHolidayWeek(w)) Tag('SEASON ${g.seasonOf(w).toStringAsFixed(2)}×', color: g.seasonOf(w) >= 1.1 ? p.green : p.muted),
              ]),
              const SizedBox(height: 6),
              ..._events(context, w, g),
            ]),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  List<Widget> _events(BuildContext context, int w, GameState g) {
    final p = context.pal;
    final t = Theme.of(context).textTheme;
    final rows = <Widget>[];
    for (final proj in g.projects.where((x) => x.releaseWeek == w)) {
      rows.add(Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Row(children: [
        Expanded(child: Text('🎬 YOUR RELEASE  "${proj.title}"', style: t.labelSmall?.copyWith(color: p.ember, fontSize: 9.8), maxLines: 1, overflow: TextOverflow.ellipsis)),
        Text('${proj.qualityOverall.round()}/100', style: t.labelSmall?.copyWith(color: p.gold, fontSize: 9.5)),
      ])));
    }
    for (final r in g.rivals) {
      for (final s in r.slate.where((x) => x.week == w)) {
        rows.add(Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Row(children: [
          Expanded(child: Text('${r.glyph} ${r.name}  "${s.title}"', style: t.bodySmall?.copyWith(fontSize: 11.8), maxLines: 1, overflow: TextOverflow.ellipsis)),
          Text(_m(s.opening), style: t.labelSmall?.copyWith(color: s.opening >= 45 ? p.red : p.muted, fontSize: 9.8)),
        ])));
      }
    }
    if (rows.isEmpty) rows.add(Text('Open corridor. No rival release dated.', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11.8, color: p.green)));
    return rows;
  }
}
